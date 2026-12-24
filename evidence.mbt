///|
/// 证据关系：一条原话对一条认识是支持、反驳、纠正还是仅作上下文。
pub struct EvidenceLink {
  claim_id : Int32
  source_id : Int32
  relation : String // supports / contradicts / corrects / context
}

///|
/// 证据关系簿，独立于账本维护多对多关系。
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
  if relation != "supports" &&
    relation != "contradicts" &&
    relation != "corrects" &&
    relation != "context" {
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
