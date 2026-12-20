///|
test "原话去重：重复录入返回同一 id" {
  let ledger = Ledger::new()
  let a = ledger.add_source("小岚", "我喜欢安静一点的咖啡馆", "2026-12-01", "private")
  let b = ledger.add_source("小岚", "我喜欢安静一点的咖啡馆", "2026-12-02", "private")
  assert_eq(a, b)
  let (sources, _, _) = ledger.stats()
  assert_eq(sources, 1)
}

///|
test "纠正取代旧认识，旧版保留为 superseded" {
  let ledger = Ledger::new()
  let s1 = ledger.add_source("小岚", "我早上一般喝美式", "2026-12-01", "internal")
  let old = ledger.add_claim("preference", "小岚早上喝美式", s1, 0)
  let s2 = ledger.add_source("小岚", "最近改喝拿铁了，美式太苦", "2026-12-10", "internal")
  let _new = ledger.add_claim("preference", "小岚最近改喝拿铁", s2, old)
  let (_, active, superseded) = ledger.stats()
  assert_eq(active, 1)
  assert_eq(superseded, 1)
  // 搜索只返回当前认识
  assert_eq(ledger.search_claims("美式").length(), 0)
  assert_eq(ledger.search_claims("拿铁").length(), 1)
}

///|
test "搜索原话与导出 Markdown" {
  let ledger = Ledger::new()
  let s = ledger.add_source("小岚", "周末想去看海", "2026-12-05", "public")
  let _c = ledger.add_claim("goal", "小岚周末想去看海", s, 0)
  assert_eq(ledger.search_sources("看海").length(), 1)
  let md = ledger.export_markdown()
  assert_true(md.contains("当前认识"))
  assert_true(md.contains("周末想去看海"))
}
