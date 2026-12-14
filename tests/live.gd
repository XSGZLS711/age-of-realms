extends "res://tests/play.gd"
# Entire campaign driven by ordinary orders. Automated management uses the same
# action rules as a rival. No additional state or free exploration is granted.
func shot(label):
	await get_tree().create_timer(.45 if not headless else .01).timeout
	if not headless:
		view.last_motion=view.time+1.
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var root=ProjectSettings.globalize_path("res://").path_join("../work/v4/")
		DirAccess.make_dir_recursive_absolute(root)
		assert(get_viewport().get_texture().get_image().save_jpg(root+label+".jpg",.944)==OK)
	print("FRAME ",label,"  ",view.page,"  ",view.overlays,"  ",view.hits.size())

func press(key):
	await get_tree().process_frame
	click(key)
	await get_tree().process_frame

func run(hud):
	view=hud
	headless=DisplayServer.get_name()=="headless"
	view.audio.enabled=false
	view.audio.score.stop()
	if not headless: get_window().size=Vector2i(1376,850)
	await shot("Title")
	await press("new")
	await press("people7")
	await shot("Realms")
	await press("people4")
	await press("start")
	await ready_world()
	var g=view.game
	assert(g.saga and g.states[0].people==4 and g.states.size()==4)
	await press("found")
	var id=view.selected
	var c=g.cities[id]
	await press("paths0")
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
	await press("close")
	await press("guide")
	await shot("Guide")
	await press("close")
	await press("foreign")
	await shot("Horizon")
	await press("close")
	for iter in 120:
		if g.results.size(): break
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
		if g.turn==15:
			view.choose(id)
			view.stage.zoom=5.7
			view.stage.tilt=39.
			await shot("Dawn")
		if g.turn==32:
			await press("paths0")
			await press("more")
			await press("less")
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
		if g.turn==48 or g.turn==67:
			view.choose(id)
			view.stage.zoom=5.2
			view.stage.yaw=.33
			view.stage.tilt=39.
			view.stage.look(c.p,true)
			await shot("Metropolis"+str(g.turn))
			view.landscape=true
			await shot("Skyline"+str(g.turn))
			view.order("dusk")
			if not headless: await get_tree().create_timer(1.51).timeout
			await shot("Night"+str(g.turn))
			view.order("dusk")
			view.landscape=false
		g.automate(0)
		view.order("turn")
		await idle()
		if g.turn%10==0: print("TURN ",g.turn," cities ",g.cities.size()," age ",g.states[0].era)
	assert(g.ending>=0 and view.overlays=="finish")
	await shot("Verdict")
	if not g.states[0].fallen:
		await press("continue")
		assert(g.continued and g.results.size())
		await press("turn")
	print("PASS real controls, overlays, dual trees, cohort, chamber, embassy, save roundtrip, result ",g.ending," turn ",g.final_turn)
	get_tree().quit()
