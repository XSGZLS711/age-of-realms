extends SceneTree
const Game=preload("res://core/realm.gd")
const Score=preload("res://ui/ensemble.gd")

func _init():
	var voices=Score.new()
	var signatures={}
	for k in 8:
		var cue=voices.theme(k)
		assert(cue.mix_rate==22050 and cue.data.size()>97000)
		signatures[hash(cue.data)]=true
	assert(signatures.size()==8)
	voices.free()
	print("PASS all eight scores distinct")
	for cap in [120,180]:
		var game=Game.new()
		game.start({"width":60,"height":40,"seed":8315,"style":1,"players":2,"climate":1,"wealth":1,"saga":true,"nation":5,"limit":cap,"scores_only":true})
		assert(game.found(0,1)>0)
		var c=game.cities[game.states[0].capital]
		assert(game.plan(0,c.id,12) and game.plan(0,c.id,3))
		for turn in cap:
			assert(game.advance())
			if turn==94:
				assert(game.save_game("user://endurance.save"))
				var h=Game.new()
				assert(h.restore("user://endurance.save") and h.snapshot()==game.snapshot())
				game=h
		assert(game.ending==5 and game.final_turn==cap and not game.advance())
		assert(game.save_game("user://endurance.save"))
		var check=Game.new()
		assert(check.restore("user://endurance.save"))
		assert(check.final_turn==cap and check.record==game.record)
		print("PASS scored full campaign through turn ",cap," with two checkpoints")
	quit()
