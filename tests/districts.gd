extends SceneTree
const Realm=preload("res://core/realm.gd")
const Districts=Realm.Districts
func _init():
	var g=Realm.new()
	g.start({"seed":8135,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":2})
	var id=g.found(0,1)
	var c=g.cities[id]
	assert(not g.plan(0,id,10) and not g.plan_area(1,id,10,921))
	assert(not g.plan_area(0,id,9,861) and not g.plan_area(0,id,7,921))
	assert(not g.plan_area(0,id,8,862) and not g.plan_area(0,id,11,-1))
	assert(g.Province.assign(g,0,id,921) and not g.plan_area(0,id,10,921))
	assert(g.Province.assign(g,0,id,921))
	var old=g.snapshot().duplicate(true)
	var initial=g.yields_of(c)
	var forecast=Districts.preview(g,c,10,921)
	print("Foundry ",forecast," worker ",g.workforce(c))
	assert(old==g.snapshot() and forecast.adj>=3)
	assert(g.plan_area(0,id,10,921) and g.memory[0].area[921]==-10)
	assert(not g.plan_area(0,id,8,921) and not g.plan_area(0,id,10,861))
	assert(not g.Province.assign(g,0,id,921) and 921 not in g.workforce(c))
	assert(not g.reorder(1,id,1,-1) and not g.reorder(0,id,0,-1))
	assert(g.reorder(0,id,1,-1) and c.queue==[10,0] and g.cancel(0,id,0))
	assert(c.areas.is_empty() and g.yields_of(c)==initial and g.memory[0].area[921]==0)
	g.states[0].gold=1500
	assert(g.plan_area(0,id,10,921) and g.reorder(0,id,1,-1))
	assert(g.buy(0,id) and g.memory[0].area[921]==10)
	for i in 5: assert(g.yields_of(c)[i]==initial[i]+forecast.delta[i])
	assert(g.plan_area(0,id,11,922) and not g.plan_area(0,id,7,861))
	assert(g.buy(0,id) and g.buy(0,id))
	assert(Districts.output(g,c,11,922)[4]>=5)
	assert(g.Province.annex(g,0,id,864))
	c.pop=6
	var cap=g.housing(c)
	assert(g.plan_area(0,id,7,861) and g.plan_area(0,id,8,802) and g.plan_area(0,id,9,864))
	assert(g.save_game("user://areas.save"))
	var b=Realm.new()
	assert(b.restore("user://areas.save") and g.snapshot()==b.snapshot())
	for i in 3: assert(b.buy(0,id))
	c=b.cities[id]
	assert(b.housing(c)==cap+2 and b.yields_of(c)[2]>=7)
	b.states[0].science=244
	var work=b.yields_of(c)[1]
	assert(b.plan(0,id,3) and b.advance() and c.work==work)
	for step in 59: assert(b.advance())
	assert(b.cities.values().any(func(t):return t.owner==1 and t.built.any(func(k): return k>=7)))
	assert(b.results.size()==2)
	print("PASS locations, reservations, adjacency, capacity, mood, production order, science timing, save and AI districts")
	quit()
