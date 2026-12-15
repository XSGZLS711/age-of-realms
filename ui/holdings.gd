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
	if id!=overlays: flash_end=0.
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
	field_cache.clear()
	scouting.clear()
	pulse_end=0.
	if game.fields: study_progress=Study.counts(game,0)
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
		elif Land.can_pave(game,c,i) or game.memory[0].road[i] in [1,Land.PUBLIC]:
			key="route"
			color=SEA if game.memory[0].road[i] else IVORY
		if key=="": continue
		var mark=Districts.code(c,i)
		if game.fields and taken and not mark:
			var farm=game.memory[0].farm[i]
			if farm:
				key=Field.SIGIL[absi(farm)%10] if farm>0 else "work"
				if farm<0: color=GOLD
			var wash=Color("#dfb25836") if i==parcel else (Color("#4dac9d1d") if labor.has(i) else Color("#122a3929"))
			var polygon=Geometry2D.convex_hull(hexagon(i,.91))
			if polygon.size()>3: draw_colored_polygon(polygon.slice(0,polygon.size()-1),wash)
			if i==parcel: marque(i,GOLD,2.1,.88)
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
			var out=Game.Field.value(game,c,i)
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
	if game.fields:
		rural_panel(c,p)
		return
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
		var base=Field.value(game,c,parcel)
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
		if c.sites.has(parcel):
			text_at(x,y+530,328,tr2("完工将替代","Replaces ")+Field.NAMES[c.sites[parcel].kind][lang]+tr2("，撤销可恢复"," on completion. Cancel to restore."),15,GOLD)
		else: text_at(x,y+530,328,tr2("工期含前序项目，按当前产能估算","Includes queue, at current work rate"),15,MUTED)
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
			if m.farm[i]>0:
				if not game.visible[0][i] or not game.cities.has(m.town[i]): continue
				v=Field.value(game,game.cities[m.town[i]],i)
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

const Field=Game.Field
const Study=Game.Findings
var field_cache={}
var study_progress=[]
var pulse_end=0.
var pulse_cell=-1
var pulse_label=""
var ping_lang=0

func field_quote(c,p,k):
	var key=Vector3i(c.id,p,k)
	if not field_cache.has(key): field_cache[key]=Field.preview(game,c,p,k)
	return field_cache[key]

func study_text(t,n):
	if not game.fields: return ""
	var j=Study.index(t,n)
	if j<0: return ""
	var s=game.states[0]
	var topic=Study.TOPICS[j]
	if j in s.findings: return tr2("见闻已记  +","Recorded  +")+str(s.findings[j])+"    ·    "+topic[3+lang]
	if n in s.tracks[t].done: return tr2("已独立完成","Completed independently")
	return topic[3+lang]+"   %d/%d"%[mini(topic[2],study_progress[j]),topic[2]]+tr2("    ·    最多 +","    ·    Up to +")+str(Study.award(game,j))

func field_delta(v):
	var row=PackedStringArray()
	for i in 5:
		if v[i]: row.append([["粮","Food "],["产","Work "],["金","Gold "],["科技","Sci "],["文化","Arts "]][i][lang]+fmt(v[i]))
	return "   ".join(row) if row.size() else tr2("当前无净增益","No net change")

func field_ping(p,word):
	pulse_cell=p
	pulse_label=word
	ping_lang=lang
	pulse_end=time+1.9

func field_effect():
	if managing or ping_lang!=lang or pulse_end<time or pulse_cell<0 or pulse_cell>=game.a.n or not game.visible[0][pulse_cell]: return
	var age=1.-(pulse_end-time)/1.9
	var pos=stage.cam.unproject_position(stage.land.anchor(pulse_cell))
	var fade=clampf((1.-age)*4.,0.,1.)
	var shade=Color(GOLD,fade)
	if age<.7: marque(pulse_cell,Color(GOLD,1.-age/.7),3.,.45+.55*sqrt(age/.7))
	pos.y-=67.+41.*sin(age*1.57)
	var box=Rect2(pos-Vector2(96,18),Vector2(192,36))
	plane(box,Color(NAVY,.91*fade),shade)
	center(pos.x,pos.y,184,pulse_label,17,shade,true)

