extends Node3D
const Model=preload("res://world/greatworks.gd")
var terrain
var game
var meshes=[]
var wind
var still
var groups={}
var city_nodes={}
var party_nodes={}
var fields={}
const Rural=preload("res://world/countryside.gd")
var hamlets={}
var placed=false
var merchants
var links={}
var thickets={}
var sailors={}
var wards={}
var engines={}
var coasters={}
var pruned=[]
var permanent={}
var at_sea={}
var clock=0.
var PAINT=[]
var fashions={}
var traffic={}
var handlers={}
var night=0.
var glow_target=0.

func populate(s,g,report=Callable()):
	terrain=s
	game=g
	var a=g.a
	wind=s.mat(preload("res://world/flora.gdshader"))
	wind.set_shader_parameter("sway",.055)
	still=s.mat(preload("res://world/flora.gdshader"))
	for i in 12:
		var m=Model.new()
		m.rng.seed=90+i
		match i:
			0,1: m.pine(i==1)
			2,3: m.crown(i==3)
			4,5,6: m.grass(i==5,i==6)
			7,8,9:
				for j in 5:
					var tone=[Color("#847e6e"),Color("#bf8954"),Color("#97c7da")][i-7]
					m.stone(Vector3(.11*sin(j*2.4),-.02,.11*cos(j*2.4)),.058+.038*j,tone)
			10,11: m.expedition(i==10)
		meshes.append(m.mesh())
	for side in g.states.size():
		PAINT.append(Color(g.Lineages.PIGMENTS[g.states[side].people]))
		var boat=Model.new()
		boat.skiff(PAINT[side])
		sailors[side]=boat.mesh()
	var r=RandomNumberGenerator.new()
	r.seed=a.key
	var bins={}
	for i in a.n:
		if report.is_valid() and i%(a.w*4)==0:
			report.call(.81+.105*i/a.n)
			await get_tree().process_frame
		var b=a.biome[i]
		if b==a.SEA: continue
		var count=[0,3,20,23,18,21,12,12,5,8,16][b]
		for k in count:
			var p=a.pos[i]+Vector2.from_angle(r.randf()*TAU)*(.28+.64*sqrt(r.randf()))
			var h=s.height(p)
			if h<.035 and b!=a.REEF: continue
			var kind=4
			var size=r.randf_range(.59,1.22)
			# Glades interrupt the even carpet of brush. Keep woodland clumps
			# at the edges of meadows and leave their centers legible.
			if b in [a.STEPPE,a.MEADOW] and k>1:
				if sin(p.x*5.+p.y*2.)+.6*cos(p.y*7.-p.x*3.)<-.27: continue
			match b:
				a.REEF:
					if h<-.21 or r.randf()<.67: continue
					kind=7
					h=-.084
				a.MEADOW:
					if k<2: kind=2
					else: size*=1.45
				a.STEPPE:
					kind=5 if k else 2
					if k==0: size*=.61
					else: size*=1.38
				a.FOREST: kind=0 if r.randf()<.57 else 2
				a.JUNGLE: kind=3 if k%3 else 2
				a.PEAK:
					kind=7
					if h>1.18: continue
					if h<.74: kind=0
				a.HILL: kind=7 if k<5 else (0 if k<8 else 4)
				a.DUNE:
					kind=8
					size*=.69
				a.ICE: kind=9 if k<2 else 1
				a.MARSH: kind=6 if k else 3
			var batch=Vector3i((i%a.w)/8,(i/a.w)/8,kind)
			if not bins.has(batch): bins[batch]=[]
			var basis=Basis(Vector3.UP,r.randf()*TAU).scaled(Vector3(size,size*r.randf_range(.83,1.27),size))
			bins[batch].append(Transform3D(basis,Vector3(p.x,h,p.y)))
	var batch_number=0
	for b in bins:
		if report.is_valid() and batch_number%35==0:
			report.call(.92+.075*batch_number/bins.size())
			await get_tree().process_frame
		batch_number+=1
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=meshes[b.z]
		mm.instance_count=bins[b].size()
		for j in mm.instance_count:
			var t=bins[b][j]
			mm.set_instance_transform(j,t)
			if b.z not in [4,5,6] or g.fields:
				var point=Vector2(t.origin.x,t.origin.z)
				var p=a.closest(point)
				if not thickets.has(p): thickets[p]=[]
				thickets[p].append([mm,j,point])
		var node=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=wind if b.z<7 else still
		if b.z in [4,5,6]: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		groups[node]=b
	sync()

