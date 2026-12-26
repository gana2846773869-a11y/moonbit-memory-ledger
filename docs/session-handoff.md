# 换窗口接上：只凭账本文件继续工作

这里的「换窗口」指新进程重新打开同一份本地 JSON。程序不读取上一个窗口的聊天记录。
若新窗口是 AI 助理，需要由宿主应用主动读取账本，或由用户提供经检查的查询结果。
下面只用虚构数据。两个终端都从仓库根目录开始，需要 MoonBit 和 Node.js 24。

## 窗口 A：存下原话，然后退出

```bash
db="$(mktemp -d)/book.json"
moon run cmd/main --target js -- add "$db" 小岚 2026-12-01 我早上喝美式 饮品 早上喝美式
printf '%s\n' "$db"
```

记下最后一行的路径。此时可关闭窗口 A，无需保留任何变量或进程。

## 窗口 B：查旧账，记录改口，再核对出处

在新终端把整段命令一起粘贴。出现提示时输入刚才的完整路径，不加引号。

```bash
(
printf '账本路径：\n'
IFS= read -r db
moon run cmd/main --target js -- search "$db" 美式
moon run cmd/main --target js -- add "$db" 小岚 2026-12-10 改喝拿铁了 饮品 早上喝拿铁 1
moon run cmd/main --target js -- search "$db" 美式
moon run cmd/main --target js -- history "$db" 2
)
```

预期输出（不含手工输入的路径）：

```text
账本路径：
#1 [active] 饮品: 早上喝美式
  source #1 · 2026-12-01 · 小岚：我早上喝美式
命中 1 条
#2 [active] 饮品: 早上喝拿铁
  source #2 · 2026-12-10 · 小岚：改喝拿铁了
命中 0 条
#2 [active] 饮品: 早上喝拿铁
  source #2 · 2026-12-10 · 小岚：改喝拿铁了
#1 [superseded] 饮品: 早上喝美式
  source #1 · 2026-12-01 · 小岚：我早上喝美式
```

第一次搜索能找到 #1，说明新窗口读到了旧文件。改口后再搜美式是零条，
但历史里的 #1 仍有日期和原话。若不能共用路径，参见[导出与恢复](judge-demo.md)。
仅支持单写者，勿在两个窗口同时修改同一文件。
