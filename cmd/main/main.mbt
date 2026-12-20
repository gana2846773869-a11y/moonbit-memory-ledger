///|
/// 演示：虚构人物小岚的原话账本（全部为示例数据）。
fn main {
  let ledger = @ledger.Ledger::new()
  let s1 = ledger.add_source("小岚", "我早上一般喝美式", "2026-12-01", "internal")
  let old = ledger.add_claim("preference", "小岚早上喝美式", s1, 0)
  let s2 = ledger.add_source("小岚", "最近改喝拿铁了，美式太苦", "2026-12-10", "internal")
  let _new = ledger.add_claim("preference", "小岚最近改喝拿铁", s2, old)
  let (sources, active, superseded) = ledger.stats()
  println(
    "原话 " + sources.to_string() + " 条，当前认识 " + active.to_string() +
    " 条，已取代 " +
    superseded.to_string() +
    " 条",
  )
  println(ledger.export_markdown())
}