func update_lod(distance):
	for node in groups:
		var kind=groups[node].z
		node.visible=distance<17 or kind not in [4,5,6]

func town(c):
	var kit=Model.new()
	var center=terrain.anchor(c.p)
	var people=game.states[c.owner].people
	var era=game.states[c.owner].era
	var roof=Color(Model.ROOFS[people])
	clear_site(c.p,center,1.05)
	kit.rng.seed=c.id*472
	if game.saga: kit.landmark(people,era,c,PAINT[c.owner])
	else: kit.palace(c.pop,PAINT[c.owner])
	if c.pop>4 and era<5: kit.scale_local(1.13)
	if 18 in c.built: kit.parapet(terrain,center)
	var route=[]
	for i in 57:
		var a=TAU*i/56.
		var pt=Vector2(center.x,center.z)+Vector2.from_angle(a)*.462
		var h=maxf(.092,terrain.height(pt)+.027)
		var rel=Vector3(pt.x,h,pt.y)-center
		if i>0:
			kit.beam(route[-1],rel,.026,Model.PALE if era<4 else Color("#756d62"),6)
			if i%5==0:
				kit.beam(rel,rel+Vector3.UP*.103,.0065,Model.WOOD,5)
				kit.lantern(rel+Vector3.UP*.108,.013)
		route.append(rel)
	var count=4+mini(20,c.pop*2+c.built.size())
	var placed=[]
	for i in 46:
		if placed.size()>=count: break
		var angle=i*2.39996+c.owner*.54
		var d=Vector2.from_angle(angle)*(.533+.052*sqrt(i))
		var p=Vector2(center.x,center.z)+d
		if p.distance_to(game.a.pos[c.p])>.94 or terrain.height(p)<.047: continue
		if placed.any(func(x):return x.distance_to(p)<.207): continue
		var at=terrain.point(p)-center
		var scale=.68+.156*sin(i*21.3)
		var tower=placed.size() in [2,8] and c.pop>2
		if era>=5 and i%3!=0:
			kit.cascade(at,2+(i*7)%(3+era-4),.091,Color("#557782").lightened(.11*sin(i)),people,era)
		elif era==4 and tower: kit.cascade(at,5,.106,Color("#887660"),people,era)
		else: kit.villa(at,scale,roof.lightened(.11*sin(i)),PI*.5-angle,tower)
		if i%3==1: kit.cypress(at+kit.radial(angle+.6)*.126,.64+.18*sin(i))
		placed.append(p)
	# Quays and raised walks span the carved riverbed.
	if game.a.river[c.p]>=0:
		var at=game.a.pos[c.p]
		var other=Vector2(2.*at.x-center.x,2.*at.y-center.z)
		var edge=(other-at).normalized()
		for i in 18:
			var here=at.lerp(other,(i-9)*.102)
			var a=here+edge.orthogonal()*.071
			var b=here-edge.orthogonal()*.071
			var h=maxf(.107,terrain.height(here)+.025)
			var x=Vector3(a.x,h,a.y)-center
			var y=Vector3(b.x,h,b.y)-center
			kit.beam(x,y,.027,kit.OAK if i%2 else kit.PALE,6)
			if i%3==0:
				for post in [x,y]: kit.beam(post-Vector3.UP*.21,post+Vector3.UP*.069,.014,kit.WOOD,6)
	var n=MeshInstance3D.new()
	n.mesh=kit.mesh()
	n.material_override=still
	n.position=center
	add_child(n)
	var smoke=MeshInstance3D.new()
	var puff=QuadMesh.new()
	puff.size=Vector2(.64,.83)
	var smoke_mat=ShaderMaterial.new()
	smoke_mat.shader=preload("res://world/smoke.gdshader")
	puff.material=smoke_mat
	smoke.mesh=puff
	smoke.position=Vector3(.32,.59,.095)
	smoke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(smoke)
	smoke.visible=era<5 or 10 in c.built
	var small=Model.new()
	small.commuter(PAINT[c.owner],era)
	traffic[c.id]=[mount(n,small,Vector3.ZERO),route,3.5 if era<4 else 7.2]
	return n

