# 像素中国：石家庄 V0.3

*Pixel China: Shijiazhuang* · 项目名 `pixel-china`

《像素中国：石家庄》是一款以石家庄为背景、采用方块画风的城市生活模拟游戏（“像素中国”系列首个城市）。可以从万象城出发，过中山西路到新百广场，再沿中华北大街走到湾里庙，穿过民族路夜市去看天幕、戏台和喷泉。三处地标分别记录到访时间。

![两座商场与中山西路](tools/reference/stills/both_dusk.jpg)

## 进店逛一圈

**万象城一层**　按 **6**、**F**，沿红毯直走，穿过中间敞开的门。左手是[中山书店](views/shops/books.jpg)，右手是[正太咖啡](views/shops/coffee.jpg)。在太行山壁画前转身，沿原路出门。按 **R** 下雨时，可在屋里避雨，回到街上又能听到湿地脚步声。

![从万象城中庭看书店和咖啡区](views/shops/arcade.jpg)

**民族路夜市**　从初始画面连按两次 **0**，按 **T** 亮灯，再按 **F** 或 **V** 步行。向东依次经过左侧的[缸炉烧饼](views/shops/stall0.jpg)、右侧的[老冰糕](views/shops/ice.jpg)和左侧的[正定八大碗](views/shops/steamer.jpg)。面对柜台，沿右边地垫上的箭头进店，可以绕到[后排餐桌](views/shops/tables0.jpg)。从商亭背后可看[沿街橱窗](views/shops/walkway.jpg)。

![湾里庙西段的商亭和灯箱](tools/reference/stills/wanlimiao_market_dusk.jpg)

## 逛湾里庙

双击 [启动像素中国.command](启动像素中国.command)，按 **0** 到西门。按 **T** 看夜景，按 **V** 步行。绕过石碑，从波浪灯屏下面进街，在门下记录首次到访。沿商亭中间的通道往东走，到水幕广场从喷泉旁绕行，可到东口或沿南向支路出南门。

![湾里庙西门夜景](tools/reference/stills/wanlimiao_gate_dusk.jpg)

继续按 **0** 可以轮流查看[西门](tools/reference/stills/wanlimiao_gate.jpg)、[夜市](tools/reference/stills/wanlimiao_market_dusk.jpg)、[浪潮天幕](tools/reference/stills/wanlimiao_sky_dusk.jpg)、[同乐戏院](tools/reference/stills/wanlimiao_stage_dusk.jpg)、[水幕广场](tools/reference/stills/wanlimiao_water_dusk.jpg)、[东口](tools/reference/stills/wanlimiao_east_dusk.jpg)和[鸟瞰](tools/reference/stills/wanlimiao_overlook.jpg)。每处都能按 **F** 或 **V** 在附近出发，鸟瞰默认回到西门。观赏机位不自动打卡。

## 开始体验

