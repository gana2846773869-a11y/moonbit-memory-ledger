# MoonBit 库与本地发布预检

## 作为库调用

从源码根目录执行 `moon run examples/native --target native`。需要 MoonBit 和本机 C 工具链，
不依赖 Node.js。独立的 [moon.pkg](../examples/native/moon.pkg) 以别名导入根包：

```moonbit
import {
  "gana2846773869-a11y/moonbit-memory-ledger" @ledger,
}
```

[完整调用方](../examples/native/main.mbt) 使用虚构船只的靠港记录。
它通过公开 API 建立两版认识、为历史版本补证、导出再读回，并查询恢复后的出处和证据。
预期输出：

```text
当前原话：改停南港
历史版本：2
认识 #1 ← corrects ← 原话 #2
```

这里演示同一模块中不同包之间的调用，不要求也不假设注册表已有此模块。
外部集成请以实际发布的模块名和版本为准。公开签名见 [pkg.generated.mbti](../pkg.generated.mbti)。

## 发布前清单（不执行发布）

1. 核对 moon.mod 的模块名、归属、版本、许可证、readme 和仓库地址。
   当前为 0.1.0 候选，不表示注册表版本可用。确认账号有对应命名空间权限后再选定正式版本。
2. 按 [贡献指南](../CONTRIBUTING.md) 完成本地与跨平台检查，确认未提交差异为空。
3. 执行 `sh scripts/check-package.sh`（需 Git、unzip、Bash 和 Node.js 24）。
   它在临时目录运行 moon package --list，核对两份 README、归档文件与工作树内容，拒绝未跟踪或未暂存的打包文件，
   在解压后的源码上做四后端严格检查、Native 测试，并比对示例和三分钟演示输出。末行应为 Package OK。
4. 如需保留候选包，执行 `moon package --list`，审阅打印出的文件清单及
   `_build/publish/` 下的 ZIP。只保留可公开的源码、接口、许可、文档和虚构测试。
5. 确认兼容性说明与变更记录；本地打包不验证注册表权限、版本占用或远端可安装性。
   登录、上传、打标签和正式发布均为独立操作，不在预检脚本中。

## 注册表侧预检（与本地打包分开）

以 [MoonBit 官方包管理说明](https://docs.moonbitlang.com/en/latest/toolchain/moon/package-manage-tour.html) 和所用工具链的帮助为准。
在仓库根目录逐项检查，以下查询不需要把令牌写进项目：

```bash
moon whoami
moon view gana2846773869-a11y/moonbit-memory-ledger --versions
moon view gana2846773869-a11y/moonbit-memory-ledger@0.1.0
moon publish --help
```

- 本地未登录时，不能确认对模块名前缀的发布权限。GitHub 仓库所有权与 Mooncakes 的授权应分开核实。
- 返回 404 只说明公开查询没有找到对应条目，不证明名称可注册、当前账号可发布或版本已保留。
  若目标版本已经存在，先核对其来源和变更内容，再决定下一个语义化版本。
- 在明确授权使用注册表账号、审核待提交文件，且本机帮助明确保证 dry-run 不创建版本后，
  才执行 `moon publish --dry-run --frozen` 做注册表验证。若提示需登录，停在这里。不要去掉 dry-run。
- 本地预检通过与注册表校验通过是两个结果。前者足以说明源码可独立构建，不应据此提供已发布的安装指令。
