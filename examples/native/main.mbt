///|
/// 独立调用方：不依赖 Node、CLI 或文件系统。
fn main {
  let book = @ledger.Ledger::new()
  let first = book.add_source("纸船号", "停靠北港", "周一", "public")
  let old = book.add_claim("港口", "北港", first, 0)
  let second = book.add_source("纸船号", "改停南港", "周二", "public")
  let current = book.add_claim("港口", "南港", second, old)
  guard book.link_evidence(old, second, "corrects") else {
    abort("未能关联证据")
  }
  guard @ledger.Ledger::from_json(book.export_json()) is Some(restored) else {
    abort("无法恢复快照")
  }
  guard restored.claim_source(current) is Some(source) else {
    abort("当前认识缺少原话")
  }
  println("当前原话：\{source.text}")
  println("历史版本：\{restored.claim_history(current).length()}")
  for link in restored.evidence.for_claim(old) {
    println(
      "认识 #\{link.claim_id} ← \{link.relation} ← 原话 #\{link.source_id}",
    )
  }
}
