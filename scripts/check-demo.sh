#!/bin/sh
# 仅对已审阅的仓库文档执行；逐行比对示例的标准输出。
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
extract() {
  awk -v tag='```'"$1"  '$0 == tag { emit=1; next } $0 == "```" { emit=0 } emit' docs/judge-demo.md
}
extract bash >"$tmp/demo"
extract text >"$tmp/expected"
test -s "$tmp/expected"
TMPDIR="$tmp" bash -eu "$tmp/demo" >"$tmp/actual"
diff -u "$tmp/expected" "$tmp/actual"
echo 'Demo OK'
