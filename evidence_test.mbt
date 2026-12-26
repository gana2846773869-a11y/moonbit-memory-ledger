///|
test "四种证据跨快照保留，旧认识可补证，重放不新增" {
  let book = @moonbit-memory-ledger.Ledger::new()
  let a = book.add_source("小岚", "喝茶", "周一", "public")
  let b = book.add_source("小岚", "改喝水", "周二", "public")
  let first = book.add_claim("饮品", "茶", a, 0)
  let now = book.add_claim("饮品", "水", b, first)
  assert_true(book.link_evidence(first, a, "supports"))
  assert_true(book.link_evidence(first, b, "contradicts"))
  assert_true(book.link_evidence(first, b, "corrects"))
  assert_true(book.link_evidence(now, a, "context"))
  assert_false(book.link_evidence(999, a, "supports"))
  assert_false(book.link_evidence(now, 999, "context"))
  assert_false(book.link_evidence(now, b, "wrong"))
  let saved = book.export_json()
  guard @moonbit-memory-ledger.Ledger::from_json(saved) is Some(restored) else {
    fail("恢复失败")
  }
  assert_true(restored.link_evidence(first, b, "corrects"))
  assert_eq(restored.evidence.for_claim(first).length(), 3)
  assert_true(restored.evidence.has_contradiction(first))
  assert_false(restored.evidence.has_contradiction(now))
  assert_eq(restored.evidence.for_claim(now)[0].relation, "context")
  assert_eq(restored.export_json(), saved)
  assert_eq(restored.search_claims("茶").length(), 0)
}

///|
test "兼容旧快照；拒绝错误类型、未知字段、悬空引用和重复证据" {
  let old =
    #|{"sources":[{"id":7,"speaker":"小岚","text":"茶","recorded_at":"周一","sensitivity":"public"}],"claims":[{"id":9,"dimension":"饮品","statement":"茶","status":"active","source_id":7,"supersedes":0}]}
  guard @moonbit-memory-ledger.Ledger::from_json(old) is Some(book) else {
    fail("旧版快照应可读")
  }
  assert_eq(book.evidence.links.length(), 0)
  let empty = book.export_json()
  let row =
    #|{"claim_id":9,"source_id":7,"relation":"supports"}
  for
    bad in [
      "null",
      "{}",
      "[{}]",
      "[\{row},\{row}]",
      "[\{row}]".replace(old="supports", new="unknown"),
      "[\{row}]".replace(old="7", new="8"),
      "[\{row}]".replace(old="9", new="8"),
      "[\{row}]".replace(old="}", new=",\"extra\":1}"),
    ] {
    assert_true(
      @moonbit-memory-ledger.Ledger::from_json(empty.replace(old="[]", new=bad))
      is None,
    )
  }
  assert_true(book.link_evidence(9, 7, "supports"))
  assert_true(
    @moonbit-memory-ledger.Ledger::from_json(book.export_json()) is Some(_),
  )
}
