extends RefCounted
const Atlas=preload("res://core/atlas.gd")
const March=preload("res://core/march.gd")
const Province=preload("res://core/province.gd")
const Districts=preload("res://core/districts.gd")
const Estuary=preload("res://core/estuary.gd")
const Mandates=preload("res://core/mandates.gd")
const RULES=3
const LIMIT=60
const COST=[18,24,28,32,14,38,36,32,44,36,40,38]
const LABELS=[["粮仓","Granary"],["工坊","Workshop"],["市集","Market"],["学舍","School"],["探索队","Scouts"],["开拓者","Settlers"],["会馆","Guildhall"],["水轮庄园","Mill estate"],["星轨院","Orrery"],["灯塔港","Beacon port"],["铜炉坊","Foundry"],["露天剧场","Theater"]]
const FACTIONS=[["澄湾盟","Tide League"],["赤岫庭","Red Peaks"],["岚木社","Silvan Court"],["金穗邦","Sunfields"]]
const TOWNS=[["曦港","Dawnhaven"],["石冠","Craghold"],["青枝","Greenbough"],["穗川","Sheaford"],["星涧","Starbrook"],["白帆","Whitesail"],["远汀","Farstrand"],["云阶","Skystep"],["晨雾","Morningmist"],["碧野","Emerald"]]
const FOCI=[["均衡","Balanced"],["粮食","Food"],["生产","Industry"],["金币","Gold"]]
const NEED=[45,120,245,430,700]
const DISC=[["测绘","Cartography"],["水渠","Aqueducts"],["机织","Weaving"],["建筑","Masonry"],["航历","Ephemeris"],["博物志","Natural history"]]
const CIV=[["乡约","Village pact"],["集会","Assembly"],["商法","Trade law"],["行会","Guilds"],["公学","Academies"],["编年史","Chronicles"]]
var a=Atlas.new()
var turn=1
var next_id=1
var units={}
var cities={}
var states=[]
var events=[]
var results=[]
var continued=false
var scenario=false
var handover_result=[]
var visible=[]
var seen=[]
var memory=[]
var roads=PackedInt32Array()
var claim=PackedInt32Array()
var last_runs={}
var linked={}

func prepare_maps():
	roads.resize(a.n)
	claim.resize(a.n)
	roads.fill(0)
	claim.fill(0)
	memory.clear()
	for side in a.starts.size():
		memory.append({"area":claim.duplicate(),"road":roads.duplicate(),"town":claim.duplicate(),"pop":claim.duplicate(),"turn":claim.duplicate()})


func start(opt:Dictionary):
	a.build(opt)
	prepare_maps()
	for side in a.starts.size():
		states.append({"gold":25,"science":0,"culture":0,"contacts":[],"count":0})
		Mandates.init_state(states[side])
		var mask=PackedByteArray()
		mask.resize(a.n)
		visible.append(mask)
		seen.append(mask.duplicate())
		var c=a.starts[side]
		spawn(side,c,5)
		for j in a.near[c]:
			if a.walk(j):
				spawn(side,j,4)
				break
	refresh()

func spawn(side:int,p:int,k:int):
	units[next_id]={"id":next_id,"owner":side,"p":p,"k":k,"ap":2*speed(side,k),"wait":false,"route":[]}
	next_id+=1

func level(value:int)->int:
	var l=0
	while l<NEED.size() and value>=NEED[l]: l+=1
	return l

func speed(side,k):
	return (4 if k==4 else 2)+(1 if k==4 and level(states[side].science)>0 else 0)

func note(tag:String,what:int=0,where:int=0):
	events.push_front([turn,tag,what,where])
	if events.size()>24: events.pop_back()

func at(p:int,list:Dictionary):
	for item in list.values():
		if item.p==p: return item
	return {}

func observe(item):
	var side=item.owner
	var m=memory[side]
	var radius=4 if item.get("k",4)==5 else 5
	for j in a.radius(item.p,radius):
		visible[side][j]=1
		seen[side][j]=1
		m.turn[j]=turn
		m.town[j]=claim[j]
		m.road[j]=roads[j]
		if claim[j]>0:
			var c=cities[claim[j]]
			m.area[j]=Districts.code(c,j)
			m.pop[j]=c.pop if j==c.p else 0

func refresh():
	for m in visible: m.fill(0)
	for item in units.values()+cities.values(): observe(item)
	contact()

