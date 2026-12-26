# 原话证据账本 · 项目验收说明

**moonbit-memory-ledger** 是面向 AI 助理长期记忆的 MoonBit 库和本地命令行工具。
它解决的问题是：用户纠正偏好后，系统既要给出当前结论，又要能说明每次变更的依据。
输入为调用方提供的原话和认识，输出为可查询的版本链、证据关系、Markdown 报告与可恢复的 JSON 快照。

[公开代码与开发记录](https://github.com/gana2846773869-a11y/moonbit-memory-ledger/commits/main/)
· [三分钟复现](judge-demo.md) · [变更记录](../CHANGELOG.md) · [赛方公开要求](https://moonbitlang.github.io/Hackathon2026/)

[申报摘要](submission.md) · [三分钟讲稿](defense.md) · [评委问答](judge-qa.md)

## 怎样核验

从 Git 仓库根目录操作。环境和完整测试矩阵见 [README](../README.md)。

| 核验项 | 入口 | 可观察结果 |
| --- | --- | --- |
| 完成度 | `sh scripts/check-demo.sh` | 实跑三次录入、查询、补证、备份恢复及坏文件拒绝，逐行比对演示输出，最后为 Demo OK |
| 代码质量 | `moon test --target all`、`sh scripts/cli-test.sh` | 测试覆盖重复事件、非法快照、旧格式恢复与跨进程重放；CLI OK |
| 开源合规 | [MIT](../LICENSE)、[贡献说明](../CONTRIBUTING.md)、[模块清单](../moon.mod) | 仓库和模块许可一致；可审阅源码、依赖与演示数据 |
| MoonBit 生态 | `moon run examples/native --target native`、`sh scripts/check-package.sh` | 独立调用方恢复两版靠港记录；解包复验输出 Package OK |

## 报名功能如何核验

| 原始目标 | 判定方法 |
| --- | --- |
| 原话分级与去重 | [四档等级校验](../validate.mbt)；发言者、文本和时间三项一致才重用原话编号。CLI 新录入默认 internal，不处理 restricted 快照。 |
| 认识按维度记录、旧版可追溯 | [跨窗口测试](../json_import_test.mbt)验证维度、等级、原话引用及 supersedes 经快照恢复后仍在。 |
| 搜索只给当前认识 | CLI search 和库 search_claims 只匹配当前认识；专门查历史用 history，查原始证据可用库 search_sources。 |
| Markdown 附出处 | [报告测试](../ledger_more_test.mbt)核对历史版本和补充证据；[演示](judge-demo.md)可见原话、日期与编号。 |
| 指令操作、文件接续和 JSON 恢复 | [双窗口复现](session-handoff.md)重开同一文件；[CLI 测试](../scripts/cli-test.sh)验证导出、跨文件恢复、重复导入和坏文件保护。 |

## 三个设计决定

1. **为什么第三次美式不能复用第一次？** [事件识别](../ledger.mbt)用发言者、原话和时间三项判断重放。时间不同即独立记录；同一时间粒度内的相同发言无法区分，调用方应提供足够精确的时间。
2. **反驳为什么不自动改写事实？** [证据关系](../evidence.mbt)表达原话和认识之间的联系，只有显式取代才切换当前版本。[历史查询](../history.mbt)从指定版本向前追溯。旧版本可复核，但不参与当前认识搜索。
3. **为何恢复而非合并？** 编号只在一份账本内有效。[导入器](../json_import.mbt)校验引用、版本方向、状态和证据后才接受整份快照。CLI 对相同快照不重复写入，遇到不同目标不覆盖，避免跨账本误连。

## 实现与来源

- 账本、校验、查询、证据图和命令分派均用 MoonBit 编写。JSON 使用 MoonBit 标准库
  `moonbitlang/core/json` 的解析与类型派生；[文件适配层](../cmd/main/files.mbt)
  使用 Node.js 内置模块，不引入第三方 npm 包。Native 示例无需 Node.js。
- 本轮使用 AI 编程工具协助实现、审查、编写测试与整理文档。可从三分钟演示回查
  [测试断言](../evidence_test.mbt)和 [CLI 脚本](../scripts/cli-test.sh)，独立验证关键设计。
- 本轮新增实现没有移植第三方项目。接口参考：[MoonBit 标准库](https://github.com/moonbitlang/core)、
  [Node.js 文件系统](https://nodejs.org/api/fs.html)。示例角色、发言与船只均为虚构。

## 交付边界

不包含自动抽取、模型推理、云同步、加密存储或多人并发写入。文件 CLI 仅支持单写者和普通本地文件。
敏感等级是标签而非权限系统；不要把实际私人账本用于演示。交付物是源码与可本地打包的模块，
不以注册表已发布为前提。[发布准备](package.md)与赛事提交是两项独立操作。
