extends "res://ui/routes.gd"

func on_map():
	var a=game.a
	var camera=stage.cam
	var occupied=[]
	borders()
	if game.fields: field_effect()
	if managing: land_symbols()
	elif show_yields: draw_survey()
	if resources and not managing:
		for i in a.n:
			if not a.goods[i] or not game.seen[0][i]: continue
			var p=camera.unproject_position(stage.land.anchor(i))+Vector2(0,13)
			if not Rect2(Vector2.ZERO,size).has_point(p): continue
			var item=a.goods[i]
			draw_circle(p,15,Color("#0a2335e6"),true,-1,true)
			draw_arc(p,15,0.,TAU,30,GOLD,1.2,true)
			icon(["","food","copper","amber","fish"][item],p,20,[GOLD,GOLD,Color("#ff9c72"),Color("#f3bc6a"),SEA][item])
	if not moving:
		for i in trails:
			if i==game.units[selected].p: continue
			var pts=hexagon(i,.971)
			var rim=Color("#a8f6edb7")
			var mid=camera.unproject_position(stage.land.anchor(i))
			for k in 6:
				var neighbor=a.closest(a.pos[i]+Vector2.from_angle((k+1)*PI/3.)*a.DX)
				var edge=pts.slice(4*k,4*k+5)
				draw_polyline(edge,Color("#14797a78"),2.,true)
				if not trails.has(neighbor):
					draw_polyline(edge,Color("#083f5580"),5.,true)
					draw_polyline(edge,rim,2.4,true)
			draw_circle(mid,3.2,Color("#083b47af"))
			draw_circle(mid,1.9,Color("#adfff6f7"))
		if hover>=0 and overlays=="":
			marque(hover,IVORY,1.7)
		if game.units.has(selected): route_marks(game.units[selected])
		if game.units.has(selected): marque(tile,Color("#ffe38b"),2.6,.89)
		elif game.cities.has(selected): pass
		elif tile>=0: marque(tile,GOLD)
	if managing: return
	for c in game.cities.values():
		if game.memory[0].pop[c.p]<1: continue
		var live=game.visible[0][c.p]
		var pos=camera.unproject_position(stage.land.anchor(c.p)+Vector3.UP*1.17)
		var w=158 if lang else 125
		var r=Rect2(pos.x-w*.5,pos.y-33,w,34)
		if not Rect2(Vector2.ZERO,size).intersects(r): continue
		if r.position.x<260 and r.position.y<(380 if game.saga else 227) and r.end.y>64:
			if r.end.x<189: continue
			r.position.x=268.
		elif r.end.x>size.x-266 and r.position.y<250 and r.end.y>64:
			r.position.y=252.
		for zone in occupied:
			if zone.intersects(r): r.position.y=zone.position.y-38
		occupied.append(r)
		pos.y=r.end.y-1
		plane(r,sigil(c.owner) if live else SHADE,GOLD if live else MUTED)
		icon("town",r.position+Vector2(19,16),22)
		text_at(r.position.x+37,pos.y-17,w-65,place(c),17)
		center(r.end.x-16,pos.y-17,22,game.memory[0].pop[c.p],16,GOLD)
		if live and c.owner==0 and c.queue.size(): bar(r.position.x+6,r.end.y-3,w-12,float(c.work)/game.COST[c.queue[0]],GOLD)
		hit(r,"obj"+str(c.id),game.faction(game.memory[0].flag[c.p]-1)[lang]+" · "+place(c)+(tr2("   耐久 ","   Health ")+str(c.hp) if live and game.saga else ""),c.owner==0 or (live and game.saga))

	for u in game.units.values():
		if not game.visible[0][u.p]: continue
		var p=camera.unproject_position(stage.models.party_nodes[u.id].position+Vector3.UP*.75)-Vector2(0,22)
		for zone in occupied:
			if zone.grow(23).has_point(p): p.y=zone.end.y+26
		occupied.append(Rect2(p-Vector2(21,21),Vector2(42,42)))
		var s=23 if selected==u.id else 19
		if a.biome[u.p]<=a.REEF: p.y-=maxf(20.,size.y*.28/stage.cam.size)
		draw_circle(p+Vector2(0,2),s+2,Color("#0c1b28aa"),true,-1,true)
		draw_circle(p,s,sigil(u.owner) if u.ap>0 and not u.wait else SHADE,true,-1,true)
		draw_arc(p,s,0.,TAU,44,IVORY if u.id==selected else GOLD,2.,true)
		if selected==u.id: draw_arc(p,s+5.+sin(time*3.),0.,TAU,44,GOLD,1.,true)
		icon("sail" if a.biome[u.p]<=a.REEF else ("flag" if u.k==5 else ("gates" if u.k==13 else "eye")),p,25,IVORY)
		hit(Rect2(p-Vector2.ONE*s,Vector2.ONE*2*s),"obj"+str(u.id),game.faction(u.owner)[lang]+" · "+game.job(u.owner,u.k)[lang]+("   "+str(u.hp)+"/100" if game.saga else ""),u.owner==0 or game.saga)

