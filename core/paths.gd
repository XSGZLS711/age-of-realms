extends RefCounted
# Three nodes per age. A ribbon begins with one of two discoveries, converging
# on a milestone. Extra branches remain available after entering the next age.
const AGES=[["远古","Ancient"],["古典","Classical"],["中世纪","Medieval"],["文艺复兴","Renaissance"],["工业","Industrial"],["现代","Modern"],["信息","Information"],["未来","Future"]]
const COSTS=[18,52,114,240,465,758,1130,1630]
const REWARDS={
	"grain":["粮食","Food"],"work":["生产","Work"],"coin":["金币","Gold"],"ideas":["科技","Science"],"arts":["文化","Culture"],
	"faith":["信仰","Faith"],"voice":["影响力","Influence"],"space":["住房","Housing"],"spirit":["满意度","Morale"],
	"power":["电力","Power"],"pace":["编队移动力","Cohort speed"],"guard":["城市防御","City defense"],"resolve":["编队实力","Cohort strength"]}
const BRANCHES=[
	[
		["圩田","Polders","grain",2],["陶轮","Pottery","work",1],["水准仪","Water level","space",1],
		["草药志","Herbalism","grain",2],["杠杆","Levers","work",2],["透镜","Optics","ideas",2],
		["拱券","Vaults","space",2],["水排","Bellows","work",2],["风帆","Sailcloth","pace",1],
		["纸工","Papermaking","ideas",3],["精铸","Casting","resolve",5],["航海钟","Chronometer","coin",3],
		["蒸汽","Steam","work",3],["电磁","Dynamos","power",3],["电网","Power grid","power",2],
		["抗生素","Antibiotics","space",3],["航空","Aviation","pace",1],["轨道站","Orbital lab","ideas",4],
		["半导体","Transistors","ideas",5],["光伏","Solar cells","power",4],["光纤","Fiber optics","coin",5],
		["聚变","Fusion","power",7],["量子阵列","Qubits","ideas",7],["深空航标","Deep signal","work",6]
	],[
		["祭歌","Hymns","faith",1],["盟誓","Oaths","voice",1],["象形书","Pictographs","arts",1],
		["礼典","Rites","faith",2],["陪审","Juries","spirit",8],["驿使","Couriers","voice",1],
		["彩绘","Frescoes","arts",2],["自治市","Charters","coin",3],["守望","Watch","guard",6],
		["乐院","Conservatory","arts",3],["领事馆","Consulates","voice",2],["活字","Movable type","ideas",2],
		["工时法","Labor code","spirit",12],["博览会","Expositions","coin",4],["公园","Public parks","arts",3],
		["广播","Radio","arts",4],["公约","Convention","voice",3],["社会保障","Welfare","space",2],
		["遗产名录","Heritage","faith",4],["国际法院","Tribunal","guard",8],["开放档案","Archives","arts",4],
		["共生城市","Symbiosis","spirit",18],["星际礼仪","Stellar rites","voice",4],["文明大典","World canon","arts",6]
	]]
static func init(s):
	s.era=0
	s.perks={}
	s.tracks=[]
	for t in 2:
		var route={"done":[],"spent":{},"queue":[],"pref":0}
		s.tracks.append(route)
		set_route(s,t,23)

static func price(t,n):
	return maxi(1,roundi(COSTS[n/3]*(1. if t==0 else .62)*(1.22 if n%3==2 else 1.)))

static func route_to(track,n):
	if n in track.done: return []
	if n%3==2:
		if n-1 in track.done or n-2 in track.done: return [n]
		var preferred=n-2+track.pref
		for i in track.queue:
			if i==n-1 or i==n-2:
				preferred=i
				break
		return route_to(track,preferred)+[n]
	if n<3 or n-(n%3)-1 in track.done: return [n]
	return route_to(track,n-(n%3)-1)+[n]

static func set_route(s,t,n):
	if t not in [0,1] or n<0 or n>=24: return false
	var tr=s.tracks[t]
	var path=route_to(tr,n)
	if path.is_empty(): return false
	tr.queue=path
	return true

static func auto(tr):
	if not tr.queue.is_empty(): return
	tr.queue=route_to(tr,23)
	if not tr.queue.is_empty(): return
	for n in 24:
		if n not in tr.done:
			tr.queue=[n]
			break

static func apply(g,side,t,amount):
	var s=g.states[side]
	var tr=s.tracks[t]
	auto(tr)
	while amount>0 and tr.queue.size():
		var n=tr.queue[0]
		var need=price(t,n)-tr.spent.get(n,0)
		tr.spent[n]=tr.spent.get(n,0)+mini(amount,need)
		amount-=need
		if amount<0: break
		tr.done.append(tr.queue.pop_front())
		var item=BRANCHES[t][n]
		s.perks[item[2]]=s.perks.get(item[2],0)+item[3]
		if side==0: g.note("discovery",n,t)
		if n%3==2 and s.era<mini(7,n/3+1):
			s.era=n/3+1
			if side==0: g.note("era",s.era)
		auto(tr)

static func benefit(t,n,lang):
	var row=BRANCHES[t][n]
	return REWARDS[row[2]][lang]+" +"+str(row[3])

static func ready(tr,n):
	if n%3==2: return n-1 in tr.done or n-2 in tr.done
	return n<3 or n-(n%3)-1 in tr.done

static func rival_plan(s):
	var plan=[[1,1,1,0,1,0,0,1],[0,0,0,0,0,0,0,0]]
	var aim=s.aim
	for t in 2:
		var tr=s.tracks[t]
		if 23 in tr.done or tr.done.size()%2==1: continue
		var era=0
		while era<7 and era*3+2 in tr.done: era+=1
		tr.pref=plan[t][era]
		if t and aim==4: tr.pref=1
		if not t and aim==2 and era in [2,3]: tr.pref=1
		if not t and s.count<2 and era==0: tr.pref=0
		if tr.queue.size() and tr.spent.get(tr.queue[0],0)>0: continue
		tr.queue.clear()
		set_route(s,t,23)
