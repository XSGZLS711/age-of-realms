extends "res://ui/holdings.gd"
const Freight=Game.Convoy
const TONES=[Color("#f7b27c"),Color("#77dfbc"),Color("#acbefa")]
var harbors=[]
var charters=[]
var charter_index=0
var charter_town=0
var charter_kind=0
var charter_camera={}
var confirm_recall=false

func origin():
	return game.cities[harbors[charter_town]]

func underway():
	return harbors[charter_town] in game.convoys

func itinerary():
	return charters[charter_index]

func charter_name(r):
	if r.house<0: return place(game.cities[r.town])
	var type=tr2("水市","Quay") if game.a.biome[r.p]<=1 else tr2("陆市","Fair")
	return Freight.HOUSES[r.house][lang]+"  ·  "+type

func destination_tip(r):
	var name_str=charter_name(r)
	if r.house>=0: return name_str+tr2("   ·   履约增加本社声望","   ·   Earn guild favor on return")
	return name_str+"  ·  "+game.faction(r.host)[lang]+("\n"+tr2("返乡时好感 +8，对方获得 6 金","Trust +8 on return. Host earns 6 gold.") if r.host else "")

func manifest_text(row):
	var labels=[["粮","food"],["产能","work"],["金","gold"],["科技","science"],["文化","culture"]]
	var parts=[]
	for j in 5:
		if row[j]: parts.append("+%d "%row[j]+labels[j][lang])
	return "   ".join(parts)

func route_lens(target=-1):
	if not game.windward or managing or blueprint>=7 or game.frozen(): return
	harbors=game.cities.keys().filter(func(id):return game.cities[id].owner==0)
	if not harbors.size():
		toast(tr2("建城后即可签订商约","Found a city to dispatch a caravan"))
		return
	charter_camera={"zoom":stage.zoom,"target":stage.target,"yaw":stage.yaw,"tilt":stage.tilt}
	charter_town=maxi(0,harbors.find(selected))
	if target>=0:
		for j in harbors.size():
			var c=game.cities[harbors[j]]
			if c.id in game.convoys:
				if game.convoys[c.id].p!=target: continue
			elif not Freight.chart(game,c).any(func(r):return r.p==target): continue
			charter_town=j
			break
	show_panel("routes")
	reset_origin(target)

func reset_origin(target=-1):
	var c=origin()
	charters=[game.convoys[c.id]] if underway() else Freight.chart(game,c)
	charter_index=0
	if target>=0:
		for j in charters.size():
			if charters[j].p==target: charter_index=j
	if charters.size(): select_port(charter_index)
	else: stage.look(c.p)
	confirm_recall=false

func select_port(j):
	charter_index=j
	var r=itinerary()
	charter_kind=r.kind if underway() else Freight.ask(r.p,game.turn+Freight.duration(r)/2-1)
	# Fit both ends in the exposed map, including enough room for labels.
	var bounds=Rect2(game.a.pos[r.path[0]],Vector2.ZERO)
	for p in r.path: bounds=bounds.expand(game.a.pos[p])
	var mid=bounds.get_center()
	stage.yaw=0.
	stage.tilt=48.
	stage.zoom=clampf(maxf((bounds.size.x+3.6)*size.y/(size.x-504.),(bounds.size.y*.75+3.3)*size.y/(size.y-258.)),5.6,29.)
	stage.target=Vector3(mid.x+233.*stage.zoom/size.y,0.,mid.y+29.*stage.zoom/size.y)

func leave_routes():
	stage.target=charter_camera.target
	stage.tilt=charter_camera.tilt
	stage.yaw=charter_camera.yaw
	stage.zoom=charter_camera.zoom
	charter_camera.clear()
	show_panel("")