func minimap():
	mini=Rect2(33,size.y-164,231,132)
	plane(mini.grow(10),NAVY,LINE,true)
	var dim=PAPER.get_size()*.5
	draw_texture_rect_region(PAPER,mini,Rect2(dim+Vector2(6,6),dim-Vector2(12,12)),Color("#c2b7ad"))
	draw_texture_rect(map_image,mini,false)
	for j in range(1,8):
		var pos=mini.position+Vector2(mini.size.x*j/8.,0)
		draw_line(pos,pos+Vector2(0,mini.size.y),Color("#37241144"),.86,true)
	for j in range(1,5): rule(mini.position.x,mini.position.y+j*mini.size.y/5.,mini.size.x,Color("#37241142"))
	draw_rect(mini,Color("#604729"),false,1.5)
	rose(mini.position+mini.size-Vector2(21,21),35)
	var a=game.a
	for c in game.cities.values()+game.units.values():
		if not game.visible[0][c.p] and not (c.has("pop") and game.memory[0].pop[c.p]): continue
		var p=mini.position+mini.size*Vector2(float(c.p%a.w)/a.w,float(c.p/a.w)/a.h)
		draw_circle(p,3.4,IVORY if c.owner==0 else Color.ORANGE_RED)
	var p=mini.position+mini.size*Vector2(stage.focus.x/(a.w*a.DX),stage.focus.z/(a.h*1.5))
	var half=mini.size*Vector2(stage.cam.size*size.x/size.y/(a.w*a.DX),stage.cam.size/(a.h*1.5*sin(deg_to_rad(stage.tilt))))*.5
	var box=PackedVector2Array()
	for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
		box.append(p+(v*half).rotated(-stage.rot))
	draw_polyline(box,IVORY,1.25,true)
	hit(mini,"jump",tr2("点击小地图移动镜头","Click to move camera"))
	var keys=["grid","home","rotate","resources","yields","dusk"]
	var signs=["grid","town","load","amber","food","light"]
	var active=[stage.grid,false,false,resources,show_yields,stage.night]
	var tips=[["六角网格  G","Hex grid  G"],["回到首都  H","Capital  H"],["旋转镜头  Q / E","Rotate  Q / E"],["地块资源  V","Resources  V"],["显示地块产出，远景显示主产出  Y","Tile yields. Dominant yield at distance  Y"],["晨昏切换  N","Day or night  N"]]
	for j in 6:
		var ok=not (managing and j in [3,4])
		button(Rect2(24+j*43,mini.position.y-62,39,40),keys[j],"",signs[j],active[j] and ok,ok,tips[j][lang])

