extends SceneTree
const Game=preload("res://core/realm.gd")
const Fleet=Game.Convoy
const SAMPLE="user://test_convoy.save"

func make(key=8135,style=1,size_id=0):
	var g=Game.new()
	g.start({"saga":true,"passage":false,"nation":4,"limit":120,"seed":key,"width":60+12*size_id,"height":40+8*size_id,"style":style,"climate":1,"wealth":1,"players":4})
	assert(g.found(0,1)>0)
	return g

func _init():
	var sample=make()
	var home=sample.cities[sample.states[0].capital]
	var options=Fleet.chart(sample,home)
	assert(options.size()>=2)
	print("CHART ",home.p," ",options," surfaces ",options.map(func(r):return r.path.map(func(p):return sample.a.biome[p])))
	var world_count=0
	for style in 4:
		for size_id in 2:
			for key in [8135,12307,761]:
				var g=make(key,style,size_id)
				var c=g.cities[g.states[0].capital]
				var routes=Fleet.chart(g,c)
				assert(routes.size()>=1 and not g.fairs.is_empty())
				for r in routes:
					assert(r.path.all(func(p):return g.seen[0][p] and g.a.biome[p] not in [g.a.SEA,g.a.PEAK]))
					assert(not g.valid_site(r.p,0) and not g.Province.usable(g,r.p))
				world_count+=1
	assert(world_count==24)
	print("PASS 24 starting maps, two sizes, four geographies, reachable markets, fog and terrain")
	for k in 3:
		var g=make()
		var c=g.cities[g.states[0].capital]
		var s=g.states[0]
		var r=Fleet.chart(g,c)[k%2]
		var v=Fleet.quote(g,c,r,k)
		var snap=g.snapshot().duplicate(true)
		for bad in [[0,c.id,c.p,k],[0,c.id,-1,k],[0,c.id,r.p,3],[1,c.id,r.p,k],[0,-1,r.p,k]]:
			assert(not Fleet.depart(g,bad[0],bad[1],bad[2],bad[3]))
		assert(g.snapshot()==snap)
		assert(Fleet.depart(g,0,c.id,r.p,k))
		assert(s.gold==25-v.cost and not Fleet.depart(g,0,c.id,r.p,k) and not Fleet.recall(g,1,c.id))
		assert(Fleet.recall(g,0,c.id) and s.gold==25-v.cost and s.trips==0)
		assert(Fleet.depart(g,0,c.id,r.p,k))
		var turns=Fleet.duration(r)
		var other
		for n in turns:
			var expected=g.totals(0)
			var old=s.gold
			var row=g.Districts.ledger(g,c).rows[4]
			assert(row==(v.gain if n==turns-1 else [0,0,0,0,0]))
			assert(g.advance())
			assert(s.gold==old+expected[2])
			if n==1:
				assert(g.save_game(SAMPLE))
				other=Game.new()
				assert(other.restore(SAMPLE) and other.snapshot()==g.snapshot())
				var corrupt=g.snapshot().duplicate(true)
				corrupt.convoys[c.id].path[1]=g.a.n
				assert(not Fleet.validate(corrupt,g.a.n))
				corrupt=g.snapshot().duplicate(true)
				corrupt.convoys[c.id].step=turns
				assert(not Fleet.validate(corrupt,g.a.n))
			elif n>1:
				assert(other.advance() and other.snapshot()==g.snapshot())
		assert(s.trips==1 and s.delivery.gain==v.gain and s.seals[r.house]==v.marks and not c.id in g.convoys)
		assert(g.states[1].trips>=1 or Fleet.count(g,1)>0)
		assert(g.advance() and s.trips==1)
	print("PASS quotes, all cargoes, funds, invalid commands, recall, saves, deterministic arrival, rival play")
	var state=sample.states[0]
	state.seals=[3,4,0]
	sample.states[1].seals=[3,3,4]
	assert(Fleet.leader(sample,0)==-1 and Fleet.leader(sample,1)==0 and Fleet.leader(sample,2)==1)
	assert(sample.Districts.ledger(sample,home).rows[4]==[1,1,0,0,0])
	home.built.append(2)
	state.tracks[1].done.append(5)
	assert(Fleet.capacity(sample,0)==3)
	var target=sample.a.radius(home.p,5).filter(func(p):return sample.valid_site(p) and sample.visible[0][p])
	assert(target.size())
	sample.spawn(1,target[0],5)
	var town=sample.found(1,sample.next_id-1)
	assert(town>0)
	var hub=sample.cities[town].p
	assert(not Fleet.depart(sample,0,home.id,hub,0))
	state.voice=10
	assert(sample.Congress.act(sample,0,1,2) and Fleet.depart(sample,0,home.id,hub,0))
	var treaty=sample.Congress.pair(sample,0,1)
	var trust=treaty.trust
	var gold=sample.states[1].gold
	for step in Fleet.duration(sample.convoys[home.id]): Fleet.tick(sample)
	assert(treaty.trust==trust+8 and sample.states[1].gold==gold+6)
	assert(Fleet.depart(sample,0,home.id,hub,0))
	assert(sample.Congress.act(sample,0,1,4) and sample.convoys.is_empty())
	assert(Fleet.depart(sample,0,home.id,options[0].p,0))
	sample.Encounters.conquer(sample,1,home)
	assert(sample.convoys.is_empty())
	print("PASS shared lead, charter expansion, international payout, war, capture")
	quit()
