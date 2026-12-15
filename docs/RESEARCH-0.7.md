# 《文明 VI》如何让地图上的选择持续生效

《万象纪元》设计研究 · 2026 年 12 月 15 日 · 对照版本 0.6.0

## 研究范围与结论

以 PC 本体、《迭起兴衰》（Rise and Fall）和《风云变幻》（Gathering Storm）的单人标准规则为主。另核对新纪元季票的可选模式。各版本存在差异，例如科技胜利在资料片中延长了终段。本次核对手册、游戏百科、发行方实机截图、美术访谈与官方原声曲目表，并复查项目[上一轮四段视频的时间点记录](RESEARCH-0.6.md)。本轮未重新播放完整视频，也未直接操作商业游戏。以下是设计分析，未对每个领袖、补丁、模组、音乐混音算法或隐藏 AI 权重做逆向推定。

最能解释“下一回合”吸引力的是三种时间同时存在。眼前一步要保住收益或位置，数回合后的结果要在今天预留土地和资源，更远的目标还可能因其他文明抢先、转向或结盟而变化。最有价值的地图信息是**如果我现在改选，哪一项收益会改变、何时改变、谁还能干预**。

## 一、从开局推到终局

| 系统 | 玩家实际在权衡什么 | 在《万象纪元》0.6 中观察到的差距 |
|---|---|---|
| [视野与建城](https://news.xbox.com/en-us/2023/03/16/sid-meiers-civilization-6-first-50-turns/) | 在水源、起始产出、可防守位置和多走一回合间选择。侦察揭露资源、邻居和替代城址。已知但失去视野的地区只能提供旧情报。 | 已有首圈预测和地块记忆。探索带来的长期经济选择较少。 |
| [城市与人口](https://www.civilopedia.net/en-US/gathering-storm/concepts/cities_12/) | 粮食盈余推动增长，人口决定劳动力。住房抑制增长，宜居度影响发展。领土内的格子并不都有人工作。专门建筑还能提供专家职位。 | 已有锁定市民、住房与满意度。住房上限较硬，专业岗位和需求分配较简单。 |
| [用地与区域](https://www.civilopedia.net/en-US/gathering-storm/concepts/cities_10/) | 专业区域受人口和选址约束。靠山的科研、临河的商业和相邻建筑的协同让空地也有未来价值。城市中心、普通改良、区域建筑和全球竞建项目各有代价。 | 五类区域和六项奇观已有选址与竞建，区域内部建筑分支仍少。 |
| [改良与交通](https://downloads.2kgames.com/civilization/vi/manuals/eu/CIV_VI_25TH_ONLINE_MANUAL_ENG.pdf#page=114) | 建造者有限次数的劳动关系到改良和资源获取。商人通行可铺路，道路又改变其他单位可走的距离。 | 乡建已有工队和熟练度。现有铺路主要靠逐格投资，接通后奖励固定。 |
| [贸易期限](https://www.civilopedia.net/en-US/gathering-storm/concepts/trade_1/)与[贸易站](https://www.civilopedia.net/en-US/gathering-storm/concepts/trade_4/) | 有限容量决定谁获得支援。国内线帮助城市发展，国际线关联财富、关系与传播。商人往返占用时间，成功通商的节点还能支持更远的网络。 | 仓储交易和道路已存在，缺少可追踪的跨回合运送、合约占用和沿途反馈。 |
| [科技突破](https://www.civilopedia.net/en-US/gathering-storm/concepts/science_3/)与[市政启发](https://www.civilopedia.net/en-US/gathering-storm/concepts/culture_3/) | 科学和文化分别推动技术与制度，行动能使特定发现提早。临时调整研究顺序可能避免浪费一次机会。 | 两线各 24 项，行动触发见闻。许多节点仍是数值增长。 |
| [政府与政策](https://www.civilopedia.net/en-US/gathering-storm/concepts/govt_4/) | 政体决定可容纳的政策类别，通配位置保留弹性。建设、扩张和对外交往的优先级随阶段变化，临时换装有机会成本。 | 战役制度多为自动加成，主动调整内政的空间较少。 |
| [伟人](https://www.civilopedia.net/en-US/gathering-storm/concepts/greatpeople_2/)与[城邦](https://www.civilopedia.net/en-US/gathering-storm/concepts/citystates_5/) | 城市专业化积累不同人才点数，各方争夺有限人物。使者既有阶段收益，也会因另一方超越而丢失宗主地位。中立方任务提供短期目标。 | 还没有完整的独立政体、人物池和人物专有能力。可先尝试让中立商会持有一份公开且可失去的权益。 |
| [外交](https://www.civilopedia.net/en-US/gathering-storm/concepts/diplo_4/)与[同盟](https://www.civilopedia.net/en-US/gathering-storm/concepts/alliances_1/) | 交往、使节和贸易改变对他国的了解。结盟有类型和长期回报。领袖偏好以及彼此承诺使交易带有政治后果。 | 有接触、信任、开放边境、同盟、货物和会议。缺少反报价、情报层级和长期互惠项目。 |
| [地图行动](https://www.civilopedia.net/en-US/gathering-storm/concepts/movement_3/)与[晋升](https://www.civilopedia.net/en-US/gathering-storm/concepts/combat_8/) | 地形、占位、行动力、控制区和经验让先后次序有意义。预览需要展示可达区域、预计结果和仍有变数的部分。 | 已有跨回合路线与编队。单位职能、支援关系、地形互动和姿态演出仍有限。 |
| [宗教传播](https://www.civilopedia.net/en-US/gathering-storm/concepts/faith_6/)与[文化影响](https://www.civilopedia.net/en-US/gathering-storm/concepts/victory_4/) | 邻近城市长期施加宗教压力，主动行动可以打破平衡。文化产出和境外吸引力各有作用。作品、场所、通商和开放边境令城市影响越过国境。 | 传教与文化项目已有胜利判定，缺少逐城传播、作品收藏、跨国游客和对应的防守策略。 |
| [迭起兴衰](https://newsroom.2k.com/games/sid-meiers-civilization-vi-rise-and-fall) | 历史时刻影响下个时代。黄金与黑暗时代会改变忠诚压力和发展取向。总督有任命、调派和晋升，边境城市面临长期归属问题。 | 已有时代、美术变化和忠诚数值。缺少任职、迁移、城市独立和跨时代目标。 |
| [风云变幻](https://store.steampowered.com/app/947510/?l=english) | 灾害能破坏已有建设，部分灾后土地也能变肥沃。发电依赖资源，工程和可再生能源改变未来风险。议会决议、紧急事件与外交支持相互制约。 | 电力和周期性议会已接入。尚无完整气候、能源消耗、设施维修与多国提案流程。 |
| [新纪元季票](https://store.steampowered.com/app/1308090/Sid_Meiers_Civilization_VI_New_Frontier_Pass/) | 可选模式改变基础假设，例如科技顺序变化、特殊结社和资源垄断。组合模式会改变难度与平衡。 | 独立剧本可作为实验入口。老存档应保有原有决策条件。 |

### 终局也要留出反应时间

| 方向 | 参考游戏的判定逻辑 | 值得保留的设计原则 |
|---|---|---|
| 科技 | 本体有太空项目序列。[资料片远征](https://www.civilopedia.net/en-US/gathering-storm/wonders/project_launch_exoplanet_expedition/)还要等待航行，可用后续项目提速。 | 公开里程碑，使领先者仍需安排城市生产。 |
| 文化 | 境外游客总量需要超过任一其他文明的国内游客数。 | 比较动态对手，区分文化防守与吸引力。 |
| [统治](https://www.civilopedia.net/en-US/gathering-storm/concepts/victory_2/) | 同时掌控各文明的原始首都。 | 目标位置重要，失去首都也可争取其他胜利。 |
| [宗教](https://www.civilopedia.net/en-US/gathering-storm/concepts/victory_5/) | 创立的宗教在每个文明都成为多数城市的信仰。 | 逐国显示接近多数还差多少。 |
| [外交](https://www.civilopedia.net/en-US/gathering-storm/concepts/diplomatic_victory/) | 《风云变幻》通过议会等活动积累外交胜利点。 | 让资源、公开议题和其他阵营的投票互相制约。 |
| [分数](https://www.civilopedia.net/en-US/gathering-storm/concepts/victory_6/) | 有回合限制时，若未决出其他胜者，以累计表现比较。 | 结算保留当时的快照，继续游玩不改写结果。 |

## 二、画风、镜头与声音怎样帮助判断

1. **远景先看剪影。** [美术总监 Brian Busatti 访谈](https://store.steampowered.com/news/posts/?enddate=1468332188&feed=steam_community_announcements)强调单位外轮廓、区域色彩与领袖表情。地图拉远后，小窗、砖纹和衣褶会消失。一个明显的帆面、不同高度的塔顶和成组屋顶仍能表明功能。重复的小装饰需要为道路、河道和可点选对象留白。
2. **用地图材质区分信息可靠性。** [关于探索主题和迷雾的采访](https://wccftech.com/civilization-vi-interview-with-sarah-darney-and-brian-busatti/)说明旧航海图、罗盘与纸面的关联。当前可见、曾到过、完全未知是三种信息权限，失去视野后不应继续播放敌方动态。
3. **路线有空间，也有账目。** [2K 的贸易实机画面](https://newsroom.2k.com/resources/civilization-vi-leader-pass-screenshots-elizabeth-trade-routes)可见跨海虚线、城市条、候选收益和目标方信息。侧面清单便于比较，地图负责解释距离、方向和地形。选中某条线后须让其他信息退后。
4. **动作分层。** 地面流水和植被提供持续的小幅运动。单位移动和停靠解释指令状态。跨越数回合的大事可以给短暂特写，提供跳过和恢复原视角。领袖表演还涉及表情、视线、肢体和配音，静态肖像无法覆盖这些作用。
5. **配乐随历史展开。** [官方原声曲序](https://www.youtube.com/watch?v=eqJFVg05b8Q)、[资料片原声说明](https://www.youtube.com/watch?v=w0cGES2rcDE)和[作曲者选段](https://www.geoffknorr.com/navgtr-fyc)表明同一文明在不同时代有不同编排。可借鉴“保留可辨认的短旋律，逐步改变音色、节奏、织体和空间”的办法。这里没有断言原游戏使用了某一种实时混音技术。

## 三、为什么选择先做商路

在 0.6 的同一张地图上，城市铺路连通后每城稳定获得 1 生产、2 金币。铜和琥珀能在使馆即时交易。玩家难以从道路看出谁在运货、为何去那里、什么时候可以改变方向。研究和建城已经有地块选择，因此本轮把剩余缺口放在同一件玩家能亲手做完的事情上。

**一条可验证的体验。** 落城后能看见附近的独立集市。比较近岸和山路，把钱用在工队还是一张商约上。启程前看清运费、回款时点、货类和目的地。路上看见运输工具随地形变化。完成履约能影响后续关系与本城擅长的生产。更远的城市、外交变化和其他文明争取同一商会，应使第一次最优的选择不一定一直最优。

验收时对照策略预测与结算，检查在途读档、城市易主、中途撤回、未知地块、电脑同规则、领跑并列和老版本迁移。缩放和昼夜不应影响模拟。把尚未实现的功能单列在版本说明里，避免用路线图代替交付。
