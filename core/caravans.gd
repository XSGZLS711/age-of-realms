extends RefCounted
# Fairs never change hands. Each charter belongs to a town, and its itinerary,
# cost and settlement are fixed when signed. Only diplomacy can interrupt it.
const HOUSES=[["盐风社","Saltwind"],["木鸢社","Woodwing"],["青简社","Inkleaf"]]
const GOODS=[["市货","Wares"],["匠作","Craft"],["游学","Study"]]
const SIGNS=["gold","work","tech"]
const FEE=[6,7,8]
const MIN_LEAD=3
const SESSION=6
const LIMIT=18
const BONUS=[[0,0,3,0,0],[1,1,0,0,0],[0,0,0,1,1]]

static func create(g):
	g.fairs={}
	g.convoys={}
	for s in g.states:
		s.seals=[0,0,0]
		s.delivery={}
		s.trips=0
	if not g.windward: return
	var a=g.a
	# Two public exchanges near each start. Only visited terrain is shown.
	for i in a.starts.size():
		var home=a.starts[i]
		var reach={home:0}
		var walk=[home]
		var cursor=0
		while cursor<walk.size():
			var p=walk[cursor]
			cursor+=1
			if reach[p]>=4: continue
			for q in a.near[p]:
				if not reach.has(q) and a.biome[q] not in [a.SEA,a.PEAK]:
					reach[q]=reach[p]+1
					walk.append(q)
		for slot in 2:
			var choice=-1
			var best=-99999
			for q in walk:
				if a.distance(q,home)<3 or q in g.fairs: continue
				var score=(q*173+abs(a.key)*7)%53+80*int(not a.goods[q])
				score+=380*int((a.biome[q]==a.REEF)==(slot==0))+120*int(reach[q]==3)
				for old in g.fairs: score-=maxi(0,5-a.distance(old,q))*90
				if score>best:
					best=score
					choice=q
			if choice>=0: g.fairs[choice]=(i+slot+absi(a.key))%3
	# Remote fairs reward scouting. Avoid the start circles and other outposts.
	for j in range(8+a.starts.size()):
		var pick=-1
		var highest=-1
		for k in 60:
			var q=posmod(a.key*7+j*197+k*613,a.n)
			if a.biome[q] in [a.SEA,a.PEAK,a.ICE] or a.goods[q]: continue
			var d=99
			for old in g.fairs: d=mini(d,a.distance(old,q))
			for home in a.starts: d=mini(d,a.distance(home,q))
			if d>=6 and d>highest:
				highest=d
				pick=q
		if pick>=0: g.fairs[pick]=j%3

static func leader(g,h):
	var top=MIN_LEAD-1
	var winner=-1
	for i in g.states.size():
		if g.states[i].fallen: continue
		var score=g.states[i].seals[h]
		if score>top:
			top=score
			winner=i
		elif score==top: winner=-1
	return winner

static func capacity(g,i):
	var s=g.states[i]
	var merchant=false
	for c in g.cities.values():
		if c.owner==i and (2 in c.built or 9 in c.built):
			merchant=true
			break
	return 1+int(merchant)+int(5 in s.tracks[1].done)

static func count(g,i):
	var n=0
	for v in g.convoys.values():
		if v.side==i: n+=1
	return n

static func ask(p,t):
	return posmod(p+(t-1)/SESSION,3)

static func ocean(g,i):
	return g.states[i].science>=45

static func in_range(g,c):
	return mini(LIMIT,7+int(5 in g.states[c.owner].tracks[1].done)*3+4*int(9 in c.built)+mini(4,g.states[c.owner].trips))

static func can_trade(g,side,other):
	if other<0 or other==side: return true
	if other not in g.states[side].contacts: return false
	var pair=g.Congress.pair(g,side,other)
	return not pair.war if g.passage else pair.open

