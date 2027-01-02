# 实景参考台

双击项目根目录的[启动实景参考台.command](../启动实景参考台.command)。也可以在项目根目录运行 `python3 tools/reference_desk.py`。使用 Python 3.9 及以上版本的标准库，无需安装第三方包、启动 Godot 或申请地图密钥。浏览器默认打开 http://127.0.0.1:8765/ ，端口被占用时以启动窗口为准。使用期间保留启动窗口，结束时按 Ctrl+C。

## 核对一个路口

1. 按 **1** 看新百全景。左边是 2026 年 4 月的实拍，右边是游戏。点击底部小图换成实拍夜景，游戏侧选「黄昏」，核对大屏边缘、幕墙开孔和路口照明。按 **6** 看万象城，按 **8** 核对路口两侧。按 **9** 循环浏览四塔鸟瞰及六个沿街机位。按 **W** 浏览湾里庙七个机位，按 **0** 复位照片。湾里庙暂用离线实拍和游戏画面对照，未绑定街景点。东面与南面缺少同角度的本机实拍，选「百度街景」可直接核对相应立面。
2. 拖动画面平移，滚轮缩放。点链条解除联动，分别对齐入口、檐口等参照物，再切换「滑动」或「叠加」。滑动时拖动中间分隔线，叠加时调底部透明度。解除联动后，左下角可选要调整的图层。按 **G** 开关构图线，**0** 复位，**F** 展开画面。
3. 按 **P**，在照片或游戏图上点击并输入标注。定位按原图宽高的百分比保存。切换照片或时段后，点右侧标注列表可以找回原图，修改或移除标注。核对清单和观察笔记按机位保存。底部黄点表示该机位已有记录。
4. 选择「百度街景」进入对应街道。拖动环视，点击路面箭头移动。点游戏小图或「同屏对照」可同时看游戏画面。在线地图由百度提供，加载速度、年份与覆盖范围取决于地图服务。网页加载受限时可点「独立打开」，或点击地标旁的地址，从百度地图的「全景」进入。
5. 要保留新的街景视角，在独立打开的百度地图中调整好位置，复制浏览器地址栏里的完整网址，再从街景下拉框选择「设置街景链接…」。支持含 `#panoid=` 的 `https://map.baidu.com/@…` 网页地址。工具仅记住选中的预设或手动保存的链接，不会读取百度页面内的漫游轨迹。照片标注只针对静态图片。
6. 点「参数」查看世界坐标、地标局部坐标和建筑资料，可复制原始机位 JSON。点「导出记录」下载全部机位的 Markdown，包含相机位置、街景链接、图源、清单、笔记和标注。导出文件不包含照片二进制数据。

游戏世界坐标和实景地图的坐标系彼此独立。13 个街景预设按路口和可见立面人工配对，多个游戏机位共用附近的街景点。照片与游戏可能有日期、相机高度、透视和遮挡差异，不能从叠图比例直接推算真实尺寸。建筑尺寸依据取自 `scale_reference`。实际模型的接地面积、高度及既有例外以[建筑比例检查](BUILDING_SCALE.md)为准。

## 资料库

- 选择「导入照片」、拖放或粘贴自己的 JPG、PNG、WebP 图片，单张上限 20 MiB。同一地标的各机位共享导入照片。点击文件名可保存原图或移除本机副本。有关联标注时先处理标注。
- 服务只监听本机回环地址。默认资料库为 `~/.pixel_china/reference/shijiazhuang.sqlite3`。备份时先关闭服务，再复制该文件。开发时可指定 `--storage <目录>`、`--port 0`（自动分配端口）和 `--no-open`。工具只读项目配置和截图，不读写 Godot 到访记录。
- 离线对照不向外部请求图片。只有打开地图、街景和来源链接时才会访问第三方网页。导入的照片、笔记与标注由本机服务保存。
- 同机位编辑冲突会提示保存失败。请先导出当前记录，确认其他窗口的内容后刷新。关闭窗口前等待「已保存至本机」。

## 更新项目数据

启动时读取 `data/city.json`、`data/landmarks/<id>.json`，按游戏注册顺序展开局部机位，城市全景按 `overview.after` 插在指定地标后，保持机位 8 不变。外景组排在普通机位与湾里庙机位之后。位置和方向按 `world/city_map.gd` 的 Y 轴旋转和原点变换计算。地图分享链接与照片配对单独维护在 [guide.json](../tools/reference/guide.json)，不会写入移动、交通或建筑数据。

