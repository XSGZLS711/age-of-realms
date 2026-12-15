extends RefCounted
# One bilateral agreement per pair, with a shared public memory of promises and breaches.
const LABELS=[["赠礼","Gift"],["友好宣言","Friendship"],["开放边境","Open borders"],["结为同盟","Alliance"],["宣战","Declare war"],["议和","Make peace"],["传教","Mission"],["出口","Sell"],["进口","Buy"]]
const EXPLAIN=[
	["转交 30 金。好感 +15。","Give 30 gold. Trust +15."],
	["好感 15 以上，花 8 影响力。双方获得金币，好感逐步上升。","15 trust, 8 influence. Both gain gold and build trust."],
	["好感不低于 0，花 6 影响力。允许彼此队伍进入边境。","At least 0 trust, 6 influence. Allow mutual passage."],
	["友好且好感达到 45。花 20 影响力。共享视野与学术。","Friendly, 45 trust and 20 influence. Share vision and science."],
	["解除所有协议，好感 −55。至少四回合后才能议和。","Break treaties and lose 55 trust. Peace is possible in four turns."],
	["支付 24 金赔礼。双方休战八回合。","Pay 24 gold to start an eight-turn truce."],
	["花费信仰，将一座城市转信。需立教且取得通行权。","Spend faith to convert one city. Found a faith and secure passage."],
	["按议定单价交出库存，对方从国库付款。","Sell one surplus cargo from stock for the quoted price."],
	["用国库购买对方一份库存。","Buy one unit of cargo from your partner."]]
const MEETING=12
const FIRST=36
const PRIZES=5
const SEATS=[["开埠协定","Open ports"],["文库共建","Archives"],["丰收节","Harvest"]]
const AMBASSADORS=30

static func key(a,b):
	return mini(a,b)*8+maxi(a,b)

static func pair(g,a,b):
	return g.treaties.get(key(a,b),{})

static func init(g):
	for i in g.states.size():
		for j in range(i):
			g.treaties[key(i,j)]={"trust":0,"war":false,"friends":false,"open":false,"ally":false,"truce":0,"since":0,"gifts":0,"breach":0,"mission":0,"trades":0,"shipment":0}

static func alive(g,i):
	return i>=0 and i<g.states.size() and not g.states[i].fallen

static func meet(g,a,b):
	if a==b: return
	for i in [a,b]:
		var j=b if i==a else a
		if j not in g.states[i].contacts:
			g.states[i].contacts.append(j)
			if i==0: g.note("meet",j,g.a.starts[j])

static func closed(g,side,p,live):
	if not g.saga: return false
	var other=g.cities[g.claim[p]].owner if live and g.claim[p] else (-1 if live else g.memory[side].flag[p]-1)
	if other<0 or other==side: return false
	var ab=pair(g,side,other)
	return not ab.open and not ab.war

static func targets(g,i,j):
	var options=[]
	for c in g.cities.values():
		if c.owner!=j or c.faith==i: continue
		if i==j or g.memory[i].pop[c.p] or g.turn>=AMBASSADORS: options.append(c)
	options.sort_custom(func(a,b):return a.pop<b.pop or (a.pop==b.pop and a.id<b.id))
	return options

static func mission_cost(g,i,j):
	var towns=targets(g,i,j)
	if towns.is_empty(): return 0
	return (42 if i==j else 125)+towns[0].pop*8

static func mission(g,i,j):
	if not g.saga or g.frozen() or not alive(g,i) or not alive(g,j) or not g.states[i].religion: return false
	if i!=j and not allowed(g,i,j,6): return false
	var cost=mission_cost(g,i,j)
	if not cost or g.states[i].faith<cost or g.turn<g.states[i].preach: return false
	var c=targets(g,i,j)[0]
	c.faith=i
	g.states[i].faith-=cost
	g.states[i].preach=g.turn+5
	if i!=j:
		var ab=pair(g,i,j)
		ab.mission+=1
		ab.trust=maxi(-100,ab.trust-6)
	if i==0 or j==0: g.note("mission",i,c.id)
	return true

static func price(g,i,j,cargo):
	var r=pair(g,i,j)
	var scarce=g.states[j].cargo[cargo]<2
	return (22 if cargo==0 else 28)+(5 if scarce else 0)+(3 if r.ally else 0)

static func allowed(g,i,j,k,cargo=0):
	if not g.saga or i==j or not alive(g,i) or not alive(g,j) or k not in range(9): return false
	if g.results.size() and not g.continued: return false
	var s=g.states[i]
	if j not in s.contacts: return false
	var ab=pair(g,i,j)
	if ab.war: return k==5 and g.turn>=ab.since+4 and s.gold>=24
	match k:
		0: return s.gold>=30 and ab.trust<100
		1: return not ab.friends and ab.trust>=15 and s.voice>=8
		2: return not ab.open and ab.trust>=0 and s.voice>=6
		3: return ab.friends and not ab.ally and ab.trust>=45 and s.voice>=20
		4: return g.turn>=ab.truce
		6: return ab.open and s.religion and s.preach<=g.turn and not targets(g,i,j).is_empty() and s.faith>=mission_cost(g,i,j)
		7,8:
			if cargo not in [0,1] or ab.trust<0 or ab.shipment==g.turn: return false
			var a=i if k==7 else j
			var b=j if k==7 else i
			return g.states[a].cargo[cargo]>0 and g.states[b].cargo[cargo]<20 and g.states[b].gold>=price(g,a,b,cargo)
	return false

