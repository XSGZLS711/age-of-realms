extends SceneTree
const Realm=preload("res://core/realm.gd")
const Opening=preload("res://core/estuary.gd")
func _init():
	var g=Realm.new()
	var ok=await Opening.begin(g)
	print("Handover ",g.turn," ",g.cities[5]," scores ",g.points(0),"/",g.points(1))
	assert(ok)
	var copy=Realm.new()
	assert(g.save_game("user://test_scenario.save") and copy.restore("user://test_scenario.save"))
	assert(copy.snapshot()==g.snapshot())
	while g.results.is_empty():
		assert(g.advance() and copy.advance())
	assert(g.results==copy.results and g.snapshot()==copy.snapshot())
	assert(not g.won())
	var builder=Realm.new()
	assert(builder.restore("user://test_scenario.save"))
	expand(builder)
	print("PASS legal handover on turn 38, five districts and settler, deterministic score after save ",g.results)
	quit()

# Take the live settler, found a settlement four plots away and build a trade connection.
func expand(g):
	var town=g.cities[5]
	var settler=g.units.values().filter(func(u): return u.owner==0 and u.k==5)[0]
	var road=[]
	for p in g.a.radius(town.p,4):
		if g.a.distance(p,town.p)!=4 or not g.valid_site(p,0): continue
		var path=g.route_to(settler.id,p)
		if path.size()==5 and path.all(func(q):return g.a.walk(q)):
			road=path
			break
	print("Trail ",road," treasury ",g.states[0].gold)
	assert(road.size()==5)
	g.order_route(0,settler.id,road[-1])
	while g.turn<45 and (settler.p!=road[-1] or settler.ap<2): g.advance()
	var second=g.found(0,settler.id)
	assert(second>0)
	var c=g.cities[second]
	for p in road.slice(1,4):
		if not g.roads[p]: assert(g.Province.pave(g,0,town.id,p))
	assert(g.buy(0,second))
	for k in [11,8]:
		var lots=g.Districts.sites(g,c,k)
		assert(lots.size()>0 and g.plan_area(0,second,k,lots[0]))
		assert(g.buy(0,second))
	while g.results.is_empty(): g.advance()
	print("Goals ",g.handover_result)
	assert(g.won())
	g.continued=true
	g.advance()
	assert(g.won() and g.save_game("user://victory.save"))
	var saved=Realm.new()
	assert(saved.restore("user://victory.save") and saved.won())
