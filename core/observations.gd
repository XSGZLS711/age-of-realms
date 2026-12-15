extends RefCounted
# Each achievement contributes once to a specific unfinished research node,
# never to a prerequisite, a treasury, or a score. No hidden foreign state.
const TOPICS=[
	[0,0,1,"建成风车田或渔埠","Finish a farm or pier"],
	[0,1,1,"建成果木林或山石场","Finish an orchard or quarry"],
	[0,2,1,"在河谷建城","Found a riverside town"],
	[0,3,1,"经营一座熟练果木林","Mature an orchard"],
	[0,4,2,"建成两项乡建","Finish two rural sites"],
	[0,5,150,"探索 150 格","Chart 150 tiles"],
	[0,8,1,"拥有灯塔港","Own a beacon port"],
	[0,9,2,"拥有两座学舍","Own two schools"],
	[0,12,3,"三处设施达到熟练","Mature three sites"],
	[0,14,2,"拥有两座电站","Own two generators"],
	[0,17,3,"拥有三座星轨院","Own three orreries"],
	[0,20,3,"三城接入商路","Link three towns"],
	[1,1,1,"结识一个文明","Meet another realm"],
	[1,2,3,"单城达到 3 人口","Grow a town to 3"],
	[1,4,2,"拥有两座城市","Own two towns"],
	[1,5,2,"两城接入商路","Link two towns"],
	[1,6,1,"拥有露天剧场","Own a theater"],
	[1,7,1,"建成行商驿","Finish a market inn"],
	[1,10,1,"缔结同盟","Form an alliance"],
	[1,13,4,"拥有四类乡建设施","Own four site types"],
	[1,14,10,"单城达到 10 人口","Grow a town to 10"],
	[1,18,2,"拥有两项奇观","Own two wonders"],
	[1,20,3,"三处熟练设施编修图志","Staff three mature study sites"],
	[1,21,6,"六处设施达到熟练","Mature six sites"]]

static func counts(g,side):
	var s=g.states[side]
	var agri=0
	var craft=0
	var river=0
	var orchard=0
	var total=0
	var mature=0
	var linked=0
	var peak=0
	var notes=0
	var wonders=0
	var built={}
	var types={}
	for c in g.cities.values():
		if c.owner!=side: continue
		if g.a.river[c.p]>=0: river+=1
		peak=maxi(peak,c.pop)
		if g.linked.has(c.id): linked+=1
		for k in c.built:
			built[k]=built.get(k,0)+1
			if k in g.Wonders.IDS: wonders+=1
		var busy=g.workforce(c) if c.use_mode==1 else []
		for p in c.sites:
			if p in c.areas.values(): continue
			var z=c.sites[p]
			types[z.kind]=true
			total+=1
			agri+=int(z.kind in [1,4])
			craft+=int(z.kind in [2,3])
			if z.days<g.Field.MATURITY: continue
			mature+=1
			orchard+=int(z.kind==2)
			notes+=int(p in busy)
	var ally=0
	for i in s.contacts:
		if g.Congress.pair(g,side,i).ally: ally+=1
	return [agri,craft,river,orchard,total,g.seen[side].count(1),built.get(9,0),built.get(3,0),mature,built.get(15,0),built.get(8,0),linked,s.contacts.size(),peak,s.count,linked,built.get(11,0),int(types.has(5)),ally,types.size(),peak,wonders,notes,mature]

static func index(t,n):
	for j in TOPICS.size():
		if TOPICS[j][0]==t and TOPICS[j][1]==n: return j
	return -1

static func award(g,j):
	var entry=TOPICS[j]
	return maxi(1,g.Paths.price(entry[0],entry[1])/3)

static func assess(g,side):
	var s=g.states[side]
	if not g.fields or s.fallen: return
	var progress=counts(g,side)
	for j in TOPICS.size():
		var item=TOPICS[j]
		var t=item[0]
		var n=item[1]
		var tr=s.tracks[t]
		if progress[j]<item[2] or j in s.findings or n in tr.done: continue
		var paid=tr.spent.get(n,0)
		var grant=mini(award(g,j),g.Paths.price(t,n)-1-paid)
		if grant<=0: continue
		tr.spent[n]=paid+grant
		s.findings[j]=grant
		if side==0: g.note("finding",j,grant)