# Breadth-first search deliberately reads only the sponsoring player's map.
static func chart(g,c):
	var side=c.owner
	var a=g.a
	var reach=in_range(g,c)
	var queue=[c.p]
	var prev={c.p:-1}
	var costs={c.p:0}
	var idx=0
	var result=[]
	var m=g.memory[side]
	var deep=ocean(g,side)
	while idx<queue.size():
		var p=queue[idx]
		idx+=1
		if p!=c.p and (p in g.fairs or m.pop[p]>0):
			var other=-1 if p in g.fairs else m.flag[p]-1
			if can_trade(g,side,other):
				var route=[p]
				while route[0]!=c.p: route.push_front(prev[route[0]])
				var leg=stops(g,c,route)
				result.append({"p":p,"host":other,"house":g.fairs.get(p,-1),"path":route,"leg":leg,"town":0 if other<0 else m.town[p]})
		if costs[p]>=reach: continue
		for q in a.near[p]:
			if prev.has(q) or not g.seen[side][q] or a.biome[q]==a.PEAK or (a.biome[q]==a.SEA and not deep): continue
			prev[q]=p
			costs[q]=costs[p]+1
			queue.append(q)
	return result

static func stops(g,c,path):
	if g.passage: return range(path.size())
	var out=[0]
	var step=0
	var m=g.memory[c.owner]
	while step<path.size()-1:
		var p=path[step]
		step+=1
		var q=path[step]
		if step+1<path.size():
			var r=path[step+1]
			var highway=m.road[p] and m.road[q] and m.road[r]
			var sailing=9 in c.built and g.a.biome[q]<=1 and g.a.biome[r]<=1
			if highway or sailing: step+=1
		out.append(step)
	return out

static func duration(route):
	return (route.leg.size()-1)*2

static func offset(route):
	var step=route.step
	if step>=route.leg.size(): step=duration(route)-step
	return route.leg[step]

static func quote(g,c,route,kind):
	var turns=duration(route)
	var market=ask(route.p,g.turn+turns/2-1)
	var match_order=kind==market
	var foreign=route.host>=0 and route.host!=c.owner
	var domestic=route.host==c.owner
	var d=route.path.size()-1
	var inn=g.workforce(c).any(func(p):return c.sites.has(p) and c.sites[p].kind==5 and p not in c.areas.values())
	var fee=FEE[kind]-2*int(inn)
	var quality=int(match_order)+int(route.house==kind)+int(foreign)+int(2 in c.built)
	var reward=[0,0,0,0,0]
	match kind:
		0: reward[2]=10+3*d+4*quality+4*int(foreign)
		1:
			reward[0]=2+d+3*int(domestic)+quality
			reward[1]=1+d+2*quality+int(1 in c.built)*2
		2:
			reward[3]=2+d+quality*2+2*int(3 in c.built)
			reward[4]=1+d/2+quality+2*int(6 in c.built)
	# A long study tour must still accrue at least one point a turn.
	if g.passage and kind==2: reward[3]=maxi(reward[3],turns-reward[4])
	return {"gain":reward,"cost":fee,"market":market,"marks":(1+int(match_order)) if route.house>=0 else 0}

static func depart(g,side,id,p,kind):
	if not g.windward or g.frozen() or not kind in range(3) or not g.cities.has(id) or g.cities[id].owner!=side or id in g.convoys: return false
	if count(g,side)>=capacity(g,side): return false
	var c=g.cities[id]
	for r in chart(g,c):
		if r.p!=p: continue
		if r.host>=0 and (not g.cities.has(r.town) or g.cities[r.town].owner!=r.host): return false
		var q=quote(g,c,r,kind)
		if g.states[side].gold<q.cost: return false
		g.states[side].gold-=q.cost
		r.merge(q)
		r.merge({"side":side,"source":id,"kind":kind,"step":0,"signed":g.turn})
		g.convoys[id]=r
		return true
	return false

static func recall(g,side,id):
	if not g.windward or g.frozen() or id not in g.convoys or g.convoys[id].side!=side: return false
	g.convoys.erase(id)
	if side==0: g.note("recall",id)
	return true

static func interrupt(g):
	if not g.windward: return
	for id in g.convoys.keys():
		var r=g.convoys[id]
		if g.cities[id].owner!=r.side or (r.host>=0 and g.cities[r.town].owner!=r.host) or not can_trade(g,r.side,r.host):
			recall(g,r.side,id)

