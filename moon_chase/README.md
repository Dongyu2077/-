# 霓月追影

在《宇宙锋》Godot 4.7 工程内打开 moon_chase/main.tscn，按 F6 单独试玩。F5 保持原有主入口。

在剧情切换点可调用 `get_tree().change_scene_to_file("res://moon_chase/main.tscn")`。当前结局留在重试画面，后续可在 chase.gd 的 LOCK 结束处接回剧情。场景按主工程 1280 × 720 适配，记录保存在 user://moon_chase.cfg。

空格或点击上升，按住 Shift 追赶，Esc 暂停，M 静音。穿过七道花柱后触发第八道关门剧情。

art 为角色和场景素材，sounds 包含循环配乐及六种音效。可从项目根目录执行 `godot --headless --script res://moon_chase/compose.gd` 重新生成音频。
