# 宇宙锋 · 第一幕合拍版

[下载 Windows 版本与实机预览](https://github.com/Dongyu2077/-/releases/latest)

游戏包含主界面、片头和第一幕。光圈合拢时，按空格或点击击鼓。11 处鼓点配合演员的身段，6 处选词会先播放短特写，再定格等待选择。可在设置中跳过第一幕。

## 开发

使用 Godot 4.7.2 打开根目录的 `project.godot`，等待资源导入完成后按 F5。工程已包含运行所需的资源，无需 Git LFS 或外部视频。只取当前版本可执行 `git clone --depth 1 https://github.com/Dongyu2077/-.git UniverseBlade`。

- `assets/dialogue.json` 保存唱词、鼓点、选项和全景时间线。
- `assets/stage/` 保存舞台帧和索引。`assets/performers/` 保存选词特写、慢放补帧数据和动作落点。请保留对应的索引文件。
- `scripts/opera.gd` 处理角色动作、击鼓判定和选词，`scripts/stage_front.gd` 绘制提示和水袖效果。

安装同版本导出模板后可用 Windows 预设导出单文件程序。在项目根目录执行下列命令可分别检查流程和导出游戏。

```sh
godot --audio-driver Dummy --disable-vsync --quit-after 750 --script tools/check_choices.gd
godot --headless --export-release Windows
```

