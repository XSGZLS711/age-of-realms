extends Node3D
const Model=preload("res://world/craft.gd")
var terrain
var game
var meshes=[]
var wind
var still
var groups={}
var city_nodes={}
var party_nodes={}
var fields={}
var links={}
var thickets={}
var sailors={}
var at_sea={}
var clock=0.
const PAINT=[Color("#155274"),Color("#a04730"),Color("#336443"),Color("#c5772d")]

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
			10,11: m.caravan(i==10)
		meshes.append(m.mesh())
	for side in g.states.size():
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
		var count=[0,3,23,22,21,25,9,13,5,6,21][b]
		for k in count:
			var p=a.pos[i]+Vector2.from_angle(r.randf()*TAU)*(.28+.64*sqrt(r.randf()))
			var h=s.height(p)
			if h<.035 and b!=a.REEF: continue
			var kind=4
			var size=r.randf_range(.55,1.24)
			match b:
				a.REEF:
					if h<-.21 or r.randf()<.67: continue
					kind=7
					h=-.084
				a.MEADOW:
					if k<2: kind=2
				a.STEPPE:
					kind=5 if k else 2
					if k==0: size*=.61
				a.FOREST: kind=0 if r.randf()<.69 else 2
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
			if b.z not in [4,5,6]:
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
	var roof=[Color("#bc4821"),Color("#39596b"),Color("#634831"),Color("#c5772d")][c.owner]
	clear_site(c.p,center,.89)
	kit.villa(Vector3.ZERO,1.26,roof,-.25,true)
	var count=10+c.pop*2+c.built.size()
	for i in count:
		var d=Vector2.from_angle(i*2.39996)*(.291+.104*sqrt(i))
		var p=Vector2(center.x,center.z)+d
		if terrain.height(p)<.04: continue
		var scale=.72+.21*sin(i*21.3)
		kit.villa(terrain.point(p)-center,scale,roof.lightened(.11*sin(i)),i*1.83,i==11)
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
	smoke.position=Vector3(.10,.67,.03)
	smoke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(smoke)
	return n

func clear_site(p,center,radius):
	var pos=Vector2(center.x,center.z)
	for q in [p]+game.a.near[p]:
		for record in thickets.get(q,[]):
			if record[2].distance_to(pos)<radius:
				record[0].set_instance_transform(record[1],Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.005),Vector3(record[2].x,-1.5,record[2].y)))

func install(kit):
	if kit.verts.is_empty(): return null
	var node=MeshInstance3D.new()
	node.mesh=kit.mesh()
	node.material_override=still
	add_child(node)
	return node

func infrastructure():
	var a=game.a
	var worked={}
	for c in game.cities.values():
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
			if q<p or known[q]!=known[p] or links.has(Vector2i(p,q)): continue
			var route=Model.new()
			route.strip(terrain,p,q)
			links[Vector2i(p,q)]=install(route)
			for j in 6:
				var pos=terrain.anchor(p).lerp(terrain.anchor(q),j*.2)
				clear_site(p,pos,.19)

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
		node.mesh=meshes[6+u.k]

func _process(dt):
	clock+=dt
	for id in at_sea:
		var node=party_nodes[id]
		var phase=clock*1.9+id*2.5
		node.rotation.z=.051*sin(phase)
		node.rotation.x=.042*cos(phase*.74)
		if not node.get_meta("in_transit",false):
			node.position.y=terrain.anchor(at_sea[id]).y+.022+.013*sin(phase)

func sync():
	terrain.reveal(game)
	for id in party_nodes.keys():
		if not game.units.has(id):
			party_nodes[id].queue_free()
			party_nodes.erase(id)
			at_sea.erase(id)
	for c in game.cities.values():
		if not game.visible[0][c.p]:
			if city_nodes.has(c.id): city_nodes[c.id][0].visible=false
			continue
		var signature=c.pop*100+c.built.size()
		if city_nodes.has(c.id) and city_nodes[c.id][1]!=signature:
			city_nodes[c.id][0].queue_free()
			city_nodes.erase(c.id)
		if not city_nodes.has(c.id): city_nodes[c.id]=[town(c),signature]
		city_nodes[c.id][0].visible=game.visible[0][c.p]>0
	infrastructure()
	for u in game.units.values():
		if not party_nodes.has(u.id):
			var n=MeshInstance3D.new()
			n.mesh=meshes[6+u.k]
			n.material_override=still
			add_child(n)
			party_nodes[u.id]=n
		var node=party_nodes[u.id]
		outfit(u.id,u.p)
		node.position=terrain.anchor(u.p)
		node.visible=game.visible[0][u.p]>0

func march(id,route):
	var node=party_nodes[id]
	outfit(id,route[0])
	node.set_meta("in_transit",true)
	node.position=terrain.anchor(route[0])
	var tween=create_tween()
	for i in range(1,route.size()):
		var start=terrain.anchor(route[i-1])
		var end=terrain.anchor(route[i])
		tween.tween_property(node,"position",start.lerp(end,.5)+Vector3.UP*.13,.095)
		tween.tween_callback(outfit.bind(id,route[i]))
		tween.tween_property(node,"position",end,.095)
	tween.tween_callback(node.set_meta.bind("in_transit",false))
	return tween
