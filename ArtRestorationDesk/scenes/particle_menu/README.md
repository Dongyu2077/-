# 赵艳容粒子主菜单

## 运行与调节

在现有 Godot 工程中打开 ParticleMenu.tscn，按 F6 运行当前场景。选择根节点 ParticleMenu，在检查器的「菜单」「粒子」「鼠标」「形态」和「时序」分组调节。编辑器实时显示已聚合的点云，运行场景可看入场、鼠标交互和转场。关闭「Editor Preview」可暂停编辑器里的粒子预览。

默认可见粒子为 40,000 个。「设置」可以在运行时调整粒子数量、辉光和鼠标扰动。点云使用固定 1920 × 1080 设计空间，整组按可用窗口等比缩放。

## 接入剧情

将目标场景资源赋给根节点的 Next Scene。点击「启幕」后会先解体并淡出，再切换到目标场景。也可以连接 curtain_finished 信号，由游戏自己的流程管理器处理切换。两种方式择一使用。设空时会显示可返回的占位页。

准备让它成为游戏启动画面时，再在「项目设置 → 应用 → 运行」中将主场景指定为 ParticleMenu.tscn。这次交付没有更改现有主场景。

## 离线采样

assets/zhao_yanrong.png 是用户提供的原图，仅供烘焙。运行时使用 cache/zhao_yanrong_samples.res 中的独立坐标、颜色、语义深度及区域权重。现成缓存随场景交付。原图替换为同构图素材后，可用 Godot 控制台执行：

```text
godot --headless --path <项目目录> --script res://scenes/particle_menu/tools/BakePortrait.gd
```

原图构图变化时，应同步调整烘焙脚本中的脸部、头饰、服装和水袖分区。深度只用于视差，来源是分区启发式和少量空间扰动。运行时通过 MultiMesh 和 Compatibility 着色器更新粒子，GDScript 只维护鼠标状态、少量尾迹和波纹。
