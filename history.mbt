///|
/// 追溯一条认识的取代链：从当前版本一路回到最初版本（新到旧）。
pub fn Ledger::claim_history(self : Ledger, claim_id : Int32) -> Array[Claim] {
  let chain : Array[Claim] = []
  // 低层接口允许调用者自行组装数据。按编号索引，遇缺失或访问过的版本即停止。
  let by_id : Map[Int32, Claim] = Map([])
  for c in self.claims {
    by_id[c.id] = c
  }
  let mut current = claim_id
  while current != 0 {
    guard by_id.get(current) is Some(c) else { break }
    by_id.remove(current)
    chain.push(c)
    current = c.supersedes
  }
  chain
}

///|
/// 按维度列出当前有效的认识。
pub fn Ledger::active_by_dimension(
  self : Ledger,
  dimension : String,
) -> Array[Claim] {
  let hits : Array[Claim] = []
  for c in self.claims {
    if c.status == "active" && c.dimension == dimension {
      hits.push(c)
    }
  }
  hits
}

///|
/// 某条认识的原话出处，找不到返回 None。
pub fn Ledger::claim_source(self : Ledger, claim_id : Int32) -> Source? {
  for c in self.claims {
    if c.id == claim_id {
      for s in self.sources {
        if s.id == c.source_id {
          return Some(s)
        }
      }
    }
  }
  None
}
