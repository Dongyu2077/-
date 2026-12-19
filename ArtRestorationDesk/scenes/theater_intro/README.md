# 空中剧院剧情过场

打开 AerialTheaterStory.tscn 后按 F6 可直接查看。原有空中剧院底栏也可以点「播放剧情」。

对话期间点击「继续」、按回车或点击画面推进。镜头复位后，点击银幕上的 flabby bird 图标进入游戏。底部也有等效的键盘可操作入口。

## flabby bird 游戏入口

默认进入《霓月追影》。游戏目录 moon_chase 来自 [Dongyu2077 的 moon-chase 分支](https://github.com/Dongyu2077/-/tree/moon-chase)，导入版本为 b85de816fb538d799bb61c96f4c6ffd83b193a60。MoonChaseBridge.tscn 保留游戏的 1280×720 视口与鼠标坐标，并按当前窗口等比布局。

如需替换游戏，可将新的 PackedScene 赋给剧院根节点的 Flabby Bird Scene 属性。外部流程管理器也可监听 flabby_bird_requested 并接管默认跳转。

## 通关后接入飞船

《霓月追影》通过最后一道花柱并播完关门动画后，点「结束游戏」进入 AerialTheaterAfterChase.tscn。也可在 Godot 中打开该场景，按 F6 单独预览第二段剧情。两句独白结束、镜头复位后点银幕上的「飞船」继续。

默认进入《宇宙锋 · 追光》。游戏目录 chase 来自 [Dongyu2077 的 feature/chase 分支](https://github.com/Dongyu2077/-/tree/feature/chase)，导入版本为 74a14f7e307c920e038606816e2f0329056f0581。游戏通过 SpaceshipBridge.tscn 保持 1280×720 游戏坐标并按窗口等比缩放。空格开始和跃升，左右方向键或 A/D 换道，Esc 暂停。

如需替换，可将新的场景拖到 AerialTheaterAfterChase 根节点的 Spaceship Scene 属性。流程管理器也可以连接 spaceship_requested 来接管跳转。

## 像素动画

爬出、转身和背向飞行各有一张 12 帧的透明图集，由用户提供的四向素材离线裁切并烘焙。PixelCrawl.gd 在原桌面投影上播放图集；原文件夹和游戏图标位于人物前方，分别遮住爬出和钻入动作。需要重烘焙时，向 tools/BakeCrawl.gd 传入四向素材路径。
