extends RefCounted
# Adjacent contests are deterministic. The forecast and the command share one calculation.
static func guard(g,ob):
	var s=g.states[ob.owner]
	if ob.has("pop"):
		return 16+s.era*3+mini(ob.pop,10)+s.perks.get("guard",0)+10*int(18 in ob.built)
	var strength=32 if ob.k==13 else (16 if ob.k==4 else 4)
	var native=6 if ob.k==13 and s.people==1 else 0
	return strength+s.era*4+native+ob.rank*6+s.perks.get("resolve",0)+int(s.cargo[0]>0)*3

static func rival(g,side,p):
	if p<0 or p>=g.a.n or not g.visible[side][p]: return {}
	var def=g.at(p,g.units)
	if def.is_empty(): def=g.at(p,g.cities)
	if not def.is_empty() and def.owner!=side: return def
	return {}

static func preview(g,i,id,p):
	if not g.saga or g.results.size() and not g.continued: return {}
	var u=g.units.get(id,{})
	if u.is_empty() or u.owner!=i or u.k==5 or u.ap<2 or g.a.distance(u.p,p)!=1: return {}
	var target=rival(g,i,p)
	if target.is_empty() or not g.Congress.pair(g,i,target.owner).war: return {}
	var city=target.has("pop")
	if city and u.k!=13: return {}
	var bonus=5*int(g.a.biome[p] in [g.a.HILL,g.a.FOREST,g.a.JUNGLE])
	var power=guard(g,u)
	var resist=guard(g,target)+bonus
	var hit=mini(target.hp,clampi(38+power-resist,9,72))
	var counter=mini(u.hp,clampi(15+(resist-power)/2,4,47))
	if target.get("k",0)==5: counter=0
	return {"target":target.id,"hit":hit,"loss":counter,"power":power,"defense":resist,"terrain":bonus,"capture":city and hit==target.hp and counter<u.hp}

static func withdraw(g,side):
	g.states[side].fallen=true
	for u in g.units.values():
		if u.owner==side: g.units.erase(u.id)

static func conquer(g,i,c):
	var former=c.owner
	g.states[former].count-=1
	g.states[i].count+=1
	c.owner=i
	g.Convoy.interrupt(g)
	c.hp=60
	c.loyalty=40
	c.queue.clear()
	c.work=0
	c.crew={}
	for k in c.areas.keys():
		if k not in c.built: c.areas.erase(k)
	for p in [c.p]+c.plots:
		if g.roads[p]==former+1: g.roads[p]=i+1
	g.Province.reconnect(g)
	if g.states[former].count==0:
		withdraw(g,former)
	for j in [i,former]:
		for p in [c.p]+c.plots:
			g.memory[j].flag[p]=i+1
			g.memory[j].road[p]=g.roads[p]
			g.memory[j].area[p]=g.Districts.code(c,p)
	if former==0 or i==0: g.note("capture",c.id,i)

static func strike(g,i,id,p):
	var v=preview(g,i,id,p)
	if v.is_empty(): return false
	var u=g.units[id]
	var d=g.units.get(v.target,g.cities.get(v.target))
	var j=d.owner
	u.hp-=v.loss
	u.ap=0
	u.route.clear()
	u.xp+=2 if d.hp==v.hit else 1
	d.hp-=v.hit
	d.hurt=g.turn
	u.hurt=g.turn
	if u.hp<=0: g.units.erase(id)
	if i==0 or j==0: g.note("contest",v.hit,v.loss)
	if d.hp<=0:
		if d.has("pop"):
			if v.capture: conquer(g,i,d)
			else: d.hp=1
		else:
			g.units.erase(d.id)
			if d.k==5 and not g.states[j].count and not g.units.values().any(func(z):return z.owner==j and z.k==5):
				withdraw(g,j)
	g.refresh()
	return true

static func promote(g,i,id):
	var u=g.units.get(id,{})
	if not g.saga or g.frozen() or u.is_empty() or u.owner!=i or u.rank>=3 or u.xp<3: return false
	u.xp-=3
	u.rank+=1
	u.hp=mini(100,u.hp+25)
	return true

static func restore(g):
	for u in g.units.values():
		var gain=5 if g.states[u.owner].people==3 and u.k==13 else 0
		if u.hurt<g.turn and (u.wait or u.ap>=2*g.speed(u.owner,u.k)): gain+=18
		u.hp=mini(100,u.hp+gain)
	for c in g.cities.values():
		if c.hurt<g.turn: c.hp=mini(120,c.hp+9)
		var adjust=2 if g.Districts.mood(g,c)>=45 else -3
		c.loyalty=clampi(c.loyalty+adjust,0,100)

static func rivals(g,i):
	return g.states[i].contacts.filter(func(j):return g.Congress.alive(g,j) and g.Congress.pair(g,i,j).war)

static func maneuver(g,u):
	var i=u.owner
	promote(g,i,u.id)
	if u.hp<35:
		u.wait=true
		return true
	var enemies=rivals(g,i)
	if enemies.is_empty(): return false
	for q in g.a.near[u.p]:
		if strike(g,i,u.id,q): return true
	if u.k!=13: return false
	var goal=-1
	var best=999
	for c in g.cities.values():
		if g.memory[i].pop[c.p]<=0 or g.memory[i].flag[c.p]-1 not in enemies: continue
		var distance=g.a.distance(u.p,c.p)
		if distance<best:
			goal=c.p
			best=distance
	if goal<0: return false
	var at=-1
	var score=1e6
	for p in g.range_of(u.id):
		if p==u.p: continue
		var val=g.a.distance(p,goal)+sin(p+g.turn)*.2
		if val<score:
			at=p
			score=val
	if at<0: return false
	g.move(i,u.id,at)
	for q in g.a.near[u.p]:
		if strike(g,i,u.id,q): break
	return true