func charter_action(key):
	if key=="routeClose":
		leave_routes()
		return
	if key in ["originBack","originNext"]:
		charter_town=posmod(charter_town+(1 if key=="originNext" else -1),harbors.size())
		reset_origin()
		return
	if charters.is_empty(): return
	var c=origin()
	var r=itinerary()
	if key=="recall":
		if not confirm_recall: confirm_recall=true
		elif Freight.recall(game,0,c.id):
			refresh_view()
			reset_origin()
			audio.cue("turn")
		return
	confirm_recall=false
	if key=="follow":
		var p=r.path[Freight.offset(r)]
		leave_routes()
		stage.zoom=4.85
		stage.look(p)
		return
	if underway(): return
	if key.begins_with("freight"):
		charter_kind=int(key.right(1))
	elif key.begins_with("portAt"):
		var keep=charter_kind
		select_port(int(key.substr(6)))
		charter_kind=keep
	elif key in ["destNext","destBack"]:
		select_port(posmod(charter_index+(1 if key=="destNext" else -1),charters.size()))
	elif key=="sign":
		if not Freight.depart(game,0,c.id,r.p,charter_kind):
			toast(tr2("无法签约，请核对目的地与外交状态","Check the destination and diplomatic status.") if game.passage else tr2("无法签约，请重新探查目的地并核对通行权","Cannot sign. Check recent surveys and open borders."))
			return
		leave_routes()
		refresh_view()
		stage.look(c.p)
		audio.cue("outbound")
		toast(tr2("商队启程，预计第 %d 回合末返乡","Charter signed. Returns at the end of turn %d")%(game.turn+Freight.duration(r)-1))

func charter_pin(p,label,tint,glyph,high=false):
	var at=stage.cam.unproject_position(stage.land.anchor(p)+Vector3.UP*(1.1 if high else .91))
	var w=clampf(font.get_string_size(label,0,-1,18).x+71.,130.,248.)
	var x=clampf(at.x-w*.5,18.,size.x-484.-w)
	var y=clampf(at.y-53.,(size.y-754.)*.5+88.,size.y-206.)
	var r=Rect2(x,y,w,41.)
	draw_line(Vector2(x+w*.5,y+41),at,tint,1.8,true)
	plane(r,NAVY,tint)
	icon(glyph,r.position+Vector2(22,20),22,tint)
	center(x+14+w*.5,y+20,w-40,label,18,IVORY,true)

func draw_way(r,emphasis):
	var pts=PackedVector2Array()
	for p in r.path: pts.append(stage.cam.unproject_position(stage.land.anchor(p)+Vector3.UP*.053))
	var col=Color("#ffdc8a") if emphasis else Color("#c7fffaa0")
	for i in range(1,pts.size()):
		var a=pts[i-1]
		var b=pts[i]
		var pieces=maxi(1,roundi(a.distance_to(b)/22.))
		for j in pieces:
			var u=a.lerp(b,(j+.1)/pieces)
			var v=a.lerp(b,(j+.78)/pieces)
			draw_line(u,v,Color("#24190e9e"),6. if emphasis else 4.,true)
			draw_line(u,v,col,3. if emphasis else 2.,true)
		if i<pts.size()-1 and i in r.leg:
			var paved=game.passage and game.memory[0].road[r.path[i]]!=0
			draw_circle(b,8. if paved else 5.,NAVY,true,-1,true)
			if paved: jewel(b.x,b.y,6.,SEA)
			else: draw_circle(b,3.,col,true,-1,true)
	if not emphasis: return
	var reverse=underway() and r.step>=Freight.duration(r)/2
	var n=pts.size()-1
	var t=fmod(time*1.3,n)
	if game.passage and underway():
		var at=Freight.offset(r)
		var phase=fmod(time*1.3,1.)
		t=clampf(at+(-phase if reverse else phase),0.,n-.00001)
	elif reverse: t=clampf(n-t,.0,n-.00001)
	var tip=pts[int(t)].lerp(pts[int(t)+1],t-int(t))
	draw_circle(tip,10.,Color("#fdd27a55"),true,-1,true)
	draw_circle(tip,4.5,IVORY,true,-1,true)
	var current=Freight.offset(r) if underway() else -1
	if current>=0:
		var point=pts[current]
		draw_arc(point,33.+3*sin(time*3.),0.,TAU,40,SEA,2.,true)
	for p in [r.path[0],r.p]:
		marque(p,GOLD if p==r.p else SEA,2.4,.93)
	charter_pin(r.path[0],place(origin()),SEA,"town",true)
	charter_pin(r.p,charter_name(r),GOLD,"sail")

