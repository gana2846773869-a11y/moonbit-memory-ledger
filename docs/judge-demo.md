# 三分钟验收：今天的美式，还是第一次那杯吗？

**问题**：同一句话出现两次，按文本去重会把今天的偏好错挂到旧日期。这里用三个虚构事件验证：
查询只给当前认识，历史保留每次发言，补充证据在恢复后仍能定位到原话。

在仓库根目录，使用 Bash 或 zsh、近期稳定版 MoonBit 和 Node.js 24。
以下三段在同一终端依次执行。数据只写入新临时目录，重复演示从第一段开始即可。

## 0:00–1:00 录入三次，只看当前

```bash
ledger() { moon run cmd/main --target js -- "$@"; }
d=$(mktemp -d)
db="$d/book.json"
ledger add "$db" 小岚 2026-12-01 我早上一般喝美式 饮品 早上喝美式 >/dev/null
ledger add "$db" 小岚 2026-12-10 最近改喝拿铁了 饮品 早上喝拿铁 1 >/dev/null
ledger add "$db" 小岚 2026-12-20 我早上一般喝美式 饮品 早上喝美式 2 >/dev/null
ledger search "$db" 拿铁
ledger search "$db" 美式
```

```text
命中 0 条
#3 [active] 饮品: 早上喝美式
  source #3 · 2026-12-20 · 小岚：我早上一般喝美式
命中 1 条
```

## 1:00–2:00 补证，导出并在另一个文件恢复

第三次原话纠正了第二条认识。link 的参数依次是**认识编号、原话编号、关系**。
这条边是补充证据；决定哪个版本生效的是 add 末尾的旧认识编号。

```bash
ledger link "$db" 2 3 corrects >/dev/null
ledger export "$db" json "$d/backup.json"
ledger import "$d/copy.json" "$d/backup.json"
ledger import "$d/copy.json" "$d/backup.json"
ledger history "$d/copy.json" 3
```

```text
已导出
已导入
快照相同，无需写入
#3 [active] 饮品: 早上喝美式
  source #3 · 2026-12-20 · 小岚：我早上一般喝美式
#2 [superseded] 饮品: 早上喝拿铁
  source #2 · 2026-12-10 · 小岚：最近改喝拿铁了
  corrects ← source #3
#1 [superseded] 饮品: 早上喝美式
  source #1 · 2026-12-01 · 小岚：我早上一般喝美式
```

## 2:00–3:00 故意导入坏数据

```bash
printf '{}' > "$d/broken.json"
if ledger import "$d/copy.json" "$d/broken.json" 2>/dev/null; then
  echo "异常：接受了坏快照"
else
  cmp "$db" "$d/copy.json" && echo "已拒绝；恢复后的文件与原账本逐字节相同"
fi
ledger export "$d/copy.json" md "$d/report.md"
grep -F 'corrects' "$d/report.md"
```

```text
已拒绝；恢复后的文件与原账本逐字节相同
已导出
- 认识 #2 ← corrects ← 原话 #3（小岚，2026-12-20）：「我早上一般喝美式」
```

可以打开临时目录中的 report.md 阅读。另可运行 `sh scripts/cli-test.sh` 验证更多错误路径。
