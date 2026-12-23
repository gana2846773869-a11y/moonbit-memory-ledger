///|
/// JSON 导入：把 export_json 导出的账本读回来，关掉重启不丢。
/// 只接受本项目导出的结构（sources / claims 两个数组），格式不对返回 None，
/// 不猜、不补、不静默丢数据。
priv struct JsonParser {
  chars : Array[Char]
  mut pos : Int32
  mut ok : Bool
}

///|
fn JsonParser::new(text : String) -> JsonParser {
  let chars : Array[Char] = []
  for ch in text {
    chars.push(ch)
  }
  { chars, pos: 0, ok: true, }
}

///|
fn JsonParser::skip_ws(self : JsonParser) -> Unit {
  while self.pos < self.chars.length() &&
        (
          self.chars[self.pos] == ' ' ||
          self.chars[self.pos] == '\n' ||
          self.chars[self.pos] == '\t' ||
          self.chars[self.pos] == '\r'
        ) {
    self.pos += 1
  }
}

///|
fn JsonParser::peek(self : JsonParser) -> Char {
  self.skip_ws()
  if self.pos < self.chars.length() {
    self.chars[self.pos]
  } else {
    (0).unsafe_to_char()
  }
}

///|
fn JsonParser::expect(self : JsonParser, want : Char) -> Bool {
  if self.peek() == want {
    self.pos += 1
    true
  } else {
    self.ok = false
    false
  }
}

///|
/// 解析一个 JSON 字符串，处理 \" \\ \/ \n \t \r 转义。
fn JsonParser::parse_string(self : JsonParser) -> String {
  let buf = StringBuilder()
  if !self.expect('"') {
    return ""
  }
  while self.pos < self.chars.length() {
    let ch = self.chars[self.pos]
    self.pos += 1
    if ch == '"' {
      return buf.to_string()
    } else if ch == '\\' {
      if self.pos >= self.chars.length() {
        self.ok = false
        return ""
      }
      let esc = self.chars[self.pos]
      self.pos += 1
      if esc == 'n' {
        buf.write_char('\n')
      } else if esc == 't' {
        buf.write_char('\t')
      } else if esc == 'r' {
        buf.write_char('\r')
      } else if esc == '"' || esc == '\\' || esc == '/' {
        buf.write_char(esc)
      } else {
        self.ok = false
        return ""
      }
    } else {
      buf.write_char(ch)
    }
  }
  self.ok = false
  ""
}

///|
fn JsonParser::parse_int(self : JsonParser) -> Int32 {
  self.skip_ws()
  let mut sign = 1
  if self.pos < self.chars.length() && self.chars[self.pos] == '-' {
    sign = -1
    self.pos += 1
  }
  let mut value = 0
  let mut digits = 0
  while self.pos < self.chars.length() &&
        self.chars[self.pos] >= '0' &&
        self.chars[self.pos] <= '9' {
    value = value * 10 + (self.chars[self.pos].to_int() - '0'.to_int())
    digits += 1
    self.pos += 1
  }
  if digits == 0 {
    self.ok = false
  }
  sign * value
}

///|
/// 解析一条原话对象，字段顺序不限。
fn JsonParser::parse_source(self : JsonParser) -> Source {
  let mut id = 0
  let mut speaker = ""
  let mut text = ""
  let mut recorded_at = ""
  let mut sensitivity = ""
  ignore(self.expect('{'))
  if self.peek() != '}' {
    while self.ok {
      let key = self.parse_string()
      ignore(self.expect(':'))
      if key == "id" {
        id = self.parse_int()
      } else if key == "speaker" {
        speaker = self.parse_string()
      } else if key == "text" {
        text = self.parse_string()
      } else if key == "recorded_at" {
        recorded_at = self.parse_string()
      } else if key == "sensitivity" {
        sensitivity = self.parse_string()
      } else {
        self.ok = false
      }
      if self.peek() == ',' {
        self.pos += 1
      } else {
        break
      }
    }
  }
  ignore(self.expect('}'))
  { id, speaker, text, recorded_at, sensitivity, }
}

///|
/// 解析一条认识对象，字段顺序不限。
fn JsonParser::parse_claim(self : JsonParser) -> Claim {
  let mut id = 0
  let mut dimension = ""
  let mut statement = ""
  let mut status = ""
  let mut source_id = 0
  let mut supersedes = 0
  ignore(self.expect('{'))
  if self.peek() != '}' {
    while self.ok {
      let key = self.parse_string()
      ignore(self.expect(':'))
      if key == "id" {
        id = self.parse_int()
      } else if key == "dimension" {
        dimension = self.parse_string()
      } else if key == "statement" {
        statement = self.parse_string()
      } else if key == "status" {
        status = self.parse_string()
      } else if key == "source_id" {
        source_id = self.parse_int()
      } else if key == "supersedes" {
        supersedes = self.parse_int()
      } else {
        self.ok = false
      }
      if self.peek() == ',' {
        self.pos += 1
      } else {
        break
      }
    }
  }
  ignore(self.expect('}'))
  { id, dimension, statement, status, source_id, supersedes, }
}

///|
/// 从 JSON 恢复账本。id 与取代关系原样保留，后续录入从最大 id 之后接着编号，
/// 不会和恢复回来的旧记录撞号。格式不合规返回 None。
pub fn Ledger::from_json(text : String) -> Ledger? {
  let parser = JsonParser::new(text)
  let ledger = Ledger::new()
  ignore(parser.expect('{'))
  if parser.peek() != '}' {
    while parser.ok {
      let key = parser.parse_string()
      ignore(parser.expect(':'))
      if key == "sources" {
        ignore(parser.expect('['))
        if parser.peek() != ']' {
          while parser.ok {
            let source = parser.parse_source()
            ledger.sources.push(source)
            if source.id >= ledger.next_source_id {
              ledger.next_source_id = source.id + 1
            }
            if parser.peek() == ',' {
              parser.pos += 1
            } else {
              break
            }
          }
        }
        ignore(parser.expect(']'))
      } else if key == "claims" {
        ignore(parser.expect('['))
        if parser.peek() != ']' {
          while parser.ok {
            let claim = parser.parse_claim()
            ledger.claims.push(claim)
            if claim.id >= ledger.next_claim_id {
              ledger.next_claim_id = claim.id + 1
            }
            if parser.peek() == ',' {
              parser.pos += 1
            } else {
              break
            }
          }
        }
        ignore(parser.expect(']'))
      } else {
        parser.ok = false
      }
      if parser.peek() == ',' {
        parser.pos += 1
      } else {
        break
      }
    }
  }
  ignore(parser.expect('}'))
  parser.skip_ws()
  if !parser.ok || parser.pos != parser.chars.length() {
    None
  } else {
    Some(ledger)
  }
}