在本机双击 [启动像素中国.command](启动像素中国.command)。也可以用 [Godot 4.8 标准版](https://godotengine.org/download/archive/4.8-stable/) 导入 [project.godot](project.godot)，完成首次导入后按 F5。运行游戏无需 Python、外部素材或第三方插件。

1. 启动后默认对着万象城。按 **8** 拍双地标全景，按 **6** 回万象城。
2. 按 **V** 进入第三人称。左下角的像素地图会跟着你走，按住 **W** 走到玻璃中庭，到访后可进店逛一圈，再回到门口。
3. 沿金色指引线走到斑马线，跟随过街人群走向新百广场。地图固定北朝上，蓝白箭头表示视线方向，红色图钉表示目标，绿色对勾表示已到访。
4. 走到新百广场转角大屏下面的入口，沿新百西墙往北，绕开门楼基座走进湾里庙西门。按 **N** 切换目的地。到访进度会自动保存在本机，下次启动仍然保留。

**环看万象城**　按 **9** 看四塔鸟瞰，继续按 **9** 依次查看中山西路北门、黎明街底商和楼间退台、自强路南门、西南角和中华南大街西立面。按 **T** 看夜景，按 **6** 回到路口全景。在六个沿街机位按 **F** 或 **V** 可在相应的人行道上出发，鸟瞰机位从中庭前出发。可以沿中山西路、[黎明街](views/walk-liming.jpg)、[自强路](views/walk-ziqiang.jpg)和中华南大街绕商场步行一圈，约 810 米。退出步行后返回刚才的机位。

**体验万象城下沉广场**　按 **7** 切到入口，再按 **F** 或 **V** 从扶梯前步行。沿左侧箭头按 **W** 踏上下行扶梯，松开后可随梯级到负一层，走出扶梯后可绕到另一侧上行。按 **6** 再步行，会从一层中庭前出发。地面指引线绕过广场开口，仍可直接走到两个商场的一层入口。

![万象城下沉广场](tools/reference/stills/mixc_gate_dusk.jpg)

| 操作 | 功能 |
| --- | --- |
| 1 至 5 | 新百广场全景、地铁口、主立面、鸟瞰、转角 |
| 6、7、8 | 万象城全景、入口近景、双地标同框 |
| 9 | 循环查看万象城四塔鸟瞰和六个沿街机位 |
| 0 | 循环查看湾里庙的七个机位 |
| M、N | 展开或收起地图、切换目的地。观赏模式下也可以点击小图展开，再点击地标名切换机位 |
| 鼠标左键拖动、滚轮 | 环视和变焦 |
| F 或 Tab、V | 进入或退出步行、切换第一与第三人称 |
| WASD、鼠标、Shift、空格 | 步行（1.8 米/秒）、转头、按住 Shift 跑步（4.5 米/秒）和跳跃 |
| E、G、X | 步行时切换随身物品、使用物品、收起物品 |
| [ 和 ]、B、J | 调节鼠标灵敏度、开关步行晃动、开关脚步声 |
| T、R、Y | 切换时段、降雨、暂停或继续时间流逝 |
| Q、P、H | 切换画质、帧率计和帮助 |
| Esc | 优先收起大地图，之后退出步行或回到新百广场 |

**步行和持物**　第一人称空手站立时，双手自然垂在视野下方。低头可以看到手臂、双手、衣摆、裤腿和鞋。行走时双手偶尔从画面下缘交替摆入，跑步时摆幅加大。右手持物时，左手仍会随步伐摆动。按 **E** 依次切换手机、奶茶、雨伞和空手，按 **X** 可直接收起。拿着手机按 **G** 展开或收起大地图，拿着奶茶按 **G** 喝一口，拿着雨伞按 **G** 撑伞或收伞。可以按 **R** 试试雨中撑伞，再按 **V** 从第三人称查看。物品随身可用，选择只在本次运行中保留。

**行人与脚步声**　移动中的行人会侧身让路，遇到候车队伍需要绕行。走路、跑步、起跳和落地有不同的声音，铺装地面、沥青、湿地面和金属扶梯各有音效。站着乘扶梯时没有脚步声。按 **B** 可单独关闭镜头晃动。

小地图和展开图随游戏时段切换配色。观赏模式的小人表示步行起点。步行时玩家位于小图中央，超出范围的目标会在边缘标出方向。[大地图](views/walk-circuit.jpg)显示公交站、地铁口和地标入口。往东走时视图随玩家移动。青绿色表示可走的线路，金色表示从附近路段前往所选入口的推荐路线，数字为直线距离。湾里庙的导航终点是西门。

默认 2560 × 1440，前台上限 60 FPS。切到其他应用时，游戏会把帧率限制在 15 FPS 以内，交通和时间照常运行。切回来后恢复原来的帧率上限。

游戏启动时用首帧预热 4× 抗锯齿。之后均衡模式在超过 300 万像素时使用 2× MSAA，其余尺寸使用 4×。精细模式始终使用 4×。画面保留窗口分辨率，雨天倒影由低分辨率镜像视角近似。

![万象城傍晚](tools/reference/stills/mixc_dusk.jpg)

## 版本范围

- 三个主地标读取相同格式的模型、机位、入口、碰撞和灯光配置，近处显示完整模型，远处切为简化轮廓。12 个外围楼群区块按距离加载，核心路口常驻。
- 按 **V** 可以看到戴黄色耳机、背青色山景背包的主角。街上有普通行人、配送员、购物者、通勤族、读者、长者、跑者和游客[八种造型](views/characters.jpg)。
- 12 条车道共 84 辆车，有[轿车、出租车、面包车和 1 路公交车](views/vehicles.jpg)。在路边能看到司机、乘客、转动的车轮和冀 A 车牌。车辆会等待路口清空，公交车在站台停靠。减速和停车时刹车灯会变亮。街区共配置 399 名行人，其中 8 名顾客会去柜台或展桌前停留，再转身离开。远处的行人按距离暂停绘制。
- 玩家到访以入口距离判定。切换机位不会自动打卡。存档位于 `pixel-china` 用户目录下的 `user://visits-v1.json`，当前只保存地标首次到访时间。
- 可步行范围包括原路口、万象城四周、下沉广场、首层中庭和两侧店面、湾里庙主街、西段前三家商亭和通向南门的支路。黎明街、自强路可步行，车流模拟仍限于原十字路口。其余 29 座商亭可看柜台陈列。新百广场、万象城其余楼层、戏楼、塔楼门厅、沿街底商和车库口仍为外景。现阶段可以进店参观，暂不支持点单、付款、入座或驾驶。方块仅作为美术风格，已取消建造系统。

[商铺建模与实机验收](docs/SHOPS.md) ｜ [后续开发方向](docs/ROADMAP.md) ｜ [架构说明](docs/ARCHITECTURE.md) ｜ [地图数据格式](docs/WORLD_FORMAT.md) ｜ [建筑比例规范](docs/BUILDING_SCALE.md) ｜ [本机测试记录](views/performance-v03.txt) ｜ [四塔改造后复测](views/mixc-v03.txt) ｜ [湾里庙与环线实测](views/wanlimiao-v03.txt) ｜ [扩图性能评估与复测](docs/SCALABILITY.md)

## 实景参考台

开发时双击 [启动实景参考台.command](启动实景参考台.command)，或运行 `python3 tools/reference_desk.py`。在浏览器中按 **1 至 8** 选择常用机位，按 **9** 循环查看万象城外景，按 **W** 浏览湾里庙。参考台保留 **0** 键复位。两座商场可点击 **百度街景** 沿街查看。内置 11 张实拍照片，湾里庙的 5 张用于离线对照。**P** 可在照片或游戏截图上标注差异。笔记和导入照片保存在本机，独立于游戏存档。

工具只需 Python 3.9 及以上版本。离线也能并排、滑动或叠加对照，联网街景使用百度地图的公开分享页。详见[操作、机位维护和照片署名](docs/REFERENCE_DESK.md)。

## 运行检查

在项目根目录执行。测试使用独立到访记录。最后八项需要图形环境，有窗口的交通检查会额外读取车轮变换和灯光数据。性能测试时保持游戏在前台。`--quality-switch` 单独测量雨夜首次和再次按 Q 后 40 帧内的最长帧耗时及新增渲染管线特化编译次数。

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
godot --headless --path . --fixed-fps 60 --script res://checks/daily_life.gd
godot --headless --path . --fixed-fps 60 --script res://checks/court.gd
godot --headless --path . --fixed-fps 60 --script res://checks/walk_district.gd
godot --headless --path . --fixed-fps 60 --script res://checks/shops.gd
godot --path . --resolution 1920x1080 --fixed-fps 15 --script res://checks/shops.gd -- --visual
godot --path . --resolution 2560x1440 --script res://checks/performance.gd -- --shops
godot --path . --resolution 1280x720 --script res://checks/traffic.gd
godot --path . --resolution 1600x900 --script res://checks/walk_district.gd -- --visual
godot --path . --resolution 2560x1440 --script res://checks/performance.gd -- --promenade
godot --path . --script res://checks/performance.gd
godot --path . --resolution 2560x1440 --script res://checks/performance.gd -- --quality-switch
godot --path . --resolution 2560x1440 -- --stills
```

扩图时可以按[扩图性能评估](docs/SCALABILITY.md)复测远景、区块切换和人车模拟。

如果需要重建模型，在这台 Mac 上运行 `python3 tools/build.py` 后重新导入。生成器使用 NumPy、Pillow、系统黑体和 Arial。成品 GLB 已随项目提供。截图和录屏用游戏引擎输出。

新增地标时按[建筑比例规范](docs/BUILDING_SCALE.md)填写现实尺寸。构建结束和运行 `checks/test_city.py` 时都会检查已注册的地标。单独运行 `python3 tools/check_building_scale.py` 可查看每栋楼的成品尺寸、参考值和占比，只需 Python 标准库。

## 湾里庙的尺度与取舍

[石家庄市文旅局](https://wglj.sjz.gov.cn/columns/fe0104ee-ad62-4770-b099-5afbc2481b52/202409/30/ba364570-6cb8-44c6-a1f1-6e174b1b3564.html)记载的主街全长为 1,080 米。游戏里西门到东端沿东西轴同样长 1,080 米，步行折线会绕过水池。依据[西南市政院项目介绍](https://www.yuanyebei.com/bbs/forum.php?mod=viewthread&tid=24218)设置 32 座错落的商亭，参照[天幕资料](https://www.sohu.com/a/571366553_121106842)设置 160 米的天幕段。主要节点、沿街建筑和装饰按方块风格重建，店铺和灯箱画面为游戏设计。未逐栋复原商户及全部八条辅街。

[西门独立比例检查](data/landmarks/wanlimiao.json)按入口照片中行人、石座和门跨的相对比例估算，建成模型高 12.30 米，东西跨度 5.40 米，南北跨度 21.60 米。两个石座合计接地 46.44 平方米。仅对照门楼自身，分别为参考值的 98.4%、98.2%、98.2%、93.8%。门楼进深、各节点距离、戏台和喷泉造型均有估算，未使用新例外。步行街和背景楼群不计入入口门楼的尺寸。

## 建筑参考

[查看六组实拍和改造前后画面对照](views/建筑改造对照.html)

万象城的弧形裙楼、玻璃中庭参照[杰恩设计项目实景](https://www.jaid.cn/project/business/shopping/126.html?category=5)与[街景照片](https://www.sohu.com/a/519900139_121106842)，路口方位参考[万象城场地资料](https://www.hbscw.com/nd.jsp?id=137)。新百广场参照[国际在线](https://hebei.cri.cn/2021-12-19/5c43fa9c-825d-9380-ff3c-37374f7ce911.html)和[凤凰网河北](https://hebei.ifeng.com/c/8CEG7Vu592G)的照片。

建筑按米建模。以中山西路和中华大街交叉口为锚点，分别调整两座商场的位置和入口，在保留车道、过街线的基础上更新步行路线。万象城以[天华设计作品集](https://www.dcbbs.com/p-180171.html)中的四座约 140 米塔楼为参考，游戏中 C、D 座公寓各高 138 米，A、B 座写字楼各高 140 米，均从地面量至屋顶设备层顶部。新百主楼宽 72 米，进深 120 米，保留转角屏和玻璃电梯塔。

按成品 GLB 接地面计算，万象城裙楼约 29,342 平方米，新百主楼约 8,499 平方米，分别约为 OpenStreetMap 的[万象城](https://www.openstreetmap.org/way/593853526)和[新百广场](https://www.openstreetmap.org/way/953325327)主体轮廓面积的 94.9% 和 98.0%。新百主楼面积不含东翼和电梯塔。两个主体的最近距离约 94.8 米，地图轮廓估算约 100 米，均包含道路和楼前空间。实际过街距离单独按路缘计算。

[万象城四塔鸟瞰](tools/reference/stills/mixc_skyline.jpg)和四面外墙按[天华项目实景](https://www.thape.com/works/36)第 4 张航拍、百度地图卫星图和四周街景调整。楼座以 A、B、C、D 区分。A、B 座沿自强路分居东、西两端，D 座临黎明街，C 座在它的西南侧。单塔楼位、平面尺寸、高度分配、窗带层数、街宽和东侧退台均为估算。游戏的灯箱画面和店名采用原创设计。可在实景参考台查看 [北门](tools/reference/stills/mixc_north.jpg)、[东侧底商](tools/reference/stills/mixc_east.jpg)、[南门](tools/reference/stills/mixc_south.jpg)与[西立面](tools/reference/stills/mixc_west.jpg)的对照机位。

万象城广场布局参考[路口鸟瞰和现场照片](docs/REFERENCE_DESK.md#照片来源与许可)。开口 38 × 24 米、下沉 5.4 米、扶梯水平长度 12 米为游戏设计估值。单塔位置、照明、商铺、广场雕塑与周边楼群按方块画风调整。新百转角屏保留原画面，玻璃电梯塔冠仍是[已登记的高度例外](docs/BUILDING_SCALE.md)。
