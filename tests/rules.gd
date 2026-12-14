extends SceneTree
const Game=preload("res://core/realm.gd")
func _init():
	for mode in 5:
		var game=Game.new()
		game.start({"seed":73281+mode,"width":60,"height":40,"style":mode,"climate":1,"wealth":1,"players":4})
		assert(game.move(1,1,4).is_empty())
		assert(game.found(1,1)==-1)
		var c=game.found(0,1)
		assert(c>0 and game.found(0,1)==-1)
		assert(not game.plan(0,c,0) and game.plan(0,c,1))
		assert(game.cancel(0,c,1) and game.plan(0,c,3))
		assert(not game.plan(0,c,5))
		var paths=game.range_of(2)
		assert(paths.size()>1)
		var j=paths.keys()[-1]
		var trail=game.move(0,2,j)
		var paid=0
		for i in range(1,trail.size()):
			assert(game.a.distance(trail[i-1],trail[i])==1)
			paid+=game.March.step(game,0,trail[i-1],trail[i],true)
		assert(game.units[2].ap==8-paid)
		for t in 60:
			assert(game.advance())
			if t==14:
				assert(game.plan(0,c,5))
				assert(game.save_game("user://test.save"))
				var b=Game.new()
				assert(b.restore("user://test.save"))
				assert(b.snapshot()==game.snapshot())
				assert(b.a.biome==game.a.biome)
				game=b
		assert(game.cities[c].built.has(3))
		assert(game.results.size()==4 and not game.advance())
		assert(game.states[1].count>1 and game.states[1].science>0)
		print("mode ",mode," scores ",game.results," cities ",game.cities.size())
		game.continued=true
		assert(game.advance())
	print("PASS 305 turns, save/load, expansion, movement, construction, scoring")
	quit()
