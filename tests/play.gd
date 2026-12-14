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
		var root=ProjectSettings.globalize_path("res://").get_base_dir().path_join("../work/v2/")
		DirAccess.make_dir_recursive_absolute(root)
		var error=image.save_png(root+name+".png")
		assert(error==OK)
		if name in ["Town","Territory","Sail","Voyage","Menu"]:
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

func run(hud):
	view=hud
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
		await get_tree().process_frame
	view.order("home")
	view.order("save")
	var before=view.game.snapshot().duplicate(true)
	view.order("turn")
	view.order("restore")
	await ready_world()
	assert(before==view.game.snapshot())
	view.stage.zoom=8.
	if not headless: get_window().size=Vector2i(1160,660)

	view.flash_end=0
	await frame("Loaded")
	for i in 48:
		view.order("turn")
		await get_tree().process_frame
	await frame("Finish")
	assert(view.overlays=="finish")
	view.order("continue")
	view.order("turn")
	assert(view.game.turn==62)
	if not headless:
		get_window().size=Vector2i(1250,730)
		view.lang=0
		view.order("home")
		view.stage.zoom=6.8
		await frame("Town")
	print("PASS campaign UI, property, road, labor, right-click sailing, halt & resume, queue, restore, score & turn ",view.game.turn)
	get_tree().quit()
