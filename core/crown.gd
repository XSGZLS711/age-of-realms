extends RefCounted
# Six end conditions. These counters also feed the scoreboard, never its inverse.
const NAMES=[["科技","Science"],["文化","Culture"],["统治","Dominion"],["宗教","Faith"],["外交","Diplomacy"],["积分","Score"]]
const GOALS=[
	["完成深空航标研究，在供电城市建成远星帆。","Research Deep signal and complete the Star sail in a powered city."],
	["完成文明大典，在三座不同城市建成万象馆。","Complete World canon and build galleries in three different cities."],
	["控制开局各方建立的全部原始首都。","Control every founding capital."],
	["立教后使每个存续文明超过半数的城市信奉本教。","Found a faith and convert a majority of towns in every living realm."],
	["赢得五届万国会议。最高票相同则该届席位空缺。","Win five congresses. Ties leave the seat vacant."],
	["到达回合上限时，存续文明中积分最高者获胜。","Lead in score at the turn limit. Tied leaders share the win."]]
const ENDINGS=[
	["星帆越过潮汐，家园的灯火从此有了远方的回音。","A signal from the sails returns across the long dark."],
	["三城传唱同一首歌，旅人将它带回了世界各地。","One song fills three galleries. Travelers carry it home."],
	["诸城的旧旗被收进议事厅，一份新章程从这里启程。","The capitals gather their banners and sign a common charter."],
	["无论在群山还是海上，人们都以同一句祈愿迎接晨光。","From the mountains to the sea, one prayer welcomes dawn."],
	["第五次钟响，各国将共同的议席托付给你。","The fifth bell rings. The assembly entrusts its chair to you."],
	["史官合上长卷。城镇、学问与繁荣留下了各自的印记。","The ledger closes on the cities, learning and wealth of an age."]]
const JOBS=[12,13,14,15,16,17,18]
const BENEFITS=[
	["文明专属建筑，每城限一。","Unique building. One per city."],["文明专属编队，可争夺城市。每回合另耗 1 金。","Unique cohort. Can take cities. Upkeep +1."],
	["每回合信仰 +3。立教须建一座并付 60 信仰。","Faith +3. Found a faith with one shrine and 60 faith."],
	["本城供电 +5。需工业时代。","Power +5. Industrial age required."],
	["科技胜利。需深空航标和足额供电。不可加速。","Science victory. Requires Deep signal and adequate power. Cannot rush."],
	["文化胜利。需文明大典，三座城市各建一座。不可加速。","Culture victory. Requires World canon. Build in three cities. Cannot rush."],
	["本城防御 +10，城市周围筑墙。","City defense +10. Ring the town with walls."]]
static func state(g,i,opt):
	var s=g.states[i]
	s.people=g.Lineages.resolve(opt,i)
	s.fallen=false
	s.religion=false
	s.preach=0
	s.faith=0
	s.voice=0
	s.offer=0
	s.proposal=0
	s.chairs=0
	s.cargo=[0,0]
	s.capital=0
	s.aim=g.Lineages.GOAL[s.people]
	g.Paths.init(s)

static func supplies(g,c):
	var s=g.states[c.owner]
	var available=s.perks.get("power",0)+5*int(15 in c.built)+7*int(24 in c.built)
	var demand=(1+c.pop/5+int(10 in c.built)) if s.era>=4 else 0
	return [available,demand]

static func commerce(g,i):
	var s=g.states[i]
	var gain=[0,0,0,0,0,0]
	for c in g.cities.values():
		if c.owner!=i: continue
		var e=supplies(g,c)
		gain[0]+=1+s.perks.get("faith",0)+3*int(14 in c.built)+int(s.people==6 and 12 in c.built)
		gain[1]+=1+s.perks.get("voice",0)+int(s.people==7)+int(6 in c.built)+4*int(22 in c.built)
		gain[2]+=e[0]
		gain[3]+=e[1]
		for p in [c.p]+g.workforce(c)+c.areas.values():
			if p in c.areas.values() and c.areas.find_key(p) not in c.built: continue
			match g.a.goods[p]:
				2: gain[4]+=1
				3: gain[5]+=1
	for u in g.units.values():
		if u.owner==i and u.k==13 and s.people==7: gain[1]+=1
	return gain

static func bonuses(g,c,table):
	var s=g.states[c.owner]
	var v=table[3]
	for n in 5:
		v[n]+=s.perks.get(["grain","work","coin","ideas","arts"][n],0)
		v[n]+=g.Lineages.BASE[s.people][n]
		if 12 in c.built: v[n]+=g.Lineages.HOUSE[s.people][n]
	if s.cargo[0]>0 and 10 in c.built: table[5][1]+=2
	for i in s.contacts:
		if g.states[i].fallen: continue
		var r=g.Congress.pair(g,c.owner,i)
		if r.friends: table[4][2]+=1
		if r.ally: table[4][3]+=2
	if g.edict>=0: v[[2,4,0][g.edict]]+=2
	var supply=supplies(g,c)
	if supply[1]>0:
		var powered=supply[0]>=supply[1]
		v[1]+=3 if powered else -2
		v[3]+=2 if powered else -2
	if c.loyalty<50:
		v[1]-=2
		v[2]-=3
	if c.faith==c.owner: v[4]+=2