func contact():
	for item in units.values()+cities.values():
		for side in states.size():
			if side!=item.owner and visible[side][item.p] and not states[side].contacts.has(item.owner):
				states[side].contacts.append(item.owner)
				if side==0: note("meet",item.owner,item.p)

func blocked(p,side):
	var c=at(p,cities)
	return not at(p,units).is_empty() or (not c.is_empty() and c.owner!=side)

func range_of(id:int)->Dictionary:
	if not units.has(id): return {}
	return March.search(self,units[id])

func route_to(id:int,p:int)->Array:
	if not units.has(id) or p<0 or p>=a.n: return []
	var u=units[id]
	if u.p==p or not seen[u.owner][p] or a.biome[p]==a.PEAK: return []
	return March.search(self,u,p)

func halt(side,id):
	if not units.has(id) or units[id].owner!=side: return false
	units[id].route=[]
	units[id].wait=false
	return true

func proceed(u):
	var path=[u.p]
	while not u.route.is_empty():
		var q=u.route[0]
		var safe=a.near[u.p].has(q) and seen[u.owner][q] and not blocked(q,u.owner)
		var cost=March.step(self,u.owner,u.p,q,true) if safe else 0
		if cost==0:
			u.route=[]
			if u.owner==0: note("halt",u.k,q)
			break
		if u.ap<cost: break
		u.ap-=cost
		u.p=u.route.pop_front()
		path.append(u.p)
		observe(u)
		contact()
	if path.size()>1: refresh()
	return path

func order_route(side:int,id:int,p:int)->Array:
	if not units.has(id) or units[id].owner!=side: return []
	var path=route_to(id,p)
	if path.size()<2: return []
	var u=units[id]
	u.wait=false
	u.route=path.slice(1)
	return proceed(u)

func move(side:int,id:int,p:int)->Array:
	if not units.has(id) or units[id].owner!=side or units[id].p==p: return []
	var paths=range_of(id)
	if not paths.has(p): return []
	var u=units[id]
	u.wait=false
	u.route=paths[p][1].slice(1)
	return proceed(u)

func valid_site(p:int,side:int=-1):
	if not a.walk(p) or a.biome[p]==a.MARSH or claim[p]: return false
	if roads[p] and roads[p]!=side+1: return false
	for c in cities.values():
		if side>=0 and c.owner!=side and not visible[side][c.p]: continue
		if a.distance(c.p,p)<4: return false
	return true

func found(side:int,id:int)->int:
	if not units.has(id): return -1
	var u=units[id]
	if u.owner!=side or u.k!=5 or u.ap<2 or not valid_site(u.p,side): return -1
	var index=states[side].count
	var c={"id":next_id,"owner":side,"p":u.p,"pop":1,"food":0,"work":0,"areas":{},"built":[],"queue":[0],"focus":0,"name":side if index==0 else 4+(index-1)%6,"number":index}
	states[side].count+=1
	units.erase(id)
	cities[next_id]=c
	Province.charter(self,c)
	next_id+=1
	if side==0: note("found",c.id,c.p)
	refresh()
	return c.id

func housing(c):
	return 3+2*int(c.built.has(Districts.ESTATE))+3*int(c.built.has(0))+int(level(states[c.owner].science)>=2)+2*int(level(states[c.owner].science)>=4)

func growth(c):
	return 11+c.pop*6

func workforce(c):
	var plots=c.plots.duplicate()
	for locked in c.locks+c.areas.values(): plots.erase(locked)
	plots.sort_custom(func(x,y):return utility(c,x)>utility(c,y))
	return c.locks+plots.slice(0,mini(plots.size(),c.pop-c.locks.size()))

func utility(c,p):
	var v=a.income(p)
	return v.x*(5 if c.focus==1 else 1.2)+v.y*(5 if c.focus==2 else 1.1)+v.z*(5 if c.focus==3 else 1.0)

func yields_of(c):
	return Districts.ledger(self,c).net

func plan_area(side,id,k,p):
	var c=cities.get(id,{})
	if c.is_empty() or c.owner!=side or not Districts.valid(self,c,k,p): return false
	c.areas[k]=p
	c.queue.append(k)
	refresh()
	return true

func reorder(side,id,index,direction):
	var c=cities.get(id,{})
	if c.is_empty() or c.owner!=side or abs(direction)!=1: return false
	var other=index+direction
	if mini(index,other)<0 or maxi(index,other)>=c.queue.size(): return false
	var item=c.queue[index]
	c.queue[index]=c.queue[other]
	c.queue[other]=item
	return true

