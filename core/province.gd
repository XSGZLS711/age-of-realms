extends RefCounted
const ANNEX=12
const PAVE=4
const EXTENT=2
const REACH=5
# Public segments leave unsettled land open to all. A new claim adopts the road.
const PUBLIC=-1

static func usable(g,p):
	return p>=0 and p<g.a.n and p not in g.fairs and g.a.biome[p] not in [g.a.PEAK,g.a.SEA]

static func allocate(g,c,p):
	g.claim[p]=c.id
	c.plots.append(p)
	if g.roads[p]==PUBLIC:
		g.roads[p]=c.owner+1
		reconnect(g)

static func first_ring(g,c):
	var plots=[]
	for p in g.a.near[c.p]:
		if usable(g,p) and not g.claim[p] and g.roads[p] in [0,PUBLIC,c.owner+1]: plots.append(p)
	return plots

static func charter(g,c):
	c.plots=[]
	c.locks=[]
	c.influence=0
	g.claim[c.p]=c.id
	g.roads[c.p]=c.owner+1
	for p in first_ring(g,c): allocate(g,c,p)
	reconnect(g)

static func border(g,c,p):
	if not usable(g,p) or g.claim[p] or g.a.distance(c.p,p)>EXTENT: return false
	if not g.roads[p] in [0,PUBLIC,c.owner+1]: return false
	for j in g.a.near[p]:
		if g.claim[j]==c.id: return true
	return false

static func annex(g,side,id,p):
	if g.frozen(): return false
	var c=g.cities.get(id,{})
	if c.is_empty() or c.owner!=side or not border(g,c,p) or g.states[side].gold<ANNEX: return false
	g.states[side].gold-=ANNEX
	allocate(g,c,p)
	g.refresh()
	return true

static func assign(g,side,id,p):
	if g.frozen(): return false
	var c=g.cities.get(id,{})
	if c.is_empty() or c.owner!=side or not c.plots.has(p) or p in c.areas.values(): return false
	if c.locks.has(p): c.locks.erase(p)
	elif c.locks.size()<c.pop: c.locks.append(p)
	else: return false
	return true

static func threshold(g,c):
	var outer=0
	for p in c.plots:
		if g.a.distance(p,c.p)>1: outer+=1
	return 8+3*outer

static func expand(g,c,amount):
	var needed=threshold(g,c)
	c.influence=mini(needed,c.influence+amount)
	if c.influence<needed: return
	var best=-1
	var weight=-1.
	for p in g.a.radius(c.p,EXTENT):
		if not border(g,c,p): continue
		var v=g.utility(c,p)
		if v>weight:
			weight=v
			best=p
	if best>=0:
		allocate(g,c,best)
		c.influence-=needed
		if c.owner==0: g.note("border",c.id,best)

static func owned_or_free(g,side,p):
	return g.a.walk(p) and p not in g.fairs and (not g.claim[p] or g.cities[g.claim[p]].owner==side)

static func can_pave(g,c,p):
	if not owned_or_free(g,c.owner,p) or g.roads[p] or g.a.distance(c.p,p)>REACH: return false
	for q in g.a.near[p]:
		if g.roads[q] in [PUBLIC,c.owner+1]: return true
	return false

static func pave(g,side,id,p):
	if g.frozen(): return false
	var c=g.cities.get(id,{})
	if c.is_empty() or c.owner!=side or not can_pave(g,c,p) or g.states[side].gold<PAVE: return false
	g.states[side].gold-=PAVE
	g.roads[p]=side+1
	reconnect(g)
	g.refresh()
	return true

# A single commercial bonus per city. A loop must never multiply a city's income.
static func reconnect(g):
	g.linked.clear()
	var networks={}
	for c in g.cities.values():
		if not networks.has(c.owner): networks[c.owner]={}
		var visited=networks[c.owner]
		if visited.has(c.p): continue
		var pending=[c.p]
		visited[c.p]=true
		var members=[]
		while not pending.is_empty():
			var p=pending.pop_back()
			if g.claim[p] and g.cities[g.claim[p]].p==p: members.append(g.claim[p])
			for q in g.a.near[p]:
				if not visited.has(q) and g.roads[q] in [PUBLIC,c.owner+1]:
					visited[q]=true
					pending.append(q)
		if members.size()>1:
			for id in members: g.linked[id]=members.size()-1

# Follow the shortest known overland link to a sister settlement, one segment per turn.
static func improve(g,c):
	var side=c.owner
	if g.states[side].gold<20 or g.states[side].count<2 or g.linked.has(c.id): return
	var queue=[c.p]
	var visited={c.p:true}
	var prev={}
	var pos=0
	while pos<queue.size():
		var p=queue[pos]
		pos+=1
		if p!=c.p and g.claim[p] and g.cities[g.claim[p]].p==p:
			var step=-1
			while p!=c.p:
				if not g.roads[p]: step=p
				p=prev[p]
			if step>=0 and pave(g,side,c.id,step): return
		for q in g.a.near[p]:
			if visited.has(q) or not g.visible[side][q] or not owned_or_free(g,side,q): continue
			if not g.roads[q] in [0,PUBLIC,side+1] or g.a.distance(c.p,q)>REACH*2: continue
			visited[q]=true
			prev[q]=p
			queue.append(q)
