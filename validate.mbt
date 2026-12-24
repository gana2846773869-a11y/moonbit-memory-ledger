///|
/// 敏感等级是否合法：public / internal / private / restricted。
pub fn is_valid_sensitivity(level : String) -> Bool {
  level == "public" ||
  level == "internal" ||
  level == "private" ||
  level == "restricted"
}

///|
/// 疑似凭据的原话不入账：含密码、令牌等关键词时拦截，提醒改存保险库。
pub fn looks_like_credential(text : String) -> Bool {
  let lower = text.to_lower()
  lower.contains("password") ||
  lower.contains("api_key") ||
  lower.contains("api-key") ||
  lower.contains("secret") ||
  text.contains("密码是") ||
  text.contains("验证码是")
}

///|
/// 录入前校验：敏感等级合法、非空文本、非疑似凭据。
/// restricted 级别必须显式给出授权范围（consent_scope 非空）。
pub fn validate_source(
  text : String,
  sensitivity : String,
  consent_scope : String,
) -> Bool {
  if text.length() == 0 || !is_valid_sensitivity(sensitivity) {
    return false
  }
  if sensitivity == "restricted" && consent_scope.length() == 0 {
    return false
  }
  !looks_like_credential(text)
}
