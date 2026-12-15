extends "res://ui/skin.gd"
const Game=preload("res://core/realm.gd")
const Wonders=Game.Wonders
const Studio=preload("res://world/turntable.gd")
var monument=19
var studio
var museum_from_city=false

func badge_for(k):
	return Wonders.SIGNS[k-19] if k in Wonders.IDS else EMBLEMS[k-7]

func show_panel(id):
	super.show_panel(id)
	var showing=id=="wonders" or (id=="" and blueprint in Wonders.IDS and page=="play")
	if not showing:
		if studio: studio.park()
		return
	if DisplayServer.get_name()=="headless": return
	if studio==null:
		studio=Studio.new()
		add_child(studio)
	studio.show_work(monument if id=="wonders" else blueprint)

func exhibit(r):
	plane(r,Color("#122f40"),LINE)
	relief(r.grow(-1),Color("#061423d9"))
	var m=r.get_center()
	var v=r.size.y
	for j in 8:
		draw_circle(m,v*(.455-.038*j),Color("#60cec80c"),true,-1,true)
	for j in 3:
		draw_arc(m,v*(.411+.021*j),.0,TAU,80,Color("#ecce822d"),1.,true)
	for j in 24:
		var rad=Vector2.from_angle(TAU*j/24.)
		draw_line(m+rad*v*.453,m+rad*v*(.473 if j%3==0 else .488),Color("#ebc77c8a"),1.25,true)
	if studio: draw_texture_rect(studio.get_texture(),r,false)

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
var show_yields=false
var survey_tiles=[]
var preview_target=-1
var preview=[]

func movement(ticks):
	return str(ticks/2)+(".5" if ticks%2 else "")

func route_marks(u):
	var target=hover if overlays=="" and not moving and time-last_motion>.08 and hover>=0 and hover!=u.p and (u.route.is_empty() or Input.is_key_pressed(KEY_SHIFT)) else -1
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
	if c.number==0:
		for s in game.states:
			if s.capital==c.id: return Game.Lineages.CAPITALS[s.people][lang]
	return Game.TOWNS[c.name][lang]+(str(c.number) if c.number>6 else "")

func fmt(n):
	return ("+" if n>=0 else "")+str(n)

func generate_mini():
	var a=game.a
	var image=Image.create(a.w,a.h,false,Image.FORMAT_RGBA8)
	for i in a.n:
		var b=a.biome[i]
		var color=Color(stage.land.PALETTE[b])
		if b==0: color=Color("#164260")
		if b==1: color=Color("#408892")
		if b==6: color=Color("#d6d3c7")
		var tid=game.memory[0].town[i]
		if tid: color=color.lerp(edge_tint(game.memory[0].flag[i]-1),.65)
		if not game.visible[0][i]: color=color.darkened(.33)
		if not game.seen[0][i]:
			var age=sin(float(i%a.w)*.47)*.037+sin(float(i/a.w)*.38)*.035+sin(float(i)*1.347)*.032
			color=Color("#80684d",.23+age)
		image.set_pixel(i%a.w,i/a.w,color)
	map_image=ImageTexture.create_from_image(image)

var extras=[]
func sigil(side):
	return Color(Book.PIGMENTS[game.states[side].people])

func edge_tint(side):
	return Color(Book.EDGES[game.states[side].people])

func refresh_view():
	if page=="play" and game.saga:
		extras=Game.Crown.commerce(game,0)
		if selected>0 and game.cities.get(selected,game.units.get(selected,{})).get("owner",-1)!=0:
			selected=-1
			managing=false
			blueprint=-1
			tile=-1
	preview_target=-1
	stage.models.sync()
	trace_edges()
	survey()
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

const Land=preload("res://core/province.gd")
const BORDERS=[Color("#89f6ea"),Color("#ff937c"),Color("#b6ea8b"),Color("#ffe381")]
var managing=false
var parcel=-1
var boundaries=[]

