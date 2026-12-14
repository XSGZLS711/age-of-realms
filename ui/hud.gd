extends "res://ui/skin.gd"
const Game=preload("res://core/realm.gd")
const Stage=preload("res://world/stage.gd")
const CRESTS=[Color("#105371"),Color("#9e412c"),Color("#316441"),Color("#af742b")]
const PROJECTS=[["粮食 +2，住房 +3","Food +2, housing +3"],["每回合生产力 +3","Production +3 per turn"],["每回合金币 +4","Gold +4 per turn"],["每回合科技 +4","Science +4 per turn"],["探索未知区域，基础移动力 4","Reveal new lands, base movement 4"],["建立新城，完成时消耗 1 人口","Found a town, costs one citizen on completion"],["每回合文化 +3","Culture +3 per turn"]]
const STUDY=[[["远洋通行，探索队移动力 +1","Ocean travel, scout speed +1"],["住房 +1","Housing +1"],["生产力 +1","Production +1"],["住房 +2","Housing +2"],["金币 +1","Gold +1"]],[["文化 +1","Culture +1"],["金币 +1","Gold +1"],["金币 +1","Gold +1"],["生产力 +1","Production +1"],["科技 +1","Science +1"]]]
var game
var stage
var selected=-1
var tile=-1
var trails={}
var hover=-1
var map_image
var moving=false
var inc=[]
var resources=false
var preview_target=-1
var preview=[]

func movement(ticks):
	return str(ticks/2)+(".5" if ticks%2 else "")

func route_marks(u):
	var target=hover if overlays=="" and hover>=0 and hover!=u.p else -1
	if preview_target!=target:
		preview_target=target
		preview=trails[target][1] if trails.has(target) else game.route_to(u.id,target)
	var path=preview if target>=0 and preview.size()>1 else [u.p]+u.route
	if path.size()<2: return
	var stops=game.March.stops(game,u,path)
	var cam=stage.cam
	for j in range(1,path.size()):
		var p=cam.unproject_position(stage.land.anchor(path[j-1]))
		var q=cam.unproject_position(stage.land.anchor(path[j]))
		draw_line(p,q,Color("#0719298f"),5.,true)
		draw_dashed_line(p,q,IVORY if trails.has(path[j]) else GOLD,2.6,7.,true,true)
	for n in stops:
		var pt=cam.unproject_position(stage.land.anchor(stops[n]))
		draw_circle(pt,13,NAVY,true,-1,true)
		draw_arc(pt,13,0.,TAU,30,GOLD,1.7,true)
		center(pt.x,pt.y,25,n,15,IVORY)


func place(c):
	return Game.TOWNS[c.name][lang]+(str(c.number) if c.number>6 else "")

func fmt(n):
	return ("+" if n>=0 else "")+str(n)

func generate_mini():
	var a=game.a
	var image=Image.create(a.w,a.h,false,Image.FORMAT_RGB8)
	for i in a.n:
		var b=a.biome[i]
		var color=Color(stage.land.PALETTE[b])
		if b==0: color=Color("#164260")
		if b==1: color=Color("#408892")
		if b==6: color=Color("#d6d3c7")
		if not game.visible[0][i]: color=color.darkened(.33)
		if not game.seen[0][i]: color=Color("#887750")
		image.set_pixel(i%a.w,i/a.w,color)
	map_image=ImageTexture.create_from_image(image)

func refresh_view():
	preview_target=-1
	stage.models.sync()
	generate_mini()
	inc=game.totals(0)
	trails=game.range_of(selected)
	queue_redraw()

func hexagon(i,scale_factor=1.):
	var pts=PackedVector2Array()
	for j in 6:
		var p=game.a.pos[i]+Vector2.from_angle((j+.5)*PI/3.)*scale_factor
		var q=game.a.pos[i]+Vector2.from_angle((j+1.5)*PI/3.)*scale_factor
		for k in 4:
			pts.append(stage.cam.unproject_position(stage.land.point(p.lerp(q,k*.25),.037)))
	pts.append(pts[0])
	return pts

func marque(i,tint,width=1.8,f=.96):
	if i<0 or not game.seen[0][i]: return
	var points=hexagon(i,f)
	draw_polyline(points,Color(.07,.11,.15,.47),width+2.,true)
	draw_polyline(points,tint,width,true)

