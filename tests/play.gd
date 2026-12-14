extends Node
var view
var headless
func frame(name):
	await get_tree().create_timer(.51 if not headless else .01).timeout
	if not headless:
		view.last_motion=view.time+1.0
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image=get_viewport().get_texture().get_image()
		var root=ProjectSettings.globalize_path("res://").get_base_dir().path_join("../work/v3/")
		DirAccess.make_dir_recursive_absolute(root)
		var error=image.save_png(root+name+".png")
		assert(error==OK)
		if name in ["Town","Territory","Sail","Voyage","Menu","Council","District","Capital","Explore","City","Port","Build","Plan","Atlas","Estuary","Quays","Orrery","Scenic","Compact","Harbor","Oath","Valley","Decrees"]:
			assert(image.save_jpg(root+name+".jpg",.91)==OK)
		print(name," capture ",error," fps ",Engine.get_frames_per_second())
	print(name," page ",view.page," layer ",view.overlays," hits ",view.hits.size())

func click(key):
	for h in view.hits:
		if h[1]==key and h[3]:
			for down in [true,false]:
				var e=InputEventMouseButton.new()
				e.position=h[0].get_center()
				e.button_index=MOUSE_BUTTON_LEFT
				e.pressed=down
				view._input(e)
			return
	push_error("No enabled button: "+key)

func ready_world():
	for i in 900:
		await get_tree().process_frame
		if view.page=="play": return
	assert(false,"Loading timed out")

func idle():
	while view.moving: await get_tree().process_frame
	await get_tree().process_frame

func focus_tile(p):
	return view.stage.cam.unproject_position(view.stage.land.point(view.game.a.pos[p]))

func pointer(p,button=MOUSE_BUTTON_LEFT):
	for state in [true,false]:
		var e=InputEventMouseButton.new()
		e.position=focus_tile(p)
		e.button_index=button
		e.pressed=state
		view._input(e)

func develop(k,p):
	if view.overlays!="production":
		click("production")
		await get_tree().process_frame
	var town=view.game.cities[view.selected]
	print("queue district ",k," at ",p," • pop ",town.pop," sites ",town.areas," queue ",town.queue)
	click("district"+str(k))
	await get_tree().process_frame
	assert(view.blueprint==k and view.candidates.has(p))
	click("plot"+str(p))
	await get_tree().process_frame
	if k==10: await frame("District")
	click("reserve")
	assert(town.areas[k]==p and town.queue.has(k))
	assert(view.stage.models.wards.has(p))
	await get_tree().process_frame

