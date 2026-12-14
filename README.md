# 万象纪元 · Age of Realms
## 探索与疆域 0.2.0 · 桌面试玩

![跨海探索，船队正向第二回合的终点航行](docs/screens/Voyage.jpg)

[主菜单](docs/screens/Menu.jpg) · [城市辖地](docs/screens/Territory.jpg) · [船只近景](docs/screens/Sail.jpg) · [第 62 回合](docs/screens/Town.jpg) · [测试记录](PROGRESS.md)

本仓库维护完整 Godot 工程。使用版本标签 `v0.1.0` 和 `v0.2.0` 可回到对应试玩版本。构建运行时、测试存档和编辑器缓存不纳入源码。

你带领澄湾盟的一支开拓队和一支探索队。以 60 回合为限，在陌生的河谷建立贸易城市，扩大人口和疆域，与最多三个电脑文明争夺积分。到期结算后可继续自由游玩。当前版本集中于建城、探索与扩张，尚无战斗和条约。

### 启动

- macOS 解压后双击 AgeOfRealms.app。试玩包为本地构建，未做开发者签名和公证。若系统限制运行，可在 Godot 4.5.1 标准版导入源码目录的 project.godot，按 F5 运行。
- Windows x64 完整解压，双击 Start-Windows.cmd，保留 Runtime 和 Realms.pck 的相对位置。包内含运行环境，无需联网。Windows 尚未实机验证。
- 正式导出模板未能下载，本次使用官方 Godot 运行环境加载 PCK。界面默认中文，主菜单右上角或游戏设置可切换英文。首次启动的着色器编译和地图生成需要等待。音乐和音效可在设置关闭。

### 第一局

1. 点击“新建游戏”，使用推荐种子 8135，点击“启程”。也可按种子旁的骰子随机生成。多大陆、标准尺寸、一个对手为默认配置。
2. 选中的开拓者可以按 B 沿河建城，第一项为粮仓。城市会自动分配周边地块。点击城市名称与“生产队列”，选择人口、生产或金币优先，增减队列。工坊可明显加速后续生产。每点剩余生产力可用 4 金币补足。
3. 用 Tab 选择探索队。右键已探索的地块下达跨回合指令，路线上的数字代表从本回合算起的停留回合。按 X 取消。浅海可登船，45 科技完成测绘后开放远洋。上下船各花 2 点，水面移动每格 1 点。沼泽和海面不能建城，山峰不可通行。
4. 人口到 2 便可训练开拓者。完工会消耗 1 人口，需留有可部署地块。新城与其他城市至少相距 4 格。点击城名选择城市，点击旗帜选择队伍，同格时可点击地块切换。
5. 分数来自城市、人口、建筑、科技、文化和国库。探索与扩张应同时推进。绿色和金色的粮食、生产力按城计算，顶部显示合计。文化和科技按阈值自动生效，点击左上可查看进度。下一回合会结束未执行的行动。

6. 选中城市按 L。点击本城辖地上的人形标记锁定市民，点边缘可购买地块。城心自带道路，每铺一格消耗 4 金币。沿连续自有道路每步花费 0.5 点。连接两座城市后每城每回合额外获得 1 生产和 2 金币。

![购买地块、铺路并锁定工作地后的曦港](docs/screens/Territory.jpg)

| 操作 | 输入 |
|---|---|
| 平移、缩放 | WASD、鼠标拖拽、滚轮或触控板 |
| 旋转、俯仰 | Q / E、R / F |
| 显示网格、资源 | G、V |
| 切换单位、待命 | Tab、空格 |
| 建城、回首都 | B、H |
| 辖地管理 | L |
| 右键下令、取消行军、已有路线时预览新路线 | 右键、X、按住 Shift 并悬停 |
| 结束回合 | Enter |
| 保存、选择存档 | F5、F9 |
| 设置或返回 | Esc |

0.1.0 存档在加载时升级，旧版无法回读新版存档。保留旧版本游玩时请单独备份旧档。每一回合自动保存，新建游戏会替换自动档，手动档独立保留。写入使用临时文件与上一个版本的备份。存档位于 Godot 的 user:// 目录，项目名为 Age of Realms。回到主菜单会保存当前局。

### 工程和验证

项目使用 Godot 4.5.1 标准版、Forward+、GDScript。模拟在 core，场景与着色器在 world，控制和绘图在 ui。用 Godot 命令行在源码根目录运行下列测试，按本地安装路径替换 godot。

```sh
godot --headless --import
godot --headless -s tests/geography.gd
godot --headless -s tests/rules.gd
godot --headless -s tests/march.gd
godot --headless -s tests/province.gd
godot --headless -s tests/migration.gd
godot --headless -s tests/miniatures.gd
godot --headless -s tests/terrain.gd
godot --headless -s tests/regression.gd
godot --headless -- --qa
mkdir -p ../work
godot -- --qa
```

图形测试在工程同级的 work/v2 目录输出实机帧，使用独立测试存档。请同时检查每个测试的 PASS 和脚本错误，Godot 断言失败未必返回非零退出码。地形测试打印生成耗时和节点数量。更多资料见 GAME_DESIGN.md、ROADMAP.md、PROGRESS.md 与 CREDITS.md。

### 打包

macOS 构建设置 GODOT_APP 为标准版 Godot.app 的绝对路径，执行 bash tools/package_macos.sh。Windows 先将 Windows 预设导出资源包到 build/Realms.pck，再执行 python3 tools/package_windows.py，传入官方 Windows x64 引擎压缩包与输出 ZIP 两个路径。打包脚本会校验官方引擎摘要。
