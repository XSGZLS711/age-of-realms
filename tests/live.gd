extends "res://tests/play.gd"
# Entire campaign driven by ordinary orders. Automated management uses the same
# action rules as a rival. No additional state or free exploration is granted.
const NORMAL=Vector2i(1280,800)
const WIDE=Vector2i(1280,720)

func capture(label,resolution):
	var window=get_window()
	window.size=resolution
	view.last_motion=view.time+1.
	# Let both the OS window and canvas stretch settle before reading pixels.
	for frame in 12:
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if frame>=2 and get_viewport().get_texture().get_size()==Vector2(resolution): break
	var image=get_viewport().get_texture().get_image()
	assert(image.get_size()==resolution,"Unexpected drawable size at "+label)
	var root=ProjectSettings.globalize_path("res://").path_join("../work/v6/")
	DirAccess.make_dir_recursive_absolute(root)
	assert(image.save_jpg(root+label+".jpg",.944)==OK)
	print("CAPTURE ",label," ",image.get_size()," lang ",view.lang)

func shot(label):
	await get_tree().create_timer(.45 if not headless else .01).timeout
	if not headless:
		await capture(label,NORMAL)
		if label not in ["English","Skyline48","Night48","Skyline56","Night56"]:
			# Cinematic input is locked to skip/stay, so set the QA locale
			# on the viewport directly rather than sending a blocked command.
			var original=view.lang
			view.lang=1
			await capture(label+"Wide",WIDE)
			assert(view.lang==1)
			view.lang=original
			get_window().size=NORMAL
			await get_tree().process_frame
			await get_tree().process_frame
	print("FRAME ",label,"  ",view.page,"  ",view.overlays,"  ",view.hits.size())

func compare_details(label):
	var before=view.game.snapshot().duplicate(true)
	var where=[view.stage.zoom,view.stage.yaw,view.stage.tilt,view.stage.target]
	assert(not view.fast_picture)
	await sample_frames(label+" HUD")
	await press("prefs")
	await press("quality")
	assert(view.fast_picture and not view.stage.env.ssao_enabled)
	if label=="Early": await shot("Graphics")
	await press("close")
	await shot(label+"Fast")
	await sample_frames(label+" Performance")
	await press("prefs")
	await press("quality")
	await press("close")
	assert(not view.fast_picture and view.stage.env.ssao_enabled and where==[view.stage.zoom,view.stage.yaw,view.stage.tilt,view.stage.target])
	assert(before==view.game.snapshot() and is_equal_approx(get_viewport().scaling_3d_scale,1.))
	print("PASS ",label," graphics presets, restored framing, unchanged orders")

func sample_frames(label):
	if headless: return
	# Sample settled gameplay only. Exclude screen capture and window resizing.
	for warmup in 15: await RenderingServer.frame_post_draw
	var times=[]
	var previous=Time.get_ticks_usec()
	for frame in 90:
		await RenderingServer.frame_post_draw
		var now=Time.get_ticks_usec()
		times.append((now-previous)/1000.)
		previous=now
	times.sort()
	print("TIMING ",label," ",get_window().size," n=",times.size()," median_ms=",times[45]," p95_ms=",times[85])

func check_tree():
	var nodes=[]
	for h in view.hits:
		if h[1].begins_with("node"):
			assert(view.tree_box.encloses(h[0]))
			assert(not nodes.has(h[1]))
			nodes.append(h[1])
	assert(nodes.size()==3*view.tree_columns)
	return nodes

