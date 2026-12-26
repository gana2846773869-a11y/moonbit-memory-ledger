# 变更记录

## 未发布 · 0.1.0 候选

### 功能

- 原话按发言者、文本和时间标识事件；认识通过 supersedes 保留纠正历史。
- 提供当前认识搜索、历史追溯、出处查询和 Markdown 报告。
- 文件 CLI 支持 add、search、history、link、export、import。
  相同快照重复导入不写入；不同账本不自动合并或覆盖。
- EvidenceBook 随 Ledger 保存支持、反驳、纠正及上下文证据；可为旧版本补证。
- 新增三分钟演示、独立 Native 调用示例和本地归档复验。
- Markdown 报告补全历史编号、取代关系和原话，转义可能改变报告结构的输入。
- 历史查询使用编号索引，避免循环引用导致无限追溯。文件命令误用非 JS 后端时改为非零退出。
- README 示例纳入 MoonBit 测试；对解包后的演示和 Native 示例逐行核对输出。

### 校验与兼容性

- 使用 MoonBit core/json 完成序列化及解码，拒绝重复键、无效编号、悬空引用、
  不一致的取代链和非法证据。旧版已有损坏或无出处的数据需先修复。
- 原有 sources + claims 快照读入时得到空证据簿。新快照增加 evidence 数组，
  不兼容只接受两个字段的旧读取器。升级前保留原文件，向新路径导出。
- Ledger 增加 evidence 字段，建议通过 Ledger::new 构造并调用 link_evidence。
  独立创建的 EvidenceBook 仍可使用，但不会自动并入某个账本。
- CLI 不处理 restricted 快照；存储为明文，仅支持单写者。Markdown 是报告而非备份。
