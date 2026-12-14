extends SceneTree
const Game=preload("res://core/realm.gd")
func _init():
	for n in [2,4,8]:
		var g=Game.new()
		g.start({"seed":8135+n,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":n,"saga":true,"nation":n-1,"limit":120})
		var unique={}
		for s in g.states: unique[s.people]=1
		assert(unique.size()==n)
		var before=Time.get_ticks_msec()
		for t in 120:
			if not g.results.is_empty(): break
			g.automate(0)
			assert(g.advance())
			if t==39:
				assert(g.save_game("user://saga.save"))
				var restored=Game.new()
				assert(restored.restore("user://saga.save"))
				assert(restored.snapshot()==g.snapshot())
				g=restored
			if t%20==19:
				print("N ",n," T ",g.turn," ages ",g.states.map(func(s):return s.era)," towns ",g.cities.size()," chairs ",g.states.map(func(s):return s.chairs)," ms ",Time.get_ticks_msec()-before)
			for i in n:
				var c=g.states[i]
				assert(c.count==g.cities.values().filter(func(x):return x.owner==i).size())
				assert(c.gold>=0 and c.voice>=0 and c.faith>=0 and c.cargo.min()>=0)
		assert(g.ending>=0 and g.winners.size()>0 and not g.advance())
		print("PASS campaign ",n," sides, turn ",g.final_turn," ending ",g.ending," winners ",g.winners," science ",g.states.map(func(s):return s.science))
		var end=g.record.duplicate(true)
		g.continued=true
		assert(g.advance() and g.record==end)
	quit()
