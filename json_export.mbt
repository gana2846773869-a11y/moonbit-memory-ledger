///|
fn escape_json(s : String) -> String {
  let buf = StringBuilder()
  for ch in s {
    if ch == '"' {
      buf.write_string("\\\"")
    } else if ch == '\\' {
      buf.write_string("\\\\")
    } else if ch == '\n' {
      buf.write_string("\\n")
    } else {
      buf.write_char(ch)
    }
  }
  buf.to_string()
}

///|
/// 导出为 JSON，便于持久化与跨语言交换。字段与结构体一一对应。
pub fn Ledger::export_json(self : Ledger) -> String {
  let buf = StringBuilder()
  buf.write_string("{\"sources\":[")
  for i = 0; i < self.sources.length(); i = i + 1 {
    let s = self.sources[i]
    if i > 0 {
      buf.write_string(",")
    }
    buf.write_string(
      "{\"id\":" +
      s.id.to_string() +
      ",\"speaker\":\"" +
      escape_json(s.speaker) +
      "\",\"text\":\"" +
      escape_json(s.text) +
      "\",\"recorded_at\":\"" +
      escape_json(s.recorded_at) +
      "\",\"sensitivity\":\"" +
      escape_json(s.sensitivity) +
      "\"}",
    )
  }
  buf.write_string("],\"claims\":[")
  for i = 0; i < self.claims.length(); i = i + 1 {
    let c = self.claims[i]
    if i > 0 {
      buf.write_string(",")
    }
    buf.write_string(
      "{\"id\":" +
      c.id.to_string() +
      ",\"dimension\":\"" +
      escape_json(c.dimension) +
      "\",\"statement\":\"" +
      escape_json(c.statement) +
      "\",\"status\":\"" +
      escape_json(c.status) +
      "\",\"source_id\":" +
      c.source_id.to_string() +
      ",\"supersedes\":" +
      c.supersedes.to_string() +
      "}",
    )
  }
  buf.write_string("]}")
  buf.to_string()
}
