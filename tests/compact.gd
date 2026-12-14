extends SceneTree
const Game=preload("res://core/realm.gd")
func fresh():
	var g=Game.new()
	g.start({"seed":8135,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":2,"saga":true,"nation":7})
	for i in 2:
		assert(g.found(i,1+2*i)>0)
		g.states[i].gold=240
		g.states[i].voice=100
	g.Congress.meet(g,0,1)
	return g

func _init():
	var g=fresh()
	var leader=g.states[0]
	var target=g.cities[g.states[1].capital]
	var pair=g.Congress.pair(g,0,1)
	assert(not g.Congress.act(g,0,1,3))
	assert(g.Congress.act(g,0,1,0) and g.Congress.act(g,0,1,1))
	assert(g.Congress.act(g,0,1,2))
	leader.cargo[0]=2
	var gold=leader.gold
	assert(g.Congress.act(g,0,1,7) and leader.gold>gold)
	assert(not g.Congress.act(g,0,1,8))
	assert(g.states[1].cargo[0]==1 and g.states[1].gold+leader.gold==480)
	assert(g.Congress.act(g,0,1,0) and g.Congress.act(g,0,1,0) and g.Congress.act(g,0,1,3))
	assert(g.visible[0][target.p])
	assert(g.Congress.act(g,0,1,4) and not pair.ally and pair.breach==1)
	assert(not g.visible[0][target.p] and g.seen[0][target.p])
	assert(not g.Congress.act(g,0,1,5))
	g.turn+=4
	assert(g.Congress.act(g,0,1,5) and not g.Congress.act(g,0,1,4))
	g.turn+=8
	assert(g.Congress.act(g,0,1,4))
	var p=g.a.near[target.p].filter(func(q):return g.at(q,g.units).is_empty() and g.a.walk(q))[0]
	var id=g.next_id
	g.spawn(0,p,13)
	g.refresh()
	var u=g.units[id]
	assert(g.Encounters.preview(g,1,id,target.p).is_empty())
	u.xp=3
	assert(g.Encounters.promote(g,0,id) and u.rank==1)
	for n in 6:
		if target.owner==0: break
		u.ap=6
		var v=g.Encounters.preview(g,0,id,target.p)
		assert(not v.is_empty())
		var health=u.hp
		assert(g.Encounters.strike(g,0,id,target.p) and u.hp==health-v.loss)
		assert(not g.Encounters.strike(g,0,id,target.p))
	assert(target.owner==0 and g.states[1].fallen and leader.count==2 and g.roads[target.p]==1)
	g.Crown.conclude(g)
	assert(g.ending==2 and g.won() and not g.advance())
	assert(g.save_game("user://capitals.save"))
	var h=Game.new()
	assert(h.restore("user://capitals.save") and g.snapshot()==h.snapshot())
	print("PASS diplomacy, commerce, fog sharing, breach, peace, promotion, combat preview, occupation and dominion")
	var early=Game.new()
	early.start({"seed":8135,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":2,"saga":true,"nation":1})
	assert(early.found(0,1)>0 and early.Crown.progress(early,0)[2]==[1,2])
	early.Congress.meet(early,0,1)
	assert(early.Congress.act(early,0,1,4))
	var first=early.units[3].p
	var edge=early.a.near[first].filter(func(q):return early.at(q,early.units).is_empty() and early.a.walk(q))[0]
	early.spawn(0,edge,13)
	early.units[3].hp=1
	early.refresh()
	assert(early.Encounters.strike(early,0,early.next_id-1,first))
	early.Crown.conclude(early)
	assert(early.states[1].fallen and early.Crown.progress(early,0)[2]==[1,1] and early.ending==2)
	print("PASS no unreachable capital when the last settler falls before founding")
	for route in [0,1,3,4,5]:
		g=fresh()
		leader=g.states[0]
		var c=g.cities[leader.capital]
		match route:
			0:
				g.Paths.apply(g,0,0,30000)
				assert(g.plan(0,c.id,16))
				c.queue=[16]
				c.work=g.COST[16]
				assert(g.finish_project(c))
			1:
				g.Paths.apply(g,0,1,30000)
				for town in 2:
					for loc in g.a.n:
						if g.valid_site(loc) and g.at(loc,g.units).is_empty():
							g.spawn(0,loc,5)
							assert(g.found(0,g.next_id-1)>0)
							break
				for t in g.cities.values():
					if t.owner==0:
						assert(g.plan(0,t.id,17))
						t.queue=[17]
						t.work=g.COST[17]
						assert(g.finish_project(t))
			3:
				leader.faith=1000
				c.built.append(14)
				g.turn=45
				assert(g.Crown.found_creed(g,0))
				assert(not g.Congress.mission(g,0,1))
				assert(g.Congress.act(g,0,1,2) and g.Congress.mission(g,0,1))
			4:
				for j in 6:
					g.turn=36+12*j
					assert(g.Congress.bid(g,0,1,10))
					if j==0: assert(g.Congress.bid(g,1,2,10))
					g.Congress.close_session(g)
					assert(leader.chairs==j and leader.offer==0)
			5:
				g.turn=g.limit
				leader.gold+=700
		g.Crown.conclude(g)
		assert(g.ending==route and g.won() and not g.advance())
		var record=g.snapshot().duplicate(true)
		assert(not g.Congress.act(g,0,1,4) and not g.plan(0,c.id,3) and not g.Congress.bid(g,0,0,1))
		assert(record==g.snapshot())
	print("PASS six victory routes, council ties, frozen game, faith costs and projects")
	quit()