func clear_site(p,center,radius):
	var pos=Vector2(center.x,center.z)
	for q in [p]+game.a.near[p]:
		for record in thickets.get(q,[]):
			if record[2].distance_to(pos)<radius:
				permanent[record[2]]=true
				record[0].set_instance_transform(record[1],Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.005),Vector3(record[2].x,-1.5,record[2].y)))

func install(kit):
	if kit.verts.is_empty(): return null
	var node=MeshInstance3D.new()
	node.mesh=kit.mesh()
	node.material_override=still
	add_child(node)
	return node

func mount(parent,kit,point):
	var model=MeshInstance3D.new()
	model.mesh=kit.mesh()
	model.material_override=still
	model.position=point
	parent.add_child(model)
	return model

func raise_ward(p,kind,owner):
	var origin=terrain.anchor(p)
	var kit=Model.new()
	kit.rng.seed=p*32+41
	if kind>0:
		clear_site(p,origin,1.09 if kind in [7,8,10,11] or kind>=19 else .85)
	var root=Node3D.new()
	add_child(root)
	root.position=origin
	match kind:
		7:
			kit.mill()
			var wheel=Model.new()
			wheel.wheel()
			engines[p]=mount(root,wheel,Vector3(.0,.211,.181))
			var plot=Model.new()
			plot.field_plot(terrain,p)
			if not plot.verts.is_empty(): mount(root,plot,-origin)
		8:
			kit.academy()
			var sky=Model.new()
			sky.orrery()
			engines[p]=mount(root,sky,Vector3(.0,.731,.0))
			engines[p].rotation.z=.41
		9:
			kit.beacon(PAINT[owner])
			var boat=MeshInstance3D.new()
			boat.mesh=sailors[owner]
			boat.material_override=still
			boat.scale=Vector3.ONE*.54
			root.add_child(boat)
			coasters[p]=boat
			# Berth faces navigable water, independent of camera heading.
			for q in game.a.near[p]:
				if game.a.biome[q]<=game.a.REEF:
					var d=game.a.pos[q]-game.a.pos[p]
					root.rotation.y=atan2(d.x,d.y)
					break
		10:
			kit.foundry()
			var plume=MeshInstance3D.new()
			var puff=QuadMesh.new()
			puff.size=Vector2(.81,1.24)
			var mat=ShaderMaterial.new()
			mat.shader=preload("res://world/smoke.gdshader")
			puff.material=mat
			plume.mesh=puff
			plume.position=Vector3(.17,1.324,-.217)
			plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(plume)
		11: kit.theater()
		19,20,21,22,23,24: kit.draw_work(kind,PAINT[owner])
		_: kit.stakes(PAINT[owner])
	if kind in [8,10,11]:
		for j in 6:
			var r=kit.radial(PI*j*.33333+.379)*.583
			var loc=terrain.point(Vector2(origin.x+r.x,origin.z+r.z))
			if loc.y>.02: kit.cypress(loc-origin,.58+.25*sin(j))
	mount(root,kit,Vector3.ZERO)
	if kind in [9,22]:
		var pier=Model.new()
		var to=game.a.pos[p]
		var nearest=INF
		for q in game.a.near[p]:
			var loc=game.a.pos[q]
			var h=terrain.height(loc)
			if h<.05: continue
			var d=loc.distance_to(game.a.pos[game.cities[game.memory[0].town[p]].p])
			if d<nearest:
				to=loc
				nearest=d
		var dir=(to-game.a.pos[p]).normalized()
		var cross=dir.orthogonal()
		var last=Vector3.ZERO
		for j in 28:
			var at=game.a.pos[p].lerp(to,.156+j*.029)
			var v=terrain.point(at)
			var pier_height=maxf(.105,v.y+.027)
			var pt=Vector3(at.x,pier_height,at.y)
			var normal=Vector3(cross.x,0.,cross.y)*.114
			pier.beam(pt-normal,pt+normal,.033,kit.OAK if j%2 else kit.PALE,6)
			if j%4==0:
				for side in [-1.,1.]:
					var head=pt+normal*side+Vector3.UP*.078
					pier.beam(head-Vector3.UP*.235,head,.015,kit.WOOD)
					if j>0: pier.beam(last+normal*side+Vector3.UP*.078,head,.009,kit.WOOD)
				last=pt
			if v.y>.095 and j>7: break
		if pier.verts.size(): install(pier)
	if kind>0 and kind not in [9,22]:
		var a=game.a
		var town=game.cities[game.memory[0].town[p]]
		var v=a.pos[p]
		var u=a.pos[town.p]
		var d=(u-v).normalized()
		var lane=Model.new()
		var previous=[]
		var hamlet=0
		for i in 19:
			var mid=v.lerp(u,i/18.)+d.orthogonal()*.07*sin(i*PI/9)
			var row=[]
			for j in [-1.,1.]:
				var q=mid+d.orthogonal()*.063*j
				row.append(terrain.point(q,.023))
			if previous.size() and terrain.height(mid)>.049:
				lane.top(previous[0],previous[1],row[1],row[0],Color("#d0ac73").darkened(.03*(i%3)))
				for k in 2: lane.beam(previous[k],row[k],.009,kit.SLATE,4)
			previous=row
			clear_site(a.closest(mid),terrain.point(mid),.27)
			if i in [6,10,14] and hamlet<2:
				for flank in [-1.,1.]:
					var doorstep=mid+flank*d.orthogonal()*(.236+.046*sin(p*i))
					if terrain.height(doorstep)<.071: continue
					var house=terrain.point(doorstep)
					if house.distance_to(origin)<.635 or house.distance_to(terrain.anchor(town.p))<.71: continue
					var other=a.closest(doorstep)
					if other<0 or game.claim[other]!=town.id: continue
					if game.memory[0].area[other] and other!=p: continue
					clear_site(other,house,.32)
					lane.villa(house,.71+.098*sin(i),Color("#b94424"),-d.angle()+.14)
					hamlet+=1
		if lane.verts.size(): mount(root,lane,-origin)
	return root

