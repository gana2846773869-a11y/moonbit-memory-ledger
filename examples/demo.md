# 使用示例

虚构人物小岚的场景：她先说早上喝美式，后来纠正改喝拿铁。

```moonbit
let ledger = Ledger::new()
let s1 = ledger.add_source("小岚", "我早上一般喝美式", "2026-12-01", "internal")
let old = ledger.add_claim("preference", "小岚早上喝美式", s1, 0)
let s2 = ledger.add_source("小岚", "最近改喝拿铁了，美式太苦", "2026-12-10", "internal")
let now = ledger.add_claim("preference", "小岚最近改喝拿铁", s2, old)

// 搜索只返回当前认识
ledger.search_claims("拿铁") // 1 条
ledger.search_claims("美式") // 0 条（旧认识已取代）

// 但取代链还在，能查她以前怎么说
ledger.claim_history(now) // [改喝拿铁, 喝美式]

// 存成 JSON 文件，重启后读回来，账本还在
let saved = ledger.export_json()
let restored = Ledger::from_json(saved) // Some(账本)，坏格式为 None
```

运行演示：`moon run cmd/main`
运行测试：`moon test`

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