func banner():
	draw_rect(Rect2(0,0,size.x,63),Color("#102739"))
	relief(Rect2(0,0,size.x,62),Color("#07101eda"))
	rule(0,59,size.x,Color("#82653a"))
	rule(0,62,size.x,GOLD)
	rose(Vector2(39,31),45)
	text_at(72,31,122,game.faction(0)[lang],23,GOLD,0,true)
	var s=game.states[0]
	var titles=[["净粮食","Net food"],["生产力","Production"],["金币","Gold"],["科技","Science"],["文化","Culture"]]
	var amounts=["","",str(s.gold),str(s.science),str(s.culture)]
	for i in 5:
		var x=[221,338,455,619,769][i]
		crest(Vector2(x,31),20,SIGNS[i],TINTS[i])
		text_at(x+26,31,([83,83,128,112,106][i]-11),(amounts[i]+"  "+fmt(inc[i])).strip_edges(),20,IVORY)
		hit(Rect2(x-18,4,115,52),"info",titles[i][lang]+"  "+fmt(inc[i])+tr2(" / 回合"," per turn"))
	var year=4000-40*(game.turn-1)
	if game.saga:
		var ages=[4000,700,-550,-1450,-1780,-1910,-1990,-2050,-2400]
		var focus=s.tracks[0] if s.tracks[0].done.size()>=s.tracks[1].done.size() else s.tracks[1]
		var frac=clampf((16.-Game.Paths.route_to(focus,23).size())*.5-s.era,0.,1.)
		year=roundi(lerpf(ages[s.era],ages[s.era+1],frac))
	text_at(size.x-550,31,278,Game.Paths.AGES[s.era][lang]+tr2("时代   ·   ","   ·   ")+(tr2("公元前 ","") if year>0 else tr2("公元 ",""))+str(abs(year))+(tr2(" 年"," BCE") if year>0 else tr2(" 年"," CE")),18,GOLD,2)
	for i in 4:
		button(Rect2(size.x-242+i*56,10,46,42),["journal","score","save","prefs"][i],"",["book","trophy","save","work"][i],false,true,[["大事记","Chronicle"],["胜利进度","Victory"],["手动存档  F5","Save  F5"],["游戏设置  Esc","Settings  Esc"]][i][lang])
	for i in 2:
		var y=84+76*i
		var value=[s.science,s.culture][i]
		var level=game.level(value)
		var r=Rect2(22,y,236,65)
		plane(r,SHADE if not r.has_point(mouse) else TEAL,LINE)
		crest(Vector2(54,y+31),21,SIGNS[3+i],TINTS[3+i])
		if game.saga:
			var t=s.tracks[i]
			var current=t.queue[0] if t.queue.size() else -1
			var caption=Game.Paths.BRANCHES[i][current][lang] if current>=0 else tr2("全部完成","Complete")
			text_at(83,y+20,162,caption,17)
			var total=Game.Paths.price(i,current) if current>=0 else 1
			var work=t.spent.get(current,0) if current>=0 else 1
			var count="%d/%d"%[work,total] if current>=0 else "100%"
			var width=maxf(48.,font.get_string_size(count,0,-1,14).x+4.)
			text_at(246-width,y+45,width,count,14,TINTS[3+i],2)
			bar(84,y+43,151-width,float(work)/total,TINTS[3+i])
			var prompt=study_text(i,current)
			if prompt!="": prompt+="\n"
			hit(r,"paths"+str(i),caption+"   "+count+"\n"+prompt+tr2("点击规划研究路线  T","Plan a research route   T"))
			continue
		text_at(83,y+23,112,[game.DISC,game.CIV][i][level][lang],17)
		var note=tr2("积累","Ongoing")
		var f=1.
		if level<5:
			note=str(value)+"/"+str(game.NEED[level])
			var old=0 if level==0 else game.NEED[level-1]
			f=float(value-old)/(game.NEED[level]-old)
		text_at(183,y+23,62,note,14,MUTED,2)
		bar(84,y+42,157,f,TINTS[3+i])
		hit(r,"study",tr2("查看科技与制度里程碑","Research and civic milestones"))

	if game.saga:
		var r=Rect2(22,236,236,45)
		plane(r,TEAL if r.has_point(mouse) else SHADE,LINE)
		for j in 3:
			var x=43+76*j
			icon(["civic","flag","work"][j],Vector2(x,258),18,[GOLD,SEA,TINTS[3]][j])
			text_at(x+14,258,54,[s.faith,s.voice,str(extras[2])+"/"+str(extras[3])][j],15,IVORY)
		hit(r,"chamber",tr2("信仰 %d (+%d)   影响力 %d (+%d)   电力 %d / %d\n点击前往议会   I","Faith %d (+%d)   Influence %d (+%d)   Power %d / %d\nOpen congress   I")%[s.faith,extras[0],s.voice,extras[1],extras[2],extras[3]])
		for j in 4:
			button(Rect2(22+j*60,291,55,39),["foreign","chamber","study","guide"][j],"",["gates","flag","book","map"][j],false,true,[["外交使馆  M","Embassies  M"],["万国会议与信仰  I","Congress and faith  I"],["法令与里程碑","Decrees"],["远航指南  F1","Guide  F1"]][j][lang])
		if game.windward and not managing and blueprint<7 and scouting.is_empty(): trade_button()
		if game.turn==Game.Congress.next_vote(game):
			button(Rect2(22,340,236,39),"chamber",tr2("本回合召开会议","Congress this turn"),"flag",true)

