# 石门 · 新百广场 V0.2

石家庄中山西路与中华北大街交口的 Godot 4.5 方块街区。现在可以跟着人群过马路、走到地铁口，或在雨夜看车灯映在柏油路上。

[观看 18 秒实机演示](views/xinbai-v02.mp4) ｜ [白天](views/day.png) ｜ [傍晚](views/dusk.png) ｜ [雨夜](views/rain.png) ｜ [鸟瞰](views/above.png)

![新百广场的雨夜](views/rain.png)

## 启动

在本机双击 [启动新百广场.command](启动新百广场.command)，或者用 Godot 4.5 导入 [project.godot](project.godot)，完成导入后按 F5。首次启动会导入模型。运行游戏无需安装 Python 或第三方插件。

建议先按 **T** 看商场亮灯，再按 **R** 下雨。按 **V** 从斑马线进入第三人称，等身旁的行人起步后按 **W** 跟着过街。雨停后，路面会逐渐变干。

| 操作 | 效果 |
| --- | --- |
| 1 到 5 | 路口、地铁口、主立面、鸟瞰、商场转角 |
| 左键拖动、滚轮 | 观赏模式环视、调整焦距 |
| F 或 Tab | 步行与观赏模式切换 |
| V | 切换第一、第三人称。在观赏模式下直接进入第三人称 |
| WASD、鼠标、Shift、空格 | 走路、转头、跑步、跳跃 |
| [ 和 ] 或 - 和 = | 调整鼠标灵敏度 |
| B | 开关走路晃动。默认关闭 |
| T、Y | 切换白天和傍晚，暂停或继续时间流逝。完整循环约 6 分钟 |
| R | 开始或停止降雨 |
| Q | 在均衡和精细画质间切换 |
| P、H | 开关帧率计、操作帮助 |
| Esc | 离开步行模式并释放鼠标，或返回路口全景 |

默认窗口为 2560 × 1440。均衡模式在窗口超过 300 万像素时使用 2× MSAA，其他尺寸使用 4× MSAA。精细模式始终使用 4× MSAA。两种模式均保留窗口的渲染分辨率。帧率计根据前一秒完成的渲染帧数计算。

![路口日景](views/day.png)

## 本次升级

- 商场玻璃使用街区反射探针。云层和树冠随风移动，转角大屏上有沿高架行驶的像素列车。天色变暗时店招、窗户和路灯逐渐亮起。
- 雨天用独立的低分辨率镜像视角模拟湿路上的楼体和人车倒影。雨后积水退去时停用该视角。路面有细颗粒、车辙和深浅不同的水迹。
- 12 条直行车道共模拟 84 辆车，按信号排队、减速和起步。公交在南侧站台停靠。行人沿人行道和斑马线走动，也会在站台候车。
- 人物加减速和路沿高度变化经过平滑处理。跑步视野略微扩大。第三人称镜头遇到障碍会缩短跟随距离。
- 主建筑由约 17.9 万降至 13.2 万个三角面。重复的树冠、行人、路灯和车辆采用共享网格。11 个外围楼群区块按距离异步载入，远处保留轮廓。主街区常驻。
- 移动碰撞使用胶囊体和盒子，停用原先 6.9 万个三角面的静态碰撞网格。近处车辆使用可复用的碰撞体。

目前是一个街区的外景体验。交通沿既定车道循环，行人按路线活动，暂未实现完整城市寻路、搭乘公交、驾驶、商场内部或自由拆建。雨天倒影是简化模拟，细小物体的反射可能不完全对应。

## 资产与场景

| 文件 | 内容 |
| --- | --- |
| [assets/xinbai.glb](assets/xinbai.glb) | 商场、外墙、塔楼、店招和屏幕底图 |
| [assets/junction.glb](assets/junction.glb) | 道路、店前广场、地铁口、候车亭和远景轮廓 |
| [assets/blocks](assets/blocks) | 分区加载的楼群 |
| [assets/street_life.glb](assets/street_life.glb) | 可复用的车辆、行人、灯具、树冠与单车模型库 |
| [scenes/plaza.gd](scenes/plaza.gd) | 光照、昼夜和机位 |
| [scenes/district.gd](scenes/district.gd) | 区块加载、远近模型、实例化 |
| [scenes/streets.gd](scenes/streets.gd) | 车流、信号灯和行人路线 |
| [scenes/tour.gd](scenes/tour.gd) | 碰撞、步行、视角和按键 |
| [scenes/weather.gd](scenes/weather.gd) | 雨滴、积水、环境反射 |
| [tools](tools) | 网格生成和隐藏面清理脚本 |

在编辑器里按 F5 查看完整布局。共享模型库中的人物和车辆都以局部原点制作，运行时才会放入街区。需要重新生成几何体时在这台 Mac 上运行 `python3 tools/build.py`，然后用 Godot 重新导入。生成器依赖 NumPy、Pillow、macOS 黑体和 Arial。

场景中 1 单位为 1 米，外墙以 0.5 米转折，菱形开孔细分至 0.25 米。建筑轮廓参考[国际在线的街景照片](https://hebei.cri.cn/2021-12-19/5c43fa9c-825d-9380-ff3c-37374f7ce911.html)、[凤凰网河北的正面照片](https://hebei.ifeng.com/c/8CEG7Vu592G)和[夜间灯光照片](https://www.sohu.com/picture/337878698)。建筑比例、道路、店铺和楼群位置为游戏取景做了调整。

## 回归检查

以下命令在项目根目录执行。最后两项需要图形环境。复测帧率时保持窗口可见，避免同时开多个游戏实例。

```sh
godot --headless --path . --import
python3 checks/test_surfaces.py
godot --headless --path . --script res://checks/verify.gd
godot --headless --path . --script res://checks/v02.gd
godot --path . --script res://checks/performance.gd
godot --path . --resolution 2560x1440 -- --stills
```

交通回归模拟 170 秒，检查红灯、车距、交叉方向冲突和公交停靠。画面测试分白天、傍晚、雨夜，每种天气都测路口、转镜头和街面视角，每段预热 45 帧、采样 180 帧。初次加载与天气切换过程不计入平均值。详见[本机测试记录](views/performance-v02.txt)。

[早期闪烁修复对比](views/shimmer-comparison.mp4) ｜ [V0.1 源码和模型备份](views/xinbai-v01-source.zip)
