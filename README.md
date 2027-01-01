# 像素中国：石家庄 V0.3

*Pixel China: Shijiazhuang* · 项目名 `pixel-china`

《像素中国：石家庄》是一款以石家庄为背景、采用方块画风的城市生活模拟游戏（“像素中国”系列首个城市）。V0.3 可以步行探索中山西路两侧的万象城和新百广场。走到两座商场的入口，就能在地图上留下两条到访记录。

![两座商场与中山西路](views/both_dusk.png)

## 开始体验

在本机双击 [启动像素中国.command](启动像素中国.command)。也可以用 [Godot 4.8 标准版](https://godotengine.org/download/archive/4.8-stable/) 导入 [project.godot](project.godot)，完成首次导入后按 F5。运行游戏无需 Python、外部素材或第三方插件。

1. 启动后默认对着万象城。按 **8** 拍双地标全景，按 **6** 回万象城。
2. 按 **V** 进入第三人称。左下角的像素地图会跟着你走，按住 **W** 走到玻璃中庭，出现到访提示后转身。
3. 沿金色指引线走到斑马线，跟随过街人群走向新百广场。地图固定北朝上，蓝白箭头表示视线方向，红色图钉表示目标，绿色对勾表示已到访。
4. 走到新百广场转角大屏下面的入口。到访进度会自动保存在本机，下次启动仍然保留。

**环看万象城**　按 **9** 看四塔鸟瞰，继续按 **9** 依次查看中山西路北门、黎明街底商和楼间退台、自强路南门、西南角和中华南大街西立面。按 **T** 看夜景，按 **6** 回到路口全景。外景机位按 **F** 或 **V** 从中庭前出发，退出步行后返回刚才的机位。

**体验万象城下沉广场**　按 **7** 切到入口，再按 **F** 或 **V** 从扶梯前步行。沿左侧箭头按 **W** 踏上下行扶梯，松开后可随梯级到负一层，走出扶梯后可绕到另一侧上行。按 **6** 再步行，会从一层中庭前出发。地面指引线绕过广场开口，仍可直接走到两个商场的一层入口。

![万象城下沉广场](tools/reference/stills/mixc_gate_dusk.jpg)

| 操作 | 功能 |
| --- | --- |
| 1 至 5 | 新百广场全景、地铁口、主立面、鸟瞰、转角 |
| 6、7、8 | 万象城全景、入口近景、双地标同框 |
| 9 | 循环查看四塔鸟瞰和六个沿街机位 |
| M、N | 展开或收起地图、切换目的地。观赏模式下也可以点击小图展开，再点击地标名切换机位 |
| 鼠标左键拖动、滚轮 | 环视和变焦 |
| F 或 Tab、V | 进入或退出步行、切换第一与第三人称 |
| WASD、鼠标、Shift、空格 | 移动、转头、跑步和跳跃 |
| [ 和 ]、B | 调节鼠标灵敏度、开关步行晃动 |
| T、R、Y | 切换时段、降雨、暂停或继续时间流逝 |
| Q、P、H | 切换画质、帧率计和帮助 |
| Esc | 优先收起大地图，之后退出步行或回到新百广场 |

小地图和展开图随游戏时段切换配色。观赏模式的小人表示步行起点。步行时玩家位于小图中央，超出范围的目标会在边缘标出方向。大地图显示公交站、地铁口及两处入口的到访状态。金线是两个商场之间的预设步行路线，距离为直线距离。

默认 2560 × 1440，前台上限 60 FPS。切到其他应用时，游戏会把帧率限制在 15 FPS 以内，交通和时间照常运行。切回来后恢复原来的帧率上限。

游戏启动时用首帧预热 4× 抗锯齿。之后均衡模式在超过 300 万像素时使用 2× MSAA，其余尺寸使用 4×。精细模式始终使用 4×。画面保留窗口分辨率，雨天倒影由低分辨率镜像视角近似。

![万象城傍晚](views/mixc_dusk.png)

## 版本范围

- 两个主地标读取相同格式的模型、机位、入口、碰撞和灯光配置，近处显示完整模型，远处切为简化轮廓。12 个外围楼群区块按距离加载，核心路口常驻。
- 12 条车道共 84 辆车，街区有 144 名行人。车辆会等待路口清空，公交车在站台停靠。交通模拟、画面绘制和车身碰撞分开处理。
- 玩家到访以入口距离判定。切换机位不会自动打卡。存档位于 `pixel-china` 用户目录下的 `user://visits-v1.json`，当前只保存地标首次到访时间。
- 当前开放一个路口的户外街区和万象城露天下沉广场。黎明街和自强路可通过观赏机位查看，未扩展玩家步行边界和车辆路网。塔楼门厅、底商和车库口为外景。负一层商铺和地铁标识为外观布景。人车按预设路线活动，小地图提供步行指引。驾驶、进入商场和在店内消费等互动尚未实现。方块仅作为美术风格，已取消建造系统。

[后续开发方向](docs/ROADMAP.md) ｜ [架构说明](docs/ARCHITECTURE.md) ｜ [地图数据格式](docs/WORLD_FORMAT.md) ｜ [建筑比例规范](docs/BUILDING_SCALE.md) ｜ [本机测试记录](views/performance-v03.txt) ｜ [四塔改造后复测](views/mixc-v03.txt) ｜ [扩图性能评估与复测](docs/SCALABILITY.md)

## 实景参考台

开发时双击 [启动实景参考台.command](启动实景参考台.command)，或运行 `python3 tools/reference_desk.py`。在浏览器中按 **1 至 8** 选择常用机位，按 **9** 循环查看万象城外景。点击 **百度街景** 沿街查看，或直接对照内置的 6 张实拍照片。**P** 可在照片或游戏截图上标注差异。笔记和导入照片保存在本机，独立于游戏存档。

工具只需 Python 3.9 及以上版本。离线也能并排、滑动或叠加对照，联网街景使用百度地图的公开分享页。详见[操作、机位维护和照片署名](docs/REFERENCE_DESK.md)。

## 运行检查

在项目根目录执行。测试使用独立到访记录。最后三项需要图形环境，性能测试时保持游戏在前台。`--quality-switch` 单独测量雨夜首次和再次按 Q 后 40 帧内的最长帧耗时及新增渲染管线特化编译次数。

```sh
godot --headless --path . --import
python3 tools/check_building_scale.py
python3 checks/test_building_scale.py
python3 checks/test_city.py
python3 checks/test_surfaces.py
python3 checks/test_reference_desk.py
godot --headless --path . --script res://checks/verify.gd
godot --headless --path . --script res://checks/v02.gd
godot --headless --path . --script res://checks/traffic.gd
godot --headless --path . --script res://checks/streaming.gd
godot --headless --path . --script res://checks/v03.gd
godot --headless --path . --script res://checks/minimap.gd
godot --headless --path . --script res://checks/mixc.gd
godot --headless --path . --fixed-fps 60 --script res://checks/court.gd
godot --path . --script res://checks/performance.gd
godot --path . --resolution 2560x1440 --script res://checks/performance.gd -- --quality-switch
godot --path . --resolution 2560x1440 -- --stills
```

扩图时可以按[扩图性能评估](docs/SCALABILITY.md)复测远景、区块切换和人车模拟。

如果需要重建模型，在这台 Mac 上运行 `python3 tools/build.py` 后重新导入。生成器使用 NumPy、Pillow、系统黑体和 Arial。成品 GLB 已随项目提供。截图和录屏用游戏引擎输出。

新增地标时按[建筑比例规范](docs/BUILDING_SCALE.md)填写现实尺寸。构建结束和运行 `checks/test_city.py` 时都会检查已注册的地标。单独运行 `python3 tools/check_building_scale.py` 可查看每栋楼的成品尺寸、参考值和占比，只需 Python 标准库。

## 建筑参考

[查看六组实拍和改造前后画面对照](views/建筑改造对照.html)

万象城的弧形裙楼、玻璃中庭参照[杰恩设计项目实景](https://www.jaid.cn/project/business/shopping/126.html?category=5)与[街景照片](https://www.sohu.com/a/519900139_121106842)，路口方位参考[万象城场地资料](https://www.hbscw.com/nd.jsp?id=137)。新百广场参照[国际在线](https://hebei.cri.cn/2021-12-19/5c43fa9c-825d-9380-ff3c-37374f7ce911.html)和[凤凰网河北](https://hebei.ifeng.com/c/8CEG7Vu592G)的照片。

建筑按米建模。以中山西路和中华大街交叉口为锚点，分别调整两座商场的位置和入口，在保留车道、过街线的基础上更新步行路线。万象城以[天华设计作品集](https://www.dcbbs.com/p-180171.html)中的四座约 140 米塔楼为参考，游戏中 C、D 座公寓各高 138 米，A、B 座写字楼各高 140 米，均从地面量至屋顶设备层顶部。新百主楼宽 72 米，进深 120 米，保留转角屏和玻璃电梯塔。

按成品 GLB 接地面计算，万象城裙楼约 29,342 平方米，新百主楼约 8,499 平方米，分别约为 OpenStreetMap 的[万象城](https://www.openstreetmap.org/way/593853526)和[新百广场](https://www.openstreetmap.org/way/953325327)主体轮廓面积的 94.9% 和 98.0%。新百主楼面积不含东翼和电梯塔。两个主体的最近距离约 94.8 米，地图轮廓估算约 100 米，均包含道路和楼前空间。实际过街距离单独按路缘计算。

[万象城四塔鸟瞰](tools/reference/stills/mixc_skyline.jpg)和四面外墙按[天华项目实景](https://www.thape.com/works/36)第 4 张航拍、百度地图卫星图和四周街景调整。楼座以 A、B、C、D 区分。A、B 座沿自强路分居东、西两端，D 座临黎明街，C 座在它的西南侧。单塔楼位、平面尺寸、高度分配、窗带层数、街宽和东侧退台均为估算。游戏的灯箱画面和店名采用原创设计。可在实景参考台查看 [北门](tools/reference/stills/mixc_north.jpg)、[东侧底商](tools/reference/stills/mixc_east.jpg)、[南门](tools/reference/stills/mixc_south.jpg)与[西立面](tools/reference/stills/mixc_west.jpg)的对照机位。

万象城广场布局参考[路口鸟瞰和现场照片](docs/REFERENCE_DESK.md#照片来源与许可)。开口 38 × 24 米、下沉 5.4 米、扶梯水平长度 12 米为游戏设计估值。单塔位置、照明、商铺、广场雕塑与周边楼群按方块画风调整。新百转角屏保留原画面，玻璃电梯塔冠仍是[已登记的高度例外](docs/BUILDING_SCALE.md)。
