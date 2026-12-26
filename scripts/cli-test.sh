#!/bin/sh
# 从仓库根目录运行。独立进程读写同一临时目录，验证跨进程持久化。
set -eu
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
db="$dir/demo ledger.json"
backup="$dir/backup.json"
copy="$dir/restored.json"
cli() { moon run cmd/main --target js -- "$@"; }
reject() {
  if cli "$@" >"$dir/out" 2>"$dir/err"; then
    echo "意外成功: $1" >&2
    exit 1
  fi
  test -s "$dir/err"
}

# 漏写 JS 后端时不能悄悄执行内存演示并返回成功。
if moon run cmd/main -- search "$db" 美式 >"$dir/out" 2>"$dir/err"; then
  exit 1
fi
grep -Fq -- '--target js' "$dir/err"
test ! -e "$db"
cli add "$db" 小岚 2026-12-01 我早上一般喝美式 饮品 早上喝美式
cli add "$db" 小岚 2026-12-10 最近改喝拿铁了 饮品 早上喝拿铁 1
cli add "$db" 小岚 2026-12-20 我早上一般喝美式 饮品 早上喝美式 2
cli link "$db" 2 3 corrects
cli link "$db" 2 3 corrects
reject link "$db" 1 99 context
reject link "$db" 99 1 context
reject link "$db" 1 1 unknown
cli export "$db" json "$backup"
cli export "$db" md "$dir/report.md"
grep -F '认识 #2 ← corrects ← 原话 #3' "$dir/report.md"
grep -F '早上喝美式' "$dir/report.md"
cli import "$copy" "$backup"
cli import "$copy" "$backup" | grep -F '无需写入'
cli add "$copy" 小岚 2026-12-20 我早上一般喝美式 饮品 早上喝美式 2
cmp "$backup" "$copy"
cli search "$copy" 拿铁 | grep -F '命中 0 条'
cli search "$copy" 美式 | grep -F '#3 [active]'
cli history "$copy" 3 >"$dir/history"
test "$(grep -Fc 'corrects ← source #3' "$dir/history")" -eq 1
grep -F 'source #3 · 2026-12-20' "$dir/history"
grep -F 'source #2 · 2026-12-10' "$dir/history"
grep -F 'source #1 · 2026-12-01' "$dir/history"

reject add "$db" 小岚 今天 茶 饮品 茶 1
reject add "$db" 小岚 今天 茶 饮品 茶 999
reject add "$db" 小岚 今天 'api_key' 饮品 茶
reject export "$db" md "$backup"
printf '{}' >"$dir/bad"
reject import "$db" "$dir/bad"
reject import "$dir/new" "$dir/bad"
test ! -e "$dir/new"
: >"$dir/empty"
reject add "$dir/empty" 小岚 今天 茶 饮品 茶
test ! -s "$dir/empty"
cmp "$db" "$backup"
cli add "$copy" 小岚 2026-12-21 茶 饮品 茶 3 | grep -F '#4 [active]'
cli history "$copy" 4 | grep -F 'corrects ← source #3'
reject import "$db" "$copy"
cmp "$db" "$backup"
echo 'CLI OK'