func trace_edges():
	boundaries.clear()
	var a=game.a
	var owners=game.memory[0].town
	for p in a.n:
		if owners[p]==0: continue
		var side=game.memory[0].flag[p]-1
		for k in 6:
			var q=a.closest(a.pos[p]+Vector2.from_angle((k+1)*PI/3.)*a.DX)
			if q>=0 and owners[q] and game.memory[0].flag[q]==side+1: continue
			var s=a.pos[p]+Vector2.from_angle((k+.5)*PI/3.)
			var t=a.pos[p]+Vector2.from_angle((k+1.5)*PI/3.)
			var curve=PackedVector3Array()
			for j in 7: curve.append(stage.land.point(s.lerp(t,float(j)/6),.037))
			boundaries.append([side,curve,game.visible[0][p]])

func borders():
	var viewport=Rect2(Vector2.ZERO,size).grow(240)
	for edge in boundaries:
		var pts=PackedVector2Array()
		if not viewport.has_point(stage.cam.unproject_position(edge[1][0])): continue
		for v in edge[1]: pts.append(stage.cam.unproject_position(v))
		var opacity=1. if edge[2] else .55
		draw_polyline(pts,Color("#0b2029",.48*opacity),4.9,true)
		draw_polyline(pts,Color(sigil(edge[0]),.87*opacity),3.75,true)
		draw_polyline(pts,Color(edge_tint(edge[0]),opacity),1.55,true)

func land_symbols():
	if blueprint>=7:
		draw_lots()
		return
	var a=game.a
	var c=game.cities[selected]
	var labor=game.workforce(c)
	for i in a.radius(c.p,5):
		var pos=stage.cam.unproject_position(stage.land.anchor(i))
		var taken=c.plots.has(i)
		var key=""
		var color=MUTED
		if i==c.p: continue
		if i==parcel: marque(i,GOLD,3.,.89)
		if taken:
			key="lock" if c.locks.has(i) else "labor"
			color=GOLD if c.locks.has(i) else (SEA if labor.has(i) else MUTED)
		elif Land.border(game,c,i):
			key="claim"
			color=GOLD
		elif Land.can_pave(game,c,i) or game.roads[i]==1:
			key="route"
			color=SEA if game.roads[i] else IVORY
		if key=="": continue
		var mark=Districts.code(c,i)
		if mark:
			key=badge_for(abs(mark))
			color=IVORY if mark>0 else GOLD
		var r=18. if taken else 14.
		var hot=i==parcel or i==hover or pos.distance_to(mouse)<r
		draw_circle(pos,r+2,Color("#061a29af"),true,-1,true)
		draw_circle(pos,r,TEAL if hot or labor.has(i) else SHADE,true,-1,true)
		draw_arc(pos,r,0.,TAU,28,IVORY if hot else color,1.7,true)
		icon(key,pos,r*1.33,color)
		if taken and game.roads[i]:
			draw_circle(pos+Vector2(13,13),10,NAVY,true,-1,true)
			icon("route",pos+Vector2(13,13),15,GOLD)
		if taken and not mark and stage.cam.size<14.:
			var out=a.income(i)
			var width=0
			for n in 3:
				if out[n]: width+=34
			var x=pos.x-width*.5
			plane(Rect2(x-4,pos.y+22,width+8,24),SHADE,LINE)
			for n in 3:
				if not out[n]: continue
				icon(SIGNS[n],Vector2(x+8,pos.y+34),16,TINTS[n])
				center(x+25,pos.y+34,16,out[n],14,IVORY)
				x+=34
		hit(Rect2(pos-Vector2.ONE*r,Vector2.ONE*r*2),"plot"+str(i),a.NAMES[a.biome[i]][lang]+tr2("   ·   查看地块","   ·   Inspect plot"))

