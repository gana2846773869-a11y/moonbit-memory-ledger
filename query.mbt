///|
/// 某位发言者的全部原话。
pub fn Ledger::sources_by_speaker(
  self : Ledger,
  speaker : String,
) -> Array[Source] {
  let hits : Array[Source] = []
  for s in self.sources {
    if s.speaker == speaker {
      hits.push(s)
    }
  }
  hits
}

///|
/// 日期区间内的原话（recorded_at 为 YYYY-MM-DD，字符串比较即时间序，含两端）。
pub fn Ledger::sources_between(
  self : Ledger,
  from_date : String,
  to_date : String,
) -> Array[Source] {
  let hits : Array[Source] = []
  for s in self.sources {
    if s.recorded_at >= from_date && s.recorded_at <= to_date {
      hits.push(s)
    }
  }
  hits
}

///|
/// 没有原话出处的当前认识（无依据结论，应复核或删除）。
pub fn Ledger::claims_without_source(self : Ledger) -> Array[Claim] {
  let hits : Array[Claim] = []
  for c in self.claims {
    if c.status == "active" {
      let mut has = false
      for s in self.sources {
        if s.id == c.source_id {
          has = true
        }
      }
      if !has {
        hits.push(c)
      }
    }
  }
  hits
}
