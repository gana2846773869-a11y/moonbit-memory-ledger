///|
/// 一条原话记录：谁在什么时候说了什么。
#derive(ToJson, FromJson)
pub struct Source {
  id : Int32
  speaker : String
  text : String
  recorded_at : String
  sensitivity : String // public / internal / private / restricted
}

///|
/// 一条当前认识，可被新认识取代（旧版保留，不删除）。
#derive(ToJson, FromJson)
pub struct Claim {
  id : Int32
  dimension : String
  statement : String
  status : String // active / superseded
  source_id : Int32
  supersedes : Int32 // 被取代的旧认识 id，0 表示无
}

///|
/// 原话证据账本。
pub struct Ledger {
  mut next_source_id : Int32
  mut next_claim_id : Int32
  sources : Array[Source]
  claims : Array[Claim]
  evidence : EvidenceBook
}

///|
pub fn Ledger::new() -> Ledger {
  {
    next_source_id: 1,
    next_claim_id: 1,
    sources: [],
    claims: [],
    evidence: EvidenceBook::new(),
  }
}

///|
/// 录入原话。每一次发言都是独立事件，独立留痕：
/// 相同发言者说出相同文本、但时间不同，是两次发言，各自分配新 id，
/// 各自保留自己的 recorded_at，不合并、不沿用首次时间。
/// 这样偏好从 A 改为 B、再改回 A 时，第三次发言有自己的时间戳，
/// 能追溯「何时改回」。
/// 仅当发言者、文本、时间三者完全相同（同一事件被重复导入）时，
/// 才视为重复导入，返回已有 id，保证导入幂等。
pub fn Ledger::add_source(
  self : Ledger,
  speaker : String,
  text : String,
  recorded_at : String,
  sensitivity : String,
) -> Int32 {
  for s in self.sources {
    if s.speaker == speaker && s.text == text && s.recorded_at == recorded_at {
      return s.id
    }
  }
  let id = self.next_source_id
  self.next_source_id += 1
  self.sources.push({ id, speaker, text, recorded_at, sensitivity, })
  id
}

///|
/// 建立一条认识。supersedes 非 0 时，旧认识标记为 superseded 并保留。
pub fn Ledger::add_claim(
  self : Ledger,
  dimension : String,
  statement : String,
  source_id : Int32,
  supersedes : Int32,
) -> Int32 {
  if supersedes != 0 {
    for i = 0; i < self.claims.length(); i = i + 1 {
      let c = self.claims[i]
      if c.id == supersedes && c.status == "active" {
        self.claims[i] = { ..c, status: "superseded", }
      }
    }
  }
  let id = self.next_claim_id
  self.next_claim_id += 1
  self.claims.push({
    id,
    dimension,
    statement,
    status: "active",
    source_id,
    supersedes,
  })
  id
}

///|
/// 按关键词搜索当前认识（不含已被取代的），返回命中的认识列表。
pub fn Ledger::search_claims(self : Ledger, keyword : String) -> Array[Claim] {
  let hits : Array[Claim] = []
  for c in self.claims {
    if c.status == "active" && c.statement.contains(keyword) {
      hits.push(c)
    }
  }
  hits
}

///|
/// 按关键词搜索原话。
pub fn Ledger::search_sources(self : Ledger, keyword : String) -> Array[Source] {
  let hits : Array[Source] = []
  for s in self.sources {
    if s.text.contains(keyword) {
      hits.push(s)
    }
  }
  hits
}

///|
/// 统计：(原话数, 当前认识数, 已取代认识数)
pub fn Ledger::stats(self : Ledger) -> (Int32, Int32, Int32) {
  let mut active = 0
  let mut superseded = 0
  for c in self.claims {
    if c.status == "active" {
      active += 1
    } else {
      superseded += 1
    }
  }
  (self.sources.length(), active, superseded)
}

///|
/// 把输入作为单行普通文本，防止原话变成标题、链接或 HTML。
fn report_text(text : String) -> String {
  let buf = StringBuilder()
  for ch in text {
    match ch {
      '\r' | '\n' | '\t' => buf.write_char(' ')
      '&' => buf.write_string("&amp;")
      '<' => buf.write_string("&lt;")
      '>' => buf.write_string("&gt;")
      '\\' | '[' | ']' | '*' | '_' | '`' | '~' | '|' => {
        buf.write_char('\\')
        buf.write_char(ch)
      }
      _ => buf.write_char(ch)
    }
  }
  buf.to_string()
}

///|
fn report_source(s : Source) -> String {
  "原话 #\{s.id}（\{report_text(s.speaker)}，\{report_text(s.recorded_at)}）：「\{report_text(s.text)}」"
}

///|
/// 当前与历史版本都保留编号和出处，证据边可以反查到两端。
pub fn Ledger::export_markdown(self : Ledger) -> String {
  let buf = StringBuilder()
  let sources : Map[Int32, Source] = Map([])
  for s in self.sources {
    sources[s.id] = s
  }
  buf.write_string("# 原话证据账本\n")
  for
    (status, title) in [
      ("active", "当前认识"),
      ("superseded", "已被取代的旧认识"),
    ] {
    buf.write_string("\n## \{title}\n\n")
    for c in self.claims {
      if c.status != status {
        continue
      }
      buf.write_string(
        "- 认识 #\{c.id} [\{report_text(c.dimension)}] \{report_text(c.statement)}\n",
      )
      if c.supersedes != 0 {
        buf.write_string("  - 取代认识 #\{c.supersedes}\n")
      }
      match sources.get(c.source_id) {
        Some(s) => buf.write_string("  - \{report_source(s)}\n")
        None =>
          buf.write_string("  - 缺少原话 #\{c.source_id}，待复核\n")
      }
    }
  }
  if !self.evidence.links.is_empty() {
    buf.write_string("\n## 证据关系\n\n")
    for link in self.evidence.links {
      buf.write_string("- 认识 #\{link.claim_id} ← \{link.relation} ← ")
      match sources.get(link.source_id) {
        Some(s) => buf.write_string("\{report_source(s)}\n")
        None => buf.write_string("原话 #\{link.source_id}（缺失）\n")
      }
    }
  }
  buf.to_string()
}