新增机位时按地标 `views` 顺序同步维护 `sites.<id>.shots`，为新机位分配稳定的 `id`。保留旧 ID 可继续使用已有笔记。`stills` 中的键对应 `views/` 下不含扩展名的游戏截图，`photos` 为可选实拍图列表，`street` 选择街景预设。外景机位的名称和视角取自地标的 `exterior_views`，检查清单与街景预设写在 `sites.<id>.exteriors.<机位 ID>`，预览名为 `<地标 ID>_<机位 ID>`。变更目录或机位配置后重启服务。

参考台优先读取本机 `views/*.png`。没有完整截图时使用随工具提供的 35 张 JPEG 预览。需要更新时运行以下命令，第一条会在窗口中重新生成项目截图，第二条仅从现有截图打包预览。

```sh
godot --path . --resolution 2560x1440 -- --stills
godot --headless --path . --script res://tools/reference/preview.gd
python3 checks/test_reference_desk.py
```

## 照片来源与许可

实拍图来自 Wikimedia Commons。两座商场和路口实拍采用 [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) 许可。湾里庙的 5 张实拍由 E2568 以 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 发布。工具随附 Wikimedia 提供的 960 或 1,280 像素宽 JPEG 预览，保留原图内容。表中链接可查看原作、作者和拍摄信息。照片存放在 [tools/reference/photos](../tools/reference/photos)，不会导入 Godot。百度地图全景只在线打开，未随项目打包。

| 本机文件 | 拍摄日期 | 摄影 | 原作 |
| --- | --- | --- | --- |
| xinbai-day.jpg | 2026-04-12 | N509FZ | [Xinbai Plaza (20260412125733)](https://commons.wikimedia.org/wiki/File:Xinbai_Plaza_%2820260412125733%29.jpg) |
| xinbai-night.jpg | 2025-01-18 | Windmemories | [20250118 Xinbai Plaza](https://commons.wikimedia.org/wiki/File:20250118_Xinbai_Plaza.jpg) |
| mixc-night.jpg | 2025-01-18 | Windmemories | [20250118 Shijiazhuang MixC 01](https://commons.wikimedia.org/wiki/File:20250118_Shijiazhuang_MixC_01.jpg) |
| mixc-entrance.jpg | 2025-01-18 | Windmemories | [20250118 Shijiazhuang MixC 02](https://commons.wikimedia.org/wiki/File:20250118_Shijiazhuang_MixC_02.jpg) |
| mixc-day.jpg | 2026-04-12 | N509FZ | [Shijiazhuang MIXC (20260412125501)](https://commons.wikimedia.org/wiki/File:Shijiazhuang_MIXC_%2820260412125501%29.jpg) |
| junction.jpg | 2023-03-04 | Suginami | [石家庄新百广场十字路口鸟瞰](https://commons.wikimedia.org/wiki/File:石家庄新百广场十字路口鸟瞰.jpg) |
| wan-1.jpg | 2024-06-09 | E2568 · CC0 | [Wanlimiao Commercial Street 1](https://commons.wikimedia.org/wiki/File:Wanlimiao_Commercial_Street_1.jpg) |
| wan-2.jpg | 2024-06-09 | E2568 · CC0 | [Wanlimiao Commercial Street 2](https://commons.wikimedia.org/wiki/File:Wanlimiao_Commercial_Street_2.jpg) |
| wan-3.jpg | 2024-06-09 | E2568 · CC0 | [Wanlimiao Commercial Street 3](https://commons.wikimedia.org/wiki/File:Wanlimiao_Commercial_Street_3.jpg) |
| wan-4.jpg | 2024-06-09 | E2568 · CC0 | [Wanlimiao Commercial Street 4](https://commons.wikimedia.org/wiki/File:Wanlimiao_Commercial_Street_4.jpg) |
| wan-5.jpg | 2024-06-09 | E2568 · CC0 | [Wanlimiao Commercial Street 5](https://commons.wikimedia.org/wiki/File:Wanlimiao_Commercial_Street_5.jpg) |
