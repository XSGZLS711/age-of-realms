extends "res://ui/hud.gd"

var works_page=0

func production():
	var c=game.cities[selected]
	var report=Districts.ledger(game,c)
	var w=1210.
	var h=784.
	draw_rect(Rect2(Vector2.ZERO,size),Color("#04111dc0"))
	hits.clear()
	var p=(size-Vector2(w,h))*.5+Vector2(0,13*exp(-21.*(time-layer_time)))
	var x=p.x
	var y=p.y
	plane(Rect2(x,y,w,h),Color("#0d2132"),GOLD,true)
	relief(Rect2(x+8,y+8,w-16,h-16),Color("#04121df4"))
	rose(Vector2(x+54,y+49),54)
	text_at(x+98,y+47,345,place(c)+tr2("   ·   市政厅","   ·   Council"),31,IVORY,0,true)
	var number=game.states[0].gold
	for i in 5:
		var at=Vector2(x+460+i*90,y+48)
		crest(at,19,SIGNS[i],TINTS[i])
		text_at(at.x+27,at.y,55,fmt(report.net[i]),19,TINTS[i])
	icon("gold",Vector2(x+979,y+48),24)
	text_at(x+1002,y+48,104,number,21,GOLD)
	button(Rect2(x+w-73,y+26,44,44),"close","","close",false,true,tr2("回到地图  Esc","Back to map  Esc"))
	divider(x+32,y+89,w-64)
	for offset in [387,808]:
		draw_line(Vector2(x+offset,y+112),Vector2(x+offset,y+h-33),Color("#5f553c"),1.)
		jewel(x+offset,y+112,3)
	city_ledger(c,x+32,y+114,report)
	if Wonders.enabled(game):
		button(Rect2(x+166,y+73,175,35),"gallery",tr2("世界奇观","Wonders"),"trophy",false,true,tr2("查看六座奇观并选择建造地点","Inspect six wonders and select a building site"),16)
	area_catalog(c,x+412,y+114)
	workshop(c,x+833,y+114,report.net[1])

func city_ledger(c,x,y,report):
	vignette(0,Rect2(x,y,330,167),.35)
	relief(Rect2(x,y+76,330,91),Color("#05141afe"))
	text_at(x+16,y+143,160,game.faction(c.owner)[lang],23,IVORY,0,true)
	text_at(x+181,y+144,133,tr2("人口  %d / %d","Pop.  %d / %d")%[c.pop,game.housing(c)],18,IVORY,2)
	var joy=report.joy
	var mood_tint=SEA if joy>=45 else Color("#ff8866")
	text_at(x,y+196,170,tr2("满意度   ","Morale   ")+str(joy),17,mood_tint)
	text_at(x+163,y+196,165,tr2("存粮  %d / %d","Food  %d / %d")%[c.food,game.growth(c)],17,TINTS[0],2)
	bar(x,y+214,147,joy*.01,mood_tint)
	bar(x+182,y+214,147,float(c.food)/game.growth(c),TINTS[0])
	hit(Rect2(x,y+178,329,56),"info",tr2("满意度不足 45 时，粮食与生产各减 2。达到 82 时，生产与文化各加 1。","Below 45 costs 2 food and work. At 82 gain 1 work and culture."))
	text_at(x,y+262,100,tr2("收支","Income"),21,GOLD,0,true)
	for j in 5: icon(SIGNS[j],Vector2(x+117+j*47,y+263),23,TINTS[j])
	rule(x,y+285,330)
	for i in 8:
		var at=y+305+i*32
		if i%2==0: draw_rect(Rect2(x,at-15,330,30),Color("#ffffff09"))
		var row=report.net if i==7 else report.rows[i]
		text_at(x+7,at,89,tr2("净产出","Total") if i==7 else Districts.ROWS[i][lang],16,GOLD if i==7 else MUTED)
		for j in 5:
			var hue=Color("#ff9471") if row[j]<0 else (TINTS[j] if i==7 else IVORY)
			center(x+117+j*47,at,46,fmt(row[j]) if row[j]!=0 else "–",16,hue if row[j] else Color("#526979"))
		if i==6: rule(x,y+513,330)
	button(Rect2(x,y+565,330,49),"focus",tr2("市民偏好   ·   ","Priority   ·   ")+game.FOCI[c.focus][lang],"labor",false,true,tr2("循环切换工作重点，保留已锁定的市民","Reassign workers without moving pinned citizens"))
	if game.saga:
		var energy=Game.Crown.supplies(game,c)
		plane(Rect2(x+9,y+10,314,32),SHADE,LINE)
		center(x+166,y+26,300,tr2("忠诚 %d    防御 %d    电力 %d / %d","Loyalty %d    Defense %d    Power %d / %d")%[c.loyalty,Game.Encounters.guard(game,c),energy[0],energy[1]],16,IVORY)
	hit(Rect2(x,y,330,167),"info",tr2("市民一行已扣除每人每回合 1 粮。住房不足会停止增长。","Labor includes one food per citizen. Housing limits growth."))

