extends RefCounted
# One active programme in each discipline. These change actual settlement
# production, not the research thresholds or raw unworked tile yields.
const DURATION=6
const FEE=25
const NAMES=[
	[["河渠营造","Canal works"],["炉火传习","Metallurgy"],["星海测算","Celestial tables"]],
	[["拓居契约","Homestead pact"],["通商章程","Free ports"],["庆典历","Festival calendar"]]]
const NOTES=[
	[["每城粮食 +1，临河或水轮庄园再 +2","Food +1. River or estate adds 2 more."],["每城生产 +2，铜炉坊再 +2，满意度 −8","Work +2. Foundry adds 2. Morale −8."],["每城科技 +2，星轨院再 +3，金币 −2","Science +2. Orrery adds 3. Gold −2."]],
	[["人口不超过 4 的城市粮食、生产各 +2","Towns of up to 4 gain 2 food and work."],["每城金币 +1，通商或灯塔港再 +4","Gold +1. Trade or beacon port adds 4."],["每城满意度 +12，文化 +2，金币 −2","Morale +12, culture +2, gold −2."]]]
const ICONS=[["mill","kiln","sky"],["flag","light","theater"]]

static func init_state(s):
	s.active=[-1,-1]
	s.term=[0,0]

static func fee(s,track):
	return 0 if s.active[track]<0 else FEE

static func eligible(g,side,track,k):
	if side<0 or side>=g.states.size() or track not in [0,1] or k not in [0,1,2]: return false
	var s=g.states[side]
	if g.results.size() and not g.continued: return false
	if g.turn<s.term[track] or s.active[track]==k or s.gold<fee(s,track): return false
	return g.level(s.science if track==0 else s.culture)>k

static func pass_law(g,side,track,k):
	if not eligible(g,side,track,k): return false
	var s=g.states[side]
	s.gold-=fee(s,track)
	s.active[track]=k
	s.term[track]=g.turn+DURATION
	return true

static func effects(g,c):
	var programs=g.states[c.owner].active
	var v=[0,0,0,0,0]
	match programs[0]:
		0: v[0]+=1+2*int(g.a.river[c.p]>=0 or 7 in c.built)
		1: v[1]+=2+2*int(10 in c.built)
		2:
			v[3]+=2+3*int(8 in c.built)
			v[2]-=2
	match programs[1]:
		0:
			if c.pop<=4:
				v[0]+=2
				v[1]+=2
		1: v[2]+=1+4*int(9 in c.built or g.linked.has(c.id))
		2:
			v[4]+=2
			v[2]-=2
	return v

static func morale(g,c):
	var programs=g.states[c.owner].active
	return 12*int(programs[1]==2)-8*int(programs[0]==1)

static func advise(g,side):
	var s=g.states[side]
	var preferred=[[0,1],[1,1],[2,2],[0,0]][side]
	for track in 2:
		var pick=preferred[track]
		var level=g.level(s.science if not track else s.culture)
		if level<1: continue
		if s.gold<36 and s.active[track]!=-1: continue
		pass_law(g,side,track,mini(pick,level-1))
