宇宙锋 · 追光
打开仓库根目录的 Godot 工程，打开 res://chase/main.tscn 后按 F6 单独试玩。F5 保留原主界面。接入时调用 get_tree().change_scene_to_file("res://chase/main.tscn")。
空格开始或跃升，↑ / W 跃升，↓ / S 快速下降，Esc 暂停或继续。左右方向键或 A/D 换道。F11 全屏。
鼠标点击画面左右两侧换道，中间跃升，点击顶部暂停。
主场景 main.tscn，逻辑与绘制 main.gd，贴图位于 assets。
三轨控制移植参考 https://github.com/HomoDeus/space-runner ，许可见 LICENSE-SpaceRunner.txt。
配乐由 score.gd 在 Godot 内合成，150 BPM，40 秒。重新生成命令 godot --headless --script res://chase/score.gd

共15道障碍。红色激光和断桥需要起跳，路障箭头指向安全轨道，低闸贴地通过，数字残影可跃过或换道。每三连击获得超速推进。
追击初始距离 96 米。有效追逐时间达到 24 秒后，目标会逐渐拉近到约 10 米；第 30 秒触发三车道红色封锁，飞船制动，追逐结束。暂停期间不计入追逐时间。结算后点击「结束游戏」，返回带工作台和鼠标视差的空中剧院。

