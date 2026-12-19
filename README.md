# 宇宙锋 · 金殿新演版

主菜单可直接进入第二幕，亦可在第一幕落幕后继续。空位显示暗色底图，选中时目标位置亮起，放对后拼块恢复全亮。将两侧六块拼图拖入发光的对应位置，或依次点击拼块和位置。方向键选块，空格自动归位。拼好后进入约 3 分钟的金殿演出，使用锦衣原声剪辑。

## 第二幕

- 两幕各 11 处击鼓。光圈合拢时按空格或点击，稍早按下会在重拍触发。保留原声和选词，第二幕采用“第二幕新新新”的 120 秒全景和 30 秒特写，按锦衣原声对时并做运动补帧。
- 五处特写会定格等待选词。鼠标点击、数字键 1 到 3 或方向键配合空格均可选择。选错可重试，选对恢复演出。
- 影像索引、原声与时间表在 `assets/act2/new` 下。剧情、台词和鼓点在 `scene.json` 中。执行 `godot --audio-driver Dummy --script tools/check_throne.gd` 可测试提前与正拍击鼓、选词与落幕。

使用 `godot -- --act2` 直达拼图，运行 `godot --audio-driver Dummy --script tools/check_palace.gd` 检查流程。

## 第一幕

第一幕按实际录音重剪锦衣原声，37 段唱词的时间表见 assets/dialogue.json。部分唱段调整速度，以保持原来的舞台节奏。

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

