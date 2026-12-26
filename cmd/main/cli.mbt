///|
let usage : String =
  #|moon run cmd/main --target js -- COMMAND ...
  #|  add FILE SPEAKER TIME QUOTE DIMENSION STATEMENT [OLD_ID]
  #|  search FILE KEYWORD
  #|  link FILE CLAIM_ID SOURCE_ID supports|contradicts|corrects|context
  #|  history FILE ID
  #|  export FILE json|md OUTPUT
  #|  import FILE INPUT
  #|  --help

///|
fn[T] die(message : String) -> T {
  stderr(message)
  @env.exit(1)
}

///|
fn load(path : String) -> @ledger.Ledger {
  decode(read_file(path))
}

///|
fn decode(data : String) -> @ledger.Ledger {
  guard @ledger.Ledger::from_json(data) is Some(book) else {
    die("无法读取账本或快照格式无效")
  }
  for source in book.sources {
    if source.sensitivity == "restricted" {
      die("CLI 不处理需要授权范围的 restricted 快照")
    }
  }
  book
}

///|
fn save(path : String, data : String, update~ : Bool = false) -> Unit {
  if !save_file(path, data, update) {
    die("写入失败，请检查目录权限及目标是否已存在")
  }
}

///|
fn show(book : @ledger.Ledger, claim : @ledger.Claim) -> Unit {
  println(
    "#\{claim.id} [\{claim.status}] \{claim.dimension}: \{claim.statement}",
  )
  if book.claim_source(claim.id) is Some(s) {
    println("  source #\{s.id} · \{s.recorded_at} · \{s.speaker}：\{s.text}")
  }
  for link in book.evidence.for_claim(claim.id) {
    println("  \{link.relation} ← source #\{link.source_id}")
  }
}

///|
fn link(
  path : String,
  claim : String,
  source : String,
  relation : String,
) -> Unit {
  let book = load(path)
  guard book.claims.iter().find_first(c => c.id.to_string() == claim) is Some(c) &&
    book.sources.iter().find_first(s => s.id.to_string() == source) is Some(s) else {
    die("认识或原话不存在")
  }
  let before = book.evidence.links.length()
  if !book.link_evidence(c.id, s.id, relation) {
    die("未知证据关系")
  }
  if book.evidence.links.length() != before {
    save(path, book.export_json(), update=true)
  }
  show(book, c)
}

///|
fn add(
  path : String,
  speaker : String,
  time : String,
  quote : String,
  dimension : String,
  statement : String,
  old : String,
) -> Unit {
  for field in [speaker, time, quote, dimension, statement] {
    if field.trim().is_empty() || @ledger.looks_like_credential(field) {
      die("字段为空或疑似包含凭据")
    }
  }
  let raw = read_file(path)
  let book = if raw == "" { @ledger.Ledger::new() } else { decode(raw) }
  let sid = book.add_source(speaker, quote, time, "internal")
  let mut previous = 0
  for c in book.claims {
    if c.source_id == sid &&
      c.dimension == dimension &&
      c.statement == statement &&
      c.supersedes.to_string() == old {
      show(book, c)
      return
    }
    if c.id.to_string() == old && c.status == "active" {
      previous = c.id
    }
  }
  if old != "0" && previous == 0 {
    die("旧认识不存在或已被取代")
  }
  ignore(book.add_claim(dimension, statement, sid, previous))
  let saved = book.export_json()
  if @ledger.Ledger::from_json(saved) is None {
    die("无法生成有效快照")
  }
  save(path, saved, update=raw != "")
  show(book, book.claims[book.claims.length() - 1])
}

///|
fn run(args : Array[String]) -> Unit {
  match args {
    ["--help"] | ["help"] => println(usage)
    ["add", path, speaker, time, quote, dim, statement] =>
      add(path, speaker, time, quote, dim, statement, "0")
    ["add", path, speaker, time, quote, dim, statement, old] =>
      add(path, speaker, time, quote, dim, statement, old)
    ["link", path, claim, source, relation] =>
      link(path, claim, source, relation)
    ["search", path, keyword] => {
      let book = load(path)
      let hits = book.search_claims(keyword)
      for c in hits {
        show(book, c)
      }
      println("命中 \{hits.length()} 条")
    }
    ["history", path, id] => {
      let book = load(path)
      for c in book.claims {
        if c.id.to_string() == id {
          for version in book.claim_history(c.id) {
            show(book, version)
          }
          return
        }
      }
      die("认识不存在")
    }
    ["export", path, format, output] => {
      let book = load(path)
      let data = match format {
        "json" => book.export_json()
        "md" => book.export_markdown()
        _ => die(usage)
      }
      save(output, data)
      println("已导出")
    }
    ["import", path, input] => {
      let data = load(input).export_json()
      let existing = read_file(path)
      if existing == "" {
        save(path, data)
        println("已导入")
      } else if decode(existing).export_json() == data {
        println("快照相同，无需写入")
      } else {
        die("目标账本不同，拒绝覆盖")
      }
    }
    _ => die(usage)
  }
}
