extends RefCounted
# A playable handover scenario, built by submitting legal commands to a fresh simulation.
# No privileged resource grants, explored terrain or completed buildings.
const OPENING={"seed":8135,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":2}
const HANDOVER=38
static func begin(g,report=Callable()):
	g.start(OPENING)
	g.scenario=true
	var id=g.found(0,1)
	if id<0: return false
	var town=g.cities[id]
	if not g.Province.annex(g,0,id,920): return false
	for p in [861,920]:
		if not g.Province.pave(g,0,id,p): return false
	if not g.Province.assign(g,0,id,920): return false
	if not g.plan_area(0,id,10,921) or not g.plan(0,id,1) or not g.plan_area(0,id,7,861): return false
	g.order_route(0,2,986)
	while g.turn<HANDOVER:
		if g.turn==5: g.order_route(0,2,1047)
		if g.turn==13:
			if 864 not in town.plots and not g.Province.annex(g,0,id,864): return false
			if not g.plan_area(0,id,9,864): return false
		if g.turn==21:
			if not g.plan_area(0,id,8,802) or not g.plan_area(0,id,11,922): return false
		if g.turn==30:
			if not g.plan(0,id,5): return false
		if not g.advance(): return false
		if report.is_valid() and g.turn%3==0:
			report.call(.05*g.turn/HANDOVER)
			await Engine.get_main_loop().process_frame
	return town.areas.size()==5 and town.areas.keys().all(func(k):return k in town.built) and g.units.values().any(func(u): return u.owner==0 and u.k==5)

const GOALS=[["商路连通的城市","Connected towns"],["总人口","Population"],["已建成区域","Completed districts"]]
const TARGETS=[2,17,7]
static func progress(g):
	var result=[0,0,0]
	for c in g.cities.values():
		if c.owner!=0: continue
		if g.linked.has(c.id): result[0]+=1
		result[1]+=c.pop
		for k in c.areas:
			if k in c.built: result[2]+=1
	return result

static func fulfilled(values):
	for i in 3:
		if values[i]<TARGETS[i]: return false
	return true