static func found_creed(g,i):
	if not g.saga or not g.Congress.alive(g,i) or g.results.size() and not g.continued: return false
	var s=g.states[i]
	if s.religion or s.faith<60: return false
	for c in g.cities.values():
		if c.owner==i and 14 in c.built:
			c.faith=i
			s.religion=true
			s.faith-=60
			if i==0: g.note("religion",i,c.id)
			return true
	return false

static func permit(g,c,k):
	if not g.saga or k not in JOBS or g.frozen(): return false
	if k==13: return true
	if k in c.built or k in c.queue: return false
	var s=g.states[c.owner]
	if k==15: return s.era>=4
	if k==16:
		var energy=supplies(g,c)
		return 23 in s.tracks[0].done and energy[0]>=energy[1]
	if k==17: return 23 in s.tracks[1].done
	return true

static func progress(g,i):
	var s=g.states[i]
	var controlled=0
	var capitals=0
	var majority=0
	var living=0
	var galleries=0
	var ship=false
	var faithful={}
	for c in g.cities.values():
		if c.faith==i: faithful[c.owner]=faithful.get(c.owner,0)+1
		if c.owner!=i: continue
		if 17 in c.built: galleries+=1
		if 16 in c.built: ship=true
	for j in g.states.size():
		var t=g.states[j]
		# Reserve a place for a living settler, but never require a capital that
		# an eliminated expedition did not get a chance to found.
		if t.capital or not t.fallen: capitals+=1
		if t.capital and g.cities[t.capital].owner==i: controlled+=1
		if not t.fallen:
			living+=1
			if s.religion and faithful.get(j,0)*2>t.count: majority+=1
	var paths=[]
	for t in 2:
		var tr=s.tracks[t]
		paths.append(16-g.Paths.route_to(tr,23).size())
	return [[paths[0]+int(ship),17],[paths[1]+mini(3,galleries),19],[controlled,maxi(1,capitals)],[majority,living],[s.chairs,g.Congress.PRIZES],[mini(g.turn-1,g.limit),g.limit]]

static func conclude(g):
	if not g.results.is_empty(): return
	var indexes=[]
	for i in g.states.size():
		if not g.states[i].fallen: indexes.append(i)
	var ranking=[]
	var all=[]
	for i in g.states.size():
		ranking.append(g.points(i))
		var p=progress(g,i)
		p[5][0]=mini(g.limit,g.turn)
		all.append(p)
	for route in 6:
		if g.a.config.get("scores_only",false) and route!=5 and not (route==2 and indexes.size()==1): continue
		for i in indexes:
			var pair=all[i][route]
			if pair[0]<pair[1]: continue
			if route==5 and indexes.any(func(j):return ranking[j]>ranking[i]): continue
			g.winners.append(i)
		if g.winners.size():
			g.ending=route
			break
	if g.winners.is_empty() and g.states[0].fallen:
		g.ending=6
		g.winners=indexes.filter(func(i):return not indexes.any(func(j):return ranking[j]>ranking[i]))
	if g.ending>=0:
		g.results=ranking
		g.record=all
		g.final_turn=g.turn

static func strategy(g,c):
	var i=c.owner
	var s=g.states[i]
	if g.plan(i,c.id,16) or g.plan(i,c.id,17): return true
	if s.era>=4 and supplies(g,c)[0]<supplies(g,c)[1] and g.plan(i,c.id,15): return true
	if not g.Encounters.rivals(g,i).is_empty():
		if g.plan(i,c.id,18): return true
		var troops=g.units.values().filter(func(u):return u.owner==i and u.k==13).size()
		if troops<mini(5,s.count+1) and g.plan(i,c.id,13): return true
	if s.aim==3 and g.plan(i,c.id,14): return true
	if g.plan(i,c.id,12): return true
	if s.aim==0 and g.plan(i,c.id,3): return true
	if s.aim in [1,4] and g.plan(i,c.id,6): return true
	if s.aim==2 and g.turn>24 and not g.units.values().any(func(u):return u.owner==i and u.k==13): return g.plan(i,c.id,13)
	if c.built.size()>=5 and g.plan(i,c.id,14): return true
	return false

static func settle(g,earnings):
	for i in g.states.size():
		var s=g.states[i]
		if s.fallen: continue
		var add=earnings[i]
		s.faith+=add[0]
		s.voice+=add[1]
		for n in 2: s.cargo[n]=mini(20,s.cargo[n]+add[4+n])
		for j in range(i):
			if g.states[j].fallen: continue
			var ab=g.Congress.pair(g,i,j)
			if g.turn==g.Congress.AMBASSADORS: g.Congress.meet(g,i,j)
			if ab.friends: ab.trust=mini(100,ab.trust+1)
			elif ab.trust<0 and not ab.war and g.turn%2==0: ab.trust+=1
	g.Congress.close_session(g)
	g.Encounters.restore(g)
	conclude(g)