func districts():
	var known=game.memory[0]
	for p in wards.keys():
		if wards[p][1]!=known.area[p] or wards[p][2]!=known.flag[p]-1:
			wards[p][0].queue_free()
			wards.erase(p)
			engines.erase(p)
			coasters.erase(p)
	for p in game.a.n:
		var k=known.area[p]
		if k and not wards.has(p):
			wards[p]=[raise_ward(p,k,known.flag[p]-1),k,known.flag[p]-1]

func infrastructure():
	districts()
	var a=game.a
	var worked={}
	if game.fields: sync_sites()
	for c in game.cities.values():
		if game.fields: break
		if not game.visible[0][c.p]: continue
		for p in game.workforce(c):
			if not a.biome[p] in [a.MEADOW,a.STEPPE]: continue
			worked[p]=true
			if fields.has(p): continue
			var patch=Model.new()
			patch.field_plot(terrain,p)
			fields[p]=install(patch)
			clear_site(p,terrain.point(a.pos[p]),.68)
	for p in fields.keys():
		if not worked.has(p) and game.visible[0][p]:
			if fields[p]!=null: fields[p].queue_free()
			fields.erase(p)
	var known=game.memory[0].road
	for p in a.n:
		if not known[p]: continue
		for q in a.near[p]:
			if q<p or not known[q] or links.has(Vector2i(p,q)): continue
			if known[q]!=known[p] and not game.passage: continue
			var route=Model.new()
			route.strip(terrain,p,q)
			links[Vector2i(p,q)]=install(route)
			for j in 6:
				var pos=terrain.anchor(p).lerp(terrain.anchor(q),j*.2)
				clear_site(p,pos,.19)