func area_catalog(c,x,y):
	text_at(x,y+13,234,tr2("规划城区","Districts"),24,GOLD,0,true)
	text_at(x+212,y+14,157,tr2("用地  %d / %d","Sites  %d / %d")%[Districts.used(c),Districts.capacity(c)],17,SEA,2)
	for j in 5:
		var k=j+7
		var sites=Districts.sites(game,c,k)
		var ok=not sites.is_empty()
		var r=Rect2(x,y+48+106*j,369,96)
		var hot=r.has_point(mouse) and ok
		var axis=Districts.AXIS[j]
		var tint=TINTS[axis]
		var key="district"+str(k)
		plane(r,Color("#0d1b26") if pressed==key else (TEAL if hot else Color("#182f40")),GOLD if hot else Color("#564e3a"))
		vignette(j+1,Rect2(x+4,r.position.y+4,104,88))
		if not ok: draw_rect(Rect2(x+4,r.position.y+4,104,88),Color("#0415226b"))
		var v=r.position.y
		var xx=x+123
		text_at(xx,v+23,148,game.job(c.owner,k)[lang],21,IVORY if ok else MUTED,0,true)
		icon("work",Vector2(x+316,v+22),18,LINE)
		text_at(x+330,v+22,34,game.COST[k],16,GOLD)
		var summary=Districts.RULE[j][lang]
		if lang==1 and k==Districts.PORT: summary="Shoals. Fish and trade add gold"
		if lang==1 and k==Districts.STAGE: summary="Culture by city or district. +18 morale"
		text_at(xx,v+50,234,summary,15,MUTED)
		var msg=tr2("%d 处可选   ·   地图选址","%d sites   ·   Choose a tile")%sites.size()
		if not ok:
			msg=tr2("需可用地块","No eligible plot")
			if c.built.has(k):
				var gains=Districts.output(game,c,k,c.areas[k])
				msg=tr2("已建成   ·   ","Built   ·   ")+fmt(gains[axis])
			elif c.queue.has(k): msg=tr2("已预留地块","Reserved")
			elif c.queue.size()>=5: msg=tr2("生产队列已满","Queue full")
			elif Districts.used(c)>=Districts.capacity(c): msg=tr2("需要更多人口","Grow to unlock sites")
			elif k==9: msg=tr2("需近岸浅海","Coastal shoals required")
		icon(SIGNS[axis],Vector2(xx+9,v+75),18,tint)
		text_at(xx+25,v+75,199,msg,15,tint if ok or c.built.has(k) else MUTED)
		if ok: icon("arrow",Vector2(x+344,v+74),20,GOLD)
		hit(r,key,Districts.RULE[j][lang]+"\n"+msg,ok)
	text_at(x,y+601,370,tr2("每增加两名市民可多建一个区域，最多五个。","Every two citizens add a site, up to five."),15,MUTED)

