# 宇宙锋

[**下载 Windows 64 位游戏获取工具（Download.cmd）**](https://github.com/Dongyu2077/-/raw/refs/heads/Complete-game/Windows-x64/Download.cmd) · [查看脚本](Windows-x64/Download.cmd)

## 开始游戏

1. 把 `Download.cmd` 保存到本机一个可写的空文件夹。若浏览器显示脚本文本，请在[脚本页面](Windows-x64/Download.cmd)点击 **Download raw file**，保留 `.cmd` 扩展名。
2. 双击 `Download.cmd`，等待显示 **Verified**。工具从此仓库下载约 2.63 GB，逐卷校验并合并成一个 `Yuzhoufeng.exe`。中断后在原目录重试，已校验的分卷会复用。
3. 双击 `Yuzhoufeng.exe`，首次启动会自动解包。进入菜单后点击「启幕」。以后只需保留这一个 EXE，也可以直接把它复制给其他玩家。

下载目录需要约 6 GB 临时空间，系统盘需要另留 4 GB 用于首次启动。推荐 Windows 10 22H2 或 Windows 11 x64、OpenGL 3.3 和系统自带的 .NET Framework 4.8。游戏包含 Godot 运行程序、Node.js 和 WebView2 固定版。下载工具使用 Windows 自带的 PowerShell。

若已下载整个分支，请先完整解压，再运行 `Windows-x64` 文件夹中的 `Download.cmd`，它会优先使用同目录的分卷。请勿单独运行 `.part` 文件。

## 本版内容

基于 [933f75b](https://github.com/Dongyu2077/-/commit/933f75b4dca3036e0b78b111a6da149931da9a34) 构建，包含背景介绍、两幕京剧、工作台、三个小游戏和双结局。桌面小人增加动作音效，飞船追逐优化渲染，结算后点击「结束游玩」继续。

单文件版共 2,628,370,041 字节，SHA-256 为 `a23fd7f929381b5e3a7da7e4e79025da281d889c173f2502f7298f2cf37a5a46`。

开发者可使用 Godot 4.7.2 打开根目录的 `project.godot`。
