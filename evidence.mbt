///|
/// 证据关系：一条原话对一条认识是支持、反驳、纠正还是仅作上下文。
#derive(ToJson, FromJson)
pub struct EvidenceLink {
  claim_id : Int32
  source_id : Int32
  relation : String // supports / contradicts / corrects / context
}

///|
/// 证据关系簿，可单独使用；随 Ledger 持久化时请使用 ledger.link_evidence。
pub struct EvidenceBook {
  links : Array[EvidenceLink]
}

///|
pub fn EvidenceBook::new() -> EvidenceBook {
  { links: [], }
}

///|
/// 添加证据关系。relation 不在四种之内时拒绝，返回 false；重复关系不重复写入。
pub fn EvidenceBook::link(
  self : EvidenceBook,
  claim_id : Int32,
  source_id : Int32,
  relation : String,
) -> Bool {
  if !valid_relation(relation) {
    return false
  }
  for l in self.links {
    if l.claim_id == claim_id &&
      l.source_id == source_id &&
      l.relation == relation {
      return true
    }
  }
  self.links.push({ claim_id, source_id, relation, })
  true
}

///|
/// 某条认识的全部证据关系。
pub fn EvidenceBook::for_claim(
  self : EvidenceBook,
  claim_id : Int32,
) -> Array[EvidenceLink] {
  let hits : Array[EvidenceLink] = []
  for l in self.links {
    if l.claim_id == claim_id {
      hits.push(l)
    }
  }
  hits
}

///|
/// 某条认识是否被原话反驳过（提醒复核）。
pub fn EvidenceBook::has_contradiction(
  self : EvidenceBook,
  claim_id : Int32,
) -> Bool {
  for l in self.links {
    if l.claim_id == claim_id && l.relation == "contradicts" {
      return true
    }
  }
  false
}

///|
fn valid_relation(relation : String) -> Bool {
  match relation {
    "supports" | "contradicts" | "corrects" | "context" => true
    _ => false
  }
}

///|
/// 关联已有认识与原话。允许为历史版本补证，不改变认识的当前状态。
pub fn Ledger::link_evidence(
  self : Ledger,
  claim_id : Int32,
  source_id : Int32,
  relation : String,
) -> Bool {
  self.claims.any(c => c.id == claim_id) &&
  self.sources.any(s => s.id == source_id) &&
  self.evidence.link(claim_id, source_id, relation)
}