func trade_button():
	var cap=Freight.capacity(game,0)
	var used=Freight.count(game,0)
	var label=tr2("商路  %d / %d     J","Trade  %d / %d    J")%[used,cap]
	var remaining=999
	for v in game.convoys.values():
		if v.side==0: remaining=mini(remaining,Freight.duration(v)-v.step)
	if remaining<999: label=tr2("商队  ·  %d 回合返乡   J","Trade  ·  %dt left    J")%remaining
	var y=389 if game.turn==Game.Congress.next_vote(game) else 340
	button(Rect2(22,y,236,41),"trade",label,"sail",game.states[0].trips==0 and used==0,game.states[0].count>0,tr2("比较商路，查看在途合约与商会声望  J","Compare routes, check contracts and guilds  J"),17)

func fair_marks():
	var active=game.states[0].count>0
	for p in game.fairs:
		if not game.seen[0][p]: continue
		if game.visible[0][p] and game.units.values().any(func(u):return u.p==p): continue
		var pos=stage.cam.unproject_position(stage.land.anchor(p)+Vector3.UP*.98)
		if not Rect2(26,98,size.x-52,size.y-159).has_point(pos): continue
		var h=game.fairs[p]
		var radius=14. if stage.cam.size>12. else 18.
		crest(pos,radius,Freight.SIGNS[h],TONES[h])
		var tip=Freight.HOUSES[h][lang]+tr2("   ·   独立集市","   ·   Free market")
		tip+="\n"+tr2("建城后可从商路面板签约","Settle first to offer a contract") if not active else "\n"+tr2("点击查看商路与需求","Visit the charter desk")
		hit(Rect2(pos-Vector2.ONE*radius,Vector2.ONE*radius*2),"marketPin"+str(p),tip,active)

func guild_panel(x,y,w,h):
	var top=Freight.leader(game,h)
	var s=game.states[0]
	var mine=s.seals[h]
	var best=0
	for state in game.states:
		if not state.fallen: best=maxi(best,state.seals[h])
	var chief=tr2("虚位","Vacant") if top<0 else (game.faction(top)[lang] if top==0 or top in s.contacts else tr2("远国","Unmet"))
	var shade=SEA if top==0 else TONES[h]
	var r=Rect2(x,y,w,114)
	plane(r,NAVY,shade if top==0 else LINE)
	crest(Vector2(x+32,y+31),18,Freight.SIGNS[h],TONES[h])
	text_at(x+61,y+30,w-75,Freight.HOUSES[h][lang],22,shade,0,true)
	text_at(x+16,y+62,w-30,tr2("声望 %d   ·   领席  %s","Favor %d   ·   Chair  %s")%[mine,chief],16)
	text_at(x+16,y+90,w-30,tr2("首都  ","Capital  ")+manifest_text(Freight.BONUS[h]),15,shade)
	bar(x+12,y+105,w-24,float(mine)/maxi(3,best),shade)
	hit(r,"info",tr2("全场最高 %d。至少 3 点且独占第一，首都每回合获益。\n同分则席位空缺。声望来自往返该商会的商约。","Highest favor %d. Lead alone with 3+ for a capital bonus.\nA tie leaves the chair vacant. Complete guild contracts.")%best)

# Keep the same cargo when jumping between bids. Use a cross product so
# exact ties are stable, including net gold when the agency discount applies.
func other_bid(c,x,y):
	var best=-1
	var rate=0
	var turns=1
	var offer
	for i in charters.size():
		if i==charter_index: continue
		var alt=charters[i]
		var q=Freight.quote(game,c,alt,charter_kind)
		var value=0
		for item in q.gain: value+=item
		if charter_kind==0: value-=q.cost
		var span=Freight.duration(alt)
		if best<0 or value*turns>rate*span:
			best=i
			rate=value
			turns=span
			offer=q
	if best<0: return
	var rect=Rect2(x,y,415,77)
	var alt=charters[best]
	var over=rect.has_point(mouse)
	plane(rect,TEAL if over else SHADE,GOLD if over else LINE,true)
	icon("raise",rect.end-Vector2(29,38),21,GOLD)
	var ht=tr2("同货比较  ·  ","Compare  ·  ")+charter_name(alt)
	text_at(x+18,y+24,352,ht,18,IVORY,0,true)
	var amount=manifest_text(offer.gain) if charter_kind else tr2("净得 %d 金","Net %d gold")%rate
	text_at(x+18,y+53,362,tr2("往返 %d 回合    ","%d turns    ")%turns+amount,16,SEA)
	hit(rect,"portAt"+str(best),tr2("按每回合收益比较其余目的地，金币扣除运费。\n匠作与游学分别合计两种产出。点击保留货类并换线。","Best other destination for this cargo per turn.\nNet gold or sum of both yields. Click to compare."))

