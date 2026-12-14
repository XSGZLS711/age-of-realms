extends SceneTree
func _init():
	var game=preload("res://core/realm.gd").new()
	game.start({"seed":73281,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":2})
	var node=Node3D.new()
	var surface=preload("res://world/surface.gd").new()
	var t=Time.get_ticks_msec()
	await surface.generate(game,node)
	print("terrain ms ",Time.get_ticks_msec()-t," nodes ",node.get_child_count())
	assert(surface.height(game.a.pos[game.a.starts[0]])<.6)
	node.free()
	quit()
