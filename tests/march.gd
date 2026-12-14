extends SceneTree
const Game=preload("res://core/realm.gd")
func _init():
	var s=Game.new()
	s.start({"seed":8135,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":2})
	var u=s.units[2]
	var origin=u.p
	var dest=-1
	for p in s.a.radius(origin,5):
		if s.a.distance(p,origin)==5 and not s.route_to(2,p).is_empty():
			dest=p
			break
	assert(dest>=0 and s.route_to(2,-1).is_empty() and s.route_to(2,s.a.n).is_empty())
	assert(s.order_route(1,2,dest).is_empty())
	assert(s.order_route(0,2,dest).size()>1 and u.route.size()>0)
	assert(s.save_game("user://plan.save"))
	var copy=Game.new()
	assert(copy.restore("user://plan.save") and copy.snapshot()==s.snapshot())
	for i in 7:
		if not copy.units[2].route.size(): break
		assert(copy.advance())
	assert(copy.units[2].p==dest and copy.units[2].route.is_empty())
	# Synthetic strait. Revealing the chart is separate from observing live traffic.
	var a=s.a
	var p=20*a.w+20
	a.biome.fill(a.PEAK)
	for j in 16: a.biome[p+j]=a.MEADOW
	a.biome[p+1]=a.REEF
	a.biome[p+2]=a.SEA
	a.biome[p+3]=a.REEF
	u.p=p
	u.ap=8
	s.units[1].p=p+15
	s.units[3].p=p+10
	s.units[4].p=p+11
	s.refresh()
	assert(s.route_to(2,p+4).is_empty() and s.route_to(2,p+6).is_empty())
	s.states[0].science=45
	assert(s.route_to(2,p+6).is_empty())
	assert(s.order_route(0,2,p+4)==[p,p+1,p+2,p+3] and u.ap==0 and u.route==[p+4])
	assert(not s.valid_site(u.p))
	u.ap=10
	assert(s.proceed(u)==[p+3,p+4] and u.ap==6)
	u.ap=10
	s.seen[0].fill(1)
	assert(not s.visible[0][p+10] and s.route_to(2,p+10).size()==7)
	s.order_route(0,2,p+10)
	assert(u.p==p+9 and u.route.is_empty() and s.events[0][1]=="halt")
	assert(s.seen[0][p] and not s.visible[0][p] and s.memory[0].turn[p]>0)
	assert(s.order_route(0,2,p+4)==[p+9])
	assert(not s.halt(1,2) and s.halt(0,2) and u.route.is_empty())
	print("PASS route persistence, boarding, deep water, disembarking, remembered terrain, hidden obstacle and cancellation")
	quit()
