extends SceneTree
const Game=preload("res://core/realm.gd")
const F=Game.Field
func world():
	var g=Game.new()
	g.start({"seed":8135,"saga":true,"nation":4,"limit":120,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":2})
	assert(g.found(0,1)>0)
	return g

func _init():
	for k in range(1,6):
		var g=world()
		var c=g.cities.values()[0]
		var p=c.plots[0]
		g.a.biome[p]=[0,g.a.MEADOW,g.a.FOREST,g.a.HILL,g.a.REEF,g.a.STEPPE][k]
		assert(g.Province.assign(g,0,c.id,p))
		var saved=g.snapshot().duplicate(true)
		var quote=F.preview(g,c,p,k)
		assert(quote.employed and saved==g.snapshot())
		assert(not F.start(g,1,c.id,p,k) and not F.start(g,0,c.id,c.p,k) and not F.start(g,0,c.id,p,-1))
		assert(saved==g.snapshot())
		var before=g.yields_of(c)
		assert(F.start(g,0,c.id,p,k) and not F.start(g,0,c.id,p,k))
		assert(g.yields_of(c)[1]==maxi(1,before[1]-1) and g.memory[0].farm[p]==-k)
		assert(F.stop(g,0,c.id) and g.states[0].gold==25 and not F.stop(g,0,c.id))
		assert(F.start(g,0,c.id,p,k))
		F.settle(g,c)
		assert(c.crew.left==1 and c.sites.is_empty())
		F.settle(g,c)
		assert(c.sites[p].days==0 and c.crew.is_empty())
		for i in 5: assert(g.yields_of(c)[i]==before[i]+quote.delta[i])
		assert(not F.mode(g,0,c.id))
		for days in 5: F.settle(g,c)
		var supplied=g.yields_of(c)
		assert(c.sites[p].days==5 and F.mode(g,0,c.id))
		assert(g.yields_of(c)[3]==supplied[3]+1)
		assert(F.mode(g,0,c.id) and g.yields_of(c)[2]==supplied[2]+(1 if k==5 else 2))
		assert(F.mode(g,0,c.id) and supplied==g.yields_of(c))
		g.Findings.assess(g,0)
		var known=g.snapshot().duplicate(true)
		g.Findings.assess(g,0)
		assert(known==g.snapshot())
		if k<5: assert(g.states[0].findings.get(0 if k in [1,4] else 1,0)>0)
		assert(g.Province.assign(g,0,c.id,p))
		var job=9 if k==4 else 8
		assert(g.plan_area(0,c.id,job,p) and g.memory[0].farm[p]==0)
		assert(g.cancel(0,c.id,c.queue.size()-1) and g.memory[0].farm[p]==10+k)
		assert(g.plan_area(0,c.id,job,p))
		assert(g.cancel(0,c.id,0))
		c.work=g.COST[job]
		assert(g.finish_project(c) and not c.sites.has(p))
	print("PASS all five local industries, outlay, net forecasts, mastery, charters, study and conversion")
	var g=world()
	var c=g.cities.values()[0]
	var p=g.workforce(c)[0]
	var kind=F.kinds(g,c,p)[0]
	assert(F.start(g,0,c.id,p,kind) and not g.plan_area(0,c.id,8,p))
	assert(g.advance() and g.memory[0].farm[p]==-10-kind)
	assert(g.save_game("user://crew.save"))
	var copy=Game.new()
	assert(copy.restore("user://crew.save") and copy.snapshot()==g.snapshot())
	assert(F.stop(copy,0,c.id))
	assert(copy.states[0].gold==g.states[0].gold+F.PRICE[kind]/2)
	assert(copy.restore("user://crew.save"))
	for t in 9:
		assert(g.advance() and copy.advance() and g.snapshot()==copy.snapshot())
	assert(c.sites.has(p) and not g.states[0].findings.is_empty())
	assert(g.cities.values().any(func(city):return city.owner==1 and not city.sites.is_empty()))
	print("PASS real mid-build restore, partial refund, replay, rival investments and persisted findings")
	quit()
