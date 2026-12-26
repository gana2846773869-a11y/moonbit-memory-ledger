# moonbit-memory-ledger

原话证据账本：为 AI 助理的长期记忆保存**可追溯的原话**、**认识版本**与**纠正关系**。

**[三分钟评委演示](docs/judge-demo.md)** · [换窗口接续](docs/session-handoff.md) · [验收说明与实现索引](docs/acceptance.md) · [Native 调用方](examples/native/main.mbt)

如果助理只记「早上喝美式」，就很难回答「中间改过几次？哪天又改回来的？」。这个 MoonBit 库和本地 CLI 把原话、结论及其变更分开保存，不调用模型，也不自动从对话中提取结论。

- **原话（Source）**：谁在什么时候说了什么，带敏感等级；每一次发言独立留痕（见下「重复原话」）
- **认识（Claim）**：从原话得出的当前结论，带维度分类（偏好/边界/关系/决定等）
- **取代关系（supersedes）**：新认识取代旧认识时，旧版标记为 `superseded` 保留，不删除
- **证据关系（EvidenceBook）**：可为任意版本补充支持、反驳、纠正或上下文；补证本身不改变版本状态。

搜索认识时只返回当前版本，被纠正的旧说法不会再被当成事实捡回来；导出 Markdown 时每条认识都附原话出处。

## 重复原话的独立留痕

相同的话在不同时间说，是两次发言，不是重复数据。`add_source` 只在发言者、文本、时间三者完全相同时才视为同一事件的重复导入（保证导入幂等）；只要时间不同，就分配新 id、保留各自的 `recorded_at`。

案例（偏好 A → B → A）：

| 时间 | 原话 | 认识 |
| --- | --- | --- |
| 2026-12-01 | 「我早上一般喝美式」 | 小岚早上喝美式 |
| 2026-12-10 | 「最近改喝拿铁了」 | 小岚最近改喝拿铁（取代上一条） |
| 2026-12-20 | 「我早上一般喝美式」 | 小岚早上喝美式（取代上一条） |

第三次发言文本与第一次相同，但独立留痕、出处指向 2026-12-20 那次发言，所以能追溯「何时改回美式」；若按发言者+文本去重，第三次会沿用首次时间，改回的时间点就丢了。该案例有对应测试：`ledger_test.mbt`「重复原话独立留痕：A 改 B 再改回 A」。

## 快速开始

从公开仓库开始（已有源码可跳过）：

```bash
git clone https://github.com/gana2846773869-a11y/moonbit-memory-ledger.git
cd moonbit-memory-ledger
```

在仓库根目录运行。核心库只使用 MoonBit 标准库，支持 Wasm、Wasm GC、JS 和 Native。
用近期稳定版 MoonBit（本地验证：moon 0.1.20261218）；文件 CLI 还需要 Node.js 24，无需 npm install。

```bash
moon run cmd/main
moon run cmd/main --target js -- --help
```

### 从首次录入到恢复备份

以下是可直接执行的 Bash / zsh 示例。小岚和所有发言均为虚构，文件仅写入新建的临时目录。

```bash
ledger() { moon run cmd/main --target js -- "$@"; }
d=$(mktemp -d)
db="$d/book.json"
ledger add "$db" 小岚 2026-12-01 我早上一般喝美式 饮品 早上喝美式
ledger add "$db" 小岚 2026-12-10 最近改喝拿铁了 饮品 早上喝拿铁 1
ledger add "$db" 小岚 2026-12-20 我早上一般喝美式 饮品 早上喝美式 2
ledger search "$db" 拿铁
ledger search "$db" 美式
ledger history "$db" 3
ledger export "$db" md "$d/report.md"
ledger export "$db" json "$d/backup.json"
ledger import "$d/restored.json" "$d/backup.json"
ledger import "$d/restored.json" "$d/backup.json"
cmp "$db" "$d/restored.json"
ledger history "$d/restored.json" 3
```

预期：拿铁命中 0 条；美式只命中 #3，出处是 12 月 20 日。两次 history 都按
**#3 → #2 → #1** 展示各自的原话和日期。第二次导入提示「快照相同，无需写入」，cmp 无输出。

