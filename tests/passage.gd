extends SceneTree
const Game=preload("res://core/realm.gd")
const Fleet=Game.Convoy
const SAVE="user://test_passage.save"
const EMPTY=[0,0,0,0,0]

func sample():
	var g=Game.new()
	g.start({"saga":true,"nation":4,"limit":120,"seed":8135,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":4})
	assert(g.passage and g.found(0,1)>0)
	return g

func contract(kind):
	var g=sample()
	var s=g.states[0]
	var c=g.cities[s.capital]
	var route=Fleet.chart(g,c)[kind%2]
	var offer=Fleet.quote(g,c,route,kind)
	assert(Fleet.depart(g,0,c.id,route.p,kind))
	var r=g.convoys[c.id]
	var paid=EMPTY.duplicate()
	var copy
	for n in Fleet.duration(r):
		var before=g.snapshot().duplicate(true)
		var ledger=g.Districts.ledger(g,c).rows[4]
		assert(ledger==Fleet.installment(r) and ledger!=EMPTY and paid==Fleet.accrued(r,n))
		if kind==0: assert(ledger[2]==[3,4,4,4,4,4][n])
		var income=g.totals(0)
		var last=[s.gold,s.science,s.culture]
		assert(g.snapshot()==before)
		for j in 5:
			assert(ledger[j]>=0)
			paid[j]+=ledger[j]
		assert(g.advance())
		assert([s.gold,s.science,s.culture]==[last[0]+income[2],last[1]+income[3],last[2]+income[4]])
		if n==0:
			assert(g.roads[r.path[1]]==1 and g.March.step(g,0,c.p,r.path[1])==1)
			assert(g.roads[r.path[2]]==0)
		if n==1:
			var p=r.path[2]
			if kind==1:
				assert(g.roads[p]==g.Province.PUBLIC and not g.claim[p])
				assert(g.March.step(g,0,r.path[1],p)==1)
			else: assert(not g.a.walk(p) and g.roads[p]==0)
			assert(g.save_game(SAVE))
			copy=Game.new()
			assert(copy.restore(SAVE) and copy.snapshot()==g.snapshot())
			for bad in [{"leg":[0,2,3]},{"gain":EMPTY},{"gain":[1,2,2,2,2]}]:
				var invalid=g.snapshot().duplicate(true)
				invalid.convoys[c.id].merge(bad,true)
				assert(not Fleet.validate(invalid,g.a.n))
		elif n>1: assert(copy.advance() and g.snapshot()==copy.snapshot())
		if n+1<Fleet.duration(r): assert(s.trips==0 and s.seals[r.house]==0 and Fleet.offset(r)==mini(n+1,5-n))
	assert(paid==offer.gain and s.delivery.gain==paid and s.trips==1 and s.seals[r.house]==offer.marks)
	assert(not g.convoys.has(c.id) and g.Districts.ledger(g,c).rows[4]==EMPTY)
	assert(not g.roads[r.p])
	assert(Fleet.chart(g,c)[kind%2].leg==route.leg)
	print("PASS cargo ",kind," including replay, credited ",paid," in ",Fleet.duration(r)," turns")

func schedules():
	var g=sample()
	var c=g.cities[g.states[0].capital]
	var cases=0
	for d in range(1,Fleet.LIMIT+1):
		for host in [-1,0,1]:
			for kind in 3:
				for phase in 3:
					var r={"path":range(d+1),"leg":range(d+1),"kind":kind,"house":-1 if host>=0 else phase,"host":host,"p":phase}
					r.merge(Fleet.quote(g,c,r,kind))
					var totals=EMPTY.duplicate()
					for t in Fleet.duration(r):
						r.step=t
						var due=Fleet.installment(r)
						assert(due!=EMPTY and due.min()>=0)
						for j in 5: totals[j]+=due[j]
					assert(totals==r.gain)
					cases+=1
	print("PASS ",cases," integer schedules across lengths, destinations, demand and cargo")

func territory():
	var g=sample()
	var c=g.cities[g.states[0].capital]
	var route=Fleet.chart(g,c)[1]
	assert(Fleet.depart(g,0,c.id,route.p,0))
	assert(g.advance() and g.advance())
	var treasury=g.states[0].gold
	assert(Fleet.recall(g,0,c.id))
	assert(g.states[0].gold==treasury and g.states[0].trips==0)
	assert(g.Districts.ledger(g,c).rows[4]==EMPTY and g.roads[route.path[2]]==g.Province.PUBLIC)
	assert(g.Province.annex(g,0,c.id,route.path[2]) and g.roads[route.path[2]]==1)
	var sites=g.a.radius(c.p,5).filter(func(p): return g.valid_site(p) and g.visible[0][p])
	assert(sites.size()>0)
	g.roads[sites[0]]=g.Province.PUBLIC
	assert(g.valid_site(sites[0],1))
	g.spawn(1,sites[0],5)
	var town=g.found(1,g.next_id-1)
	assert(town>0 and g.roads[sites[0]]==2)
	var host=g.cities[town].p
	var pair=g.Congress.pair(g,0,1)
	assert(not pair.open and g.Congress.closed(g,0,host,true))
	assert(Fleet.depart(g,0,c.id,host,0))
	var r=g.convoys[c.id]
	for i in Fleet.duration(r)/2: Fleet.tick(g)
	assert(g.roads[host]==2 and g.March.step(g,0,r.path[-2],host,true)==0)
	g.states[0].voice=10
	assert(g.Congress.act(g,0,1,4) and g.convoys.is_empty())
	assert(not Fleet.depart(g,0,c.id,host,0))
	print("PASS recall, neutral adoption, closed borders, protected host and wartime cancellation")

func network():
	var g=sample()
	var home=g.cities[g.states[0].capital]
	var chosen=[]
	for p in g.a.radius(home.p,4):
		if not g.valid_site(p,0) or g.a.distance(p,home.p)!=4: continue
		var line=g.route_to(2,p)
		if not line.is_empty() and line.all(func(q):return g.a.walk(q) and q not in g.fairs):
			chosen=line
			break
	assert(chosen.size()>0)
	var goal=chosen[-1]
	g.spawn(0,goal,5)
	var other=g.found(0,g.next_id-1)
	assert(other>0)
	var possible=Fleet.chart(g,home).filter(func(r):return r.p==goal)
	assert(possible.size()==1)
	var path=possible[0].path
	assert(path.all(func(q):return g.a.walk(q) and q not in g.fairs))
	assert(Fleet.depart(g,0,home.id,goal,1))
	var foreign=g.memory[1].road.duplicate()
	var observed=g.seen[0].duplicate()
	var income=g.yields_of(g.cities[other])
	for n in path.size()-1: Fleet.tick(g)
	assert(g.linked[home.id]==1 and g.linked[other]==1 and g.roads[path[2]]==g.Province.PUBLIC)
	var now=g.yields_of(g.cities[other])
	assert(now[1]==income[1]+1 and now[2]==income[2]+2)
	assert(foreign==g.memory[1].road and observed==g.seen[0])
	var broken=g.snapshot().duplicate(true)
	broken.memory[0].road[path[2]]=-2
	assert(not Fleet.validate(broken,g.a.n))
	print("PASS domestic road corridor, one connectivity bonus, no new vision or rival map changes")

func _init():
	network()
	schedules()
	for k in 3: contract(k)
	territory()
	quit()
