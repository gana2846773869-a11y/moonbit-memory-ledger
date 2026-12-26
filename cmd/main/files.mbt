///|
/// Node.js 只负责文件操作和 stderr；缺失文件与读失败必须区分。
extern "js" fn read_file(path : String) -> String =
  #| path => {
  #|   const fs = process.getBuiltinModule("fs")
  #|   try {
  #|     if (!fs.lstatSync(path).isFile()) return "error"
  #|     return new TextDecoder("utf-8", {fatal:true}).decode(fs.readFileSync(path)) || "error"
  #|   } catch (e) { return e.code === "ENOENT" ? "" : "error" }
  #| }

///|
/// 同目录暂存；新建用硬链接防止覆盖，更新用原子替换。仅支持单写者。
extern "js" fn save_file(path : String, data : String, update : Bool) -> Bool =
  #| (path, data, update) => {
  #|   const fs = process.getBuiltinModule("fs")
  #|   const temp = path + "." + process.getBuiltinModule("crypto").randomUUID() + ".tmp"
  #|   try {
  #|     fs.writeFileSync(temp, data, {flag:"wx", mode:0o600})
  #|     if (update) fs.renameSync(temp, path)
  #|     else fs.linkSync(temp, path)
  #|     return true
  #|   } catch { return false }
  #|   finally { try { fs.unlinkSync(temp) } catch {} }
  #| }

///|
extern "js" fn stderr(message : String) -> Unit =
  #| message => console.error(message)