| 命令（省略 ledger） | 行为 |
| --- | --- |
| `add 文件 发言者 时间 原话 维度 认识 [旧认识ID]` | 文件不存在时创建。末尾数字是要纠正的当前认识编号，不是原话编号；省略则新增。完整重放同一录入不增号。 |
| `search 文件 关键词` | 只在当前认识中匹配子串，带原话出处。 |
| `link 文件 认识ID 原话ID 关系` | 为当前或历史版本补证；支持 supports、contradicts、corrects、context。重复关联不会新增。 |
| `history 文件 认识ID` | 从指定版本向前追溯，包含该版本。 |
| `export 文件 json 输出路径` | 写入可恢复的 UTF-8 快照；把 json 改成 md 得到阅读报告。两者都不覆盖已有文件。 |
| `import 目标文件 快照路径` | 整份恢复，不做合并。按解析后重新导出的内容比较，数组顺序有意义。拒绝覆盖不同账本。 |

参数含空格时加引号。时间是事件标识的一部分，按原字符串比较，建议统一使用 ISO 8601。
错误写入 stderr 并返回非零状态。文件操作使用 Node.js 内置模块，通过 MoonBit JS FFI 隔离；
请保留 `--target js --`。仅支持本地普通文件、单写者，目录须已存在且支持硬链接和同目录重命名。

### 快照与安全边界

- JSON 保存 sources、claims 和 evidence。旧版缺少 evidence 时按空关系簿读取；首次导出自动补上。Markdown 不能导入。
- 通过 moonbitlang/core/json 和派生的 ToJson、FromJson 处理转义和类型。
  缺字段、未知或重复键、重复事件、悬空引用、分叉、循环和状态矛盾均拒绝。
  旧版中含无出处认识的快照须先修复，不能直接恢复。
- CLI 新录入标为 internal，拦截空白和疑似凭据；不处理含 restricted 的快照。
  导入是结构校验，不是内容脱敏。命令行、历史、文件及报告可能暴露明文，请只用虚构数据试跑。
- 库的 add_source、add_claim 是低层接口，不自动实施授权或引用校验；调用方须先调用
  validate_source 并检查引用。敏感等级只是标签，不是访问控制。

### 本地验收

使用 Bash、Git、unzip 及本机 C 工具链。打包预检请从干净的 Git 检出运行。

```bash
moon fmt --check
moon check --target all --deny-warn
moon test --target all
moon test --target all --release
sh scripts/cli-test.sh
sh scripts/check-demo.sh
sh scripts/check-package.sh
```

## MoonBit 原生库调用

```bash
moon run examples/native --target native
```

[独立调用方](examples/native/main.mbt) 使用公开库 API 恢复虚构船只的靠港记录及纠正证据。
无需 Node.js；参见 [导入方式、预期输出与打包预检](docs/package.md)。

## API 示例（随 moon test 执行）

```mbt check
///|
test "README: 纠正后保留旧版本证据" {
  let book = @moonbit-memory-ledger.Ledger::new()
  let a = book.add_source("小岚", "早上喝美式", "周一", "public")
  let old = book.add_claim("饮品", "美式", a, 0)
  let b = book.add_source("小岚", "改喝拿铁了", "周三", "public")
  let now = book.add_claim("饮品", "拿铁", b, old)
  assert_true(book.link_evidence(old, b, "corrects"))
  assert_eq(book.search_claims("美式").length(), 0)
  assert_eq(book.claim_history(now).length(), 2)
  assert_eq(book.evidence.for_claim(old)[0].source_id, b)
}
```

## 设计原则

- 原话与认识分离：结论必须能回溯到原话
- 取代不删除：纠正历史本身也是记忆的一部分
- 敏感分级：public / internal / private / restricted，调用方负责按授权过滤
- 示例数据全部虚构，不含任何真实个人信息

## 功能一览

- 原话录入与去重（`add_source`），敏感等级四档，restricted 需授权范围
- 认识建立与纠正取代（`add_claim`），旧版保留，`claim_history` 追溯取代链
- 证据关系簿（`EvidenceBook`）：支持 / 反驳 / 纠正 / 上下文
- 搜索：认识、原话、按维度、按发言者、按日期区间；无出处认识复核
- 录入校验：提供疑似凭据的关键词检测
- 导出：Markdown（给人看）与 JSON（持久化/跨语言）
- 导入：`Ledger::from_json` 把 JSON 读回来，id 与取代关系原样恢复，坏格式返回 None 不静默丢数据

参见[设计说明](docs/design.md)与[使用示例](examples/demo.md)。

## 许可证

[MIT](LICENSE)；核心库无第三方包依赖。

[贡献指南](CONTRIBUTING.md) · [变更记录](CHANGELOG.md) · [发布预检](docs/package.md)
