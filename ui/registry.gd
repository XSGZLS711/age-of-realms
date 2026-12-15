extends "res://ui/panels.gd"

func requirement(k):
	var req=Wonders.NEED[k-19]
	if req[0]<0: return tr2("开局可建","Available at start")
	return Game.Paths.BRANCHES[req[0]][req[1]][lang]

func work_status(c,k):
	var holder=Wonders.winner(game,k)
	if not holder.is_empty():
		if holder.owner==0 or holder.owner in game.states[0].contacts:
			return game.faction(holder.owner)[lang]+tr2("  ·  已落成","  ·  Built")
		return tr2("未知文明已建成","Built in an unmet realm")
	var req=Wonders.NEED[k-19]
	if req[0]>=0 and req[1] not in game.states[0].tracks[req[0]].done:
		return tr2("尚需研究  ","Requires  ")+requirement(k)
	for city in game.cities.values():
		if city.owner==0 and k in city.queue: return place(city)+tr2("  ·  已立项","  ·  Queued")
	if c.is_empty(): return tr2("选择一座城市以动工","Choose a city first")
	if Wonders.has_site(c): return tr2("本城已有奇观项目","Wonder slot occupied")
	if c.queue.size()>=5: return tr2("生产队列已满","Build queue full")
	var count=Districts.sites(game,c,k).size()
	if not count: return tr2("本城暂无可用选址","No available sites")
	return tr2("%d 处可选地块","%d eligible sites")%count

func wonder_book():
	var c=game.cities.get(selected,{}) if museum_from_city else {}
	var p=dialog(tr2("世界奇观","Wonders of the world"),1160,746,false)
	var x=p.x
	var y=p.y
	button(Rect2(x+912,y-87,165,42),"wonder_back",tr2("返回市政厅","Council") if not c.is_empty() else tr2("返回地图","Back"),"close",false,true,"Esc",17)
	var location=place(c) if not c.is_empty() else game.faction(0)[lang]
	icon("town",Vector2(x+15,y-63),26,GOLD)
	text_at(x+39,y-63,228,location,23,IVORY,0,true)
	var k=monument
	var i=k-19
	for j in 6:
		var id=j+19
		var r=Rect2(x,y+j*89,374,80)
		var hot=r.has_point(mouse)
		var name=game.LABELS[id][lang]
		var status=work_status(c,id)
		var col=TINTS[Wonders.AXIS[j]]
		plane(r,Color("#1a4953") if k==id else (TEAL if hot else Color("#10283b")),GOLD if k==id or hot else Color("#435660"))
		var center_p=r.position+Vector2(41,40)
		crest(center_p,24,Wonders.SIGNS[j],col)
		text_at(x+81,center_p.y-13,202,name,22,IVORY,0,true)
		text_at(x+81,center_p.y+14,266,status,16,SEA if k==id else MUTED)
		icon("work",Vector2(x+302,center_p.y-13),17,LINE)
		text_at(x+316,center_p.y-13,48,Game.COST[id],16,GOLD)
		if k==id: jewel(x+374,center_p.y,6)
		hit(r,"exhibit"+str(id),Wonders.NOTES[j][lang])
	x+=402
	exhibit(Rect2(x,y,678,329))
	if studio:
		button(Rect2(x+525,y+276,138,38),"spin",tr2("暂停旋转","Pause") if studio.spinning else tr2("继续旋转","Rotate"),"load",false,true,tr2("切换模型旋转","Toggle turntable"),15)
	text_at(x+20,y+27,249,requirement(k),17,GOLD)
	var col=TINTS[Wonders.AXIS[i]]
	icon(Wonders.SIGNS[i],Vector2(x+17,y+369),30,col)
	text_at(x+47,y+368,360,game.LABELS[k][lang],29,IVORY,0,true)
	text_at(x+357,y+368,321,work_status(c,k),17,SEA,2)
	text_at(x,y+410,678,Wonders.NOTES[i][lang],18,col)
	text_at(x,y+443,678,Wonders.RULES[i][lang],17,MUTED)
	var holder=Wonders.winner(game,k)
	var req=Wonders.NEED[i]
	if not holder.is_empty():
		var known=game.memory[0].area[holder.areas[k]]==k
		button(Rect2(x,y+478,678,51),"wonder_focus",tr2("定位奇观","Show on map") if known else tr2("尚未发现所在地","Location uncharted"),"map",known,known,tr2("将镜头移至已发现的奇观","Focus on an explored wonder"))
	elif req[0]>=0 and req[1] not in game.states[0].tracks[req[0]].done:
		var tr=game.states[0].tracks[req[0]]
		var ready=not tr.queue.is_empty() and tr.queue[-1]==req[1]
		button(Rect2(x,y+478,678,51),"wonder_tech",(tr2("已优先规划  ","Priority set  ") if ready else tr2("优先研究  ","Prioritize  "))+requirement(k),SIGNS[3+req[0]],false,not ready,tr2("改选目标并保留既有研究点数","Change research goal and keep existing progress"))
	else:
		var ok=not c.is_empty() and not Districts.sites(game,c,k).is_empty()
		button(Rect2(x,y+478,678,51),"district"+str(k),tr2("在地图上选址","Choose a site") if ok else work_status(c,k),"claim",ok,ok,tr2("比较施工和建成后的实际收益","Preview the impact of construction and completion"))
	divider(p.x,y+552,1080)
	center(p.x+540,y+582,1070,tr2("每座奇观全世界仅一座，每城限一项。禁止金币加速。竞建落选会释放地块，已投入的生产力留在本城。","One copy worldwide, one per city. No gold rush. Losing the race frees your plot and keeps the work."),16,GOLD)