func costume(u):
	var state=game.states[u.owner]
	if u.k!=13 and state.era<4: return meshes[6+u.k]
	var key=Vector3i(u.k,u.owner,state.era)
	if not fashions.has(key):
		var kit=Model.new()
		kit.rng.seed=991+state.people
		if u.k==13: kit.procession(state.people,state.era,PAINT[u.owner])
		elif u.k==5:
			kit.caravan(false)
			kit.lantern(Vector3(.17,.27,.22),.026)
			kit.lantern(Vector3(-.17,.27,.22),.026)
			kit.ring(Vector3(0,.44,0),Vector3.UP,.151,.011,PAINT[u.owner],24)
		else:
			kit.caravan(true)
			kit.orrery()
			kit.scale_local(.83)
		fashions[key]=kit.mesh()
	return fashions[key]

func outfit(id,p):
	if not game.units.has(id) or not party_nodes.has(id): return
	var u=game.units[id]
	var node=party_nodes[id]
	if game.a.biome[p]<=game.a.REEF:
		at_sea[id]=p
		node.mesh=sailors[u.owner]
	else:
		at_sea.erase(id)
		node.rotation=Vector3.ZERO
		node.mesh=costume(u)

func _process(dt):
	clock+=dt
	if not hamlets.is_empty(): tend_sites(dt)
	if not is_equal_approx(night,glow_target):
		night=move_toward(night,glow_target,dt*.78)
		still.set_shader_parameter("lamps",night)
		terrain.sea_material.set_shader_parameter("dusk",night)
	for id in traffic:
		var t=traffic[id]
		if not t[0].is_visible_in_tree(): continue
		var index=fmod(clock*t[2]+id,56.)
		var j=int(index)
		t[0].position=t[1][j].lerp(t[1][j+1],index-j)+Vector3.UP*.023
		t[0].rotation.y=PI-index*TAU/56.
	for p in engines:
		if wards[p][1]==7: engines[p].rotation.x=clock*1.31
		else: engines[p].rotation.y=clock*.44
	for p in coasters:
		var ship=coasters[p]
		ship.position=Vector3(.295*sin(clock*.27),.012+.015*sin(clock*1.54),.66+.074*sin(clock*.45))
		ship.rotation=Vector3(.075*sin(clock*1.28),-.28,.051*cos(clock*1.47))
	for id in at_sea:
		var node=party_nodes[id]
		var phase=clock*1.9+id*2.5
		node.rotation.z=.051*sin(phase)
		node.rotation.x=.042*cos(phase*.74)
		if not node.get_meta("in_transit",false):
			node.position.y=terrain.anchor(at_sea[id]).y+.022+.013*sin(phase)

