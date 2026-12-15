extends RefCounted
# Movement clocks are in half-points. Crossing a turn boundary forfeits unused ticks.
# The earliest arrival at a cell always dominates a later arrival.
static func arrival(elapsed:int,cost:int,cap:int)->int:
	var left=cap-elapsed%cap
	return elapsed+cost+(left if left<cost else 0)

static func step(g,side:int,p:int,q:int,live=false)->int:
	var a=g.a
	if g.saga and g.Congress.closed(g,side,q,live): return 0
	var b=a.biome[q]
	if b==a.PEAK or (b==a.SEA and g.states[side].science<g.NEED[0]): return 0
	if (a.biome[p]<=a.REEF)!=(b<=a.REEF): return 4
	if b<=a.REEF: return 2
	var ways=g.roads if live else g.memory[side].road
	if ways[p] in [g.Province.PUBLIC,side+1] and ways[q] in [g.Province.PUBLIC,side+1]: return 1
	return a.COST[b]*2

# Bucket queue, stable tie-break by atlas neighbor order. Never consult hidden actors.
static func search(g,u,destination=-1):
	var side=u.owner
	var a=g.a
	var local=destination<0
	var cap=g.speed(side,u.k)*2
	var start=cap-u.ap
	var occupied={}
	for other in g.units.values():
		if g.visible[side][other.p]: occupied[other.p]=true
	for c in g.cities.values():
		if g.memory[side].flag[c.p]!=side+1 and g.memory[side].pop[c.p]>0: occupied[c.p]=true
	var clock={u.p:start}
	var prev={}
	var buckets={start:[u.p]}
	var paths={u.p:[0,[u.p]]}
	var now=start
	while not buckets.is_empty():
		if not buckets.has(now):
			now+=1
			continue
		var bucket=buckets[now]
		buckets.erase(now)
		for p in bucket:
			if clock[p]!=now: continue
			if p==destination:
				var path=[p]
				while prev.has(path[-1]): path.append(prev[path[-1]])
				path.reverse()
				return path
			for q in a.near[p]:
				if occupied.has(q) or not g.seen[side][q]: continue
				if local and not g.visible[side][q]: continue
				var cost=step(g,side,p,q)
				if not cost: continue
				var t=arrival(now,cost,cap)
				if (local and t>cap) or t>=clock.get(q,2147483647): continue
				clock[q]=t
				prev[q]=p
				if local: paths[q]=[t-start,paths[p][1]+[q]]
				if not buckets.has(t): buckets[t]=[]
				buckets[t].append(q)
		now+=1
	if local: return paths
	return []

static func stops(g,u,path:Array)->Dictionary:
	var cap=g.speed(u.owner,u.k)*2
	var t=cap-u.ap
	var end={}
	for i in range(1,path.size()):
		t=arrival(t,step(g,u.owner,path[i-1],path[i]),cap)
		end[(t-1)/cap+1]=path[i]
	return end