func message(e):
	match e[1]:
		"calling": return tr2("商队抵市，现已返程","Market reached. Returning")
		"recall": return tr2("商约中止","Contract ended")
		"returned": return tr2("商队返乡  ·  ","Delivered  ·  ")+Game.Convoy.GOODS[e[2]][lang]
		"visitor": return tr2("外商来访  +6 金","Foreign trade  +6 gold")
		"patron": return Game.Convoy.HOUSES[e[2]][lang]+(tr2("  获得领席","  Chair won") if e[3]==0 else tr2("  失去领席","  Chair lost"))
		"wonder": return tr2("奇观落成  ","Built  ")+game.LABELS[e[2]][lang]
		"outbuilt": return game.LABELS[e[2]][lang]+tr2("落选，产能保留"," lost. Work kept")
		"field": return Field.NAMES[e[2]][lang]+tr2("  落成"," built")
		"mastery": return Field.NAMES[e[2]][lang]+tr2("  熟练"," mastered")
		"finding":
			var row=Study.TOPICS[e[2]]
			return tr2("见闻  ","Notes   ")+Game.Paths.BRANCHES[row[0]][row[1]][lang]+" +"+str(e[3])
		"discovery": return tr2("完成  ","Learned  ")+Game.Paths.BRANCHES[e[3]][e[2]][lang]
		"era": return tr2("进入","Entered ")+Game.Paths.AGES[e[2]][lang]+tr2("时代"," age")
		"council": return tr2("主席   ","Chair   ")+(game.faction(e[2])[lang] if e[2]>=0 else tr2("空缺","Vacant"))
		"religion": return tr2("信仰创立","Faith founded")
		"treaty": return game.faction(e[2])[lang]+" · "+Game.Congress.LABELS[e[3]][lang]
		"capture": return game.faction(e[3])[lang]+tr2("取得"," took ")+place(game.cities[e[2]])
		"mission": return game.faction(e[2])[lang]+tr2("传教于"," converts ")+place(game.cities[e[3]])
		"power": return tr2("供电不足，远星帆暂停","Star sail needs power")
		"contest": return tr2("交锋   造成 %d   损失 %d","Clash   dealt %d   lost %d")%[e[2],e[3]]
		"border": return place(game.cities[e[2]])+tr2("  疆界扩张","  expanded")
		"found": return tr2("新城落成  ","Founded  ")+place(game.cities[e[2]])
		"halt": return tr2("前路受阻，行军中止","Route blocked")
		"arrive": return tr2("已抵达目的地","Destination reached")
		"meet": return tr2("初遇  ","Met  ")+game.faction(e[2])[lang]
		"grow": return place(game.at(e[3],game.cities))+tr2("  人口增至 ","  grew to ")+str(e[2])
		"build": return tr2("生产完成  ","Completed  ")+game.job(0,e[2])[lang]
		"blocked": return tr2("请腾出单位部署空间","Free a tile for deployment")
		"tech": return tr2("技术发现  ","Discovery  ")+game.DISC[e[2]][lang]
		"civic": return tr2("制度解锁  ","Unlocked  ")+game.CIV[e[2]][lang]
	return ""