# Round the combined budget first, then apportion the two complementary
# yields. Differencing prefixes means save/load needs no second payment cursor.
static func accrued(r,step):
	var total:int=r.gain[0]+r.gain[1]+r.gain[2]+r.gain[3]+r.gain[4]
	var turns:int=duration(r)
	var budget:int=total*clampi(step,0,turns)/turns
	var out=[0,0,0,0,0]
	if r.kind==0:
		out[2]=budget
	else:
		var first=0 if r.kind==1 else 3
		out[first]=(budget*r.gain[first]+total/2)/total
		out[first+1]=budget-out[first]
	return out

static func installment(r):
	var prev=accrued(r,r.step)
	var due=accrued(r,r.step+1)
	for k in 5: due[k]-=prev[k]
	return due

static func lay_road(g,r):
	if r.step>duration(r)/2: return false
	var p=r.path[offset(r)]
	if g.roads[p] or not g.Province.owned_or_free(g,r.side,p): return false
	g.roads[p]=r.side+1 if g.claim[p] else g.Province.PUBLIC
	# A newly built segment does not reveal units, settlements or adjacent tiles.
	g.memory[r.side].road[p]=g.roads[p]
	return true

# Commercial proceeds enter the same projected city ledger as all other
# yields. Seal changes happen afterwards so simultaneous arrivals stay fair.
static func credit(g,c,row):
	var r=g.convoys.get(c.id)
	if r!=null and (g.passage or r.step+1==duration(r)):
		var due=installment(r) if g.passage else r.gain
		for k in 5: row[k]+=due[k]
	if g.states[c.owner].capital==c.id:
		for h in 3:
			if leader(g,h)==c.owner:
				for k in 5: row[k]+=BONUS[h][k]

static func tick(g):
	if not g.windward: return
	var paved=false
	var old=[leader(g,0),leader(g,1),leader(g,2)]
	for id in g.convoys.keys():
		var r=g.convoys[id]
		var s=g.states[r.side]
		r.step+=1
		if g.passage and lay_road(g,r): paved=true
		if r.step==duration(r)/2 and r.side==0: g.note("calling",r.kind,r.p)
		if r.step<duration(r): continue
		if r.house>=0: s.seals[r.house]+=r.marks
		elif r.host!=r.side:
			var pair=g.Congress.pair(g,r.side,r.host)
			pair.trust=mini(100,pair.trust+8)
			g.states[r.host].gold+=6
			if r.host==0: g.note("visitor",r.side,r.town)
		s.trips+=1
		s.delivery={"turn":g.turn,"source":id,"kind":r.kind,"gain":r.gain,"marks":r.marks,"house":r.house}
		if r.side==0: g.note("returned",r.kind,id)
		g.convoys.erase(id)
	if paved: g.Province.reconnect(g)
	for h in 3:
		var top=leader(g,h)
		if top!=old[h] and (top==0 or old[h]==0): g.note("patron",h,top)

static func invest(g,side):
	if not g.windward or g.states[side].fallen or g.states[side].gold<17: return
	var s=g.states[side]
	var slots=capacity(g,side)-count(g,side)
	if slots<1: return
	for c in g.cities.values():
		if c.owner!=side or c.id in g.convoys: continue
		var best=-1
		var pick=[]
		for r in chart(g,c):
			for k in 3:
				var q=quote(g,c,r,k)
				var v=q.gain
				var utility=v[0]+v[1]*3+v[2]+v[3]*2+v[4]*2-q.cost
				if s.gold<24 and k==0: utility+=30
				if s.aim in [0,1] and k==2: utility+=9
				if c.pop<3 and k==1: utility+=12
				if r.house>=0 and leader(g,r.house)!=side: utility+=q.marks*9
				if r.host>=0 and r.host!=side and s.aim==4: utility+=15
				var rating=utility*100/duration(r)
				if rating>best:
					pick=[r.p,k]
					best=rating
		if pick.size() and depart(g,side,c.id,pick[0],pick[1]): slots-=1
		if slots<=0 or s.gold<17: return