func estate_panel():
	if blueprint>=7:
		plan_panel()
		return
	var c=game.cities[selected]
	var a=game.a
	var p=parcel
	var x=size.x-327
	var y=87
	var box=Rect2(x,y,305,470)
	plane(box,NAVY,GOLD,true)
	hit(box,"panel")
	x+=22
	icon("claim",Vector2(x+14,y+35),29,GOLD)
	text_at(x+39,y+35,225,place(c)+tr2("   ·   城市辖地","   ·   Territory"),23,GOLD,0,true)
	divider(x,y+65,261)
	text_at(x,y+90,148,tr2("市民  %d / %d","Labor  %d / %d")%[game.workforce(c).size(),c.pop],17)
	text_at(x+135,y+90,125,tr2("锁定  %d","Pinned  %d")%c.locks.size(),16,SEA,2)
	var need=Land.threshold(game,c)
	text_at(x,y+121,255,tr2("边界扩张    %d / %d  文化","Expansion    %d / %d  culture")%[c.influence,need],16,TINTS[4])
	bar(x,y+138,261,float(c.influence)/need,TINTS[4])
	var trade=game.linked.get(c.id,0)
	icon("route",Vector2(x+12,y+168),21,SEA)
	text_at(x+32,y+168,230,tr2("贸易通路   +1 产能   +2 金","Trade   +1 work   +2 gold") if trade else tr2("连通两城可开通贸易","Join two towns to trade"),16,SEA)
	rule(x,y+192,261)
	var title=a.NAMES[a.biome[p]][lang]
	if a.goods[p]: title+="   ·   "+a.GOODS[a.goods[p]][lang]
	text_at(x,y+220,174,title,19,IVORY,0,true)
	var status=tr2("工作中","Working") if game.workforce(c).has(p) else tr2("闲置","Idle")
	if not c.plots.has(p): status=tr2("城心","Center") if p==c.p else (tr2("区外","Outside") if game.claim[p] else tr2("无主","Unclaimed"))
	var kind=Districts.code(c,p)
	if kind: status=tr2("已建成","Built") if kind>0 else tr2("预留","Reserved")
	text_at(x+173,y+220,86,status,15,GOLD,2)
	var value=a.income(p)
	for k in 3:
		icon(SIGNS[k],Vector2(x+14+k*88,y+255),22,TINTS[k])
		text_at(x+32+k*88,y+255,40,fmt(value[k]),17)
	var pinned=c.locks.has(p)
	var owned=c.plots.has(p)
	var gold=game.states[0].gold
	if kind:
		center(x+130,y+304,255,game.LABELS[abs(kind)][lang],21,GOLD,true)
	elif owned:
		button(Rect2(x,y+283,261,43),"lock",tr2("解除锁定","Unpin worker") if pinned else tr2("锁定市民","Pin worker"),"lock",true,pinned or c.locks.size()<c.pop,tr2("优先在本地块工作。人口不足时请先解锁其他地块","Keep this plot staffed. Unpin another if all workers are assigned."),17)
	else:
		button(Rect2(x,y+283,261,43),"claim",tr2("纳入辖地    12 金","Annex plot    12 gold"),"claim",true,Land.border(game,c,p) and gold>=Land.ANNEX,tr2("可购买紧邻辖地、距城心两格内的无主地","Annex adjacent unclaimed land within two tiles"),17)
	button(Rect2(x,y+337,261,43),"pave",tr2("道路已建成","Road built") if game.roads[p] else tr2("修建道路    4 金","Lay road    4 gold"),"route",false,Land.can_pave(game,c,p) and gold>=Land.PAVE,tr2("从城心延伸至五格内的己方或无主陆地。每步 0.5 移动力","Extend a road up to five tiles from town. Each step costs 0.5."),17)
	button(Rect2(x,y+404,261,42),"land",tr2("完成规划   L","Done   L"),"close")

const Districts=Game.Districts
const EMBLEMS=["mill","sky","light","kiln","theater"]
var blueprint=-1
var candidates={}

