///|
/// 演示：虚构人物小岚的原话账本（全部为示例数据）。
fn demo() -> Unit {
  let ledger = @ledger.Ledger::new()
  let s1 = ledger.add_source(
    "小岚", "我早上一般喝美式", "2026-12-01", "internal",
  )
  let old = ledger.add_claim("preference", "小岚早上喝美式", s1, 0)
  let s2 = ledger.add_source(
    "小岚", "最近改喝拿铁了，美式太苦", "2026-12-10", "internal",
  )
  let _new = ledger.add_claim("preference", "小岚最近改喝拿铁", s2, old)
  let (sources, active, superseded) = ledger.stats()
  println(
    "原话 " +
    sources.to_string() +
    " 条，当前认识 " +
    active.to_string() +
    " 条，已取代 " +
    superseded.to_string() +
    " 条",
  )
  println(ledger.export_markdown())
  // 存成 JSON 再读回来：模拟关掉重启后账本还在。
  match @ledger.Ledger::from_json(ledger.export_json()) {
    Some(restored) => {
      let (r_sources, r_active, r_superseded) = restored.stats()
      println(
        "JSON 读回：原话 " +
        r_sources.to_string() +
        " 条，当前认识 " +
        r_active.to_string() +
        " 条，已取代 " +
        r_superseded.to_string() +
        " 条",
      )
    }
    None => println("JSON 读回失败")
  }
}

///|
#cfg(target="js")
fn main {
  let args = @env.args()
  if args.length() <= 2 {
    demo()
  } else {
    run(args[2:].to_owned())
  }
}

///|
#cfg(not(target="js"))
fn main {
  if @env.args().length() > 1 {
    eprintln(
      "文件命令请使用 moon run cmd/main --target js -- <命令>，未执行任何读写",
    )
    @env.exit(2)
  }
  demo()
}