func preview_due(r,q):
	var preview={"leg":r.leg,"step":0,"kind":charter_kind,"gain":q.gain}
	return Freight.installment(preview)

func waybill(x,y,r):
	var step=r.step
	var length=Freight.duration(r)
	var rows=[Freight.installment(r),Freight.accrued(r,step),r.gain]
	var titles=[tr2("本回合入账","Due this turn"),tr2("已入账","Received"),tr2("全程合计","Total")]
	var hints=[tr2("结束本回合时计入出发城，已含在城市产出预计中。","Credited to the origin at turn end. Included in its forecast."),tr2("撤回后保留已入账的产出和已修道路，不退运费。","Keep income and roads already earned. The fee is not refunded."),tr2("全程分期计入，不会在返乡时重复发放。","Paid over the trip. No second payout on return.")]
	var icons=[Freight.SIGNS[r.kind],"town","route"]
	text_at(x,y+391,224,Freight.GOODS[r.kind][lang]+tr2("   ·   沿途账本","   ·   Ledger"),18,GOLD,0,true)
	text_at(x+206,y+391,184,tr2("已走 %d / %d 格","%d / %d steps")%[step,length],16,SEA,2)
	for j in 3:
		var rect=Rect2(x,y+412+j*58,390,51)
		var tint=SEA if j==0 else (IVORY if j==1 else GOLD)
		plane(rect,TEAL if not j else SHADE,tint if not j else LINE)
		icon(icons[j],rect.position+Vector2(24,26),21,tint)
		text_at(x+44,rect.position.y+25,127,titles[j],17,tint)
		var amount=manifest_text(rows[j])
		text_at(x+173,rect.position.y+25,201,amount if amount else tr2("尚未入账","Pending"),17,tint,2)
		hit(rect,"info",hints[j])