func rural_card(c,p,k,x,y):
	var v=field_quote(c,p,k)
	var ok=game.states[0].gold>=v.price
	var r=Rect2(x,y,332,69)
	var hot=r.has_point(mouse) and ok
	var ink=GOLD if ok else MUTED
	var hint=Field.DESCR[k][lang]+"\n"+tr2("邻接","Beside ")+game.LABELS[Field.SPECIAL[k]][lang]+tr2("，主产出 +1","  +1 primary yield")
	hint+="\n"+tr2("地块潜力   粮 %d   产 %d   金 %d","Tile potential   Food %d   Work %d   Gold %d")%[v.tile.x,v.tile.y,v.tile.z]
	if not ok: hint=tr2("国库不足","Insufficient gold")+"\n"+hint
	plane(r,TEAL if hot else Color("#162f40"),GOLD if hot else LINE)
	crest(Vector2(x+28,y+34),20,Field.SIGIL[k],TINTS[Field.AXIS[k]])
	text_at(x+58,y+20,165,Field.NAMES[k][lang],19,IVORY if ok else MUTED,0,true)
	text_at(x+202,y+20,116,tr2("开工  %d 金","Start  %d gold")%v.price,16,ink,2)
	var words=tr2("全城  ","City   ")+field_delta(v.delta) if v.employed else tr2("需调配市民，当前闲置","Unstaffed  ·  assign a worker")
	text_at(x+58,y+48,264,words,15,SEA if v.employed else MUTED)
	hit(r,"rural"+str(k),hint,ok)

