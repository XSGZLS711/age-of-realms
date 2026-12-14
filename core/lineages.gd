extends RefCounted
# Rows are stable content IDs. Faction ID and the participant's index are distinct.
const NAMES=[["澄湾盟","Tide League"],["赤岫庭","Red Peaks"],["岚木社","Silvan Court"],["金穗邦","Sunfields"],["星屿会","Astral Isles"],["白砾国","Pearl Dunes"],["晨霜庭","Frosthall"],["千桥议盟","Thousand Arches"]]
const LEADERS=[["伊珞","Ilo"],["穆罕","Muhan"],["阿斐","Afei"],["苏雅","Suya"],["兰因","Lanyin"],["泽罗","Zero"],["芙涅","Fune"],["林祝","Lin Zhu"]]
const CAPITALS=[["曦港","Dawnhaven"],["石冠","Craghold"],["青枝","Greenbough"],["穗川","Sheaford"],["望潮","Tideglass"],["银井","Silverwell"],["松雪","Snowpine"],["朱津","Vermilion"]]
const HOMES=[["潮市","Tide market"],["山院","Crag lodge"],["树庭","Canopy hall"],["种圃","Nursery"],["天台","Sky terrace"],["井市","Well bazaar"],["温室","Winter garden"],["礼堂","Assembly"]]
const COHORTS=[["引航队","Pilots"],["采岩队","Quarriers"],["巡林队","Wardens"],["播种团","Sowers"],["观星队","Stargazers"],["驼商","Camel train"],["雪橇队","Sled team"],["礼宾队","Envoys"]]
const STORIES=[
	["世代为归船燃灯的港湾人，把集市建在每条河流的尽头。","Keepers of the estuary lights, they raise markets at every river mouth."],
	["群峰中的铸造世家，在层层岩台上建立城邦。","Founders from the high passes built their courts on terraced cliffs."],
	["年轮记住誓言。林海里每一座树庭都藏着一部史诗。","Oaths live on in the rings of trees. Each grove preserves an epic."],
	["迁徙的人们留下麦种，下一季就有了家园。","Each caravan left seed behind, and a home by the next harvest."],
	["天文学家循群星远航，在暗礁上树起观测台。","Ocean astronomers follow the stars and build observatories on reefs."],
	["白石环绕泉眼。公平的水价曾让百座商队留下。","At wells circled by white stone, a fair water price drew a hundred caravans."],
	["漫长冬夜里，松脂灯照亮了北境的玻璃花园。","Resin lamps light the glass gardens through the long northern nights."],
	["每造一座桥，河岸两地便共享一个议席。","For every new bridge, both banks share a seat in the assembly."]]
const SUMMARY=[
	["每城金币 +1。潮市再加 4。引航队移动 +1。","Gold +1 per city, tide market +4. Pilots move +1."],
	["每城生产 +1。山院再加 3。采岩队对抗 +6。","Work +1 per city, lodge +3. Quarriers gain 6 strength."],
	["每城文化 +1。树庭再加 4。巡林队视野 +2。","Culture +1 per city, hall +4. Wardens see 2 further."],
	["每城粮食 +1。种圃再加 4。播种团每回合恢复 5。","Food +1 per city, nursery +4. Sowers recover 5 each turn."],
	["每城科技 +1。天台再加 4。观星队视野 +3。","Science +1 per city, terrace +4. Stargazers see 3 further."],
	["每城金币 +2。井市加 3 粮。驼商每回合获 3 金。","Gold +2 per city, bazaar +3 food. Camel trains earn 3 gold."],
	["每城生产 +1。温室加 2 粮和 1 信仰。雪橇队移动 +1。","Work +1 per city, garden +2 food and 1 faith. Sleds move +1."],
	["每城影响力 +1。礼堂加 2 文化。礼宾队每回合影响力 +1。","Influence +1 per city, hall +2 culture. Envoys add 1 influence."]]
const BASE=[[0,0,1,0,0],[0,1,0,0,0],[0,0,0,0,1],[1,0,0,0,0],[0,0,0,1,0],[0,0,2,0,0],[0,1,0,0,0],[0,0,0,0,0]]
const HOUSE=[[0,0,4,0,0],[0,3,0,0,0],[0,0,0,0,4],[4,0,0,0,0],[0,0,0,4,0],[3,0,0,0,0],[2,0,0,0,0],[0,0,0,0,2]]
const POLICY=[[0,1],[1,1],[0,2],[0,0],[2,1],[1,1],[0,2],[2,1]]
const GOAL=[4,2,1,3,0,1,3,4]
const SEALS=["sail","kiln","mill","food","sky","gold","eye","gates"]
const PIGMENTS=["#105371","#9e412c","#316441","#af742b","#46448d","#784378","#427995","#932644"]
const EDGES=["#89f6ea","#ff937c","#b6ea8b","#ffe381","#b1afff","#faa2ed","#ccefff","#ff779d"]

static func resolve(opt,side):
	var first=clampi(opt.get("nation",0),0,7)
	if side==0: return first
	# A stable, duplicate-free shuffle independent of the terrain generator.
	if not opt.get("saga",false): return side
	var order=range(8)
	order.erase(first)
	var r=RandomNumberGenerator.new()
	r.seed=opt.seed*97+53
	for i in range(6,0,-1):
		var j=r.randi_range(0,i)
		var v=order[i]
		order[i]=order[j]
		order[j]=v
	return order[side-1]
