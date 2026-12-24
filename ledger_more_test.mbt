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
