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
		var can_tour=holder.owner==0 and known and game.visible[0][holder.areas[k]]
		if can_tour: button(Rect2(x+343,y+478,335,51),"wonder_tour",tr2("环视奇观","Take a tour"),"eye",true,true,tr2("环绕已建成的奇观，按 Esc 返回","Orbit this site. Esc to return."))
		button(Rect2(x,y+478,328 if can_tour else 678,51),"wonder_focus",tr2("定位奇观","Show on map") if known else tr2("尚未发现所在地","Location uncharted"),"map",known and not can_tour,known,tr2("将镜头移至已发现的奇观","Focus on an explored wonder"))
	elif req[0]>=0 and req[1] not in game.states[0].tracks[req[0]].done:
		var tr=game.states[0].tracks[req[0]]
		var ready=not tr.queue.is_empty() and tr.queue[-1]==req[1]
		button(Rect2(x,y+478,678,51),"wonder_tech",(tr2("已优先规划  ","Priority set  ") if ready else tr2("优先研究  ","Prioritize  "))+requirement(k),SIGNS[3+req[0]],false,not ready,tr2("改选目标并保留既有研究点数","Change research goal and keep existing progress"))
	else:
		var ok=not c.is_empty() and not Districts.sites(game,c,k).is_empty()
		button(Rect2(x,y+478,678,51),"district"+str(k),tr2("在地图上选址","Choose a site") if ok else work_status(c,k),"claim",ok,ok,tr2("比较施工和建成后的实际收益","Preview the impact of construction and completion"))
	divider(p.x,y+552,1080)
	center(p.x+540,y+582,1070,tr2("每座奇观全世界仅一座，每城限一项。禁止金币加速。竞建落选会释放地块，已投入的生产力留在本城。","One copy worldwide, one per city. No gold rush. Losing the race frees your plot and keeps the work."),16,GOLD)

# Rebuild the economic rows on commands, not on redraw. Only show our own towns.
var ledger_page=0
var ledger_sort=0
var ledger_rows=[]
var ledger_totals=[]
var residents=0
var not_working=0
var idle_gold=0

func census():
	ledger_rows.clear()
	ledger_totals=[0,0,0,0,0]
	residents=0
	not_working=0
	idle_gold=0
	for c in game.cities.values():
		if c.owner!=0: continue
		var book=Districts.ledger(game,c)
		var cap=game.housing(c)
		var energy=Game.Crown.supplies(game,c) if game.saga else [0,0]
		var idle=c.queue.is_empty()
		var shortage=energy[0]<energy[1]
		var priority=16*int(idle)+8*int(shortage)+4*int(book.joy<45)+2*int(book.net[0]<=0)+int(c.pop>=cap)
		var turns=0 if idle else maxi(1,ceili(float(Game.COST[c.queue[0]]-c.work)/book.net[1]))
		var growth=0
		if c.pop<cap and book.net[0]>0:
			growth=maxi(1,ceili(float(game.growth(c)-c.food)/book.net[0]))
		ledger_rows.append({"id":c.id,"v":book.net,"joy":book.joy,"cap":cap,"energy":energy,"shortage":shortage,
			"idle":idle,"turns":turns,"growth":growth,"rank":[priority,book.net[1],c.pop][ledger_sort]})
		residents+=c.pop
		not_working+=int(idle)
		if idle: idle_gold+=book.net[1]/2
		for j in 5: ledger_totals[j]+=book.net[j]
	ledger_rows.sort_custom(func(a,b): return a.rank>b.rank if a.rank!=b.rank else a.id<b.id)
	ledger_page=clampi(ledger_page,0,maxi(0,(ledger_rows.size()-1)/5))

