extends Node3D
const Shop=preload("res://world/exchanges.gd")
const Rules=preload("res://core/caravans.gd")
const UP=Vector3.UP
var ports={}
var active={}
var templates={}
var elapsed=0.
var harbor
var game
var terrain

func install(models):
	harbor=models
	game=models.game
	terrain=models.terrain
	models.add_child(self)

func part(parent,slot,k,at=Vector3.ZERO):
	var key=slot+str(k)
	if not templates.has(key):
		var kit=Shop.new()
		kit.rng.seed=711+k
		match slot:
			"boat": kit.freighter(Shop.CANVAS[k])
			"car": kit.wagon(Shop.CANVAS[k])
			"pony": kit.pony(Shop.CANVAS[k])
			"leg": kit.shin()
			"wheel": kit.wagon_wheel()
			"pennant": kit.vane(k)
			"dock","fair": kit.exchange(k,slot=="dock")
			"spray":
				for d in [-1.,1.]:
					for n in 14:
						var u=n/14.
						var p=Vector3(.22-u*.98,.012,(.192+.126*u)*d)
						kit.beam(p,p+Vector3(-.054,.0,d*.011),.008+.006*sin(u*PI),Color("#aefcef"),4)
		templates[key]=kit.mesh()
	var model=MeshInstance3D.new()
	model.mesh=templates[key]
	model.material_override=harbor.still
	model.position=at
	parent.add_child(model)
	return model

func build_port(p):
	var h=game.fairs[p]
	var water=game.a.biome[p]<=1
	var at=terrain.anchor(p)
	at.y+=.118 if water else .076
	harbor.clear_site(p,at,.765)
	var building=part(self,"dock" if water else "fair",h,at)
	building.rotation.y=.26*sin(p)
	var flag=part(building,"pennant",h)
	# One short-range pool of lantern light per visible market. No shadows.
	var lamp=OmniLight3D.new()
	lamp.position=Vector3(.0,.53,.46)
	lamp.light_color=Color("#ffae59")
	lamp.omni_range=1.36
	lamp.omni_attenuation=1.18
	lamp.visible=false
	building.add_child(lamp)
	ports[p]=[building,flag,lamp]

func waypoint(r,j):
	var a=terrain.anchor(r.path[j])
	var last=r.path.size()-1
	if j==0 or j==last:
		var b=terrain.anchor(r.path[1 if j==0 else j-1])
		var dir=(b-a).normalized()
		a+=dir*(.96 if game.a.biome[r.path[j]]<=1 else .78)+dir.cross(UP)*.35
		if game.a.biome[r.path[j]]<=1: a.y=.013
		else: a.y=maxf(.061,terrain.height(Vector2(a.x,a.z)))
	return a

func vessel(r):
	var root=Node3D.new()
	add_child(root)
	var ship=part(root,"boat",r.kind)
	var spray=part(ship,"spray",0)
	var cart=part(root,"car",r.kind)
	var horse=part(cart,"pony",r.kind)
	var axles=[]
	var feet=[]
	for i in [-1.,1.]:
		for j in [-1.,1.]:
			axles.append(part(cart,"wheel",0,Vector3(.177*i,.12,.186*j)))
			feet.append(part(horse,"leg",0,Vector3(.513+.102*i,.17,.042*j)))
	var index=Rules.offset(r)
	var neighbor=clampi(index+(-1 if r.step>=Rules.duration(r)/2 else 1),0,r.path.size()-1)
	var pos=waypoint(r,index)
	root.position=pos
	var dir=waypoint(r,neighbor)-pos
	root.rotation.y=-atan2(dir.z,dir.x)
	var state={"body":root,"cart":cart,"boat":ship,"wheels":axles,"pony":horse,"feet":feet,"spray":spray,"step":r.step,
		"points":[pos],"retiring":false,"travel":1.,"time":0.,"index":index,"contract":r,"stride":0.,"phase":r.source*.82}
	animate(state,0.)
	return state

func launch_motion(state,index):
	var path=[state.body.position]
	var j=state.index
	while j!=index:
		j+=signi(index-j)
		path.append(waypoint(state.contract,j))
	state.points=path
	state.index=index
	state.travel=0.
	state.time=.91*maxi(1,path.size()-1)

