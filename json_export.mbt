///|
/// 文件只保存业务数据，不信任或持久化内部编号计数器。
#derive(ToJson, FromJson)
priv struct Snapshot {
  sources : Array[Source]
  claims : Array[Claim]
  evidence : Array[EvidenceLink]
}

///|
pub fn Ledger::export_json(self : Ledger) -> String {
  let snapshot : Snapshot = {
    sources: self.sources,
    claims: self.claims,
    evidence: self.evidence.links,
  }
  @json.to_json(snapshot).stringify()
}