func totals(side):
	var out=[0,0,0,0,0]
	for c in cities.values():
		if c.owner!=side: continue
		var v=yields_of(c)
		for i in 5: out[i]+=v[i]
		if c.queue.is_empty(): out[2]+=v[1]/2
	var army=0
	for u in units.values():
		if u.owner==side: army+=1
	out[2]-=maxi(0,army-2)
	return out

func allowed(c,k):
	if k<0 or k>=Districts.ESTATE or c.queue.size()>=5: return false
	if k==5: return c.pop>=2 and not c.queue.has(k)
	return k==4 or (not c.queue.has(k) and not c.built.has(k))

func plan(side,id,k):
	if not cities.has(id) or cities[id].owner!=side or not allowed(cities[id],k): return false
	cities[id].queue.append(k)
	return true

func cancel(side,id,idx):
	if not cities.has(id) or cities[id].owner!=side or idx<0 or idx>=cities[id].queue.size(): return false
	var c=cities[id]
	c.areas.erase(c.queue[idx])
	c.queue.remove_at(idx)
	refresh()
	return true

func focus(side,id):
	if cities.has(id) and cities[id].owner==side: cities[id].focus=(cities[id].focus+1)%4

func price(c):
	if c.queue.is_empty(): return 0
	return maxi(0,COST[c.queue[0]]-c.work)*4

func buy(side,id):
	if not cities.has(id) or cities[id].owner!=side: return false
	var c=cities[id]
	var fee=price(c)
	if fee==0 or states[side].gold<fee: return false
	var before=c.work
	c.work=COST[c.queue[0]]
	if not finish_project(c):
		c.work=before
		return false
	states[side].gold-=fee
	refresh()
	return true

func settle(c,v):
	Province.expand(self,c,v[4])
	c.food=maxi(0,c.food+v[0])
	if c.pop<housing(c) and c.food>=growth(c):
		c.food-=growth(c)
		c.pop+=1
		if c.owner==0: note("grow",c.pop,c.p)
	c.food=mini(c.food,growth(c))
	if c.queue.is_empty(): return
	var k=c.queue[0]
	c.work+=v[1]
	if c.work>=COST[k]: finish_project(c)

func finish_project(c):
	var k=c.queue[0]
	if k==4 or k==5:
		var p=-1
		for j in [c.p]+a.near[c.p]:
			if a.walk(j) and not blocked(j,c.owner):
				p=j
				break
		if p<0 or (k==5 and c.pop<2):
			c.work=COST[k]
			if c.owner==0: note("blocked",k,c.p)
			return false
		spawn(c.owner,p,k)
		if k==5:
			c.pop-=1
			if c.locks.size()>c.pop: c.locks.pop_back()
	else: c.built.append(k)
	c.queue.pop_front()
	c.work-=COST[k]
	if c.owner==0: note("build",k,c.p)
	return true

func automate(side:int):
	Mandates.advise(self,side)
	var migrating=false
	for u in units.values():
		if u.owner!=side: continue
		if u.k==5:
			migrating=true
			if valid_site(u.p,side) and found(side,u.id)>0: continue
		var dest=u.p
		var best=-1e9
		for j in range_of(u.id):
			if j==u.p: continue
			var score=0.0
			if u.k==5:
				var d=999
				for c in cities.values():
					if c.owner==side: d=mini(d,a.distance(c.p,j))
				score+=minf(d,6)*12+float(a.river[j]>=0)*5
				if valid_site(j,side): score+=40
			for t in a.radius(j,5):
				if not seen[side][t]: score+=1
			score+=a.distance(j,u.p)*0.35+sin(float(j+turn*53))*0.4
			if score>best:
				best=score
				dest=j
		move(side,u.id,dest)
		if u.k==5 and units.has(u.id): found(side,u.id)
	for c in cities.values():
		if c.owner!=side: continue
		Province.improve(self,c)
		if c.queue.size():
			if states[side].gold>price(c)+64: buy(side,c.id)
			continue
		if not migrating and states[side].count<4 and c.pop>=3 and plan(side,c.id,5):
			migrating=true
			continue
		if (c.areas.size()<2 or c.built.size()>=5) and Districts.invest(self,c): continue
		for k in ([1,3,2,6,0] if side==1 else [6,0,2,1,3]):
			if plan(side,c.id,k): break

