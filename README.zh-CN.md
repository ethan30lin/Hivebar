<p align="center"><img src="Assets/Hivebar.png" width="108" alt="Hivebar 图标"></p>
<h1 align="center">Hivebar 蜂巢栏</h1>
<p align="center">免费开源的原生 macOS 菜单栏管理工具。</p>
<p align="center"><a href="README.md">English</a> · <a href="https://github.com/ethan30lin/Hivebar/releases/tag/v0.1.0-beta.1">下载测试版</a> · <a href="PRIVACY.md">隐私说明</a> · <a href="https://github.com/ethan30lin/Hivebar/issues">反馈问题</a></p>

把常用图标留在菜单栏，不常用的收起来。单击 **● ● ●** 展开隐藏图标，展开时变为 **○ ○ ○**。不占用 Dock，不需要账号，不依赖第三方 Swift 包。

![三点展开交互示意](Assets/reveal.gif)

*上图为使用示例图标绘制的交互示意，实际图标和可用空间取决于你的 Mac。*

## 安装

**公开测试版 · Apple Silicon · 最低部署目标 macOS 14**。主要实测系统为 macOS 15.8.3。其他系统版本（包括 macOS 26 及以上）尚未验证。界面支持简体中文和英文，跟随系统语言。

> 当前安装包是临时签名版本，未经 Apple Developer ID 签名和公证，macOS 可能阻止打开。请勿关闭系统安全保护或安装陌生证书。也可以先检查源码，再自行编译。

1. 在 [Releases](https://github.com/ethan30lin/Hivebar/releases/tag/v0.1.0-beta.1) 下载 DMG 或 ZIP，二选一即可。运行 `shasum -a 256 文件名`，与 `SHA256SUMS.txt` 中对应的值比较。
2. 先退出其他菜单栏管理工具。打开 DMG 或解压 ZIP，把 Hivebar 拖到「应用程序」，通过访达或 Spotlight 启动。
3. 阅读[隐私说明](PRIVACY.md)。要管理图标，请在「系统设置 → 隐私与安全性 → 辅助功能」中允许 Hivebar，返回布局页刷新。临时签名的应用更新后可能需要重新授权。

## 如何使用

| 操作 | 效果 |
| --- | --- |
| 单击三点或按 **⌃⌥H** | 在菜单栏或副栏展开、收起隐藏图标 |
| 右键三点 | 打开设置、搜索、全部显示或退出 |
| 双击三点左侧附近的空白处 | 打开包含两个隐藏分区的副栏 |
| 设置 → 菜单栏布局 → 调整分区 | 拖动到目标位置排序，或右键切换分区 |
| 设置 → 通用 | 设置登录启动、悬停展开、副栏和定时收起 |

**显示**区位于 Hivebar 右侧。**隐藏**区在普通展开时显示。**始终隐藏**区仅在全部显示、搜索或双击打开的副栏中可见。隐藏不是安全隔离，屏幕共享时请留意隐私。

默认展开 5 秒后收起，或在鼠标移出菜单栏和副栏 2 秒后收起，先到者生效。移回只取消离开倒计时。调整分区时暂停自动收起。

支持通过快捷指令或终端打开 `hivebar://toggle`、`hivebar://show`、`hivebar://hide-all`、`hivebar://show-all`、`hivebar://panel`、`hivebar://search` 和 `hivebar://settings`。例如：

```sh
open 'hivebar://toggle'
```

## 自行编译

需要 Swift 6 工具链和 macOS SDK，可使用 Xcode 或兼容的命令行工具。不需要付费开发者账号。Apple Silicon 用户可执行：

```sh
git clone https://github.com/ethan30lin/Hivebar.git
cd Hivebar
swift test
./build.sh
./install.sh
open /Applications/Hivebar.app
```

构建结果位于 `build/Hivebar.app`。默认使用临时签名；已有本地开发签名身份的用户可设置 `SIGN_IDENTITY`。更新前先退出旧版，再执行 `./install.sh --replace`。运行 `make release` 测试并生成 ARM64 安装包。详见[开发说明](Docs/Development.md)。

## 已知限制

- 实际排序由 macOS 控制，部分系统图标不可移动。隐藏机制依赖系统菜单栏的布局行为，系统更新可能影响效果。
- 刘海挡住图标或落点时，可尝试使用空间更大的外接屏。先单击外屏上的 Hivebar 设置窗口使其激活。切换显示器后请刷新布局并核对真实菜单栏。
- 副栏使用应用图标或符号，不是实时截图。部分应用可能不响应模拟点击。动态标题和同一进程的多个图标会影响定位。
- 不建议同时使用多个菜单栏管理工具。找不到三点时，可在「应用程序」中再次打开 Hivebar，或执行 `open 'hivebar://settings'`。

## 卸载

关闭登录时启动，右键三点退出，撤销辅助功能权限，把应用移到废纸篓。可按[隐私说明](PRIVACY.md)清理配置和旧日志。macOS 可能保留先前调整过的图标位置。

[贡献指南](CONTRIBUTING.md) · [手动验收清单](Docs/Testing.md) · [路线图](ROADMAP.md) · [更新日志](CHANGELOG.md) · [安全反馈](SECURITY.md) · [MIT 许可证](LICENSE)

Hivebar 是独立项目，灵感来自菜单栏工具社区，与 Apple、Barbee、Ice 无隶属关系。
