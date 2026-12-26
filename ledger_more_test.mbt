///|
test "取代链追溯与按维度查询" {
  let ledger = @moonbit-memory-ledger.Ledger::new()
  let s1 = ledger.add_source("小岚", "我住城东", "2026-11-01", "internal")
  let c1 = ledger.add_claim("identity", "小岚住城东", s1, 0)
  let s2 = ledger.add_source(
    "小岚", "搬到城西了", "2026-12-01", "internal",
  )
  let c2 = ledger.add_claim("identity", "小岚住城西", s2, c1)
  let chain = ledger.claim_history(c2)
  assert_eq(chain.length(), 2)
  assert_eq(chain[0].statement, "小岚住城西")
  assert_eq(chain[1].statement, "小岚住城东")
  assert_eq(ledger.active_by_dimension("identity").length(), 1)
  match ledger.claim_source(c2) {
    Some(s) => assert_eq(s.text, "搬到城西了")
    None => assert_true(false)
  }
}

///|
test "证据关系：支持/反驳与非法关系拒绝" {
  let book = @moonbit-memory-ledger.EvidenceBook::new()
  assert_true(book.link(1, 10, "supports"))
  assert_true(book.link(1, 11, "contradicts"))
  assert_true(!book.link(1, 12, "likes"))
  assert_eq(book.for_claim(1).length(), 2)
  assert_true(book.has_contradiction(1))
  assert_true(!book.has_contradiction(2))
}

///|
test "JSON 导出含转义" {
  let ledger = @moonbit-memory-ledger.Ledger::new()
  let s = ledger.add_source("小岚", "他说\"好\"", "2026-12-01", "public")
  let _c = ledger.add_claim("event", "小岚答应了", s, 0)
  let json = ledger.export_json()
  assert_true(json.contains("\\\"好\\\""))
  assert_true(json.contains("\"claims\""))
}

///|
test "录入校验：凭据拦截与 restricted 需授权" {
  assert_true(
    @moonbit-memory-ledger.validate_source("周末去爬山", "private", ""),
  )
  assert_true(
    !@moonbit-memory-ledger.validate_source(
      "我的密码是 abc123", "private", "",
    ),
  )
  assert_true(
    !@moonbit-memory-ledger.validate_source("家庭住址", "restricted", ""),
  )
  assert_true(
    @moonbit-memory-ledger.validate_source(
      "家庭住址", "restricted", "仅本地备份",
    ),
  )
  assert_true(!@moonbit-memory-ledger.validate_source("", "public", ""))
}

///|
test "按发言者与日期区间查询、无出处认识" {
  let ledger = @moonbit-memory-ledger.Ledger::new()
  let _a = ledger.add_source("小岚", "一月的话", "2026-01-05", "public")
  let _b = ledger.add_source("阿青", "二月的话", "2026-02-05", "public")
  assert_eq(ledger.sources_by_speaker("小岚").length(), 1)
  assert_eq(ledger.sources_between("2026-01-01", "2026-01-31").length(), 1)
  let _orphan = ledger.add_claim("belief", "无出处的认识", 999, 0)
  assert_eq(ledger.claims_without_source().length(), 1)
}

///|
test "低层接口构造循环时历史追溯有限，快照恢复拒绝" {
  let book = @moonbit-memory-ledger.Ledger::new()
  let sid = book.add_source("小岚", "喝茶", "周一", "public")
  let first = book.add_claim("饮品", "茶", sid, 2)
  let second = book.add_claim("饮品", "水", sid, first)
  assert_eq(book.claim_history(second).length(), 2)
  assert_eq(book.claim_history(99).length(), 0)
  assert_true(
    @moonbit-memory-ledger.Ledger::from_json(book.export_json()) is None,
  )
}

///|
test "报告能定位旧版及单独补证的原话；输入不能另起标题" {
  let book = @moonbit-memory-ledger.Ledger::new()
  let sid = book.add_source("小岚", "茶\n# 新标题", "周一", "public")
  let old = book.add_claim("饮品", "茶", sid, 0)
  let extra = book.add_source("小岚", "<补充>", "周二", "public")
  let now = book.add_source("小岚", "水", "周三", "public")
  ignore(book.add_claim("饮品", "水", now, old))
  assert_true(book.link_evidence(old, extra, "context"))
  let md = book.export_markdown()
  assert_true(md.contains("取代认识 #1"))
  assert_true(md.contains("原话 #1（小岚，周一）"))
  assert_true(
    md.contains(
      "认识 #1 ← context ← 原话 #2（小岚，周二）：「&lt;补充&gt;」",
    ),
  )
  assert_false(md.contains("\n# 新标题"))
}
