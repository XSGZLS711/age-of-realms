extends RefCounted
# Global competitions. The reservation lives in the same city plot table as
# districts but uses its own one-per-town slot and no extra save-side registry.
const FIRST=19
const IDS=[19,20,21,22,23,24]
const NEED=[[-1,-1],[1,2],[0,5],[0,8],[1,11],[0,14]]
const AXIS=[0,4,3,2,1,3]
const SIGNS=["mill","theater","sky","sail","town","tech"]
const RULES=[
	["河畔、草原或平原，邻河增粮","River, meadow or prairie"],
	["紧邻城心，每个相邻区域增加文化","By center. Districts add culture"],
	["靠近林地或山岭，每处增加科技","Near woods or ridges for science"],
	["近岸浅海，鱼群和商路增加金币","Shoals. Fish and trade add gold"],
	["陆地邻接道路，路网增加生产","By a road. Road links add work"],
	["陆地邻接已建区域，区域增加科技","By a district for extra science"]]
const NOTES=[
	["粮食 +5，住房 +3。相邻或所在的每格河流再加 1 粮。","Food +5 and housing +3. Add 1 food per river tile on or beside the site."],
	["文化 +6，满意度 +12。每个相邻的已建区域再加 2 文化。","Culture +6 and morale +12. Add 2 culture per adjacent finished district."],
	["科技 +7，文化 +3。每格相邻林地、丘陵或山峰再加 2 科技。","Science +7 and culture +3. Add 2 science per adjacent forest, hill or peak."],
	["金币 +12，影响力 +4。每格鱼群再加 3 金，城际通路再加 6 金。","Gold +12 and influence +4. Add 3 gold per fish tile and 6 for a trade link."],
	["生产 +8，文化 +5。每条相邻的己方道路再加 1 生产。","Work +8 and culture +5. Add 1 work per adjacent friendly road."],
	["科技 +12，电力 +7。每个相邻的已建区域再加 3 科技。","Science +12 and power +7. Add 3 science per adjacent finished district."]]
const BASE=[[5,0,0,0,0],[0,0,0,0,6],[0,0,0,7,3],[0,0,12,0,0],[0,8,0,0,5],[0,0,0,12,0]]

static func enabled(g):
	return g.saga and g.a.config.get("wonders",false)

static func has_site(c):
	for k in c.areas:
		if k in IDS: return true
	return false

static func winner(g,k):
	for c in g.cities.values():
		if c.built.has(k): return c
	return {}

static func unlocked(g,c,k):
	var req=NEED[k-FIRST]
	return req[0]<0 or req[1] in g.states[c.owner].tracks[req[0]].done

static func available(g,c,k):
	if k not in IDS or not enabled(g) or g.frozen() or not unlocked(g,c,k): return false
	if c.queue.size()>=5 or has_site(c): return false
	for other in g.cities.values():
		if k in other.built or (other.owner==c.owner and k in other.queue): return false
	return true

static func adjacency(g,c,k,p):
	var a=g.a
	var count=0
	for q in a.near[p]:
		match k:
			19: count+=int(a.river[q]>=0)
			20,24:
				if g.Districts.code(c,q) in g.Districts.KINDS: count+=2 if k==20 else 3
			21: count+=2*int(a.biome[q] in [a.FOREST,a.JUNGLE,a.HILL,a.PEAK])
			22: count+=3*int(a.goods[q]==4)
			23: count+=int(g.roads[q]==c.owner+1)
	if k==19: count+=int(a.river[p]>=0)
	if k==22: count+=3*int(a.goods[p]==4)+6*int(g.linked.has(c.id))
	return count

static func terrain(g,c,k,p):
	var a=g.a
	if k==22: return a.biome[p]==a.REEF and a.near[p].any(func(j):return a.walk(j))
	if not a.walk(p): return false
	match k:
		19: return a.river[p]>=0 or a.biome[p] in [a.MEADOW,a.STEPPE]
		20: return a.near[p].has(c.p)
		21,23,24: return adjacency(g,c,k,p)>0
	return false

static func output(g,c,k,p):
	var row=BASE[k-FIRST].duplicate()
	row[AXIS[k-FIRST]]+=adjacency(g,c,k,p)
	return row

# Resolve after *all* towns receive this turn's work, before victory checks.
# Largest overrun wins. Rotate precedence on ties rather than favoring index 0.
static func resolve(g):
	if not enabled(g): return
	var winners={}
	var n=g.states.size()
	for c in g.cities.values():
		if c.queue.is_empty(): continue
		var k=c.queue[0]
		if k not in IDS or c.work<g.COST[k]: continue
		var other=winners.get(k,{})
		if other.is_empty() or c.work>other.work or (c.work==other.work and posmod(c.owner-g.turn-k,n)<posmod(other.owner-g.turn-k,n)):
			winners[k]=c
	for k in winners:
		var victor=winners[k]
		victor.built.append(k)
		victor.sites.erase(victor.areas[k])
		victor.queue.pop_front()
		victor.work-=g.COST[k]
		g.note("wonder",k,victor.owner)
		for c in g.cities.values():
			if not c.queue.has(k): continue
			# Only the site and its queue entry go away. Stored work is
			# already city-owned, so no competing town is paid twice.
			c.queue.erase(k)
			c.areas.erase(k)
			if c.owner==0: g.note("outbuilt",k,c.id)

static func invest(g,c):
	if not enabled(g) or c.pop<2 or c.built.size()<2 or has_site(c): return false
	var preferred=[22,23,20,19,21,22,24,20][g.states[c.owner].people]
	var best=-1
	var slot=-1
	var score=0.
	for k in IDS:
		if not available(g,c,k): continue
		for p in g.Districts.sites(g,c,k):
			var trial=g.Districts.preview(g,c,k,p)
			if trial.turns>14: continue
			var gain=trial.delta[AXIS[k-FIRST]]
			var priority=(gain+4.*int(k==preferred)+3.*int(k==19 and c.pop>=g.housing(c)-1))/float(2+trial.turns)
			if priority>score:
				score=priority
				slot=p
				best=k
	return best>=0 and g.plan_area(c.owner,c.id,best,slot)
