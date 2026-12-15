extends RefCounted
# Each district commits one actual citizen plot as soon as construction is ordered.
# c.areas keys are stable production IDs. Positive memory = built, negative = site.
const ESTATE=7
const SKY=8
const PORT=9
const KILN=10
const STAGE=11
const KINDS=[ESTATE,SKY,PORT,KILN,STAGE]
const AXIS=[0,3,2,1,4]
const RULE=[
	["河流或麦田增产，住房 +2","Rivers and wheat add food. Housing +2"],
	["邻近山峰、林地增加科技","Science from peaks and woodland"],
	["近岸浅海专属，鱼群与商路增加金币","Coastal shoals only. Fish and trade add gold"],
	["丘陵、铜矿增产，满意度 −12","Hills and copper add work. Morale −12"],
	["相邻市中心和区域增加文化，满意度 +18","Culture near town and districts. Morale +18"]]
const ROWS=[["城址","Center"],["市民","Workers"],["建筑","Buildings"],["文明与法令","Realm & laws"],["商路","Trade"],["区域","Districts"],["民意","Morale"]]

const Wonders=preload("res://core/wonders.gd")

static func used(c):
	return c.areas.size()-int(Wonders.has_site(c))

static func axis(k):
	return Wonders.AXIS[k-Wonders.FIRST] if k in Wonders.IDS else AXIS[k-7]

static func capacity(c):
	return mini(5,2+c.pop/2)

static func code(c,p):
	var k=c.areas.find_key(p)
	if k==null: return 0
	return k if c.built.has(k) else -k

static func valid(g,c,k,p):
	if k not in KINDS and k not in Wonders.IDS: return false
	if c.areas.has(k) or c.queue.size()>=5: return false
	if k in KINDS and used(c)>=capacity(c): return false
	if c.crew.get("p",-1)==p: return false
	if not c.plots.has(p) or g.claim[p]!=c.id or c.locks.has(p) or p in c.areas.values(): return false
	if k in Wonders.IDS: return Wonders.available(g,c,k) and Wonders.terrain(g,c,k,p)
	var a=g.a
	if k==PORT:
		return a.biome[p]==a.REEF and a.near[p].any(func(j): return a.walk(j))
	if not a.walk(p): return false
	return k!=ESTATE or a.biome[p] not in [a.ICE,a.DUNE,a.HILL]

static func sites(g,c,k):
	return c.plots.filter(func(p):return valid(g,c,k,p))

static func adjacency(g,c,k,p):
	if k in Wonders.IDS: return Wonders.adjacency(g,c,k,p)
	var a=g.a
	var total=0
	for q in [p]+a.near[p]:
		match k:
			ESTATE:
				if a.goods[q]==1: total+=1
				if q==p and a.river[p]>=0: total+=2
			SKY:
				if q==p: continue
				if a.biome[q]==a.PEAK: total+=2
				if a.biome[q] in [a.FOREST,a.JUNGLE] and code(c,q)==0: total+=1
			PORT:
				if a.goods[q]==4: total+=2
				if q==p and g.linked.has(c.id): total+=3
			KILN:
				if a.goods[q]==2: total+=2
				if a.biome[q]==a.HILL: total+=1
			STAGE:
				if q!=p and (q==c.p or code(c,q)>0): total+=1
	return total

static func output(g,c,k,p):
	if k in Wonders.IDS: return Wonders.output(g,c,k,p)
	var row=[0,0,0,0,0]
	row[AXIS[k-7]]=[3,3,5,2,3][k-7]+adjacency(g,c,k,p)
	return row

static func mood(g,c,staff=null):
	if staff==null: staff=g.workforce(c)
	var luxury=staff.any(func(p):return g.a.goods[p]==3)
	var s=g.states[c.owner]
	var extra=s.perks.get("spirit",0)+int(s.cargo[1]>0)*5 if g.saga else 0
	return clampi(74+extra+12*int(20 in c.built)+g.Mandates.morale(g,c)-c.pop*4+8*int(luxury)+5*int(g.linked.has(c.id))+18*int(c.built.has(STAGE))-12*int(c.built.has(KILN)),0,100)