func workshop(c,x,y,rate):
	if game.saga:
		for i in 2: button(Rect2(x+99*i,y-4,94,36),"works"+str(i),[["基础","Basic"],["进阶","Special"]][i][lang],"",works_page==i,true,tr2("切换建造类别","Switch production catalog"),16)
	else: text_at(x,y+13,205,tr2("建筑与单位","Structures & units"),23,GOLD,0,true)
	text_at(x+207,y+15,134,tr2("产能   /   工期","Cost   /   Turns"),15,MUTED,2)
	for slot in 7:
		var k=slot if works_page==0 or not game.saga else Game.Crown.JOBS[slot]
		var ok=game.allowed(c,k)
		var r=Rect2(x,y+45+42*slot,345,37)
		var key="add"+str(k)
		var tip=PROJECTS[k][lang] if k<7 else Game.Crown.BENEFITS[slot][lang]
		if k==12 or k==13: tip+="\n"+Book.SUMMARY[game.states[c.owner].people][lang]
		var hot=ok and r.has_point(mouse)
		plane(r,TEAL if hot else (Color("#162f40") if ok else Color("#0a1a25")),GOLD if hot else Color("#38505b"))
		if pressed==key: draw_rect(r.grow(-2),Color("#0000004c"))
		var q=r.get_center().y
		var eta="%d / %d"%[game.COST[k],ceili(float(game.COST[k])/rate)] if rate>0 else "%d / –"%game.COST[k]
		if c.built.has(k): eta=tr2("已建成","Built")
		elif c.queue.has(k) and k not in [4,13]: eta=tr2("在队列中","Queued")
		elif k==5 and c.pop<2: tip=tr2("需要至少 2 人口","Requires at least two citizens")
		var names=["food","work","gold","tech","eye","flag","civic"] if k<7 else [Book.SEALS[game.states[c.owner].people],"gates","civic","work","sky","theater","town"]
		icon(names[slot],Vector2(x+21,q),20,GOLD if ok else MUTED)
		text_at(x+41,q,110,game.job(c.owner,k)[lang],17,IVORY if ok else MUTED)
		var info=[["粮 +2  住 +3","Food 2  Beds 3"],["生产 +3","Work +3"],["金币 +4","Gold +4"],["科技 +4","Science +4"],["移动 4","Moves 4"],["人口 −1","Pop. −1"],["文化 +3","Culture +3"]] if k<7 else [["文明特色","Unique"],["对抗","Contest"],["信仰 +3","Faith +3"],["电力 +5","Power +5"],["深空航标","Signal"],["文明大典","Canon"],["防御 +10","Def. +10"]]
		text_at(x+152,q,88,info[slot][lang],13,SEA if ok else MUTED)
		text_at(x+245,q,87,eta,15,GOLD if ok else MUTED,2)
		hit(r,key,tip,ok)
	text_at(x,y+364,205,tr2("建造顺序","Build queue"),22,GOLD,0,true)
	text_at(x+206,y+364,135,"%d  /  5"%c.queue.size(),16,SEA,2)
	if c.queue.is_empty(): text_at(x,y+413,341,tr2("空闲生产力每 2 点转化为 1 金币","Idle work converts to gold at 2 to 1."),16,MUTED)
	for i in c.queue.size():
		var k=c.queue[i]
		var v=y+389+i*36
		center(x+12,v+14,23,i+1,15,LINE)
		text_at(x+33,v+14,105,game.job(c.owner,k)[lang],16)
		var amount=str(c.work)+" / " if i==0 else ""
		text_at(x+141,v+14,78,amount+str(game.COST[k]),15,GOLD,2)
		if i==0: bar(x+31,v+27,180,float(c.work)/game.COST[k],GOLD)
		for j in 3:
			button(Rect2(x+229+j*40,v,33,29),["up","down","remove"][j]+str(i),"",["raise","lower","close"][j],false,[i>0,i<c.queue.size()-1,true][j],[["提前建造","Move earlier"],["延后建造","Move later"],["移除并保留产能，释放用地","Remove, retain work and free the plot"]][j][lang])
	var fee=game.price(c)
	if not c.queue.is_empty():
		if c.queue[0] in [16,17] or c.queue[0] in Wonders.IDS:
			center(x+173,y+598,342,tr2("世界计划只接受本城生产力","World projects require local work"),16,MUTED)
			return
		button(Rect2(x,y+576,345,44),"rush",tr2("立即完成   ·   %d 金币","Complete now   ·   %d gold")%fee,"gold",true,fee>0 and game.states[0].gold>=fee,tr2("每点剩余生产力消耗 4 金币","Pay 4 gold per missing work"))
	else:
		button(Rect2(x,y+576,345,44),"close",tr2("返回城市","Return to town"),"arrow",true)