# Temporarily open the canopy around parties without clearing the forest when they leave.
func place_party(u):
	var a=game.a
	var p=u.p
	var at=terrain.anchor(p)
	if a.biome[p]<=a.REEF or not game.visible[0][p]: return at
	var center=a.pos[p]
	var best=-999.
	var location=Vector2(at.x,at.z)
	var developed=game.memory[0].pop[p]>0 or game.memory[0].area[p]!=0 or game.memory[0].farm[p]!=0
	for i in 21:
		var cand=location if i==0 else center+Vector2.from_angle(i*2.39996)*(.635 if developed else .433)
		var h=terrain.height(cand)
		var low=h
		var high=h
		for j in 6:
			var height=terrain.height(cand+Vector2.from_angle(j*PI/3.)*.32)
			low=minf(low,height)
			high=maxf(high,height)
		var away=cand.distance_to(location)
		var mark=4.*minf(low,.086)-1.6*(high-low)+(.76*away if developed else -.43*away)
		if mark>best:
			best=mark
			at=Vector3(cand.x,maxf(.028,h+.46*(high-h)),cand.y)
	for q in [p]+a.near[p]:
		for entry in thickets.get(q,[]):
			if entry[2].distance_to(Vector2(at.x,at.z))>.542 or permanent.has(entry[2]): continue
			var mm=entry[0]
			var t=mm.get_instance_transform(entry[1])
			pruned.append([mm,entry[1],t,entry[2]])
			t.basis=t.basis.scaled(Vector3.ONE*.22)
			mm.set_instance_transform(entry[1],t)
	return at

func sync():
	for rec in pruned:
		if not permanent.has(rec[3]): rec[0].set_instance_transform(rec[1],rec[2])
	pruned.clear()
	terrain.reveal(game)
	if game.windward:
		if not merchants:
			merchants=preload("res://world/merchant_fleet.gd").new()
			merchants.install(self)
		merchants.sync()
	for id in party_nodes.keys():
		if not game.units.has(id):
			party_nodes[id].queue_free()
			party_nodes.erase(id)
			at_sea.erase(id)
	for c in game.cities.values():
		if not game.visible[0][c.p]:
			if city_nodes.has(c.id): city_nodes[c.id][0].visible=false
			continue
		var signature=[c.pop,c.built.size(),c.owner,game.states[c.owner].era]
		if city_nodes.has(c.id) and city_nodes[c.id][1]!=signature:
			city_nodes[c.id][0].queue_free()
			city_nodes.erase(c.id)
		if not city_nodes.has(c.id): city_nodes[c.id]=[town(c),signature]
		city_nodes[c.id][0].visible=game.visible[0][c.p]>0
	infrastructure()
	for u in game.units.values():
		if not party_nodes.has(u.id):
			var n=MeshInstance3D.new()
			n.mesh=costume(u)
			n.material_override=still
			add_child(n)
			party_nodes[u.id]=n
		var node=party_nodes[u.id]
		outfit(u.id,u.p)
		node.position=place_party(u)
		node.set_meta("camp",node.position)
		node.visible=game.visible[0][u.p]>0

func march(id,route):
	var node=party_nodes[id]
	outfit(id,route[0])
	node.set_meta("in_transit",true)
	node.position=terrain.anchor(route[0])
	var tween=create_tween()
	for i in range(1,route.size()):
		var start=terrain.anchor(route[i-1])
		var end=node.get_meta("camp") if i==route.size()-1 else terrain.anchor(route[i])
		tween.tween_property(node,"position",start.lerp(end,.5)+Vector3.UP*.13,.095)
		tween.tween_callback(outfit.bind(id,route[i]))
		tween.tween_property(node,"position",end,.095)
	tween.tween_callback(node.set_meta.bind("in_transit",false))
	return tween


