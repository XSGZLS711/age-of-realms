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
		var root=ProjectSettings.globalize_path("res://").get_base_dir().path_join("../work/")
		var error=image.save_png(root+name+".png")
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

func run(hud):
	view=hud
	headless=DisplayServer.get_name()=="headless"
	view.audio.enabled=false
	view.audio.score.stop()
	await frame("Menu")
	click("new")
	await frame("Setup")
	click("start")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await frame("Explore")
	assert(view.page=="play")
	click("found")
	await frame("City")
	assert(view.game.cities.size()==1)
	click("production")
	await frame("Build")
	click("add1")
	assert(view.game.cities[view.selected].queue==[0,1])
	click("close")
	await get_tree().process_frame
	view.order("next")
	view.order("scout")
	while view.moving: await get_tree().process_frame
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
	for i in 12:
		view.order("turn")
		await get_tree().process_frame
	view.order("home")
	view.order("save")
	var before=view.game.snapshot().duplicate(true)
	view.order("turn")
	view.order("restore")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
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
	print("PASS campaign UI, move, found, queue, turn, restore, score and extended play")
	get_tree().quit()