func field_info(i):
	var a=game.a
	if i<0 or not game.seen[0][i]: return tr2("未知之地","Uncharted land")
	var b=a.biome[i]
	var name_str=a.NAMES[b][lang]
	if a.river[i]>=0: name_str+=tr2("  ·  河谷","  ·  River")
	if a.goods[i]: name_str+="   /   "+a.GOODS[a.goods[i]][lang]
	var v=a.income(i)
	var s=tr2("粮 %d    产 %d    金 %d","Food %d   Work %d   Gold %d")%[v.x,v.y,v.z]
	var owner=tr2("无主","Unclaimed")
	var tid=game.memory[0].town[i]
	if tid: owner=place(game.cities[tid])
	var farm=game.memory[0].farm[i]
	if farm:
		var title=Field.NAMES[absi(farm)%10][lang]
		if farm<0: title+=tr2(" 施工中"," underway")
		if farm>=10: title+=tr2(" · 熟练"," · Master")
		if game.visible[0][i]:
			v=Field.value(game,game.cities[tid],i)
			s=tr2("粮 %d    产 %d    金 %d","Food %d   Work %d   Gold %d")%[v.x,v.y,v.z]
			s=title+"   "+s
		else: s=title
	var site=game.memory[0].area[i]
	if site:
		name_str+="  ·  "+game.LABELS[abs(site)][lang]
		s=tr2("施工用地","Under construction") if site<0 else (tr2("世界奇观","World wonder") if site in Wonders.IDS else tr2("已建成区域","Completed district"))
		if site>0 and game.visible[0][i]:
			var axis=Districts.axis(site)
			var gain=Districts.output(game,game.cities[tid],site,i)
			s+="   ·   "+[["粮","Food"],["产","Work"],["金","Gold"],["科技","Science"],["文化","Culture"]][axis][lang]+fmt(gain[axis])
	if game.memory[0].road[i]: owner+=tr2(" · 道路"," · Road")
	var price=tr2("不可通行","Impassable")
	if a.walk(i): price=tr2("移动力 ","Movement ")+(movement(trails[i][0]) if trails.has(i) else str(a.COST[b]))
	if b<=a.REEF:
		price=tr2("登岸或启航 2","Board / land 2") if b==a.REEF else tr2("远洋航行","Ocean travel")
		if b==a.SEA and game.states[0].science<45: price=tr2("需测绘","Requires Cartography")
	if not game.visible[0][i]:
		var last=game.memory[0].turn[i]
		if last: price+=tr2("   ·   第 %d 回合所见","   ·   Last seen on turn %d")%last
	return name_str+"\n"+s+"\n"+owner+"   ·   "+price

