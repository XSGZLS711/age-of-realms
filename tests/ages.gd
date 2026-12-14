extends SceneTree
const Game=preload("res://core/realm.gd")

func new_world(n=2):
	var g=Game.new()
	g.start({"seed":8135,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":n,"saga":true,"nation":4,"limit":120})
	for i in n:
		var id=g.found(i,1+2*i)
		assert(id>0)
	return g

func _init():
	var g=new_world()
	var s=g.states[0]
	var c=g.cities[s.capital]
	assert(s.people==4 and g.saga and g.limit==120)
	assert(g.Paths.set_route(s,0,1) and s.tracks[0].queue==[1])
	g.Paths.apply(g,0,0,8)
	assert(g.Paths.set_route(s,0,16))
	assert(s.tracks[0].queue[0]==1)
	g.Paths.apply(g,0,0,10)
	assert(s.perks.work==1 and s.tracks[0].done==[1])
	assert(g.Paths.set_route(s,0,0))
	g.Paths.apply(g,0,0,2)
	assert(g.Paths.set_route(s,0,23))
	assert(s.tracks[0].spent[0]==2 and s.tracks[0].queue[0]==2)
	assert(not g.allowed(c,16))
	g.Paths.apply(g,0,0,99000)
	g.Paths.apply(g,0,1,99000)
	assert(s.era==7 and g.allowed(c,16) and g.allowed(c,17))
	assert(s.tracks[1].done.size()==24 and s.tracks[0].done.size()==24)
	assert(not g.Paths.set_route(s,0,1) and g.Crown.progress(g,0)[0]==[16,17])
	assert(g.save_game("user://trail.save"))
	var h=Game.new()
	assert(h.restore("user://trail.save") and h.snapshot()==g.snapshot())
	for t in 3:
		g.advance()
		h.advance()
		assert(g.snapshot()==h.snapshot())
	var manual=new_world()
	var side=manual.states[0]
	for node in 18:
		assert(manual.Paths.set_route(side,0,node))
		manual.Paths.apply(manual,0,0,manual.Paths.price(0,node))
	assert(side.tracks[0].done.size()==18)
	manual.Paths.rival_plan(side)
	assert(side.tracks[0].queue.size()>0 and side.tracks[0].queue.back()==23)
	print("PASS two research trees, branches, replanning, partial credit, eight eras, deterministic replay")
	quit()