func points(side):
	var s=states[side]
	var score=s.gold/5+s.science/3+s.culture/2+s.count*30
	for c in cities.values():
		if c.owner==side: score+=c.pop*8+c.built.size()*5
	return score

func advance():
	if results.size()>0 and not continued: return false
	for side in range(1,states.size()): automate(side)
	var projected={}
	for c in cities.values(): projected[c.id]=yields_of(c)
	for side in states.size():
		var s=states[side]
		var inc=totals(side)
		var old=level(s.science)
		var prev=level(s.culture)
		s.gold=maxi(0,s.gold+inc[2])
		s.science+=inc[3]
		s.culture+=inc[4]
		if side==0:
			if level(s.science)>old: note("tech",level(s.science)-1)
			if level(s.culture)>prev: note("civic",level(s.culture)-1)
	for c in cities.values(): settle(c,projected[c.id])
	for u in units.values():
		u.ap=2*speed(u.owner,u.k)
		u.wait=false
	refresh()
	if turn==LIMIT:
		if scenario: handover_result=Estuary.progress(self)
		for side in states.size(): results.append(points(side))
	turn+=1
	last_runs.clear()
	if results.is_empty() or continued: resume_orders()
	refresh()
	return true

func resume_orders():
	for u in units.values():
		if u.route.is_empty(): continue
		var path=proceed(u)
		if path.size()>1: last_runs[u.id]=path
		if u.route.is_empty() and u.owner==0 and path.size()>1 and not (events.size() and events[0][0]==turn and events[0][1]=="halt"):
			note("arrive",u.k,u.p)


func won():
	if results.is_empty(): return false
	if scenario: return Estuary.fulfilled(handover_result)
	return results[0]==results.max()

func snapshot():
	return {"version":RULES,"scenario":scenario,"handover_result":handover_result,"memory":memory,"roads":roads,"map":a.config,"turn":turn,"next":next_id,"states":states,"units":units,"cities":cities,"seen":seen,"events":events,"results":results,"continued":continued}

func save_game(file:String)->bool:
	var f=FileAccess.open(file+".tmp",FileAccess.WRITE)
	if f==null: return false
	var data=var_to_bytes(snapshot())
	f.store_32(data.size())
	f.store_buffer(data)
	f.store_pascal_string(data.hex_encode().sha256_text())
	f.close()
	var full=ProjectSettings.globalize_path(file)
	if FileAccess.file_exists(file):
		if DirAccess.rename_absolute(full,full+".bak")!=OK: return false
	if DirAccess.rename_absolute(full+".tmp",full)==OK: return true
	DirAccess.rename_absolute(full+".bak",full)
	return false

func restore(file:String)->bool:
	if not FileAccess.file_exists(file): return false
	var f=FileAccess.open(file,FileAccess.READ)
	if f==null or f.get_length()<72 or f.get_length()>8388608: return false
	var size=f.get_32()
	if size+72!=f.get_length(): return false
	var data=f.get_buffer(size)
	if f.get_pascal_string()!=data.hex_encode().sha256_text(): return false
	var s=bytes_to_var(data)
	if not (s is Dictionary) or s.get("version",0) not in [1,2,RULES]: return false
	for key in ["map","states","units","cities","turn","next","seen","events","results","continued"]:
		if not s.has(key): return false
	if not s.map is Dictionary or not s.map.get("width") in [60,72] or not s.map.get("height") in [40,48]: return false
	if s.version>=2 and (not s.has("memory") or not s.has("roads")): return false
	a.build(s.map)
	prepare_maps()
	turn=s.turn
	next_id=s.next
	units=s.units
	cities=s.cities
	states=s.states
	for state in states:
		if not state.has("active"): Mandates.init_state(state)
	events=s.events
	seen=s.seen
	results=s.results
	continued=s.continued
	scenario=s.get("scenario",false)
	handover_result=s.get("handover_result",[])
	if s.version<3:
		for c in cities.values(): c.areas={}
	if s.version==1:
		for c in cities.values(): Province.charter(self,c)
		for u in units.values():
			u.route=[]
			u.ap*=2
	else:
		roads=s.roads
		memory=s.memory
		if s.version==2:
			for m in memory: m.area=claim.duplicate()
		for c in cities.values():
			claim[c.p]=c.id
			for p in c.plots: claim[p]=c.id
		Province.reconnect(self)
	visible=seen.duplicate(true)
	for i in seen.size(): visible[i]=seen[i].duplicate()
	refresh()
	return true