func rural_panel(c,p):
	var a=game.a
	var x=size.x-377
	var y=82
	var shell=Rect2(x-21,y,374,603)
	plane(shell,NAVY,GOLD,true)
	hit(shell,"panel")
	var staff=game.workforce(c)
	var owned=c.plots.has(p)
	var pinned=c.locks.has(p)
	var current=Districts.code(c,p)
	var pulling=p in staff
	var gold=game.states[0].gold
	var job=c.crew
	var live=not job.is_empty()
	var mature=c.sites.values().any(func(s):return s.days>=Field.MATURITY)
	crest(Vector2(x+18,y+37),19,"claim",GOLD)
	text_at(x+50,y+36,191,place(c)+tr2("  ·  乡建","  ·  Land"),23,GOLD,0,true)
	text_at(x+234,y+36,98,tr2("国库 %d","%d gold")%gold,16,TINTS[2],2)
	text_at(x,y+79,167,tr2("市民 %d   锁定 %d","Labor %d    Pinned %d")%[c.pop,c.locks.size()],16)
	var limit=Land.threshold(game,c)
	text_at(x+160,y+79,172,tr2("扩张  %d / %d  文化","Border  %d / %d  arts")%[c.influence,limit],15,TINTS[4],2)
	bar(x,y+96,332,float(c.influence)/limit,TINTS[4])
	var terrain=a.NAMES[a.biome[p]][lang]+(tr2(" · 河谷"," · River") if a.river[p]>=0 else "")
	if a.goods[p]: terrain+=" · "+a.GOODS[a.goods[p]][lang]
	var label=tr2("在岗","Staffed") if pulling else tr2("闲置","Idle")
	if not owned: label=tr2("城心","Center") if c.p==p else (tr2("区外","Outside") if game.claim[p] else tr2("无主","Free"))
	if current: label=tr2("建成","Built") if current>0 else tr2("预留","Reserved")
	text_at(x,y+130,244,terrain,20,IVORY,0,true)
	text_at(x+249,y+130,83,label,16,SEA,2)
	var v=Field.value(game,c,p)
	for i in 3:
		var px=x+111*i
		draw_rect(Rect2(px,y+151,106,38),Color("#ffffff0e"))
		icon(SIGNS[i],Vector2(px+29,y+170),21,TINTS[i])
		text_at(px+48,y+170,56,fmt(v[i]),18,IVORY)
	if owned:
		button(Rect2(x,y+203,160,41),"lock",tr2("解锁市民","Unpin") if pinned else tr2("锁定市民","Pin worker"),"lock",false,not current and (pinned or c.locks.size()<c.pop),tr2("优先让市民在此工作。人手不足时请先解除其他锁定。","Prioritize this tile. Unpin another if all workers are assigned."),16)
	else:
		button(Rect2(x,y+203,160,41),"claim",tr2("购地  12 金","Annex   12"),"claim",false,Land.border(game,c,p) and gold>=Land.ANNEX,tr2("购买城心两格内相邻的无主地","Buy adjacent land within two tiles"),16)
	button(Rect2(x+170,y+203,162,41),"pave",tr2("已铺路","Road built") if game.roads[p] else tr2("修路  4 金","Road   4"),"route",false,Land.can_pave(game,c,p) and gold>=Land.PAVE,tr2("沿已有道路延伸。连通两城后各加 1 产能和 2 金。","Extend a road. Linked towns gain 1 work and 2 gold."),16)
	divider(x,y+264,332)
	text_at(x,y+287,168,tr2("地方工队","Local crew"),18,GOLD,0,true)
	text_at(x+143,y+287,189,tr2("施工 2 回合  ·  每回合 −1 产","2 turns   ·   −1 work / turn"),15,MUTED,2)
	if live:
		plane(Rect2(x,y+309,332,147),Color("#132f40"),LINE)
		icon(Field.SIGIL[job.kind],Vector2(x+31,y+338),29,GOLD)
		text_at(x+58,y+337,149,Field.NAMES[job.kind][lang],20,IVORY,0,true)
		text_at(x+188,y+337,125,tr2("剩 %d 回合","%d turns left")%job.left,16,SEA,2)
		bar(x+18,y+365,296,float(Field.DURATION-job.left)/Field.DURATION,SEA)
		button(Rect2(x+16,y+389,137,44),"locate_crew",tr2("查看工地","Locate"),"eye",false,true,tr2("将镜头移至工地","Center on this site"),16)
		button(Rect2(x+163,y+389,153,44),"stop_crew",tr2("撤工  退 %d 金","Stop  +%d gold")%(job.paid*job.left/Field.DURATION),"",false,true,tr2("按剩余工期退款，已投入的产能不返还","Refund unused turns. Work spent is lost."),16)
	elif current or not owned:
		center(x+166,y+358,323,game.LABELS[abs(current)][lang] if current else tr2("选择城外的一块辖地","Pick a plot outside the center"),20,IVORY,true)
		center(x+166,y+399,322,tr2("区域与乡建共用土地","Districts share land with rural sites") if current else tr2("青色为在岗，金色可购买","Teal marks workers. Gold marks land for sale."),15,MUTED)
	elif c.sites.has(p):
		var site=c.sites[p]
		text_at(x,y+331,189,Field.NAMES[site.kind][lang],22,IVORY,0,true)
		text_at(x+182,y+331,148,tr2("熟练  %d / 5","Mastery  %d / 5")%site.days,16,SEA,2)
		bar(x,y+357,332,site.days/5.,SEA)
		text_at(x,y+391,332,Field.DESCR[site.kind][lang],16)
		var paired=Field.paired(game,c,p,site.kind)
		text_at(x,y+422,332,(tr2("已协作   ","Paired   ") if paired else tr2("邻接加成   ","Pair with   "))+game.LABELS[Field.SPECIAL[site.kind]][lang]+tr2("  ·  主产出 +1","  ·  +1 primary"),16,SEA if paired else MUTED)
	else:
		var choices=Field.kinds(game,c,p)
		for j in choices.size(): rural_card(c,p,choices[j],x,y+307+76*j)
		if choices.size()<2:
			text_at(x,y+411,332,tr2("沿路或紧邻城心的陆地可设行商驿","Roads or the city center allow inns on land"),15,MUTED)
	divider(x,y+472,332)
	text_at(x,y+497,332,tr2("在岗满 5 回合可切换全城熟练设施的收益","After 5 staffed turns, change all mature sites"),15,MUTED)
	var summary=[["主产出 +1","Primary yield +1"],["科技 +1","Science +1"],["金币 +2","Gold +2"]][c.use_mode][lang]
	button(Rect2(x,y+521,216,52),"crew_mode",Field.MODES[c.use_mode][lang]+"  ·  "+summary,"",false,mature,tr2("循环切换全城熟练设施的收益，每处在岗设施单独结算。","Cycle all mature sites between local supply, science and exports. Staffed sites only."),16)
	button(Rect2(x+225,y+521,107,52),"land",tr2("完成  L","Done  L"),"",true,true,tr2("返回地图  L","Back to map  L"),17)