static func ledger(g,c):
	var s=g.states[c.owner]
	var tech=g.level(s.science)
	var civ=g.level(s.culture)
	var b=c.built
	var home=Vector3i(3,2,1)+g.a.income(c.p)
	var labor=Vector3i(-c.pop,0,0)
	var research=0
	var staff=g.workforce(c)
	for p in staff:
		labor+=g.Field.value(g,c,p)
		if c.use_mode==1 and c.sites.has(p) and c.sites[p].days>=g.Field.MATURITY: research+=1
	if not c.crew.is_empty(): labor.y-=1
	var table=[
		[home.x,home.y,home.z,1,1],
		[labor.x,labor.y,labor.z,c.pop+research,0],
		[2*int(b.has(0)),3*int(b.has(1)),4*int(b.has(2)),4*int(b.has(3)),3*int(b.has(6))],
		[int(not g.saga and c.owner==3),int(tech>=3)+int(not g.saga and c.owner==1)+int(civ>=4),int(not g.saga and c.owner==0)+int(civ>=2)+int(civ>=3)+int(tech>=5),int(civ>=5),int(not g.saga and c.owner==2)+int(civ>=1)],
		[0,1,2,0,0] if g.linked.has(c.id) else [0,0,0,0,0],
		[0,0,0,0,0],[0,0,0,0,0]]
	var laws=g.Mandates.effects(g,c)
	for i in 5: table[3][i]+=laws[i]
	for k in c.areas:
		if k not in c.built: continue
		var v=output(g,c,k,c.areas[k])
		for i in 5: table[5][i]+=v[i]
	if g.saga: g.Crown.bonuses(g,c,table)
	if g.windward: g.Convoy.credit(g,c,table[4])
	var joy=mood(g,c,staff)
	if joy<45: table[6]=[-2,-2,0,0,0]
	elif joy>=82: table[6]=[0,1,0,0,1]
	var total=[0,0,0,0,0]
	for row in table:
		for i in 5: total[i]+=row[i]
	if total[3]<0:
		table[6][3]-=total[3]
		total[3]=0
	if total[1]<1:
		table[6][1]+=1-total[1]
		total[1]=1
	return {"rows":table,"net":total,"joy":joy}

static func preview(g,c,k,p):
	if not valid(g,c,k,p): return {}
	var before=g.yields_of(c)
	var trial=c.duplicate(true)
	trial.areas[k]=p
	var reserved=g.yields_of(trial)
	var work=c.work
	var turns=0
	for job in c.queue+[k]:
		var step=maxi(1,ceili(float(g.COST[job]-work)/maxi(1,reserved[1])))
		turns+=step
		work+=step*reserved[1]-g.COST[job]
	trial.built.append(k)
	var after=g.yields_of(trial)
	var delta=[]
	var loss=[]
	for i in 5:
		delta.append(after[i]-before[i])
		loss.append(reserved[i]-before[i])
	return {"loss":loss,"delta":delta,"adj":adjacency(g,trial,k,p),"turns":turns,"joy":mood(g,trial),"gross":output(g,trial,k,p)}

static func invest(g,c):
	var best=-1
	var at=-1
	var value=1.0
	for k in KINDS:
		for p in sites(g,c,k):
			var v=preview(g,c,k,p)
			var d=v.delta
			var merit=d[0]*0.6+d[1]*1.3+d[2]*0.5+d[3]*0.8+d[4]
			if k==[PORT,KILN,STAGE,ESTATE,SKY,PORT,ESTATE,STAGE][g.states[c.owner].people]: merit+=2.0
			if v.joy<45: merit-=3.0
			if k==ESTATE and c.pop>=g.housing(c)-1: merit+=3.0
			if merit>value:
				value=merit
				best=k
				at=p
	return best>=0 and g.plan_area(c.owner,c.id,best,at)
