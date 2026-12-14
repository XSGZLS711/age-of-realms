extends SceneTree
const Game=preload("res://core/realm.gd")
const Kit=preload("res://world/landmarks.gd")
func _init():
	var game=Game.new()
	game.start({"seed":8135,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":2})
	var surface=preload("res://world/surface.gd").new()
	var node=Node3D.new()
	await surface.generate(game,node)
	var names=["boat","bridge","croft","town","forest","mill","wheel","academy","orrery","beacon","theater","foundry","works","palace","mule","scout"]
	for key in names:
		var model=Kit.new()
		match key:
			"boat": model.skiff(Color("#155274"))
			"bridge": model.strip(surface,862,861)
			"croft": model.field_plot(surface,920)
			"town": model.villa(Vector3.ZERO,1.,Color("#bc4821"),.12,true)
			"mule": model.expedition(false)
			"scout": model.expedition(true)
			"mill": model.mill()
			"wheel": model.wheel()
			"academy": model.academy()
			"orrery": model.orrery()
			"beacon": model.beacon(model.BLUE)
			"theater": model.theater()
			"foundry": model.foundry()
			"works": model.stakes(model.BLUE)
			"palace": model.palace(7,model.BLUE)
			"forest":
				model.crown()
				model.pine()
		assert(model.verts.size()>120 and model.verts.size()%3==0)
		assert(model.verts.size()==model.cols.size() and model.cols.size()==model.normals.size())
		for i in model.verts.size():
			assert(model.verts[i].is_finite() and model.normals[i].is_finite())
		print(key," mesh triangles ",model.verts.size()/3)
	node.free()
	print("PASS vessel, road crossing, crops, tower, forest, palace and district geometry")
	quit()