func on_map():
	var a=game.a
	var camera=stage.cam
	var occupied={}
	if resources:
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
		if selected>=0: marque(tile,Color("#ffe38b"),3.2,.92)
		elif tile>=0: marque(tile,GOLD)
	for c in game.cities.values():
		if not game.visible[0][c.p]: continue
		var pos=camera.unproject_position(stage.land.anchor(c.p)+Vector3.UP*.81)
		var w=158 if lang else 125
		var r=Rect2(pos.x-w*.5,pos.y-33,w,34)
		plane(r,CRESTS[c.owner],GOLD)
		icon("town",r.position+Vector2(19,16),22)
		text_at(r.position.x+37,pos.y-17,w-65,place(c),17)
		center(r.end.x-16,pos.y-17,22,c.pop,16,GOLD)
		if c.queue.size(): bar(r.position.x+6,r.end.y-3,w-12,float(c.work)/game.COST[c.queue[0]],GOLD)
		hit(r,"obj"+str(c.id),game.FACTIONS[c.owner][lang]+" · "+place(c),c.owner==0)
		occupied[c.p]=true
	for u in game.units.values():
		if not game.visible[0][u.p]: continue
		var p=camera.unproject_position(stage.models.party_nodes[u.id].position+Vector3.UP*.75)-Vector2(0,22)
		if occupied.has(u.p): p+=Vector2(0,48)
		var s=23 if selected==u.id else 19
		draw_circle(p+Vector2(0,2),s+2,Color("#0c1b28aa"),true,-1,true)
		draw_circle(p,s,CRESTS[u.owner] if u.ap>0 and not u.wait else SHADE,true,-1,true)
		draw_arc(p,s,0.,TAU,44,IVORY if u.id==selected else GOLD,2.,true)
		if selected==u.id: draw_arc(p,s+5.+sin(time*3.),0.,TAU,44,GOLD,1.,true)
		icon("flag" if u.k==5 else "eye",p,25,IVORY)
		hit(Rect2(p-Vector2.ONE*s,Vector2.ONE*2*s),"obj"+str(u.id),game.FACTIONS[u.owner][lang]+" · "+game.LABELS[u.k][lang],u.owner==0)

func minimap():
	mini=Rect2(33,size.y-164,231,132)
	plane(mini.grow(10),NAVY,LINE,true)
	draw_texture_rect(map_image,mini,false)
	var a=game.a
	for c in game.cities.values()+game.units.values():
		if not game.visible[0][c.p]: continue
		var p=mini.position+mini.size*Vector2(float(c.p%a.w)/a.w,float(c.p/a.w)/a.h)
		draw_circle(p,3.4,IVORY if c.owner==0 else Color.ORANGE_RED)
	var p=mini.position+mini.size*Vector2(stage.focus.x/(a.w*a.DX),stage.focus.z/(a.h*1.5))
	var half=mini.size*Vector2(stage.cam.size*size.x/size.y/(a.w*a.DX),stage.cam.size/(a.h*1.5*sin(deg_to_rad(stage.tilt))))*.5
	var box=PackedVector2Array()
	for v in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2(-1,-1)]:
		box.append(p+(v*half).rotated(-stage.rot))
	draw_polyline(box,IVORY,1.25,true)
	hit(mini,"jump",tr2("点击小地图移动镜头","Click to move camera"))
	button(Rect2(24,mini.position.y-62,48,40),"grid","","grid",stage.grid,true,tr2("六角网格  G","Hex grid  G"))
	button(Rect2(80,mini.position.y-62,48,40),"home","","town",false,true,tr2("回到首都  H","Capital  H"))
	button(Rect2(192,mini.position.y-62,48,40),"resources","","amber",resources,true,tr2("显示地块资源  V","Resource overlay  V"))
	button(Rect2(136,mini.position.y-62,48,40),"rotate","","load",false,true,tr2("旋转镜头  Q / E","Rotate  Q / E"))

func banner():
	draw_rect(Rect2(0,0,size.x,63),NAVY)
	rule(0,62,size.x,GOLD)
	rose(Vector2(39,31),45)
	text_at(76,31,142,game.FACTIONS[0][lang],23,GOLD,0,true)
	var s=game.states[0]
	var titles=[["净粮食","Net food"],["生产力","Production"],["金币","Gold"],["科技","Science"],["文化","Culture"]]
	var amounts=["","",str(s.gold),str(s.science),str(s.culture)]
	for i in 5:
		var x=223+i*134
		icon(SIGNS[i],Vector2(x,31),28,TINTS[i])
		text_at(x+22,31,110,amounts[i]+"  "+fmt(inc[i]),20,IVORY)
		hit(Rect2(x-18,4,127,52),"info",titles[i][lang]+"  "+fmt(inc[i])+tr2(" / 回合"," per turn"))
	var year=4000-40*(game.turn-1)
	text_at(size.x-550,31,278,tr2("远古时代   ·   ","Ancient   ·   ")+(tr2("公元前 ","") if year>0 else tr2("公元 ",""))+str(abs(year))+(tr2(" 年"," BCE") if year>0 else tr2(" 年"," CE")),18,GOLD,2)
	for i in 4:
		button(Rect2(size.x-242+i*56,10,46,42),["journal","score","save","prefs"][i],"",["book","trophy","save","work"][i],false,true,[["大事记","Chronicle"],["文明积分","Standings"],["手动存档  F5","Save  F5"],["游戏设置  Esc","Settings  Esc"]][i][lang])
	for i in 2:
		var y=84+76*i
		var value=[s.science,s.culture][i]
		var level=game.level(value)
		var r=Rect2(22,y,236,65)
		plane(r,SHADE if not r.has_point(mouse) else TEAL,LINE)
		icon(SIGNS[3+i],Vector2(54,y+31),31,TINTS[3+i])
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

