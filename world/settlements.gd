extends Node3D
const Model=preload("res://world/workshop.gd")
var terrain
var game
var meshes=[]
var wind
var still
var groups={}
var city_nodes={}
var party_nodes={}

func populate(s,g):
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
	var r=RandomNumberGenerator.new()
	r.seed=a.key
	var bins={}
	for i in a.n:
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
	for b in bins:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=meshes[b.z]
		mm.instance_count=bins[b].size()
		for j in mm.instance_count: mm.set_instance_transform(j,bins[b][j])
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
	kit.home(Vector3.ZERO,1.18,roof,true)
	var count=5+c.pop*2+c.built.size()
	for i in count:
		var d=Vector2.from_angle(i*2.39996)*(.285+.127*sqrt(i))
		var p=Vector2(center.x,center.z)+d
		if terrain.height(p)<.04: continue
		var scale=.72+.21*sin(i*21.3)
		kit.home(terrain.point(p)-center,scale,roof.lightened(.11*sin(i)),i==11)
	var n=MeshInstance3D.new()
	n.mesh=kit.mesh()
	n.material_override=still
	n.position=center
	add_child(n)
	var smoke=CPUParticles3D.new()
	smoke.amount=7
	smoke.lifetime=2.2
	smoke.direction=Vector3(.35,1,.04)
	smoke.spread=12
	smoke.gravity=Vector3(.049,0.,0.)
	smoke.initial_velocity_min=.19
	smoke.initial_velocity_max=.28
	smoke.scale_amount_min=.25
	smoke.scale_amount_max=.65
	smoke.color_ramp=Gradient.new()
	smoke.color_ramp.colors=PackedColorArray([Color(.94,.91,.83,.62),Color(.8,.88,.91,0.)])
	var puff=QuadMesh.new()
	var material=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	var mask=GradientTexture2D.new()
	mask.gradient=Gradient.new()
	mask.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	mask.fill=GradientTexture2D.FILL_RADIAL
	mask.fill_from=Vector2(.5,.5)
	mask.fill_to=Vector2(1.,.5)
	material.albedo_texture=mask
	puff.size=Vector2(.20,.20)
	puff.material=material
	smoke.mesh=puff
	smoke.position=Vector3(.35,.24,.0)
	smoke.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(smoke)
	return n

func sync():
	terrain.reveal(game)
	for id in party_nodes.keys():
		if not game.units.has(id):
			party_nodes[id].queue_free()
			party_nodes.erase(id)
	for c in game.cities.values():
		var signature=c.pop*100+c.built.size()
		if city_nodes.has(c.id) and city_nodes[c.id][1]!=signature:
			city_nodes[c.id][0].queue_free()
			city_nodes.erase(c.id)
		if not city_nodes.has(c.id): city_nodes[c.id]=[town(c),signature]
		city_nodes[c.id][0].visible=game.visible[0][c.p]>0
	for u in game.units.values():
		if not party_nodes.has(u.id):
			var n=MeshInstance3D.new()
			n.mesh=meshes[6+u.k]
			n.material_override=still
			add_child(n)
			party_nodes[u.id]=n
		var node=party_nodes[u.id]
		node.position=terrain.anchor(u.p)
		node.visible=game.visible[0][u.p]>0

func march(id,route):
	var node=party_nodes[id]
	var tween=create_tween()
	for i in range(1,route.size()):
		var start=terrain.anchor(route[i-1])
		var end=terrain.anchor(route[i])
		tween.tween_property(node,"position",start.lerp(end,.5)+Vector3.UP*.13,.095)
		tween.tween_property(node,"position",end,.095)
	return tween
