# 贡献指南

项目聚焦可追溯原话、可纠正认识和证据关系。提交前请用一两句话描述要解决的具体问题，
附最小复现、预期输出和测试结果。错误修复最好先给出原先会失败的测试。

## 准备与检查

从仓库根目录运行，使用近期稳定版 MoonBit、Native 所需的 C 工具链。
文件 CLI 需 Node.js 24；脚本需 POSIX shell、Bash、Git、unzip。

```bash
moon fmt
moon info
moon fmt --check
moon check --target all --deny-warn
moon test --target all
moon test --target all --release
sh scripts/cli-test.sh
sh scripts/check-demo.sh
sh scripts/check-package.sh
git diff --check
git diff --cached --check
```

- 检查生成的 pkg.generated.mbti 差异，不要手改。新文件要先逐个审阅并纳入 Git 跟踪，
  否则打包预检会拒绝。演示检查会执行文档中的 Bash 片段，先审阅再运行。
- 核心逻辑保留在可跨后端测试的 MoonBit 包内；Node.js 文件操作限于 cmd/main。
- 修改快照格式时，测试旧版恢复、新版往返、重复导入、坏输入及失败不覆盖。
  区分认识编号和原话编号；不要以文本相同为由合并不同时间的发言。
- 同步 README.md、README.mbt.md、示例和 CHANGELOG.md。影响公开 API 或旧文件的改动须说明迁移方案。
- 每个提交解决一类问题。提交前检查暂存区，勿加入构建产物、真实对话、个人路径、联系方式、
  令牌或实际账本。示例、测试和问题报告只使用虚构数据。
- 保持 MIT 许可兼容。引入依赖或第三方代码时列明来源、用途、许可证与必要的署名。
  提交贡献表示你有权按本仓库的 MIT 许可提供相关内容。
