#!/bin/sh
# 本地打包 + 从干净目录复验；不登录、不发布。
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cmp README.md README.mbt.md
moon package --target-dir "$tmp/build" --list
set -- "$tmp"/build/publish/*.zip
test "$#" -eq 1 && test -f "$1" || exit 1
unzip -Z1 "$1" > "$tmp/list"
# 在解压前拒绝未纳入 Git 的数据、额外文件或危险路径。
while IFS= read -r file; do
  case "$file" in
    /*|../*|*/../*|.git/*|_build/*) echo "非法归档路径" >&2; exit 1 ;;
  esac
  git ls-files --error-unmatch -- ":(literal)$file" >/dev/null
  if ! git diff --quiet -- ":(literal)$file"; then
    echo "归档文件含未暂存变更：$file" >&2
    exit 1
  fi
done < "$tmp/list"
for required in LICENSE README.md README.mbt.md moon.mod moon.pkg pkg.generated.mbti \
  examples/native/main.mbt docs/acceptance.md docs/judge-demo.md scripts/check-demo.sh; do
  grep -Fxq "$required" "$tmp/list"
done
unzip -q "$1" -d "$tmp/unpacked"
while IFS= read -r file; do
  cmp "$file" "$tmp/unpacked/$file"
done < "$tmp/list"
cd "$tmp/unpacked"
moon check --target all --deny-warn
moon test --target native
moon run examples/native --target native > "$tmp/native"
awk '/^```text$/ { emit=1; next } /^```$/ { emit=0 } emit' docs/package.md > "$tmp/expected"
test -s "$tmp/expected"
diff -u "$tmp/expected" "$tmp/native"
sh scripts/check-demo.sh
echo 'Package OK'
