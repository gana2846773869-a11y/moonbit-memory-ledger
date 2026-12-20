# moonbit-memory-ledger

原话证据账本：为 AI 助理的长期记忆保存**可追溯的原话**、**认识版本**与**纠正关系**。

AI 助理记性差、记错了还理直气壮，根源常是只存结论、不存依据：用户纠正过的话被新结论覆盖，旧说法从哪来、被谁取代，无从查起。本项目把三件事分开存：

- **原话（Source）**：谁在什么时候说了什么，带敏感等级，重复录入自动去重
- **认识（Claim）**：从原话得出的当前结论，带维度分类（偏好/边界/关系/决定等）
- **取代关系（supersedes）**：新认识取代旧认识时，旧版标记为 `superseded` 保留，不删除

搜索时只返回当前认识，被纠正的旧说法不会再被当成事实捡回来；导出 Markdown 时每条认识都附原话出处。

## 快速开始

```bash
moon test          # 运行测试（3 个）
moon run cmd/main  # 运行演示（虚构人物小岚的示例数据）
```

## API

```moonbit
let ledger = Ledger::new()
let s1 = ledger.add_source("小岚", "我早上一般喝美式", "2026-12-01", "internal")
let old = ledger.add_claim("preference", "小岚早上喝美式", s1, 0)
let s2 = ledger.add_source("小岚", "最近改喝拿铁了，美式太苦", "2026-12-10", "internal")
let _new = ledger.add_claim("preference", "小岚最近改喝拿铁", s2, old)
ledger.search_claims("拿铁")   // 只命中当前认识
ledger.stats()                 // (原话数, 当前认识数, 已取代数)
ledger.export_markdown()       // 当前认识 + 原话出处 + 已取代旧认识
```

## 设计原则

- 原话与认识分离：结论必须能回溯到原话
- 取代不删除：纠正历史本身也是记忆的一部分
- 敏感分级：public / internal / private / restricted，restricted 内容不进推理层
- 示例数据全部虚构，不含任何真实个人信息

## 许可证

MIT

## 功能一览

- 原话录入与去重（`add_source`），敏感等级四档，restricted 需授权范围
- 认识建立与纠正取代（`add_claim`），旧版保留，`claim_history` 追溯取代链
- 证据关系簿（`EvidenceBook`）：支持 / 反驳 / 纠正 / 上下文
- 搜索：认识、原话、按维度、按发言者、按日期区间；无出处认识复核
- 录入校验：疑似凭据拦截，不进账本
- 导出：Markdown（给人看）与 JSON（持久化/跨语言）

设计说明见 `docs/design.md`，使用示例见 `examples/demo.md`。