func details():
	var w=614.
	var x=size.x*.5-w*.5
	var y=size.y-148.
	var r=Rect2(x,y,w,125)
	plane(r,NAVY,GOLD,true)
	hit(r,"panel")
	if game.units.has(selected):
		var u=game.units[selected]
		if u.k==13: portrait(game.states[0].people,Rect2(x+13,y+12,89,101))
		else: vignette(6 if u.k==4 else 7,Rect2(x+13,y+12,89,101))
		relief(Rect2(x+13,y+90,89,23),Color("#07162599"))
		icon("flag" if u.k==5 else ("gates" if u.k==13 else "eye"),Vector2(x+126,y+39),25)
		text_at(x+151,y+38,211,game.job(u.owner,u.k)[lang],26,IVORY,0,true)
		text_at(x+115,y+81,244,tr2("移动力   ","Movement   ")+movement(u.ap)+" / "+str(game.speed(0,u.k)),18,SEA)
		if game.saga:
			bar(x+16,y+101,82,u.hp/100.,SEA)
			if u.k!=5 and not u.route.size():
				text_at(x+115,y+105,232,tr2("耐久 %d   等级 %d   经验 %d/3","HP %d   Rank %d   XP %d/3")%[u.hp,u.rank,u.xp],14,GOLD)
		if u.route.size():
			var ends=game.March.stops(game,u,[u.p]+u.route)
			button(Rect2(x+353,y+22,237,43),"halt",tr2("取消路线  X","Cancel route  X"),"close",false,true,tr2("终止自动行军","Stop the active travel order"))
			text_at(x+115,y+105,226,tr2("预计第 %d 回合抵达","Arrival on turn %d")%(game.turn+ends.keys()[-1]-1),15,GOLD)
		elif game.saga and u.xp>=3 and u.rank<3:
			button(Rect2(x+353,y+22,237,43),"promote",tr2("晋升","Promote"),"raise",true,true,tr2("实力 +6，恢复 25 耐久","Strength +6, recover 25 health"))
		elif u.k==13:
			button(Rect2(x+353,y+22,237,43),"foreign",tr2("使馆与宣战","Embassies"),"gates",true,true,tr2("宣战后点击相邻目标交锋","Declare war, then select an adjacent target"))
		elif u.k==5:
			if game.fields:
				button(Rect2(x+138,y-53,338,42),"survey_city",tr2("收起勘察  L","Close survey   L") if scouting.size() else tr2("勘察城址  ·  比较首轮收益  L","Compare city sites   L"),"map",not scouting.is_empty(),not moving,tr2("对比可达地块的人口增长和首项生产。勘察不会消耗移动力。","Compare growth and construction without spending movement."),17)
			var ok=game.valid_site(u.p,0) and u.ap>=2
			button(Rect2(x+353,y+22,237,43),"found",tr2("建立城市  B","Found city  B"),"town",true,ok,tr2("需有移动力，远离其他城市至少四格，避开沼泽","Needs movement, dry land and 4 tiles of separation"))
		else:
			button(Rect2(x+353,y+22,237,43),"scout",tr2("向未知处探索","Explore frontier"),"eye",true,trails.size()>1,tr2("自动移动一次，优先开拓未知视野","Take one move toward unexplored terrain"))
		button(Rect2(x+353,y+73,112,34),"wait",tr2("待命","Wait"),"",false,u.ap>0 and not u.wait)
		button(Rect2(x+476,y+73,114,34),"next",tr2("切换单位","Cycle"),"",false,true,"Tab")
	elif game.cities.has(selected):
		var c=game.cities[selected]
		var out=game.yields_of(c)
		vignette(0,Rect2(x+13,y+12,96,101))
		text_at(x+127,y+32,124,place(c),24,GOLD,0,true)
		text_at(x+249,y+33,158,tr2("人口  ","Pop.  ")+str(c.pop)+" / "+str(game.housing(c)),16)
		bar(x+128,y+56,205,float(c.food)/game.growth(c),TINTS[0])
		for j in 5:
			icon(SIGNS[j],Vector2(x+135+j*54,y+90),18,TINTS[j])
			text_at(x+145+j*54,y+90,39,fmt(out[j]),15)
		var msg=tr2("空闲  ·  转为金币","Idle  ·  Minting gold")
		if c.queue.size():
			var k=c.queue[0]
			msg=game.job(0,k)[lang]+"    "+str(c.work)+" / "+str(game.COST[k])
		center(x+497,y+34,204,msg,17)
		button(Rect2(x+398,y+62,105,43),"production",tr2("市政厅","Council"),"",true,true,tr2("管理区域、市民与生产   C","Districts, labor and construction   C"),17)
		button(Rect2(x+511,y+62,85,43),"land",tr2("乡建 L","Land L") if game.fields else tr2("辖地 L","Land L"),"",managing or (game.fields and c.sites.is_empty() and c.crew.is_empty()),true,tr2("分配市民、乡建、购地与修路  L","Workers, rural sites, land and roads  L") if game.fields else tr2("分配市民、扩展疆域、铺设道路  L","Assign workers, extend territory or build roads  L"),17)
	else:
		icon("map",Vector2(x+56,y+61),48)
		var lines=field_info(tile).split("\n")
		for j in lines.size(): text_at(x+110,y+31+j*31,323,lines[j],17,IVORY if j==0 else MUTED)
		button(Rect2(x+425,y+40,158,45),"next",tr2("选择单位","Find unit"),"eye")