func inspect_atlas():
	for i in 3: await press("less")
	var nodes=check_tree()
	assert(nodes.size()==24 and nodes.has("node23") and nodes.has("node0"))
	await shot("AllAges")
	for i in 4: await press("more")
	assert(view.tree_columns==4)
	var dx=view.tree_step()*1.1
	var saved=view.game.snapshot().duplicate(true)
	var point=view.tree_box.get_center()
	var press_event=InputEventMouseButton.new()
	press_event.button_index=MOUSE_BUTTON_LEFT
	press_event.position=point
	press_event.pressed=true
	view._input(press_event)
	var before=view.first_age()
	var drag=InputEventMouseMotion.new()
	drag.position=point-Vector2(dx,0.)
	drag.relative=Vector2(-dx,0.)
	view._input(drag)
	press_event.pressed=false
	press_event.position=drag.position
	view._input(press_event)
	await get_tree().process_frame
	await get_tree().process_frame
	assert(view.first_age()==before+1 and saved==view.game.snapshot())
	check_tree()
	await press("less")
	await press("paths0")
	print("PASS eight-age overview, zoom, drag, node bounds and unchanged orders")

func press(key):
	await get_tree().process_frame
	click(key)
	await get_tree().process_frame

# Optional video evidence. Only camera and HUD state are varied, never game data.
func footage(p,number,wide=false):
	if headless or not OS.get_cmdline_user_args().has("--film"): return
	var dir=ProjectSettings.globalize_path("res://").path_join("../qa6/take%d/"%number)
	DirAccess.make_dir_recursive_absolute(dir)
	var camera=view.stage
	var pose=[camera.target,camera.yaw,camera.zoom,camera.tilt,view.landscape]
	var before=view.game.snapshot().duplicate(true)
	view.landscape=true
	camera.zoom=6.3 if wide else 4.25
	camera.yaw=.02
	camera.tilt=38.
	camera.look(p,true)
	for step in 7: await get_tree().process_frame
	for step in 90:
		var t=step/89.
		camera.yaw=.02+.58*t
		camera.zoom=(6.3 if wide else 4.25)-.67*t
		camera.update_cam(1.)
		await RenderingServer.frame_post_draw
		var frame=get_viewport().get_texture().get_image()
		assert(frame.save_jpg(dir+"%04d.jpg"%step,.928)==OK)
		await get_tree().process_frame
	camera.target=pose[0]
	camera.yaw=pose[1]
	camera.zoom=pose[2]
	camera.tilt=pose[3]
	view.landscape=pose[4]
	camera.update_cam(1.)
	assert(before==view.game.snapshot())
	print("FILM captured ",number)