func draw_lots():
	var axis=Districts.axis(blueprint)
	for p in candidates:
		var pos=stage.cam.unproject_position(stage.land.anchor(p))
		var r=Rect2(pos.x-41,pos.y-21,82,42)
		var hot=parcel==p or r.has_point(mouse) or hover==p
		marque(p,GOLD if hot else Color(SEA,.86),3.3 if hot else 1.6,.91)
		var preview_row=candidates[p]
		plane(r,Color("#935930") if parcel==p else NAVY,GOLD if hot else SEA)
		crest(pos-Vector2(22,0),17,badge_for(blueprint),IVORY if hot else TINTS[axis])
		center(pos.x+16,pos.y,46,fmt(preview_row.delta[axis]),18,IVORY if hot else TINTS[axis])
		hit(r,"plot"+str(p),tr2("建成后城市净变化，含市民调配","Net change including reassigned workers"))

func plan_panel():
	var c=game.cities[selected]
	var a=game.a
	var x=size.x-393
	var y=87
	var box=Rect2(x,y,368,662)
	plane(box,NAVY,GOLD,true)
	hit(box,"panel")
	x+=20
	var j=blueprint-7
	var axis=Districts.axis(blueprint)
	var wonder=blueprint in Wonders.IDS
	if wonder: exhibit(Rect2(x,y+19,328,171))
	else: vignette(j+1,Rect2(x,y+19,328,171),.41)
	relief(Rect2(x,y+68,328,122),Color("#02121dfc"))
	text_at(x+19,y+159,232,Game.LABELS[blueprint][lang],27,IVORY,0,true)
	crest(Vector2(x+285,y+156),23,badge_for(blueprint),GOLD)
	text_at(x,y+217,328,Wonders.RULES[blueprint-19][lang] if wonder else Districts.RULE[j][lang],16,TINTS[axis])
	divider(x,y+246,327)
	var valid=candidates.has(parcel)
	if valid:
		var data=candidates[parcel]
		var terrain_name=a.NAMES[a.biome[parcel]][lang]
		if a.goods[parcel]: terrain_name+="   ·   "+a.GOODS[a.goods[parcel]][lang]
		text_at(x,y+276,189,terrain_name,20,IVORY,0,true)
		text_at(x+184,y+277,142,tr2("邻接  ","Adjacency  ")+fmt(data.adj),17,SEA,2)
		for i in 5: icon(SIGNS[i],Vector2(x+112+i*47,y+320),24,TINTS[i])
		var base=a.income(parcel)
		var rows=[[base.x,base.y,base.z,0,0],data.loss,data.gross,data.delta]
		for row in 4:
			var yy=y+355+row*33
			if row%2: draw_rect(Rect2(x,yy-15,328,30),Color("#ffffff0d"))
			var label=[["原地块","Raw tile"],["施工净变","On order"],["区域产出","Site"],["完工净变","Net change"]][row][lang]
			text_at(x+6,yy,91,label,16,GOLD if row==3 else MUTED)
			for i in 5:
				var v=rows[row][i]
				center(x+112+i*47,yy,45,fmt(v) if v else "–",16,TINTS[i] if v>0 else (Color("#ff9b7f") if v<0 else MUTED))
		text_at(x,y+499,328,tr2("预计 %d 回合后完工    ·    满意度 %d","Est. %d turns to finish    ·    Morale %d")%[data.turns,data.joy],16)
		text_at(x,y+530,328,tr2("工期含前序项目，按当前产能估算","Includes queue, at current work rate"),15,MUTED)
	else:
		center(x+164,y+338,327,tr2("请选择地图上标记的地块","Select a marked tile on the map"),19,GOLD)
		center(x+164,y+383,327,tr2("数字为该项资源的净变化","Numbers show the net yield change"),16,MUTED)
	button(Rect2(x,y+556,328,47),"reserve",tr2("确认选址   ·   加入队列","Confirm site and queue"),"work",true,valid,tr2("选址后市民离开这块土地，取消项目可恢复","Workers leave the site until the order is cancelled"))
	button(Rect2(x,y+610,328,36),"abort",tr2("返回奇观图鉴   Esc","Back to wonders   Esc") if wonder else tr2("返回市政厅   Esc","Back to council   Esc"))