var scouting={}
var survey_target=-1

func inspect_ring():
	if not game.fields or not game.units.has(selected) or game.units[selected].k!=5: return
	for p in trails.keys()+[tile]:
		var row=game.prospect(0,selected,p)
		if row.is_empty(): continue
		row.cost=trails[p][0] if p!=tile else 0
		scouting[p]=row
	if scouting.is_empty():
		toast(tr2("本回合没有可勘察的合法城址","No visible sites in reach this turn"))
		return
	resources=false
	show_yields=false
	survey_target=tile if scouting.has(tile) else scouting.keys()[0]
	stage.look(tile)
	stage.zoom=clampf(stage.zoom,7.6,10.)
	stage.pan(Vector2(.9,0.))

func survey_panel():
	var u=game.units[selected]
	for p in scouting:
		var pos=stage.cam.unproject_position(stage.land.anchor(p))+Vector2(0.,24.)
		var info=scouting[p]
		var r=Rect2(pos-Vector2(51,18),Vector2(102,36))
		var active=p==survey_target
		var edge=GOLD if active else SEA
		if active: marque(p,GOLD,3.,.85)
		plane(r,TEAL if active or r.has_point(mouse) else SHADE,edge)
		for i in 2:
			icon(SIGNS[i],pos+Vector2(-36+49*i,0),18,TINTS[i])
			center(pos.x-13+49*i,pos.y,27,info.net[i],16,IVORY)
		hit(r,"survey_at"+str(p),tr2("查看首轮净粮食与产能，不移动队伍","Inspect starting food and work. No movement."),true)
	var a=game.a
	var row=scouting[survey_target]
	var x=size.x-352
	var y=86
	var box=Rect2(x-20,y,348,452)
	plane(box,NAVY,GOLD,true)
	hit(box,"panel")
	var at=survey_target==tile
	var soon=u.ap-row.cost>=2
	crest(Vector2(x+20,y+38),19,"map",GOLD)
	text_at(x+51,y+38,251,tr2("城址勘察","Settlement survey"),24,GOLD,0,true)
	var terrain=a.NAMES[a.biome[survey_target]][lang]
	if a.river[survey_target]>=0: terrain+=tr2("  ·  河谷","  ·  River")
	text_at(x,y+82,160,terrain,18,IVORY)
	text_at(x+167,y+82,140,tr2("可立即建城","Settle this turn") if soon else tr2("下回合建城","Settle next turn"),16,SEA if soon else GOLD,2)
	divider(x,y+106,306)
	for i in 3:
		icon(SIGNS[i],Vector2(x+120+73*i,y+131),22,TINTS[i])
	for j in 2:
		var candidate=tile if not j else survey_target
		var ry=y+164+35*j
		draw_rect(Rect2(x,ry-16,307,32),TEAL if j else Color("#ffffff0a"))
		text_at(x+11,ry,82,tr2("原地","Here") if not j else tr2("所选","Selected"),16)
		for i in 3: center(x+120+i*73,ry,58,fmt(scouting[candidate].net[i]) if scouting.has(candidate) else "–",18,TINTS[i])
	text_at(x,y+244,302,tr2("辖地 %d 格    ·    资源 %d 处","%d outer plots   ·   %d resources")%[row.plots,row.goods],17)
	text_at(x,y+274,304,tr2("人口增长约 %d 回合    ·    粮仓约 %d 回合","Growth ~%d turns   ·   Granary ~%d turns")%[row.grow,row.build],16)
	text_at(x,y+310,308,tr2("按当前分工和法令估算，不计新商路","Current labor and laws, before new trade"),15,MUTED)
	text_at(x,y+339,308,tr2("点地图数字比较。移动消耗 ","Click figures to compare. Move cost ")+movement(row.cost),15,SEA)
	button(Rect2(x,y+370,307,54),"settle_here",tr2("原地建城","Found here") if at else tr2("仅移动至所选地块","Move only"),"town" if at else "arrow",true,not at or soon,tr2("在当前位置建城","Found a town on this tile") if at else tr2("先移动，抵达后再决定是否建城","Move first. Choose to settle after arrival."),18)