static func act(g,i,j,k,cargo=0):
	if not allowed(g,i,j,k,cargo): return false
	var a=g.states[i]
	var b=g.states[j]
	var ab=pair(g,i,j)
	match k:
		0:
			a.gold-=30
			b.gold+=30
			ab.gifts+=1
			ab.trust+=15
		1:
			a.voice-=8
			ab.friends=true
			ab.trust+=7
		2:
			a.voice-=6
			ab.open=true
			ab.trust+=4
		3:
			a.voice-=20
			ab.ally=true
			ab.open=true
			ab.trust+=12
			g.refresh()
		4:
			ab.war=true
			ab.since=g.turn
			if ab.friends:
				ab.breach+=1
				for r in a.contacts:
					if r!=j:
						var witness=pair(g,i,r)
						witness.trust=maxi(-100,witness.trust-15)
			ab.ally=false
			ab.open=false
			ab.friends=false
			ab.trust-=55
			g.Convoy.interrupt(g)
			g.refresh()
		5:
			a.gold-=24
			b.gold+=24
			ab.war=false
			ab.truce=g.turn+8
			ab.trust=-10-5*mini(6,ab.breach)
		6: return mission(g,i,j)
		7,8:
			var seller=i if k==7 else j
			var buyer=j if k==7 else i
			var fee=price(g,seller,buyer,cargo)
			g.states[seller].cargo[cargo]-=1
			g.states[buyer].cargo[cargo]+=1
			g.states[seller].gold+=fee
			g.states[buyer].gold-=fee
			ab.shipment=g.turn
			ab.trades+=1
			ab.trust+=3
	ab.trust=clampi(ab.trust,-100,100)
	if i==0 or j==0: g.note("treaty",j if i==0 else i,k)
	return true

static func next_vote(g):
	return maxi(FIRST,ceili(g.turn/float(MEETING))*MEETING)

static func bid(g,i,resolution,amount):
	if not g.saga or not alive(g,i) or resolution not in [0,1,2] or g.turn<AMBASSADORS: return false
	var s=g.states[i]
	if amount<=0 or amount>s.voice: return false
	if g.results.size() and not g.continued: return false
	s.voice-=amount
	s.proposal=resolution
	s.offer+=amount
	return true

static func close_session(g):
	if g.turn<FIRST or g.turn%MEETING: return
	var best=-1
	var votes=0
	var record=[]
	for i in g.states.size():
		var s=g.states[i]
		record.append(s.offer)
		if not s.fallen and s.offer>0:
			if s.offer>votes: best=i
			elif s.offer==votes: best=-1
			votes=maxi(votes,s.offer)
		s.offer=0
	g.ballot=[g.turn,best,record]
	g.edict=-1
	if best>=0:
		g.states[best].chairs+=1
		g.edict=g.states[best].proposal
	g.note("council",best,votes)

static func diplomacy(g,i):
	var s=g.states[i]
	if s.fallen: return
	if not s.religion and (s.aim==3 or s.faith>=180): g.Crown.found_creed(g,i)
	if s.religion and g.turn%4==0:
		var foreign=g.cities.values().any(func(c):return c.owner==i and c.faith>=0 and c.faith!=i)
		if s.aim==3 or foreign: mission(g,i,i)
	for j in s.contacts.duplicate():
		if not alive(g,j): continue
		var ab=pair(g,i,j)
		if ab.war:
			if g.turn-ab.since>=14 and (s.count<g.states[j].count or s.aim!=2): act(g,i,j,5)
			continue
		if s.aim==2 and g.turn>=32 and not ab.friends and (g.turn+i)%6==0 and s.count>=2:
			var engaged=s.contacts.any(func(k):return alive(g,k) and pair(g,i,k).war)
			if not engaged and act(g,i,j,4): continue
		if not ab.open and j!=0 and g.turn>14 and s.aim!=2: act(g,i,j,2)
		if s.aim==3 and s.religion and ab.open and g.turn>50: mission(g,i,j)
		if (g.turn+i+j)%8!=0: continue
		if ab.trust<20 and s.gold>150: act(g,i,j,0)
		elif j!=0 and ab.trust>44 and not ab.ally: act(g,i,j,3)
		elif j!=0 and ab.trust>=15: act(g,i,j,1)
		if j!=0 and s.cargo[0]>=4 and g.states[j].cargo[0]<2: act(g,i,j,7,0)
	if g.turn==next_vote(g) and s.voice>=15:
		var bid_size=roundi(s.voice*(.88 if s.aim==4 else .45))
		bid(g,i,[1,1,0,2,0][s.aim],bid_size)