func sync():
	for p in game.fairs:
		if not game.seen[0][p]: continue
		if not ports.has(p): build_port(p)
		ports[p][0].visible=game.seen[0][p]>0
	for id in active.keys():
		var state=active[id]
		if state.retiring: continue
		var r=state.contract
		if game.convoys.get(id)==r: continue
		active.erase(id)
		if game.turn==r.signed+Rules.duration(r) and state.step+1==Rules.duration(r):
			state.retiring=true
			launch_motion(state,0)
			active[-id]=state
		else: state.body.queue_free()
	for id in game.convoys:
		var r=game.convoys[id]
		var p=r.path[Rules.offset(r)]
		var live=r.side==0 or game.visible[0][p]
		if not live:
			if id in active:
				active[id].body.queue_free()
				active.erase(id)
			continue
		if id not in active: active[id]=vessel(r)
		var state=active[id]
		if state.step!=r.step:
			launch_motion(state,Rules.offset(r))
			state.step=r.step
		if game.a.biome[p]>1:
			var pos=waypoint(r,Rules.offset(r))
			for entry in harbor.thickets.get(p,[]):
				if entry[2].distance_to(Vector2(pos.x,pos.z))>.575 or harbor.permanent.has(entry[2]): continue
				var t=entry[0].get_instance_transform(entry[1])
				harbor.pruned.append([entry[0],entry[1],t,entry[2]])
				t.basis=t.basis.scaled(Vector3.ONE*.18)
				entry[0].set_instance_transform(entry[1],t)

func animate(s,dt):
	var body=s.body
	var phase=elapsed*1.91+s.phase
	var moving=s.travel<1. and s.points.size()>1
	if moving:
		s.travel=minf(1.,s.travel+dt/s.time)
		var t=smoothstep(0.,1.,s.travel)*(s.points.size()-1)
		var i=mini(s.points.size()-2,int(t))
		var d=s.points[i+1]-s.points[i]
		var pos=s.points[i]+d*(t-i)
		var flat=Vector2(pos.x,pos.z)
		pos.y=maxf(.014,terrain.height(flat)+.016)
		s.stride+=Vector2(body.position.x,body.position.z).distance_to(flat)
		body.position=pos
		body.rotation.y=lerp_angle(body.rotation.y,-atan2(d.z,d.x),minf(1.,dt*13.))
	var afloat=body.position.y<.047
	s.cart.visible=not afloat
	s.boat.visible=afloat
	if afloat:
		s.boat.position.y=.018*sin(phase)
		s.boat.rotation=Vector3(.068*cos(phase),.044*sin(phase*.45),.037*sin(phase*.91))
		s.spray.visible=moving
		s.spray.position.y=.004-s.boat.position.y
	else:
		var pos=Vector2(body.position.x,body.position.z)
		var fwd=Vector2.from_angle(-body.rotation.y)
		var front=maxf(0.,terrain.height(pos+fwd*.32))
		var rear=maxf(0.,terrain.height(pos-fwd*.32))
		s.cart.rotation.z=clampf(atan2(front-rear,.64),-.44,.44)
		s.cart.position.y=maxf(.0,(front+rear)*.5-body.position.y)+.007
		for axle in s.wheels: axle.rotation.z=-s.stride/.12
		var pace=s.stride*TAU/.48
		s.pony.position.y=.004*sin(phase)+(.009*absf(sin(pace)) if moving else 0.)
		for i in 4:
			var arc=sin(pace+i*1.57)
			s.feet[i].rotation.z=.48*arc if moving else .015*sin(phase+i)
			s.feet[i].position.y=.17+(.026*maxf(0.,cos(pace+i*1.57)) if moving else .0)

func _process(dt):
	elapsed+=dt
	# Orthographic zoom changes camera size, never its 40-unit orbit radius.
	var cam=get_viewport().get_camera_3d()
	var strength=harbor.night*(1.-smoothstep(10.,17.,cam.size)) if cam else 0.
	for p in ports:
		var lights=ports[p][2]
		lights.visible=strength>.01 and game.visible[0][p]>0 and cam.is_position_in_frustum(lights.global_position)
		if not game.visible[0][p]: continue
		if lights.visible: lights.light_energy=strength*(1.72+.064*sin(p+elapsed*5.2))
		ports[p][1].rotation.x=.118*sin(elapsed*2.7+p)+.03*sin(elapsed*6.6)
	for id in active.keys():
		var s=active[id]
		animate(s,dt)
		if s.retiring and s.travel>=1.:
			s.body.queue_free()
			active.erase(id)
