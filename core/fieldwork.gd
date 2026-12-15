extends RefCounted
# A town has one independent crew. Orders are paid once. The temporary work
# diversion applies to the same pre-settlement ledger as the main queue.
const NAMES=[["",""],["风车田","Mill farm"],["果木林","Orchard"],["山石场","Quarry"],["潮汐渔埠","Fish pier"],["行商驿","Market inn"]]
const SIGIL=["","food","amber","work","fish","route"]
const PRICE=[0,8,9,10,9,12]
const SPECIAL=[0,7,8,10,9,11]
const AXIS=[0,0,1,1,0,2]
const MODES=[["就地供给","Local supply"],["编修图志","Field notes"],["集市外销","Export fair"]]
const DESCR=[
	["",""],["临河或小麦额外产粮","Extra food on wheat or rivers"],
	["琥珀林额外产金","Amber adds gold"],
	["铜矿额外产能","Copper adds work"],
	["鱼群额外产粮","Fish adds food"],
	["铺路并连城后再得 2 金","Road here + linked town earns 2 more gold"]]
const MATURITY=5
const DURATION=2

static func init(c):
	c.sites={}
	c.crew={}
	c.use_mode=0

static func kinds(g,c,p):
	if not g.fields or not c.plots.has(p) or g.claim[p]!=c.id or p in c.areas.values() or c.sites.has(p): return []
	var a=g.a
	var choices=[]
	match a.biome[p]:
		a.REEF: choices.append(4)
		a.MEADOW,a.STEPPE,a.MARSH: choices.append(1)
		a.FOREST,a.JUNGLE: choices.append(2)
		a.HILL,a.DUNE,a.ICE: choices.append(3)
	if a.walk(p) and (g.roads[p]==c.owner+1 or c.p in a.near[p]): choices.append(5)
	return choices

static func cost(c,k):
	return PRICE[k]+2*c.sites.size()

static func start(g,side,id,p,k):
	var c=g.cities.get(id)
	if g.frozen() or c==null or side!=c.owner or not c.crew.is_empty() or not k in kinds(g,c,p): return false
	var price=cost(c,k)
	if g.states[side].gold<price: return false
	g.states[side].gold-=price
	c.crew={"p":p,"kind":k,"left":DURATION,"paid":price}
	observe_change(g,c,p)
	return true

static func observe_change(g,c,p):
	for i in g.states.size():
		if g.visible[i][p]: g.memory[i].farm[p]=observed(c,p)

static func stop(g,side,id):
	var c=g.cities.get(id)
	if g.frozen() or c==null or c.owner!=side or c.crew.is_empty(): return false
	g.states[side].gold+=c.crew.paid*c.crew.left/DURATION
	var p=c.crew.p
	c.crew={}
	observe_change(g,c,p)
	return true

static func mode(g,side,id):
	var c=g.cities.get(id)
	if g.frozen() or c==null or c.owner!=side or not g.fields or not c.sites.values().any(func(x):return x.days==MATURITY): return false
	c.use_mode=(c.use_mode+1)%MODES.size()
	return true

static func paired(g,c,p,k):
	var d=SPECIAL[k]
	return d in c.built and c.areas.get(d,-1) in g.a.near[p]

# This is the physical output. Knowledge from mature sites has a separate
# non-tile ledger entry and never increases the yield of an unstaffed plot.
static func value(g,c,p):
	var v=g.a.income(p)
	if not c.sites.has(p) or p in c.areas.values(): return v
	var site=c.sites[p]
	var k=site.kind
	var r=g.a.goods[p]
	match k:
		1: v.x+=2+int(g.a.river[p]>=0 or r==1)
		2: v+=Vector3i(1,1,int(r==3))
		3: v.y+=2+int(r==2)
		4: v+=Vector3i(1+int(r==4),0,2)
		5: v.z+=3+2*int(g.roads[p]==c.owner+1 and g.linked.has(c.id))
	if paired(g,c,p,k): v[AXIS[k]]+=1
	if site.days==MATURITY:
		if c.use_mode==0: v[AXIS[k]]+=1
		if c.use_mode==2: v.z+=2
	return v

static func preview(g,c,p,k):
	if k not in kinds(g,c,p): return {}
	var trial=c.duplicate(true)
	trial.crew={}
	trial.sites[p]={"kind":k,"days":0}
	var employed=p in g.workforce(trial)
	var before=c.duplicate(true)
	before.crew={}
	var net=g.yields_of(before)
	var change=g.yields_of(trial)
	for i in 5: change[i]-=net[i]
	return {"delta":change,"employed":employed,"tile":value(g,trial,p),"price":cost(c,k)}

static func settle(g,c):
	if not g.fields: return
	for p in g.workforce(c):
		var s=c.sites.get(p)
		if s==null or s.days>=MATURITY: continue
		s.days+=1
		if s.days==MATURITY and c.owner==0: g.note("mastery",s.kind,p)
	if c.crew.is_empty(): return
	c.crew.left-=1
	if c.crew.left>0: return
	var k=c.crew.kind
	var p=c.crew.p
	c.sites[p]={"kind":k,"days":0}
	c.crew={}
	if c.owner==0: g.note("field",k,p)

# Keep last observed use and maturity in the viewer's map, even as a rival
# switches policy or completes an unseen project. Negative numbers are sites.
static func observed(c,p):
	if p in c.areas.values(): return 0
	if c.crew.get("p",-1)==p: return -c.crew.kind-10*(DURATION-c.crew.left)
	var x=c.sites.get(p)
	return 0 if x==null else x.kind+10*int(x.days>=MATURITY)

static func invest(g,c):
	if not g.fields: return
	var side=c.owner
	var s=g.states[side]
	if c.sites.size()>0:
		c.use_mode=1 if s.aim in [0,1] else (2 if s.gold<40 or s.aim==4 else 0)
	if not c.crew.is_empty() or c.sites.size()>=min(6,c.pop) or s.gold<16: return
	var best=0
	var pick=[]
	# Branches compete for a real worker, not just for the highest gross bonus.
	for p in c.plots:
		for k in kinds(g,c,p):
			if cost(c,k)>s.gold-6: continue
			var v=preview(g,c,p,k)
			if not v.employed: continue
			var d=v.delta
			var merit=d[0]*(4 if c.pop<g.housing(c) else 1)+d[1]*4+d[2]*(3 if s.aim==4 else 2)+3*d[3]+2*d[4]
			if merit>best:
				best=merit
				pick=[p,k]
	if pick.size(): start(g,side,c.id,pick[0],pick[1])

static func validate(s,cells):
	for m in s.memory:
		if not m is Dictionary or not m.get("farm") is PackedInt32Array or m.farm.size()!=cells: return false
		for v in m.farm:
			if v!=0 and (absi(v)>15 or absi(v)%10 not in [1,2,3,4,5]): return false
	for state in s.states:
		if not state.get("findings") is Dictionary: return false
	for c in s.cities.values():
		if not c.get("sites") is Dictionary or not c.get("crew") is Dictionary or c.get("use_mode") not in [0,1,2]: return false
		for p in c.sites:
			var x=c.sites[p]
			if not p is int or p<0 or p>=cells or p not in c.plots or not x is Dictionary: return false
			if x.get("kind") not in [1,2,3,4,5] or not x.get("days") is int or x.days<0 or x.days>MATURITY: return false
		if not c.crew.is_empty():
			var z=c.crew
			if z.get("kind") not in [1,2,3,4,5] or z.get("left") not in [1,2] or not z.get("paid") is int: return false
			if z.get("p") not in c.plots or z.p in c.sites or z.p in c.areas.values(): return false
	return true
