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