func message(e):
	match e[1]:
		"found": return tr2("新城落成  ","Founded  ")+place(game.cities[e[2]])
		"halt": return tr2("前路受阻，行军中止","Route blocked")
		"arrive": return tr2("已抵达目的地","Destination reached")
		"meet": return tr2("初遇  ","Met  ")+game.FACTIONS[e[2]][lang]
		"grow": return place(game.at(e[3],game.cities))+tr2("  人口增至 ","  grew to ")+str(e[2])
		"build": return tr2("生产完成  ","Completed  ")+game.LABELS[e[2]][lang]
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
	for c in game.cities.values():
		if game.visible[0][c.p] and a.distance(c.p,i)<=1: owner=place(c)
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
		rose(Vector2(x+64,y+62),76)
		icon("flag" if u.k==5 else "eye",Vector2(x+126,y+39),25)
		text_at(x+151,y+38,211,game.LABELS[u.k][lang],26,IVORY,0,true)
		text_at(x+115,y+81,244,tr2("移动力   ","Movement   ")+movement(u.ap)+" / "+str(game.speed(0,u.k)),18,SEA)
		if u.route.size():
			var ends=game.March.stops(game,u,[u.p]+u.route)
			button(Rect2(x+353,y+22,237,43),"halt",tr2("取消路线  X","Cancel route  X"),"close",false,true,tr2("终止自动行军","Stop the active travel order"))
			text_at(x+115,y+105,226,tr2("预计第 %d 回合抵达","Arrival on turn %d")%(game.turn+ends.keys()[-1]-1),15,GOLD)
		elif u.k==5:
			var ok=game.valid_site(u.p) and u.ap>=2
			button(Rect2(x+353,y+22,237,43),"found",tr2("建立城市  B","Found city  B"),"town",true,ok,tr2("需有移动力，远离其他城市至少四格，避开沼泽","Needs movement, dry land and 4 tiles of separation"))
		else:
			button(Rect2(x+353,y+22,237,43),"scout",tr2("向未知处探索","Explore frontier"),"eye",true,trails.size()>1,tr2("自动移动一次，优先开拓未知视野","Take one move toward unexplored terrain"))
		button(Rect2(x+353,y+73,112,34),"wait",tr2("待命","Wait"),"",false,u.ap>0 and not u.wait)
		button(Rect2(x+476,y+73,114,34),"next",tr2("切换单位","Cycle"),"",false,true,"Tab")
	elif game.cities.has(selected):
		var c=game.cities[selected]
		var out=game.yields_of(c)
		icon("town",Vector2(x+47,y+41),36)
		text_at(x+74,y+39,125,place(c),26,GOLD,0,true)
		text_at(x+219,y+39,125,tr2("人口  ","Pop.  ")+str(c.pop)+" / "+str(game.housing(c)),18)
		for j in 5:
			icon(SIGNS[j],Vector2(x+38+j*65,y+85),21,TINTS[j])
			text_at(x+52+j*65,y+85,47,fmt(out[j]),16)
		var msg=tr2("空闲  ·  转为金币","Idle  ·  Minting gold")
		if c.queue.size():
			var k=c.queue[0]
			msg=game.LABELS[k][lang]+"    "+str(c.work)+" / "+str(game.COST[k])
		center(x+472,y+34,230,msg,17)
		button(Rect2(x+360,y+62,225,43),"production",tr2("管理城市","Manage city"),"work",true)
	else:
		icon("map",Vector2(x+56,y+61),48)
		var lines=field_info(tile).split("\n")
		for j in lines.size(): text_at(x+110,y+31+j*31,323,lines[j],17,IVORY if j==0 else MUTED)
		button(Rect2(x+425,y+40,158,45),"next",tr2("选择单位","Find unit"),"eye")

func hud():
	on_map()
	banner()
	minimap()
	details()
	for j in mini(3,game.events.size()):
		var r=Rect2(size.x-264,85+j*53,242,43)
		plane(r,SHADE,Color("#84693f"))
		icon("book",r.position+Vector2(24,21),20)
		text_at(r.position.x+48,r.position.y+21,179,message(game.events[j]),16)
		hit(r,"journal",tr2("查看大事记","Open chronicle"))
	var x=size.x-258
	var y=size.y-103
	var count=0
	for u in game.units.values():
		if u.owner==0 and u.ap and not u.wait and u.route.is_empty(): count+=1
	if count: button(Rect2(x,y-49,235,36),"pending",tr2("%d 支队伍可行动","%d parties ready")%count,"flag")
	button(Rect2(x,y,235,78),"turn",tr2("下一回合","End turn"),"arrow",true,true,tr2("结算资源并自动存档   Enter","Resolve and autosave   Enter"),25)
	var top=y-74 if count else y-29
	plane(Rect2(x+24,top-17,187,34),SHADE,LINE)
	var turn_text=tr2("第 %d 回合","Turn %d")%game.turn
	center(x+117,top,173,turn_text+("   /   60" if game.turn<=60 else tr2("   ·   自由","   ·   Free")),17,IVORY)