func city_book():
	var n=ledger_rows.size()
	var span=mini(5,n)*80
	var p=dialog(tr2("城市总览","City overview"),1220,341+span)
	var x=p.x
	var y=p.y
	icon("town",Vector2(x+14,y-62),28)
	text_at(x+41,y-62,292,tr2("%d 座城市     %d 人口","%d cities     %d residents")%[n,residents],20,GOLD,0,true)
	text_at(x+826,y-62,236,tr2("%d 城待安排生产","%d idle")%not_working,18,GOLD if not_working else SEA,2)
	for j in 3:
		var kind=[["待办优先","Priority"],["生产力","Industry"],["人口","Population"]][j][lang]
		button(Rect2(x+j*131,y,123,38),"townSort"+str(j),kind,"",j==ledger_sort,true,tr2("按此项降序排列","Order by this column"),17)
	text_at(x+463,y+19,134,tr2("每回合合计","City totals"),17,MUTED,2)
	for j in 5:
		icon(SIGNS[j],Vector2(x+632+j*104,y+19),24,TINTS[j])
		text_at(x+652+j*104,y+19,68,fmt(ledger_totals[j]),19,IVORY)
	var yy=y+81
	for h in [[13,148,"城市 / 连接","Town / link"],[187,126,"人口 / 增长","Growth"],[329,105,"民意 / 电力","Morale / grid"],[727,186,"项目 / 预计工期","Project / ETA"],[925,108,"市民偏好","Focus"],[1048,90,"队列","Queue"]]:
		center(x+h[0]+h[1]*.5,y+61,h[1],h[2+lang],16,MUTED)
	for j in 5: icon(SIGNS[j],Vector2(x+470+j*54,y+61),21,TINTS[j])
	for row in mini(5,n-5*ledger_page):
		var a=ledger_rows[row+ledger_page*5]
		var c=game.cities[a.id]
		var t=yy+row*80
		var id=str(c.id)
		var r=Rect2(x,t,1140,74)
		var name_box=Rect2(x,t,176,74)
		var pointing=name_box.has_point(mouse)
		plane(r,Color("#153548") if c.id==selected else Color("#10283b"),LINE if c.id==selected else Color("#345262"))
		if pointing: draw_rect(name_box.grow(-2),TEAL)
		var capital=c.id==game.states[0].capital
		crest(Vector2(x+29,t+36),18,"town" if capital else "map",GOLD if capital or pointing else SEA)
		text_at(x+56,t+24,116,place(c),20,IVORY,0,true)
		var link=game.linked.has(c.id)
		text_at(x+56,t+50,112,tr2("首都","Capital") if capital else (tr2("已连接","Connected") if link else tr2("未连接","Unlinked")),15,GOLD if capital else (SEA if link else MUTED))
		hit(name_box,"townPick"+id,tr2("在地图上定位   ","Locate   ")+place(c))
		center(x+249,t+23,126,"%d / %d"%[c.pop,a.cap],18,IVORY)
		var growing=c.pop<a.cap
		var label=tr2("住房已满","At capacity") if not growing else (tr2("%d 回合后增长","Grow in %d")%a.growth if a.growth else tr2("粮食不足","No surplus"))
		center(x+249,t+49,137,label,15,SEA if a.growth else GOLD)
		hit(Rect2(x+182,t,134,74),"info",tr2("存粮 %d / %d，按当前净粮食估算","Stored food %d / %d at the current rate")%[c.food,game.growth(c)])
		center(x+381,t+23,98,str(a.joy),18,IVORY if a.joy>=45 else TINTS[1])
		center(x+381,t+49,99,"%d / %d"%a.energy if game.saga else "–",16,TINTS[1] if a.shortage else SEA)
		hit(Rect2(x+326,t,109,74),"info",tr2("满意度低于 45 将减产。下方为电力供应 / 需求。","Morale below 45 reduces output. Power shown as supply / need."))
		for j in 5: center(x+470+j*54,t+36,51,fmt(a.v[j]) if a.v[j] else "–",18,TINTS[j] if a.v[j]>0 else (Color("#ff9989") if a.v[j]<0 else MUTED))
		if a.idle:
			center(x+818,t+35,181,tr2("待安排生产","Choose a project"),18,GOLD, true)
		else:
			var k=c.queue[0]
			text_at(x+727,t+21,177,game.job(0,k)[lang],17,IVORY)
			bar(x+727,t+47,92,float(c.work)/Game.COST[k],TINTS[1])
			var stalled=(a.shortage and k==16) or (c.pop<2 and k==5) or (k in [4,5,13] and c.work>=Game.COST[k])
			text_at(x+821,t+49,84,tr2("待解锁","Blocked") if stalled else tr2("%d 回合","%d T")%a.turns,15,GOLD if stalled else MUTED,2)
			hit(Rect2(x+725,t,185,74),"info",tr2("生产 %d / %d   ·   队列 %d / 5","Work %d / %d   ·   Queue %d / 5")%[c.work,Game.COST[k],c.queue.size()])
		button(Rect2(x+922,t+15,111,44),"townFocus"+id,Game.FOCI[c.focus][lang],"",false,not game.frozen(),tr2("切换市民偏好，保留锁定地块","Cycle citizen focus. Locked tiles stay assigned."),16)
		button(Rect2(x+1045,t+15,84,44),"townWork"+id,tr2("安排","Open") if a.idle else tr2("查看","Edit"),"",a.idle,true,tr2("打开市政厅   ","Council   ")+place(c),17)
	divider(x,y+span+97,1139)
	icon("gold",Vector2(x+12,y+span+126),21,GOLD)
	var army=inc[2]-ledger_totals[2]-idle_gold
	text_at(x+34,y+span+126,806,tr2("国库每回合 %s     城市 %s    ·    闲置转金 %s    ·    队伍收支 %s","Treasury %s / turn     Cities %s    ·    Idle work %s    ·    Parties %s")%[fmt(inc[2]),fmt(ledger_totals[2]),fmt(idle_gold),fmt(army)],18,GOLD)
	hit(Rect2(x,y+span+107,820,36),"info",tr2("队列空闲的城市将一半生产力转为金币，向下取整。","Idle cities convert half of their work to gold, rounded down."))
	text_at(x,y+span+164,798,tr2("点击城名定位。市民偏好可直接切换，预计工期按当前生产力计算。","Click a town to locate it. Change focus here. ETAs use current production."),16,MUTED)
	var pages=maxi(1,ceili(n/5.))
	button(Rect2(x+872,y+span+125,78,42),"townPrev",tr2("上页","Prev"),"",false,ledger_page>0)
	center(x+1005,y+span+146,92,"%d / %d"%[ledger_page+1,pages],18,GOLD)
	button(Rect2(x+1062,y+span+125,78,42),"townNext",tr2("下页","Next"),"",false,ledger_page+1<pages)