func charter_panel():
	var c=origin()
	var x=size.x-457.
	var y=(size.y-754.)*.5
	var s=game.states[0]
	var busy=underway()
	var seats=Freight.capacity(game,0)
	var current=Freight.count(game,0)
	var w=x-30
	if charters.size(): draw_way(itinerary(),true)
	var strip=Rect2(23,y+1,minf(w,466.),77)
	plane(strip,SHADE,LINE,true)
	crest(Vector2(64,y+39),21,"sail",SEA)
	var title=tr2("第 %d 回合   ·   通商海图","Turn %d   ·   Trade atlas")%game.turn
	var subtitle=tr2("已履约 %d 次    本城最远 %d 格","%d journeys completed    Reach %d tiles")%[s.trips,Freight.in_range(game,c)]
	if not s.delivery.is_empty() and not busy:
		title=tr2("第 %d 回合   ·   履约 %d 次   ·   最远 %d 格","Turn %d    ·    %d trips    ·    Reach %d")%[game.turn,s.trips,Freight.in_range(game,c)]
		subtitle=tr2("上次全程   第 %d 回合   ·   ","Last total   T%d   ·   ")%s.delivery.turn+manifest_text(s.delivery.gain)
	text_at(102,y+26,360,title,22,IVORY,0,true)
	text_at(102,y+53,365,subtitle,16,SEA)
	hit(strip,"info",tr2("只走已探索的地块。45 科技开放远洋。\n履约前四次各增加 1 格，驿使加 3 格，灯塔港加 4 格。","Only charted tiles. 45 science opens the ocean.\nFirst four returns add 1 each. Couriers +3, Beacon port +4."))
	if not busy and charters.size()>1 and x>935.: other_bid(c,x-438.,y+1)
	for h in 3: guild_panel(22+h*(w-2)/3.,size.y-140,(w-2)/3.-10,h)
	plane(Rect2(x,y,434,754),NAVY,GOLD,true)
	x+=22
	crest(Vector2(x+22,y+45),20,"route",GOLD)
	text_at(x+57,y+42,216,tr2("驿路长歌","Passage") if game.passage else tr2("万里商帆","Windward"),29,IVORY,0,true)
	icon("gold",Vector2(x+266,y+44),22,TINTS[2])
	text_at(x+280,y+44,66,str(s.gold),18,TINTS[2])
	button(Rect2(x+350,y+23,40,39),"routeClose","","close",false,true,tr2("返回原视角  J / Esc","Restore camera   J / Esc"))
	divider(x,y+79,390)
	text_at(x,y+103,202,tr2("出发城市","From"),17,MUTED)
	var detail=tr2("商队 %d / %d","Caravans %d / %d")%[current,seats]
	text_at(x+194,y+103,196,detail,16,SEA,2)
	hit(Rect2(x+155,y+84,235,37),"info",tr2("每城同时接一份合约。首座市集或灯塔港、驿使制度各加一支商队。","One contract per town. First Market or Beacon port +1.\nCouriers adds one more caravan."))
	button(Rect2(x,y+126,43,42),"originBack","","lower",false,harbors.size()>1,tr2("上一座城市","Previous town"))
	center(x+195,y+147,284,place(c)+("   ·   "+tr2("在途","En route") if busy else ""),22,GOLD,true)
	button(Rect2(x+347,y+126,43,42),"originNext","","raise",false,harbors.size()>1,tr2("下一座城市","Next town"))
	if charters.is_empty():
		center(x+195,y+292,390,tr2("尚未发现可达的集市","No reachable market"),22,IVORY,true)
		center(x+195,y+342,384,tr2("探索沿途地块，寻找集市或和平往来的城市。","Explore routes to markets or towns at peace.") if game.passage else tr2("派探索队寻找集市，或与已探明的邻城开放边境。","Explore a market or open borders with a known town."),16,SEA)
		return
	var r=itinerary()
	var length=Freight.duration(r)
	var q=r if busy else Freight.quote(game,c,r,charter_kind)
	var start_turn=r.signed if busy else game.turn
	var due=start_turn+length-1
	var reach=start_turn+length/2-1
	var turns=length-r.get("step",0)
	var hint=tr2("目的地","To")+"    %d / %d"%[charter_index+1,charters.size()]
	text_at(x,y+196,205,hint,17,MUTED)
	var crossed=r.path.any(func(p):return game.a.biome[p]<=1)
	text_at(x+175,y+196,215,(tr2("水陆","Coastal") if crossed else tr2("陆路","Land"))+tr2("   ·   %d 格","   ·   %d tiles")%(r.path.size()-1),16,SEA,2)
	button(Rect2(x,y+217,43,42),"destBack","","lower",false,charters.size()>1,tr2("上一处目的地","Previous destination"))
	center(x+195,y+238,286,charter_name(r),22,GOLD,true)
	hit(Rect2(x+48,y+217,293,42),"info",destination_tip(r))
	button(Rect2(x+347,y+217,43,42),"destNext","","raise",false,charters.size()>1,tr2("下一处目的地","Next destination"))
	var contract=Rect2(x,y+279,390,86)
	plane(contract,Color("#153345"),Color("#437481"))
	icon("flag",Vector2(x+25,y+305),19,SEA)
	text_at(x+46,y+304,333,tr2("第 %d 回合抵达    ·    当期需求  %s","Arrive T%d    ·    Demand  %s")%[reach,Freight.GOODS[q.market][lang]],17,IVORY)
	text_at(x+17,y+337,357,tr2("第 %d 回合末返乡    ·    还需 %d 回合","Return end of T%d    ·    %d turns left")%[due,turns],17,SEA)
	hit(contract,"info",tr2("每回合一格。去程在己方及无主陆地铺路，青色菱形标记道路。\n按抵达时的需求锁价。与对方交战或城市易主会中断商约。","One tile a turn. Teal diamonds mark roads on the route.\nOutbound travel paves home and neutral land. War or capture cancels trade.") if game.passage else tr2("按抵达时的需求结算，每 6 回合轮换。签约锁定报价。\n道路或灯塔港可缩短行程，闭关或城主更替将中止商约。","Demand changes every 6 turns. Signing locks the quote.\nRoads or a port shorten trips. Hostile borders end a charter."))
	if busy: bar(x+10,y+356,370,float(r.step)/length,SEA)
	if game.passage and busy: waybill(x,y,r)
	elif game.passage:
		text_at(x,y+391,137,tr2("全程合计","Trip totals"),18,GOLD,0,true)
		text_at(x+128,y+391,262,tr2("首回合  ","First turn  ")+manifest_text(preview_due(r,q)),16,SEA,2)
	else: text_at(x,y+391,377,tr2("货类与返乡收入","Cargo and gross return"),18,GOLD,0,true)
	for k in (0 if game.passage and busy else 3):
		var box=Rect2(x,y+412+k*58,390,51)
		var chosen=k==charter_kind
		var enabled=not busy or chosen
		var offer=Freight.quote(game,c,r,k) if not busy else q
		plane(box,TEAL if chosen else (Color("#214157") if box.has_point(mouse) and enabled else SHADE),GOLD if chosen else Color("#465660"))
		icon(Freight.SIGNS[k],box.position+Vector2(23,26),22,TONES[k] if enabled else MUTED)
		text_at(x+43,box.position.y+25,65,Freight.GOODS[k][lang],18,IVORY if enabled else MUTED)
		if q.market==k: jewel(x+107,box.position.y+26,4,SEA)
		text_at(x+118,box.position.y+25,260,manifest_text(offer.gain) if enabled else tr2("合约已锁定","Cargo locked"),16,TONES[k] if enabled else MUTED,2)
		var note=tr2("工坊、学舍与市集等建筑影响收入。\n市民经营行商驿时，运费减 2 金。","Local buildings affect returns.\nA worked Market inn cuts the fee by 2 gold.")
		hit(box,"freight"+str(k),note if not busy else tr2("在途合约不能改货","Cargo is fixed en route"),not busy)
	var bonus=tr2("国内支援   ·   匠作额外带回 3 粮","Domestic support   ·   Craft adds 3 food")
	if r.house>=0:
		bonus=Freight.HOUSES[r.house][lang]+tr2("声望 +%d    ·    独占领席需至少 3 点"," favor +%d    ·    Lead alone with 3+")%q.marks
	elif r.host!=0: bonus=tr2("国际商约   ·   好感 +8，对方国库 +6","Abroad   ·   Trust +8, host +6 gold")
	center(x+195,y+611,390,bonus,17,SEA)
	var balance=tr2("运费 %d 金","Fee %d gold")%q.cost
	if charter_kind==0: balance+=tr2("    ·    净得 %d 金","    ·    Net %d gold")%(q.gain[2]-q.cost)
	center(x+195,y+644,380,balance,18,IVORY)
	if busy:
		button(Rect2(x,y+672,176,57),"recall",tr2("确认撤回","Confirm") if confirm_recall else tr2("撤回","Recall"),"",false,true,tr2("保留已入账收益与道路，放弃余款及履约奖励，运费不退。再按一次确认。","Keep income and roads. Lose future payments and bonuses. No refund. Press again.") if game.passage else tr2("撤回无收益，运费不退。再次点击确认。","Forfeit proceeds and fee. Press twice to confirm."))
		button(Rect2(x+187,y+672,203,57),"follow",tr2("定位商队","Locate"),"eye",true,true,tr2("回到地图并定位商队","Return to the convoy on the map"))
	else:
		var msg=tr2("签订商约   ·   启程","Sign and depart")
		if s.gold<q.cost: msg=tr2("国库不足","Insufficient funds")
		if current>=seats: msg=tr2("商队已全部派出","All caravans in use")
		button(Rect2(x,y+672,390,57),"sign",msg,"sail",true,current<seats and s.gold>=q.cost,tr2("即刻扣除运费。每回合收入计入出发城，返乡时结算声望或外交奖励。","Pay the fee now. Earn each turn. Favor or trust is awarded on return.") if game.passage else tr2("即刻扣除运费。返乡时收入计入出发城市。","Pay the fee now. Income goes to the origin on return."),20)