func run(hud):
	view=hud
	view.legacy_match=true
	view.options[2]=0
	headless=DisplayServer.get_name()=="headless"
	view.audio.enabled=false
	view.audio.score.stop()
	await frame("Menu")
	click("new")
	await frame("Setup")
	click("start")
	await ready_world()
	await frame("Explore")
	assert(view.page=="play")
	assert(is_equal_approx(view.progress,1.))
	for sound in view.audio.ENVIRONMENTS:
		assert(view.audio.beds[sound].stream.loop_end>0)
	assert(view.audio.landscape(view.game,864)=="surf")
	assert(view.audio.landscape(view.game,862)=="brook")
	assert(view.audio.landscape(view.game,863)=="grove")
	click("found")
	await frame("City")
	assert(view.game.cities.size()==1)
	assert(view.audio.landscape(view.game,862)=="square")
	click("land")
	await frame("Survey")
	assert(view.managing)
	var town=view.game.cities[view.selected]
	for id in [861,920]:
		click("plot"+str(id))
		await get_tree().process_frame
		if id==920:
			click("claim")
			await get_tree().process_frame
		click("pave")
		await get_tree().process_frame
	click("lock")
	assert(town.locks==[920] and view.game.roads[920]==1 and view.game.states[0].gold==5)
	assert(view.stage.models.fields.has(920) and view.stage.models.links.size()>=2)
	await frame("Territory")
	click("land")
	await get_tree().process_frame
	click("production")
	await frame("Build")
	click("add1")
	assert(view.game.cities[view.selected].queue==[0,1])
	await get_tree().process_frame
	await develop(10,921)
	click("up2")
	assert(town.queue==[0,10,1])
	await get_tree().process_frame
	await develop(7,861)
	await frame("Plan")
	click("close")
	await get_tree().process_frame
	view.order("next")
	view.stage.look(863,true)
	await get_tree().process_frame
	assert(view.stage.pick(focus_tile(986))==986)
	pointer(986,MOUSE_BUTTON_RIGHT)
	await idle()
	assert(view.game.units[2].route==[986])
	await frame("Voyage")
	click("halt")
	assert(view.game.units[2].route.is_empty())
	view.go(986)
	await idle()
	assert(view.game.units[2].route==[986])
	view.order("turn")
	await idle()
	assert(view.game.units[2].p==986 and view.game.units[2].route.is_empty())
	view.stage.zoom=5.6
	assert(view.stage.models.at_sea.has(2) and view.flash_end<=view.time)
	if not headless:
		view.stage.look(986,true)
		view.tap_map(focus_tile(986),false)
		view.choose(2,false)
	await frame("Sail")
	view.choose(2,false)
	view.order("scout")
	await idle()
	view.order("grid")
	view.order("rotate")
	view.stage.zoom=14.
	await frame("Frontier")
	view.order("resources")
	await frame("Goods")
	view.order("resources")
	view.order("lang")
	view.order("study")
	await frame("Research")
	view.order("close")
	for i in 11:
		view.order("turn")
		await idle()
	view.order("home")
	view.order("save")
	var before=view.game.snapshot().duplicate(true)
	view.order("turn")
	await idle()
	assert(view.game.turn==before.turn+1)
	view.order("restore")
	assert(view.page=="loading")
	await ready_world()
	var after=view.game.snapshot()
	for key in before:
		assert(before[key]==after[key],"Mismatched save field: "+key)
	assert(before==after)
	view.stage.zoom=8.
	if not headless: get_window().size=Vector2i(1160,660)

	view.flash_end=0
	await frame("Loaded")
	view.order("home")
	await get_tree().process_frame
	town=view.game.cities[view.selected]
	if 864 not in town.plots:
		click("land")
		await get_tree().process_frame
		click("plot864")
		await get_tree().process_frame
		click("claim")
		await get_tree().process_frame
		click("land")
		await get_tree().process_frame
	await develop(9,864)
	await frame("CouncilEN")
	click("close")
	for i in 19:
		view.order("turn")
		await idle()
	view.order("lang")
	await develop(8,802)
	await develop(11,922)
	await frame("Council")
	click("close")
	for i in 29:
		view.order("turn")
		await idle()
	await frame("Finish")
	assert(view.overlays=="finish")
	view.order("continue")
	view.order("turn")
	assert(view.game.turn==62)
	assert(town.areas.size()==5 and town.areas.keys().all(func(k):return town.built.has(k)))
	assert(view.stage.models.engines.size()>=2 and view.stage.models.coasters.size()>=1)
	if not headless:
		get_window().size=Vector2i(1376,842)
		view.lang=0
		view.order("home")
		view.stage.zoom=6.35
		view.stage.yaw=.24
		view.stage.tilt=42.
		view.stage.look(862,true)
		await frame("Town")
		var hide=InputEventKey.new()
		hide.keycode=KEY_F10
		hide.pressed=true
		view._input(hide)
		view.stage.zoom=5.35
		view.stage.yaw=.38
		view.stage.tilt=39.
		view.stage.look(862,true)
		view.stage.pan(Vector2(.88,0.))
		await frame("Scenic")
		view.stage.yaw=-.41
		view.stage.zoom=5.56
		view.stage.tilt=43.
		view.stage.look(862,true)
		view.stage.pan(Vector2(.7,-.05))
		await frame("Valley")
		view._input(hide)
		view.stage.zoom=4.42
		view.stage.yaw=-.24
		view.stage.tilt=36.
		view.stage.look(862,true)
		await frame("Capital")
		view.stage.zoom=4.8
		view.stage.tilt=40.
		view.stage.yaw=.88
		view.stage.look(863,true)
		await frame("Quays")
		view.stage.zoom=3.54
		view.stage.tilt=36.
		view.stage.yaw=.12
		view.stage.look(864,true)
		await frame("Port")
		view.stage.look(802,true)
		await frame("Orrery")
		view.order("home")
		view.order("production")
		await frame("Estuary")
		click("close")
	print("PASS five built districts, queue reorder, campaign UI, property, road, labor, right-click sailing, halt & resume, queue, restore, score & turn ",view.game.turn)
	view.order("study")
	await get_tree().process_frame
	click("law02")
	await get_tree().process_frame
	click("law10")
	assert(view.game.states[0].active==[2,0])
	await frame("Decrees")
	click("close")
	view.order("leave")
	var regular=FileAccess.get_sha256(view.primary_auto)
	await get_tree().process_frame
	click("scenario")
	await ready_world()
	assert(view.game.scenario and view.game.turn==38 and view.autosave==view.chapter_auto)
	assert(FileAccess.get_sha256(view.primary_auto)==regular)
	await frame("Harbor")
	click("score")
	await frame("Compact")
	click("close")
	view.order("save")
	var snapshot=view.game.snapshot().duplicate(true)
	view.order("turn")
	view.order("chapter_slot")
	await ready_world()
	assert(view.game.snapshot()==snapshot)
	for i in 23:
		view.order("turn")
		await idle()
	assert(view.overlays=="finish" and not view.game.won())
	await frame("Oath")
	assert(FileAccess.get_sha256(view.primary_auto)==regular)
	print("PASS chapter menu, goals, isolated saves, restore and separate final outcome")
	get_tree().quit()
