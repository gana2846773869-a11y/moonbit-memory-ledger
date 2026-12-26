///|
test "JSON 导出再导入：原话、取代关系与编号都恢复" {
  let ledger = @moonbit-memory-ledger.Ledger::new()
  let s1 = ledger.add_source(
    "小岚", "我早上一般喝美式", "2026-12-01", "internal",
  )
  let old = ledger.add_claim("preference", "小岚早上喝美式", s1, 0)
  let s2 = ledger.add_source(
    "小岚", "他说\"改喝拿铁\"\n美式太苦", "2026-12-10", "internal",
  )
  let now = ledger.add_claim("preference", "小岚最近改喝拿铁", s2, old)
  match @moonbit-memory-ledger.Ledger::from_json(ledger.export_json()) {
    Some(restored) => {
      let (sources, active, superseded) = restored.stats()
      assert_eq(sources, 2)
      assert_eq(active, 1)
      assert_eq(superseded, 1)
      // 转义过的引号和换行原样回来
      assert_eq(restored.search_sources("改喝拿铁").length(), 1)
      // 取代链还在，搜索只命中当前认识
      assert_eq(restored.claim_history(now).length(), 2)
      assert_eq(restored.search_claims("拿铁").length(), 1)
      assert_eq(restored.search_claims("喝美式").length(), 0)
      // 恢复后接着录入不撞号
      let s3 = restored.add_source(
        "小岚", "周末去爬山", "2026-12-12", "public",
      )
      assert_eq(s3, 3)
    }
    None => assert_true(false)
  }
}

///|
test "JSON 导入拒绝坏格式，不静默丢数据" {
  assert_true(@moonbit-memory-ledger.Ledger::from_json("") is None)
  assert_true(@moonbit-memory-ledger.Ledger::from_json("not json") is None)
  assert_true(
    @moonbit-memory-ledger.Ledger::from_json("{\"sources\":[}") is None,
  )
  assert_true(
    @moonbit-memory-ledger.Ledger::from_json("{\"unknown\":[]}") is None,
  )
  match
    @moonbit-memory-ledger.Ledger::from_json("{\"sources\":[],\"claims\":[]}") {
    Some(empty) => {
      let (sources, active, superseded) = empty.stats()
      assert_eq(sources + active + superseded, 0)
    }
    None => assert_true(false)
  }
}

///|
test "A→B→A 两次快照恢复后仍按每次发言追溯，重放不增号" {
  let book = @moonbit-memory-ledger.Ledger::new()
  let mut previous = 0
  for i, drink in ["美式", "拿铁", "美式"] {
    let source = book.add_source("小岚", drink, "第\{i}天", "internal")
    previous = book.add_claim("饮品", drink, source, previous)
  }
  let saved = book.export_json()
  guard @moonbit-memory-ledger.Ledger::from_json(saved) is Some(first) else {
    fail("首次恢复失败")
  }
  guard @moonbit-memory-ledger.Ledger::from_json(first.export_json())
    is Some(second) else {
    fail("再次恢复失败")
  }
  assert_eq(second.add_source("小岚", "美式", "第2天", "internal"), 3)
  assert_eq(second.export_json(), saved)
  assert_eq(second.search_claims("美式").length(), 1)
  assert_eq(second.search_claims("拿铁").length(), 0)
  let history = second.claim_history(3)
  assert_eq(history.length(), 3)
  for i, version in history {
    guard second.claim_source(version.id) is Some(source) else {
      fail("缺原话")
    }
    assert_eq(source.id, 3 - i)
    assert_eq(source.recorded_at, "第\{2 - i}天")
  }
  assert_eq(second.add_source("小岚", "可可", "第3天", "public"), 4)
  assert_eq(second.add_claim("饮品", "可可", 4, 3), 4)
}

///|
test "控制字符和 Unicode 原样往返" {
  let book = @moonbit-memory-ledger.Ledger::new()
  let text = "☕️\t🍵\r\n\u0001"
  ignore(book.add_source("小岚", text, "今天", "public"))
  let saved = book.export_json()
  assert_false(saved.contains("\t"))
  guard @moonbit-memory-ledger.Ledger::from_json(saved) is Some(restored) else {
    fail("转义失败")
  }
  assert_eq(restored.sources[0].text, text)
}

///|
test "拒绝缺字段、重复键、未知字段、溢出、重复事件与无效取代关系" {
  let row =
    #|{"id":1,"speaker":"小岚","text":"茶","recorded_at":"今天","sensitivity":"public"}
  let claim =
    #|{"id":1,"dimension":"饮品","statement":"茶","status":"active","source_id":1,"supersedes":0}
  for
    bad in [
      "{}",
      (
        #|{"sources":[]}
      ),
      (
        #|{"sources":[],"claims":[],"sources":[]}
      ),
      (
        #|{"sources":[],"claims":[],"extra":0}
      ),
      (
        #|{"sources":[{}],"claims":[]}
      ),
      (
        #|{"sources":[],"claims":[],}
      ),
      "{\"sources\":[\{row},\{row}],\"claims\":[]}",
      "{\"sources\":[],\"claims\":[\{claim}]}",
    ] {
    assert_true(@moonbit-memory-ledger.Ledger::from_json(bad) is None)
  }
  let valid = "{\"sources\":[\{row}],\"claims\":[\{claim}]}"
  assert_true(@moonbit-memory-ledger.Ledger::from_json(valid) is Some(_))
  for
    (old, replacement) in [
      ("public", "unknown"),
      ("active", "superseded"),
      ("active", "deleted"),
      ("\":1,", "\":2147483648,"),
      ("\":1,", "\":0,"),
      ("supersedes\":0", "supersedes\":1"),
      ("source_id\":1", "source_id\":2"),
    ] {
    assert_true(
      @moonbit-memory-ledger.Ledger::from_json(
        valid.replace(old~, new=replacement),
      )
      is None,
    )
  }
}

///|
test "跨窗口恢复：分级、维度和原话引用不丢，纠正后仍能查到旧证据" {
  let first = @moonbit-memory-ledger.Ledger::new()
  let s1 = first.add_source("小岚", "我早上喝美式", "周一", "private")
  let old = first.add_claim("饮品", "早上喝美式", s1, 0)
  guard @moonbit-memory-ledger.Ledger::from_json(first.export_json())
    is Some(next) else {
    fail("新窗口未能恢复")
  }
  assert_eq(
    next.add_source("小岚", "我早上喝美式", "周一", "private"),
    s1,
  )
  let s2 = next.add_source("小岚", "改喝拿铁了", "周二", "internal")
  let now = next.add_claim("饮品", "早上喝拿铁", s2, old)
  guard @moonbit-memory-ledger.Ledger::from_json(next.export_json())
    is Some(book) else {
    fail("纠正后未能恢复")
  }
  let active = book.active_by_dimension("饮品")
  assert_eq(active.length(), 1)
  assert_eq(active[0].id, now)
  assert_eq(active[0].supersedes, old)
  assert_eq(book.search_claims("美式").length(), 0)
  assert_eq(book.search_sources("美式").length(), 1)
  let chain = book.claim_history(now)
  assert_eq(chain.length(), 2)
  assert_eq(chain[1].status, "superseded")
  guard book.claim_source(old) is Some(source) else {
    fail("旧版缺失出处")
  }
  assert_eq(source.sensitivity, "private")
  assert_eq(source.text, "我早上喝美式")
  assert_eq(source.recorded_at, "周一")
}