# Do not query the current economy of towns behind fog. An explored, empty
# tile has a stable base yield. Completed sites require a live observation.
func survey():
	survey_tiles.clear()
	if not show_yields: return
	var m=game.memory[0]
	for i in game.a.n:
		if not game.seen[0][i] or m.pop[i]>0 or m.area[i]<0: continue
		var values=[]
		var kind=m.area[i]
		if kind>0:
			if not game.visible[0][i] or not game.cities.has(m.town[i]): continue
			var c=game.cities[m.town[i]]
			if c.owner!=0: continue
			values=Districts.output(game,c,kind,i)
		else:
			var v=game.a.income(i)
			values=[v.x,v.y,v.z]
		var fields=[]
		for j in values.size():
			if values[j]>0: fields.append(j)
		if fields.is_empty(): continue
		survey_tiles.append({"p":i,"point":stage.land.anchor(i),"v":values,"fields":fields,"best":values.find(values.max()),"site":kind>0})

func draw_survey():
	var cam=stage.cam
	var scale_px=size.y/cam.size
	var frame=Rect2(Vector2(0.,63.),size-Vector2(0.,63.))
	var hud_zones=[Rect2(10,74,262,259 if game.saga else 151),Rect2(0,size.y-235,288,235),
		Rect2(size.x*.5-312,size.y-154,624,154),Rect2(size.x-272,size.y-206,272,206)]
	if game.scenario or (not game.events.is_empty() and game.turn-game.events[0][0]<=3):
		hud_zones.append(Rect2(size.x-280,79,280,170))
	if game.saga and game.turn==Game.Congress.next_vote(game): hud_zones[0].size.y+=52
	for u in game.units.values():
		if not game.visible[0][u.p]: continue
		var mark=cam.unproject_position(stage.models.party_nodes[u.id].position+Vector3.UP*.75)-Vector2(0,22)
		if game.a.biome[u.p]<=game.a.REEF: mark.y-=maxf(20.,size.y*.28/cam.size)
		hud_zones.append(Rect2(mark-Vector2(24,24),Vector2(48,48)))
	var dy=clampf(scale_px*.29,5.,46.)*sin(deg_to_rad(stage.tilt))
	var available=scale_px*1.38
	var tight=available<54.
	var reach=pow(cam.size*1.58+4.,2)
	for item in survey_tiles:
		if item.point.distance_squared_to(stage.focus)>reach: continue
		var pos=cam.unproject_position(item.point)+Vector2(0,dy)
		if not frame.has_point(pos): continue
		var count=item.fields.size()
		var compact=available<35*count+6
		if compact: count=1
		var width=35*count+(6 if item.v[item.best]>=10 else 0)
		var left=roundf(pos.x-width*.5)
		var y=roundf(pos.y)
		var box=Rect2(left-8,y-14,width+16,28)
		if not frame.encloses(box): continue
		var blocked=false
		for zone in hud_zones:
			if box.intersects(zone):
				blocked=true
				break
		if blocked: continue
		var ink=Color("#081e2fe8")
		var rim=GOLD if item.site else Color("#d8cfa37b")
		if tight and item.p!=hover:
			draw_circle(pos,10,ink,true,-1,true)
			draw_arc(pos,10,0.,TAU,14,TINTS[item.best],1.65,true)
			center(pos.x,pos.y,20,item.v[item.best],14,IVORY)
			continue
		var start=Vector2(left+6,y)
		var end=Vector2(left+width-6,y)
		draw_line(start,end,rim,28)
		draw_line(start,end,ink,26)
		for v in [start,end]:
			draw_circle(v,14,rim,true,-1,true)
			draw_circle(v,13,ink,true,-1,true)
		for j in count:
			var axis=item.best if compact else item.fields[j]
			var x=left+j*35
			icon(SIGNS[axis],Vector2(x+8,y),18,TINTS[axis])
			var n=item.v[axis]
			center(x+26,y,23,n,16,IVORY)
