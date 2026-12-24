///|
test "同一事件重复导入：发言者+文本+时间全同才去重" {
  let ledger = @moonbit-memory-ledger.Ledger::new()
  let a = ledger.add_source(
    "小岚", "我喜欢安静一点的咖啡馆", "2026-12-01", "private",
  )
  let b = ledger.add_source(
    "小岚", "我喜欢安静一点的咖啡馆", "2026-12-01", "private",
  )
  assert_eq(a, b)
  let (sources, _, _) = ledger.stats()
  assert_eq(sources, 1)
}

///|
test "重复原话独立留痕：A 改 B 再改回 A，第三次有自己的时间" {
  // 案例：偏好从 A（美式）改为 B（拿铁），之后又改回 A（美式）。
  // 第三次发言文本与第一次相同，但它是新事件，必须独立留痕，
  // 否则无法追溯「何时改回」。
  let ledger = @moonbit-memory-ledger.Ledger::new()
  let s1 = ledger.add_source(
    "小岚", "我早上一般喝美式", "2026-12-01", "internal",
  )
  let c1 = ledger.add_claim("preference", "小岚早上喝美式", s1, 0)
  let s2 = ledger.add_source(
    "小岚", "最近改喝拿铁了", "2026-12-10", "internal",
  )
  let c2 = ledger.add_claim("preference", "小岚最近改喝拿铁", s2, c1)
  // 改回 A：文本与 s1 完全相同，时间不同
  let s3 = ledger.add_source(
    "小岚", "我早上一般喝美式", "2026-12-20", "internal",
  )
  let _c3 = ledger.add_claim("preference", "小岚早上喝美式", s3, c2)
  // 三次发言三个 id，第三次不沿用首次 id
  assert_true(s3 != s1)
  let (sources, active, superseded) = ledger.stats()
  assert_eq(sources, 3)
  assert_eq(active, 1)
  assert_eq(superseded, 2)
  // 两条相同文本的原话都在，时间各是各的
  let hits = ledger.search_sources("美式")
  assert_eq(hits.length(), 2)
  assert_eq(hits[0].recorded_at, "2026-12-01")
  assert_eq(hits[1].recorded_at, "2026-12-20")
  // 当前认识的出处指向第三次发言，能追溯改回时间
  let md = ledger.export_markdown()
  assert_true(md.contains("2026-12-20"))
}

///|
test "纠正取代旧认识，旧版保留为 superseded" {
  let ledger = @moonbit-memory-ledger.Ledger::new()
  let s1 = ledger.add_source(
    "小岚", "我早上一般喝美式", "2026-12-01", "internal",
  )
  let old = ledger.add_claim("preference", "小岚早上喝美式", s1, 0)
  let s2 = ledger.add_source(
    "小岚", "最近改喝拿铁了，美式太苦", "2026-12-10", "internal",
  )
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
  let ledger = @moonbit-memory-ledger.Ledger::new()
  let s = ledger.add_source(
    "小岚", "周末想去看海", "2026-12-05", "public",
  )
  let _c = ledger.add_claim("goal", "小岚周末想去看海", s, 0)
  assert_eq(ledger.search_sources("看海").length(), 1)
  let md = ledger.export_markdown()
  assert_true(md.contains("当前认识"))
  assert_true(md.contains("周末想去看海"))
}