func hud():
	on_map()
	if game.windward and not managing and scouting.is_empty() and blueprint<7 and not (resources or show_yields): fair_marks()
	banner()
	minimap()
	if blueprint>=7:
		plan_panel()
		return
	details()
	if managing: estate_panel()
	if not scouting.is_empty(): survey_panel()
	var reports=[]
	for event in game.events:
		if managing or not scouting.is_empty() or game.turn-event[0]>3 or reports.size()>=3: break
		var description=message(event)
		if description not in reports: reports.append(description)
	if game.scenario and not managing and not game.continued:
		var current=Game.Estuary.progress(game)
		var r=Rect2(size.x-273,86,251,160)
		plane(r,TEAL if r.has_point(mouse) else NAVY,GOLD,true)
		crest(r.position+Vector2(31,30),17,"light",GOLD)
		text_at(r.position.x+61,116,158,tr2("河口诸城","Estuary"),21,GOLD,0,true)
		for n in 3:
			var need=Game.Estuary.TARGETS[n]
			text_at(r.position.x+19,154+32*n,153,Game.Estuary.GOALS[n][lang],16,IVORY)
			text_at(r.position.x+172,154+32*n,60,"%d / %d"%[current[n],need],16,SEA if current[n]>=need else GOLD,2)
		hit(r,"score",tr2("第 60 回合末结算。点击查看通关条件。","Judged at the end of turn 60. Click for details."))
		reports.clear()
	for j in reports.size():
		var r=Rect2(size.x-264,85+j*53,242,43)
		plane(r,TEAL if r.has_point(mouse) else SHADE,Color("#84693f"))
		icon("book",r.position+Vector2(24,21),20)
		text_at(r.position.x+48,r.position.y+21,179,reports[j],16)
		hit(r,"journal",tr2("查看大事记","Open chronicle"))
	var x=size.x-258
	var y=size.y-103
	var count=0
	for u in game.units.values():
		if u.owner==0 and u.ap and not u.wait and u.route.is_empty(): count+=1
	var towns=game.states[0].count if not managing else 0
	if towns:
		var idle=0
		for c in game.cities.values():
			if c.owner==0 and c.queue.is_empty(): idle+=1
		var caption=tr2("%d 城待建","%d idle")%idle if idle else tr2("城市 U","Cities U")
		button(Rect2(x,y-50,122 if count else 235,38),"cities",caption,"list",idle>0,true,tr2("城市总览   U","City overview   U"),16)
	if count:
		var caption=tr2("%d 队","%d ready")%count if towns else tr2("%d 支队伍可行动","%d ready to move")%count
		button(Rect2(x+(129 if towns else 0),y-50,106 if towns else 235,38),"pending",caption,"flag",false,true,tr2("切换至可行动的队伍","Jump to the next active party"),16)
	button(Rect2(x,y,235,78),"turn",tr2("下一回合","End turn"),"arrow",true,true,tr2("结算资源并自动存档   Enter","Resolve and autosave   Enter"),25)
	var top=y-76 if count or towns else y-29
	plane(Rect2(x+24,top-17,187,34),SHADE,LINE)
	var turn_text=tr2("第 %d 回合","Turn %d")%game.turn
	center(x+117,top,173,turn_text+("   /   "+str(game.limit) if not game.continued else tr2("   ·   自由","   ·   Free")),17,IVORY)
