#!/bin/sh
# 仅对已审阅的仓库文档执行；逐行比对示例的标准输出。
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# 参数为文档、代码块语言、可选的块序号；缺省时连接同语言的全部块。
extract() {
  awk -v tag='```'"$2" -v block="${3:-0}" '
    $0 == tag { n++; emit = (block == 0 || n == block); next }
    $0 == "```" { emit=0 }
    emit
  ' "$1"
}

extract docs/judge-demo.md bash >"$tmp/demo"
extract docs/judge-demo.md text >"$tmp/expected"
test -s "$tmp/expected"
TMPDIR="$tmp" bash -eu "$tmp/demo" >"$tmp/actual"
diff -u "$tmp/expected" "$tmp/actual"

# 在不同进程执行，第二个进程只从标准输入接收文件路径。
doc=docs/session-handoff.md
extract "$doc" bash 1 >"$tmp/first"
extract "$doc" bash 2 >"$tmp/second"
extract "$doc" text >"$tmp/expected"
test -s "$tmp/expected"
TMPDIR="$tmp" bash -eu "$tmp/first" >"$tmp/created"
tail -n 1 "$tmp/created" | bash -eu "$tmp/second" >"$tmp/actual"
diff -u "$tmp/expected" "$tmp/actual"
echo 'Handoff OK'
echo 'Demo OK'