func encounter(id,cell):
	var actor=party_nodes[id]
	var origin=actor.position
	var dest=terrain.anchor(cell)
	var cue=create_tween()
	var flash=Model.new()
	for i in 3: flash.ring(Vector3.UP*i*.061,Vector3.UP,.312+i*.053,.012,Model.GILT,28)
	var wave=mount(self,flash,dest+Vector3.UP*.14)
	wave.scale=Vector3.ONE*.05
	cue.tween_property(actor,"position",origin.lerp(dest,.5)+Vector3.UP*.16,.19).set_trans(Tween.TRANS_QUAD)
	cue.tween_property(wave,"scale",Vector3.ONE*1.83,.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	cue.parallel().tween_property(wave,"position:y",wave.position.y+.42,.26)
	cue.parallel().tween_property(actor,"position",origin,.22)
	cue.tween_callback(wave.queue_free)
	return cue

func rural_node(p,code,owner):
	var k=absi(code)%10
	var mature=absi(code)>=10
	var root=Node3D.new()
	var origin=terrain.anchor(p)
	root.position=origin
	add_child(root)
	var kit=Rural.new()
	kit.rng.seed=203+p*35
	var moving=null
	if code<0:
		kit.scaffold(int(mature),PAINT[owner])
	else:
		clear_site(p,origin,.76 if k!=3 else .63)
		kit.building(k,terrain,p,origin,mature,PAINT[owner])
		var piece=Rural.new()
		piece.rng.seed=p
		piece.rig(k,PAINT[owner])
		moving=mount(root,piece,[Vector3.ZERO,Vector3(0,.416,.217),Vector3(-.12,.443,0),Vector3(-.08,.665,-.105),Vector3(0,.021,.27),Vector3(.32,.643,-.066)][k])
	mount(root,kit,Vector3.ZERO)
	# Bring a finished building up from the plinth. A save reload is a still
	# reconstruction, so do not replay last turn's construction on load.
	if placed and game.visible[0][p]:
		root.position.y-=.137
		var t=root.create_tween()
		t.tween_property(root,"position:y",origin.y,.52).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return {"node":root,"piece":moving,"kind":k,"code":code,"owner":owner,"working":false,"rate":0.,"phase":p*.71}

func sync_sites():
	var m=game.memory[0]
	for p in hamlets.keys():
		if hamlets[p].code!=m.farm[p] or hamlets[p].owner!=m.flag[p]-1:
			hamlets[p].node.queue_free()
			hamlets.erase(p)
	var busy={}
	for c in game.cities.values():
		if c.sites.is_empty() or not game.visible[0][c.p]: continue
		for p in game.workforce(c): busy[p]=true
	for p in m.farm.size():
		if not m.farm[p]: continue
		if not hamlets.has(p): hamlets[p]=rural_node(p,m.farm[p],m.flag[p]-1)
		var h=hamlets[p]
		h.working=busy.has(p) and game.visible[0][p]
		if h.code<0:
			# Temporarily clear brush while the foundations are in place.
			var pos=Vector2(h.node.position.x,h.node.position.z)
			for q in [p]+game.a.near[p]:
				for e in thickets.get(q,[]):
					if e[2].distance_to(pos)>.54 or permanent.has(e[2]): continue
					pruned.append([e[0],e[1],e[0].get_instance_transform(e[1]),e[2]])
					e[0].set_instance_transform(e[1],Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.005),Vector3.DOWN*3.))
	placed=true

func tend_sites(dt):
	for p in hamlets:
		var h=hamlets[p]
		if h.code<0 or not game.visible[0][p]: continue
		var n=h.piece
		h.rate=move_toward(h.rate,1. if h.working else 0.,dt*.98)
		h.phase+=dt*h.rate
		var t=h.phase
		match h.kind:
			1: n.rotation.z=-t*1.32-.076*sin(t*1.8)
			2,5:
				n.rotation.x=.109+.095*sin(clock*3.+p)+.035*sin(clock*4.7+p)
				n.rotation.y=.13*sin(clock*2.75+p)
			3: n.rotation.y=.34+sin(t*.94)*1.41
			4:
				n.position.x=.256*sin(t*.79)
				n.position.z=.286+.078*cos(t*1.58)
				n.position.y=.02+.013*sin(clock*1.74+p)
				n.rotation=Vector3(.074*sin(clock*1.65+p),-.295+.32*sin(t*.79),.053*sin(clock*1.96+p))
