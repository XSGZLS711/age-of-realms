# 万象纪元 · 内容与依赖

0.8.0 的商路账本、路径指示与铺路规则由本项目实现。docs/screens/Passage.jpg 来自本版原生实机测试。演示片以该版本输出的九段画面剪辑，音频为本项目已有的三个原创声部与两个提示音另行混合。研究资料只用于分析，未导入其他游戏的音画资产。

0.7.0 的码头、集市、篷车、马匹和货船由 world/exchanges.gd 与 world/merchant_fleet.gd 构造和驱动。新增实机帧由 tests/windward.gd 采集。原创曲《万里商帆》与启程、回港短句由 tools/windward_score.py 合成。脚本使用 Python、NumPy 和 sndfile-convert 导出 24 kHz 立体声 Ogg Vorbis。三个同步声部各 72 秒，无外部录音采样。游戏使用 Godot 的 AudioStreamSynchronized 按时代和商约状态调整音量。

本次试玩使用的菜单画作《曦港晨光》由 OpenAI 图像生成工具根据原创描述生成，存放在 assets/art/dawn.png。未提取其他游戏的任何资源。地形、海岸、纸图、植被、篷车、人物、船体、曲面帆、田畦、桥梁和建筑使用本项目编写的 GDScript 与着色器实时生成。罗盘为原创 SVG，其他图标由 tools/icons.py 输出。两首约 32 秒的循环主题及七种短提示由 tools/score.py 合成，另有四条 9 秒循环环境声，由 tools/soundscape.py 使用带限噪声、谐波和滑音合成海浪、溪流、树丛鸟鸣和市集。没有外部采样。中文和西文字体由操作系统提供，没有随包分发字体文件。

0.3.0 的八幅局内场景与人物画作来自项目专用的 OpenAI 原创图像生成，保存在 assets/art/estuary.png。草地、砂岩、黄草与海图纹理使用同样方式生成的 assets/art/swatch.png。引擎在运行时采样分区，未将任何画作充作可移动场景。建筑轮廓、拱廊、层叠穹顶、水轮、活动星仪、灯塔、炉场、环形看台和驮兽均在 world/landmarks.gd 中以程序化网格生成。docs/screens 中的图片是本版本 Apple M4 上的真实游戏帧，由 tests/play.gd 直接从 Godot 视口保存。

0.4.0 的八位原创领袖来自为本项目生成的 OpenAI 画作，由 Godot 分切并压缩为 assets/art/envoy0.webp 至 envoy7.webp。城市轮廓、屋面、现代街区、窗灯、城墙、行人和编队继续以项目代码构建。ui/ensemble.gd 实时合成八组随时代切换的短伴奏，叠加在原有的航行主题上。各段均未引用外部录音。

0.4.1 验收包中的截图来自 tests/live.gd 在 Apple M4 上运行的战役。

运行时采用 [Godot Engine 4.5.1 标准版](https://github.com/godotengine/godot-builds/releases/tag/4.5.1-stable)，按 MIT 许可使用。随附 GODOT-LICENSES.txt 为该运行时提供的版权声明及第三方组件通知。正式发行前仍需完成资产来源、命名、平台分发和签名审核。

| 官方文件 | 已比对的 SHA-256 |
|---|---|
| Godot_v4.5.1-stable_macos.universal.zip | 65c27959d02aaacfc131ec7ecb90179ba8045200cb02982bf2be96d117010b8a |
| Godot_v4.5.1-stable_win64.exe.zip | defccc78669e644861b4247626b01ae362cd9f23975edf19c8bfd2eb1f6a1783 |

试玩包通过标准版引擎加载编译后的 PCK。macOS 包在复制引擎并比对可执行文件后，仅对输出副本重新进行本地临时签名。Windows 运行文件保留官方包原始内容。纯源码构建不需要生成图标和音乐，重建音频时需 Python 与 NumPy。未附带第三方游戏资产或字体。

## 潮起万城 0.5.0

六座奇观的轮廓、穹顶、塔楼、拱券、庭院和引水渠由本项目的 world/greatworks.gd 以程序化几何生成。图鉴与城市现场共用建筑几何。奇观短句为本项目原创，六组落成钟声由 ui/chimes.gd 合成。图鉴、城市总览与产出层沿用项目自绘图标和字体回退。此版本未新增第三方美术或采样音频。


## 沃野行记 0.6.0

地方工程、作物、田垄、果木、施工架、篷布、渔浮、风轮与吊架由 world/countryside.gd 生成。船身、屋顶、灯笼和石材复用本项目的工艺模块。地表、树冠和潮线使用项目着色器。演示短片使用本项目实际三维视口输出。外部玩法资料和演示仅供研究，未导入其图片、模型、文字、图标、音乐或视频。
