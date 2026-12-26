///|
/// FromJson 检查必填字段及类型；另查字段数，避免读入新版文件时丢掉未知数据。
fn decode_snapshot(text : String) -> Snapshot? {
  let value = @json.parse(text, reject_duplicate_keys=true) catch {
    _ => return None
  }
  guard value is Object(fields) else { return None }
  // 旧版双数组快照没有证据簿；显式 null 或未知字段不能按旧版处理。
  if fields.get("evidence") is None {
    fields["evidence"] = Json::array([])
  }
  guard fields.length() == 3 && fields.get("evidence") is Some(Array(links)) else {
    return None
  }
  for row in links {
    guard row is Object(link) && link.length() == 3 else { return None }
  }
  guard fields.get("sources") is Some(Array(sources)) &&
    fields.get("claims") is Some(Array(claims)) else {
    return None
  }
  for row in sources {
    guard row is Object(s) && s.length() == 5 else { return None }
  }
  for row in claims {
    guard row is Object(c) && c.length() == 6 else { return None }
  }
  Some(@json.from_json(value) catch { _ => return None })
}

///|
/// 先验证完整快照，再恢复计数器。允许稀疏编号和乱序数组。
pub fn Ledger::from_json(text : String) -> Ledger? {
  guard decode_snapshot(text) is Some(snapshot) else { return None }
  let { sources, claims, evidence: links, } = snapshot
  let source_ids : Set[Int32] = Set([])
  let events : Set[(String, String, String)] = Set([])
  let mut next_source_id = 1
  for s in sources {
    let event = (s.speaker, s.text, s.recorded_at)
    if s.id <= 0 ||
      s.id == 2147483647 ||
      source_ids.contains(s.id) ||
      events.contains(event) ||
      s.speaker.trim().is_empty() ||
      s.text.trim().is_empty() ||
      s.recorded_at.trim().is_empty() ||
      !is_valid_sensitivity(s.sensitivity) {
      return None
    }
    source_ids.insert(s.id)
    events.insert(event)
    next_source_id = Int32::max(next_source_id, s.id + 1)
  }
  let ids : Set[Int32] = Set([])
  let replaced : Set[Int32] = Set([])
  let mut next_claim_id = 1
  for c in claims {
    if c.id <= 0 ||
      c.id == 2147483647 ||
      ids.contains(c.id) ||
      !source_ids.contains(c.source_id) ||
      c.dimension.trim().is_empty() ||
      c.statement.trim().is_empty() {
      return None
    }
    ids.insert(c.id)
    next_claim_id = Int32::max(next_claim_id, c.id + 1)
    // 新编号必须指向更早的版本，从而排除自环、长环和分叉。
    if c.supersedes != 0 {
      if c.supersedes >= c.id || replaced.contains(c.supersedes) {
        return None
      }
      replaced.insert(c.supersedes)
    }
  }
  for c in claims {
    let expected = if replaced.contains(c.id) { "superseded" } else { "active" }
    if c.status != expected ||
      (c.supersedes != 0 && !ids.contains(c.supersedes)) {
      return None
    }
  }
  let seen : Set[(Int32, Int32, String)] = Set([])
  for link in links {
    let key = (link.claim_id, link.source_id, link.relation)
    if !ids.contains(link.claim_id) ||
      !source_ids.contains(link.source_id) ||
      !valid_relation(link.relation) ||
      seen.contains(key) {
      return None
    }
    seen.insert(key)
  }
  Some({ sources, claims, next_source_id, next_claim_id, evidence: { links, }, })
}
