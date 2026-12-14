extends SceneTree
const Game=preload("res://core/realm.gd")
const Land=preload("res://core/province.gd")
func _init():
	var g=Game.new()
	g.start({"seed":8135,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":2})
	var a=g.a
	var home=g.units[1].p
	var other=-1
	var path=[]
	for p in a.radius(home,4):
		if not g.valid_site(p,0) or a.distance(p,home)!=4: continue
		var trial=g.route_to(1,p)
		if trial.size()==5 and trial.all(func(cell):return a.walk(cell)):
			other=p
			path=trial
			break
	assert(other>0)
	var first=g.found(0,1)
	var c=g.cities[first]
	g.spawn(0,other,5)
	var second=g.found(0,g.next_id-1)
	assert(second>0 and not g.linked.has(first))
	assert(not Land.assign(g,1,first,path[1]) and Land.assign(g,0,first,path[1]))
	assert(g.workforce(c)==[path[1]] and not Land.assign(g,0,first,other))
	var fee=g.states[0].gold
	assert(not Land.annex(g,1,first,path[2]) and not Land.annex(g,0,first,other))
	assert(Land.annex(g,0,first,path[2]) and not Land.annex(g,0,second,path[2]))
	assert(g.claim[path[2]]==first and g.states[0].gold==fee-12)
	assert(not Land.assign(g,0,first,path[2]) and Land.assign(g,0,first,path[1]))
	assert(Land.assign(g,0,first,path[2]) and g.workforce(c)==[path[2]])
	assert(not Land.pave(g,0,first,path[2]) and not Land.pave(g,1,first,path[1]))
	var before=g.yields_of(c)
	for i in range(1,4):
		assert(Land.pave(g,0,first,path[i]) and not Land.pave(g,0,first,path[i]))
	assert(g.states[0].gold==fee-24 and g.linked[first]==1 and g.linked[second]==1)
	var after=g.yields_of(c)
	assert(after[1]==before[1]+1 and after[2]==before[2]+2)
	g.units[2].p=home
	g.refresh()
	assert(g.range_of(2)[other][0]==4)
	assert(g.move(0,2,other).size()==5 and g.units[2].ap==4)
	var plots=c.plots.size()
	Land.expand(g,c,Land.threshold(g,c))
	g.refresh()
	assert(c.plots.size()==plots+1 and g.memory[0].town[c.plots[-1]]==first)
	assert(g.save_game("user://province.save"))
	var copy=Game.new()
	assert(copy.restore("user://province.save") and copy.snapshot()==g.snapshot())
	assert(copy.claim==g.claim and copy.linked==g.linked and copy.totals(0)==g.totals(0))
	# Hide a settlement and retain its old population, then visit again.
	var spy=copy.units[4]
	var old=spy.p
	spy.p=path[1]
	copy.refresh()
	spy.p=old
	copy.cities[first].pop+=1
	copy.refresh()
	assert(not copy.visible[1][home] and copy.memory[1].pop[home]==1)
	spy.p=path[1]
	copy.refresh()
	assert(copy.memory[1].pop[home]==2)
	print("PASS two towns, territory, paid annexation, labor locks, cultural expansion, trade, road discounts, fog memory and save")
	quit()