func run(hud):
	view=hud
	headless=DisplayServer.get_name()=="headless"
	view.audio.enabled=false
	view.audio.score.stop()
	if not headless: get_window().size=NORMAL
	await shot("Title")
	await press("new")
	await press("people7")
	await shot("Realms")
	await press("people4")
	await press("start")
	await ready_world()
	var g=view.game
	assert(g.saga and g.states[0].people==4 and g.states.size()==4)
	await shot("Landing")
	var prior=g.snapshot().duplicate(true)
	await press("survey_city")
	assert(view.scouting.has(view.tile) and view.scouting.size()>=2)
	var here=view.scouting[view.tile].net
	var elsewhere=view.scouting.keys().filter(func(i):return i!=view.tile)[0]
	await press("survey_at"+str(elsewhere))
	assert(view.survey_target==elsewhere)
	await shot("Survey")
	await press("survey_city")
	assert(view.scouting.is_empty() and prior==g.snapshot())
	await press("yields")
	assert(view.show_yields and not view.resources and not view.survey_tiles.is_empty())
	for entry in view.survey_tiles:
		var v=g.a.income(entry.p)
		assert(g.seen[0][entry.p] and entry.v==[v.x,v.y,v.z])
	await shot("Yields")
	await press("resources")
	assert(view.resources and not view.show_yields and view.survey_tiles.is_empty())
	await press("resources")
	assert(prior==g.snapshot())
	print("PASS explored tile yields, exclusive lenses and unchanged world")
	await press("found")
	var id=view.selected
	var c=g.cities[id]
	assert(g.fields and g.yields_of(c)==here)
	print("PASS previewed reachable settlements and predicted actual city income")
	var old_budget=g.states[0].gold
	await press("land")
	var plot0=view.parcel
	var initial=g.Field.kinds(g,c,plot0)[0]
	await shot("Fieldwork")
	await press("rural"+str(initial))
	assert(c.crew.p==plot0 and view.stage.models.hamlets[plot0].code==-initial)
	await press("locate_crew")
	await shot("Foundations")
	await press("stop_crew")
	assert(g.states[0].gold==old_budget and c.crew.is_empty())
	await press("land")
	await press("paths0")
	await shot("Study")
	await press("node1")
	assert(g.states[0].tracks[0].queue==[1])
	await press("paths1")
	await press("node0")
	await press("close")
	await press("production")
	await press("works1")
	await press("add12")
	await press("add13")
	assert(c.queue==[0,12,13])
	await shot("Council")
	await press("gallery")
	assert(view.overlays=="wonders" and view.monument==19)
	await shot("Wonders")
	if not headless:
		await press("spin")
		assert(not view.studio.spinning)
		await press("spin")
	for k in range(20,25):
		await press("exhibit"+str(k))
		assert(view.monument==k)
		await shot("Model"+str(k))
	await press("exhibit19")
	await press("district19")
	assert(view.blueprint==19 and view.candidates.has(view.parcel))
	await shot("Placement")
	await press("abort")
	assert(view.overlays=="wonders" and not view.managing)
	await press("district19")
	var plot=view.parcel
	await press("plot"+str(plot))
	await press("reserve")
	assert(c.areas.get(19,-1)==plot and c.queue==[0,12,13,19])
	for j in [3,2,1]: await press("up"+str(j))
	assert(c.queue[0]==19 and g.price(c)==0)
	print("PASS wonder catalog, all six models, abort, reserve and queue order")
	await press("close")
	await press("guide")
	await shot("Guide")
	await press("close")
	await press("foreign")
	await shot("Horizon")
	await press("close")
	var celebrated=false
	for iter in 120:
		if g.results.size(): break
		if g.turn==3:
			assert(c.sites.size()>0)
			var site=c.sites.keys()[0]
			view.stage.zoom=5.1
			view.stage.look(site,true)
			await shot("Harvest")
			await footage(site,1)
		if g.turn==10:
			await press("save")
			var data=g.snapshot().duplicate(true)
			await press("prefs")
			await press("load")
			await press("restore")
			await ready_world()
			g=view.game
			assert(data==g.snapshot())
			c=g.cities[id]
		if g.turn==12:
			view.choose(id)
			var target=-1
			for cell in c.sites:
				if c.sites[cell].days==5 and cell not in c.areas.values():
					target=cell
					break
			assert(target>=0)
			var previous=c.use_mode
			await press("land")
			view.order("plot"+str(target))
			await press("crew_mode")
			await shot("Stewardship")
			await press("crew_mode")
			await press("crew_mode")
			assert(c.use_mode==previous)
			await press("land")
			await footage(c.p,2,true)
			print("PASS land panel, funded order, crew location, refund, yield modes and models")
		if g.turn==15:
			view.choose(id)
			view.stage.zoom=5.7
			view.stage.tilt=39.
			await shot("Dawn")
			await compare_details("Early")
		if g.turn==30 and 19 in c.built:
			view.choose(id)
			await press("production")
			await press("gallery")
			var data=g.snapshot().duplicate(true)
			var pose=[view.stage.target,view.stage.yaw,view.stage.zoom,view.stage.tilt,view.stage.grid]
			await press("wonder_tour")
			assert(view.overlays=="dedication" and view.monument==19)
			view.pilot_flight(3.6)
			await shot("Tour")
			await press("end_flight")
			assert(view.overlays=="wonders" and view.flight_pose.is_empty())
			assert(data==g.snapshot() and pose==[view.stage.target,view.stage.yaw,view.stage.zoom,view.stage.tilt,view.stage.grid])
			await press("wonder_tour")
			await press("stay_flight")
			assert(view.overlays=="" and view.selected==id and view.stage.zoom==5.2)
			await press("production")
			await press("gallery")
			await press("wonder_focus")
			assert(view.overlays=="")
			await shot("Spring")
		if g.turn==32:
			await press("cities")
			assert(view.overlays=="cities" and view.ledger_rows.size()==g.states[0].count)
			await press("townSort1")
			assert(view.ledger_sort==1)
			var last=100000
			var total=[0,0,0,0,0]
			for entry in view.ledger_rows:
				assert(g.cities[entry.id].owner==0 and entry.v[1]<=last)
				last=entry.v[1]
				for j in 5: total[j]+=g.yields_of(g.cities[entry.id])[j]
			assert(total==view.ledger_totals)
			await shot("Cities")
			if view.ledger_rows.size()>5:
				await press("townNext")
				assert(view.ledger_page==1)
				await press("townPrev")
			await press("townSort2")
			var first=view.ledger_rows[0].id
			var old=g.snapshot().duplicate(true)
			for j in 4:
				await press("townFocus"+str(first))
				assert(view.ledger_rows[0].v==g.yields_of(g.cities[first]))
			assert(old==g.snapshot())
			await press("townPick"+str(first))
			assert(view.selected==first and view.overlays=="")
			await press("cities")
			await press("townWork"+str(first))
			assert(view.selected==first and view.overlays=="production")
			await press("close")
			print("PASS city list, private totals, ordering, focus, navigation and return to production")
			await press("paths0")
			await inspect_atlas()
			await press("east")
			await shot("Knowledge")
			await press("paths1")
			await shot("Civics")
			await press("close")
			await press("foreign")
			assert(view.guest>0)
			await shot("Diplomacy")
			await press("chamber")
			await press("edict2")
			await press("vote0")
			assert(g.states[0].offer==10)
			await shot("Congress")
			await press("close")
			await press("score")
			await shot("Victory")
			await press("close")
			view.order("lang")
			await press("foreign")
			await shot("English")
			await press("close")
			view.order("lang")
		if g.turn==48 or g.turn==56:
			view.choose(id)
			view.stage.zoom=5.2
			view.stage.yaw=.33
			view.stage.tilt=39.
			view.stage.look(c.p,true)
			await shot("Metropolis"+str(g.turn))
			if g.turn==56: await compare_details("Late")
			if g.turn==48: await footage(c.p,3,true)
			view.landscape=true
			await shot("Skyline"+str(g.turn))
			view.order("dusk")
			if not headless:
				await get_tree().create_timer(1.51).timeout
				assert(is_equal_approx(view.stage.land.sea_material.get_shader_parameter("dusk"),1.))
			await shot("Night"+str(g.turn))
			view.order("dusk")
			view.landscape=false
		g.automate(0)
		view.order("turn")
		await idle()
		if view.overlays=="dedication":
			if view.monument==19:
				celebrated=true
				view.pilot_flight(2.8)
				await shot("Dedication")
				await press("end_flight")
			else: view.pilot_flight(8.)
			assert(view.overlays=="" and view.flight_pose.is_empty())
		if g.turn%10==0: print("TURN ",g.turn," cities ",g.cities.size()," age ",g.states[0].era)
	assert(celebrated)
	print("PASS in-world dedication, replay, skip, unchanged camera, grid and simulation")
	assert(g.ending>=0 and view.overlays=="finish")
	var finished=[]
	for town in g.cities.values():
		for k in town.built:
			if k in g.Wonders.IDS:
				assert(k not in finished)
				finished.append(k)
				assert(view.stage.models.wards.has(town.areas[k]) or not g.seen[0][town.areas[k]] or not g.visible[0][town.areas[k]])
	print("WONDERS completed ",finished," player first site ",c.built.has(19))
	await shot("Verdict")
	if not g.states[0].fallen:
		await press("continue")
		assert(g.continued and g.results.size())
		await press("turn")
		await idle()
		assert(g.turn>g.final_turn)
		print("PASS continued to ",g.turn)
	print("LAYOUT overflow count ",view.clipped_labels.size())
	print("PASS real controls, overlays, dual trees, cohort, chamber, embassy, save roundtrip, result ",g.ending," turn ",g.final_turn)
	get_tree().quit()
