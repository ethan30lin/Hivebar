# Privacy / 隐私说明

Hivebar runs locally. This version has no account, analytics, crash upload or automatic update service. Links in About open GitHub in your browser when you choose them.

- **Accessibility:** reads menu bar elements, including app identifiers, titles, sizes and positions. Choosing an item can perform a click or a menu action. Moving it can simulate a Command-drag and temporarily move the pointer. This permission is broad; grant it only to a build you trust.
- **Input:** a listen-only event tap observes left mouse button releases for the double-click gesture. The global shortcut is registered with Carbon. Shortcut recording reads key events in Hivebar while recording. The input menu reads the selected input source's name and icon, not text you type.
- **Window metadata:** reads window bounds and ownership to locate menu extras. The strip uses app icons and system symbols, not screenshots. No screen recording is required for this feature.
- **Storage:** `~/Library/Application Support/Hivebar/config.json` stores settings and section keys that may contain app names or status titles. macOS also saves preferences for `dev.ethan.hivebar` and status-item positions. Login registration is optional. Release builds use private system logging for errors. Old development builds may have left logs under `~/Library/Logs/Hivebar/`.
- **Diagnostics:** the separate developer tool `AXProbe` can print private app names, menu titles and positions. Do not share its raw output. The release app does not include a diagnostic command-line interface.
- **Visibility:** hiding is not access control. The combined strip, search and local `hivebar://` links can reveal items. Do not rely on hiding to keep sensitive content private during screen sharing.

To remove access, quit Hivebar and turn it off in System Settings → Privacy & Security → Accessibility. Disable its login item, delete the app and, if desired, remove its configuration and old logs.

Hivebar 在本机运行，不需要账号，不上传统计、崩溃报告或配置。点击「关于」中的链接会通过浏览器访问 GitHub。辅助功能权限用于读取菜单栏项目及其标题、位置，按用户操作模拟点击或 ⌘ 拖动。全局只读监听鼠标左键释放以识别双击；快捷键录制只在应用内录制时读取按键。输入法只读取当前输入源的名称和图标，不读取输入内容。副栏使用窗口元数据和应用图标，无需录屏。

本地配置可能包含应用名称和状态标题。请勿公开原始配置、诊断输出和未脱敏截图。隐藏并不是安全隔离，搜索、副栏和本地 URL 均可显示隐藏项目。卸载时请先关闭登录项、退出应用、撤销辅助功能权限，并按需移除上方列出的本地文件。
