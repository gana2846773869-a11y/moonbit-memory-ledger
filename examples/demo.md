# 使用示例

虚构人物小岚的场景：她先说早上喝美式，后来纠正改喝拿铁。

可直接运行 `moon run cmd/main`，或查看 [README 中由测试执行的 API 示例](../README.md)。
文件 CLI 的完整操作见[三分钟演示](../docs/judge-demo.md)。

## 再改回美式时，如何判断有没有丢掉第三次发言？

按 [README 完整流程](../README.md#从首次录入到恢复备份) 录入并恢复，在同一个终端运行：

```bash
ledger history "$d/restored.json" 3
```

预期输出：

```text
#3 [active] 饮品: 早上喝美式
  source #3 · 2026-12-20 · 小岚：我早上一般喝美式
#2 [superseded] 饮品: 早上喝拿铁
  source #2 · 2026-12-10 · 小岚：最近改喝拿铁了
#1 [superseded] 饮品: 早上喝美式
  source #1 · 2026-12-01 · 小岚：我早上一般喝美式
```

## 坏文件不能覆盖账本

```bash
printf '{}' > "$d/broken.json"
if ledger import "$d/restored.json" "$d/broken.json"; then
  echo "不应接受缺字段快照"
else
  cmp "$d/restored.json" "$d/backup.json" && echo "已拒绝，原账本不变"
fi
```