static func validate(s,cells):
	var progressive=s.version>=8 and s.map.get("passage",false)
	if s.version>=8:
		if not s.map.get("passage") is bool or not s.roads is PackedInt32Array: return false
		if not s.memory is Array: return false
		for atlas in s.memory:
			if not atlas is Dictionary or not atlas.get("road") is PackedInt32Array or atlas.road.size()!=cells: return false
			for code in atlas.road:
				if code<(-1 if progressive else 0) or code>s.states.size(): return false
		if progressive and not (s.map.get("windward",false) and s.map.get("fields",false) and s.map.get("saga",false)): return false
		for p in s.roads:
			if p<(-1 if progressive else 0) or p>s.states.size(): return false
	if not s.get("fairs") is Dictionary or not s.get("convoys") is Dictionary: return false
	if not s.map.get("windward",false) and (s.fairs.size() or s.convoys.size()): return false
	for state in s.states:
		if not state.get("trips") is int or state.trips<0 or not state.get("delivery") is Dictionary: return false
		if not state.get("seals") is Array or state.seals.size()!=3: return false
		for n in state.seals:
			if not n is int or n<0: return false
		var rec=state.delivery
		if rec.is_empty(): continue
		if rec.get("kind") not in [0,1,2] or not rec.get("turn") is int or not reward_ok(rec.get("gain")): return false
		if rec.get("house") not in [-1,0,1,2] or rec.get("marks") not in [0,1,2] or rec.get("source") not in s.cities: return false
	for p in s.fairs:
		if not p is int or p<0 or p>=cells or s.fairs[p] not in [0,1,2]: return false
	for id in s.convoys:
		var v=s.convoys[id]
		if not v is Dictionary or not id in s.cities or v.get("source")!=id: return false
		if v.get("side")!=s.cities[id].owner or v.get("kind") not in [0,1,2]: return false
		if not v.get("path") is Array or v.path.size()<2 or v.path.size()>LIMIT+1: return false
		if not v.get("leg") is Array or v.leg.size()<2 or v.leg[0]!=0 or v.leg[-1]!=v.path.size()-1: return false
		if not v.get("step") is int or v.step<0 or v.step>=duration(v) or not v.get("signed") is int or v.signed+v.step!=s.turn: return false
		if v.path[0]!=s.cities[id].p or v.path[-1]!=v.get("p") or not reward_ok(v.get("gain")): return false
		if v.get("cost") not in range(4,9) or v.get("marks") not in [0,1,2] or v.get("market") not in [0,1,2]: return false
		if v.get("house")!=s.fairs.get(v.p,-1) or not v.get("host") is int or not v.get("town") is int: return false
		if v.house==-1:
			if v.town not in s.cities or v.host!=s.cities[v.town].owner or v.p!=s.cities[v.town].p: return false
		elif v.host!=-1 or v.town!=0: return false
		if progressive:
			if v.leg!=range(v.path.size()) or v.signed<1: return false
			var total=0
			for j in 5:
				if v.gain[j] and j not in [[2],[0,1],[3,4]][v.kind]: return false
				total+=v.gain[j]
			if total<duration(v): return false
		var last=-1
		var passed={}
		for p in v.path:
			if not p is int or p<0 or p>=cells or not s.seen[v.side][p]: return false
			if progressive and passed.has(p): return false
			passed[p]=true
			if last>=0:
				var row=last/s.map.width
				var dx=p%s.map.width-last%s.map.width
				var dy=p/s.map.width-row
				if not ((dy==0 and absi(dx)==1) or (absi(dy)==1 and dx in [(row&1)-1,row&1])): return false
			last=p
		for j in range(1,v.leg.size()):
			if not v.leg[j] is int or v.leg[j]-v.leg[j-1] not in [1,2]: return false
	return true

static func reward_ok(a):
	if not a is Array or a.size()!=5: return false
	for v in a:
		if not v is int or v<0 or v>128: return false
	return true
