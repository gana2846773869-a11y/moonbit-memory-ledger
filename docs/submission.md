# moonbit-memory-ledger｜验收材料

**项目名称**：moonbit-memory-ledger（原话证据账本）

**参赛方式**：个人参赛 · **类别**：开发者工具 · **项目性质**：原创，非移植

**项目定位**：面向 AI 助理长期记忆的 MoonBit 库与本地命令行工具

**源码**：[公开仓库](https://github.com/gana2846773869-a11y/moonbit-memory-ledger) · [MIT](../LICENSE) · [开发记录](https://github.com/gana2846773869-a11y/moonbit-memory-ledger/commits/main/)

## 一句话简介

让助理在回答「用户现在怎么说」时，能沿着认识版本，找回每次纠正发生的时间和原话。

## 项目摘要

小岚先说早上喝美式，后来改喝拿铁，最后又说了一遍「我早上一般喝美式」。如果只保存最新偏好，就看不出中间的改变；如果按文本去重，最后一次发言又会被误记成第一次。

原话证据账本将每次发言与从中得出的认识分开记录。调用方显式指定新认识取代哪个版本。关键词搜索只返回当前认识，历史查询则保留每次纠正及其出处。支持、反驳、纠正和上下文可以作为独立证据补充。命令行可导出 Markdown 报告和 JSON 快照，恢复时检查引用与版本关系，避免坏数据覆盖现有账本。

## 三个使用场景

- **记错时翻账本**：通过认识编号追溯历史，核对发言者、时间和原话。查历史不会让旧结论重新生效。
- **换窗口接上**：新窗口重新打开同一份账本文件，或显式恢复 JSON 快照；不依赖旧进程，也不自动同步聊天记录。[双窗口复现](session-handoff.md)
- **改主意留痕**：新认识用 `supersedes` 指向旧编号，旧认识标为 `superseded`，仍可查证。[三分钟演示](judge-demo.md)

## 技术实现与实质工作

| 设计难点 | 实现和验证 |
| --- | --- |
| 原话与认识分离 | [Source 与 Claim](../ledger.mbt) 分开存储；原话保留敏感等级，认识保留维度并用 source_id 回指原话 |
| 区分重复导入与再次发言 | 发言者、文本、时间共同识别事件；[往返测试](../json_import_test.mbt)检查 A → B → A 三个出处 |
| 区分补证与生效 | 显式取代决定状态；[证据簿](../evidence.mbt)允许给历史认识补证，[测试](../evidence_test.mbt)检查跨快照保留 |
| 让报告和备份都能复核 | 报告列出版本编号、原话与日期；[导入器](../json_import.mbt)拒绝悬空引用、循环、分叉及状态冲突 |
| 让其他 MoonBit 程序复用 | [Native 示例](../examples/native/main.mbt)只调用公开接口。核心库使用标准库，无第三方包依赖；文件适配使用 JS FFI |

## 从报名到交付

[早期版本](https://github.com/gana2846773869-a11y/moonbit-memory-ledger/blob/5e26fceb91a5635c0bd30fa4e640f401c0de72bc/ledger_test.mbt)有 3 个测试，覆盖原话去重、纠正留痕、搜索与 Markdown 导出。报名时列为后续工作的文件持久化、命令行与 JSON 导入导出均已交付。当前测试数量以 `moon test` 实际输出为准。

## 验收入口

从仓库根目录执行。近期稳定版 MoonBit、Node.js 24、Bash；Native 示例还需要 C 工具链。

```bash
sh scripts/check-demo.sh
moon run examples/native --target native
moon check --target all --deny-warn
moon test --target all
```

第一条逐行比对演示输出，末行是 Demo OK。第二条显示改停南港、两个历史版本及一条纠正关系。
[三分钟交互演示](judge-demo.md) · [完整验收索引](acceptance.md) · [版本变化](../CHANGELOG.md) · [自动化检查](https://github.com/gana2846773869-a11y/moonbit-memory-ledger/actions)

## AI 使用与交付范围

使用 AI 编程工具辅助实现、查错、编写测试及整理说明。以公开提交、测试断言、文档和可重复执行的示例作为核验依据。项目运行时不依赖模型服务，不判断原话真伪，也不自动总结或识别纠正。文件版是本地明文单写者工具，不提供云端同步、并发合并或权限系统。所有演示数据均为虚构。交付方式为公开源码与本地可构建模块，不声称已在 Mooncakes 发布。
