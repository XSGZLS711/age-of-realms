extends "res://tests/live.gd"
# Drive the public controls. Optional shots capture only the game's viewport.
func clip(number,count,orbit=false):
	if headless or not OS.get_cmdline_user_args().has("--record"): return
	var dir=ProjectSettings.globalize_path("res://").path_join("../work/film/%d/"%number)
	DirAccess.make_dir_recursive_absolute(dir)
	var stage=view.stage
	var before=view.game.snapshot().duplicate(true)
	var start=stage.yaw
	var base=stage.zoom
	for j in count:
		view.last_motion=view.time+1.
		view.flash_end=0.
		if orbit:
			stage.yaw=start+.68*float(j)/count
			stage.zoom=base-.55*float(j)/count
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var f=get_viewport().get_texture().get_image()
		assert(f.get_size()==NORMAL)
		assert(f.save_jpg(dir+"%04d.jpg"%j,.95)==OK)
	assert(view.game.snapshot()==before)

func run(hud):
	view=hud
	headless=DisplayServer.get_name()=="headless"
	if not headless: get_window().size=NORMAL
	await get_tree().process_frame
	await press("new")
	await press("people4")
	await press("start")
	await ready_world()
	var g=view.game
	assert(g.windward and g.passage and g.fairs.size()>0)
	await press("found")
	var id=view.selected
	var c=g.cities[id]
	await shot("HomePort")
	var old=g.snapshot().duplicate(true)
	var camera=[view.stage.target,view.stage.zoom,view.stage.yaw,view.stage.tilt]
	await press("trade")
	assert(view.overlays=="routes" and view.charters.size()>=2)
	var quay=view.itinerary().p
	assert(g.a.biome[quay]==1)
	await press("freight2")
	var offer=g.Convoy.quote(g,c,view.itinerary(),2)
	assert(view.preview_due(view.itinerary(),offer)==[0,0,0,1,0])
	await shot("TradeAtlas")
	await clip(1,88)
	await press("portAt1")
	assert(view.charter_kind==2 and view.itinerary().p==view.charters[1].p)
	await press("destBack")
	await press("destNext")
	assert(view.itinerary().p!=quay)
	var inland=view.itinerary().p
	await shot("HillRoute")
	await press("routeClose")
	assert(view.overlays=="" and g.snapshot()==old)
	assert(camera==[view.stage.target,view.stage.zoom,view.stage.yaw,view.stage.tilt])
	await press("trade")
	await press("freight1")
	await press("sign")
	assert(g.convoys[id].kind==1 and view.overlays=="")
	await press("trade")
	await press("recall")
	assert(id in g.convoys)
	await press("recall")
	assert(not id in g.convoys)
	await press("freight2")
	await press("sign")
	var fleet=view.stage.models.merchants
	assert(id in fleet.active and quay in fleet.ports)
	assert(g.convoys[id].kind==2 and view.overlays=="")
	var length=g.Convoy.duration(g.convoys[id])
	var expected=g.convoys[id].gain
	var start=g.turn
	for i in length:
		if i==0:
			view.stage.zoom=4.55
			view.stage.tilt=37.
			view.stage.look(g.convoys[id].path[1],true)
			view.landscape=true
			await clip(2,40)
		if i in [1,2]:
			view.landscape=true
			view.stage.zoom=4.35
			view.stage.look(g.convoys[id].path[i+1],true)
		if i==3:
			view.landscape=false
			await get_tree().process_frame
			await get_tree().process_frame
			await press("trade")
			assert(view.itinerary().p==quay and view.underway())
			assert(g.Convoy.accrued(view.itinerary(),3)==[0,0,0,4,1])
			assert(g.Districts.ledger(g,c).rows[4]==[0,0,0,0,1])
			assert(g.memory[0].road[view.itinerary().path[1]]==1)
			await shot("Return")
			await clip(5,73)
			await press("follow")
			assert(view.overlays=="")
		if view.landscape: view.order("turn")
		else: await press("turn")
		await idle()
		if i==0:
			await clip(3,56)
			await shot("Wagon")
			view.landscape=false
		elif i==1:
			await clip(4,62)
			await shot("Sail")
			view.landscape=false
		elif i==2:
			await shot("Quay")
			await clip(6,92,true)
			view.stage.twilight()
			await clip(7,90,true)
			if not headless: await get_tree().create_timer(1.45).timeout
			if not headless:
				assert(fleet.ports[quay][2].visible and fleet.ports[quay][2].light_energy>1.)
				assert(view.audio.title=="windward" and view.audio.score.playing and view.audio.passage_level>.6)
				print("PASS native dock lights and synchronized audio playback")
			await shot("QuayDusk")
			view.stage.twilight()
			view.landscape=false
	assert(g.turn==start+length and g.states[0].delivery.gain==expected and not g.convoys.has(id))
	await get_tree().process_frame
	await press("trade")
	await shot("Receipt")
	await clip(8,79)
	await press("routeClose")
	view.stage.zoom=4.5
	view.stage.yaw=-.34
	view.stage.look(inland,true)
	view.landscape=true
	await shot("Guild")
	await clip(9,94,true)
	view.landscape=false
	assert(view.clipped_labels.is_empty())
	print("PASS charter desk clicks, view restoration, recall, road cart, sea passage, guild receipt, bilingual labels")
	get_tree().quit()
