extends "res://ui/dedication.gd"
const RIBBONS=["tech","theater","gates","civic","flag","trophy"]
const COLORS=[Color("#72d5f1"),Color("#d4acf1"),Color("#ff9b7d"),Color("#ebe398"),Color("#84debb"),GOLD]
var track_id=0
var tree_x=0.
# Layout uses full age columns. Keep fractional movement in tree_x to
# accumulate small trackpad gestures without leaving half-hidden buttons.
const ATLAS_WIDTH=1170.
var tree_columns=5
var zoom_remainder=0.
var tree_drag=false
var tree_last=Vector2.ZERO
var tree_box=Rect2()
var guest=-1
var cargo_id=0
var edict_choice=0
var dragging=false
var press_point=Vector2.ZERO
var battle_cell=-1

func panel():
	match overlays:
		"paths": paths_panel()
		"wonders": wonder_book()
		"cities": city_book()
		"dedication": dedication()
		"foreign": foreign_panel()
		"chamber": chamber()
		"contest": contest()
		"war": declaration()
		"guide": handbook()
		"study":
			study()
			if game.saga:
				var p=(size-Vector2(1096,765))*.5
				button(Rect2(p.x+48,p.y+29,163,42),"paths0",tr2("研究双树","Research trees"),"tech")
		"score","finish":
			if game.saga: standings()
			else: scoreboard()
		_: super.panel()

func tree_step():
	return ATLAS_WIDTH/tree_columns

func first_age():
	return clampi(roundi(tree_x/tree_step()),0,8-tree_columns)

func clamp_tree():
	tree_x=clampf(tree_x,0.,(8-tree_columns)*tree_step())

func set_columns(count,focus):
	count=clampi(count,4,8)
	if count==tree_columns: return
	focus=clampf(focus,0.,ATLAS_WIDTH-1.)
	var old_age=first_age()+floori(focus/tree_step())
	tree_columns=count
	tree_x=(old_age-floori(focus/tree_step()))*tree_step()
	clamp_tree()

func scroll_tree(ages):
	tree_x=(first_age()+ages)*tree_step()
	clamp_tree()

func tree_event(e):
	if overlays!="paths":
		tree_drag=false
		return false
	if e is InputEventMouseMotion and tree_drag:
		if dragging or press_point.distance_to(e.position)>4.:
			dragging=true
			tree_x-=e.position.x-tree_last.x
			clamp_tree()
		tree_last=e.position
		return true
	if e is InputEventMagnifyGesture and tree_box.has_point(e.position):
		zoom_remainder+=log(maxf(e.factor,.01))
		if absf(zoom_remainder)>=.13:
			set_columns(tree_columns-signi(roundi(zoom_remainder*100.)),e.position.x-tree_box.position.x)
			zoom_remainder=0.
		return true
	if e is InputEventPanGesture and tree_box.has_point(e.position):
		tree_x+=e.delta.x*42.+e.delta.y*19.
		clamp_tree()
		return true
	if e is InputEventMouseButton:
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and tree_box.has_point(e.position):
			set_columns(tree_columns+(-1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1),e.position.x-tree_box.position.x)
			return true
		if e.button_index==MOUSE_BUTTON_LEFT:
			if tree_drag and not e.pressed: scroll_tree(0)
			tree_drag=e.pressed and tree_box.has_point(e.position)
			tree_last=e.position
	return false

func open_tree(t):
	track_id=t
	var tr=game.states[0].tracks[t]
	zoom_remainder=0.
	tree_x=(tr.queue[0]/3-1)*tree_step() if tr.queue.size() else 0.
	clamp_tree()
	show_panel("paths")

func ribbon(x,y,w,h,n,tr):
	var index=track_id
	var learned=n in tr.done
	var active=tr.queue.size()>0 and n==tr.queue[0]
	var planned=n in tr.queue
	var tint=TINTS[3+index]
	var key="node"+str(n)
	var r=Rect2(x,y,w,h)
	var hot=r.has_point(mouse) and not learned
	var outline=SEA if learned else (GOLD if planned else Color("#45677b"))
	var bg=Color("#214b52") if learned else (Color("#745538") if active else Color("#18364c"))
	plane(r,bg.darkened(.23) if pressed==key else (TEAL if hot else bg),GOLD if hot else outline,active)
	var cost=Game.Paths.price(index,n)
	var points=tr.spent.get(n,0)
	var caption=Game.Paths.BRANCHES[index][n][lang]
	var benefit=Game.Paths.benefit(index,n,lang)
	var badge=tr2("已习得","Learned") if learned else "%d / %d"%[points,cost]
	if planned and not learned: badge=str(tr.queue.find(n)+1)+"  ·  "+badge if w>145 else str(tr.queue.find(n)+1)+" · "+badge.replace(" ","")
	text_at(x+13,y+22,w-24,caption,20,IVORY,0,true)
	var summary=benefit.replace("Cohort strength","Strength").replace("Cohort speed","Speed") if w<145 else benefit
	text_at(x+13,y+47,w-24,summary,16,tint)
	text_at(x+13,y+h-21,w-27,badge,14,outline if planned or learned else MUTED,2)
	bar(x+12,y+h-10,w-24,float(points)/cost,tint)
	var dep=tr2("无前置","No prerequisite")
	if n%3==2:
		dep=Game.Paths.BRANCHES[index][n-2][lang]+tr2(" 或 "," or ")+Game.Paths.BRANCHES[index][n-1][lang]
	elif n/3>0: dep=Game.Paths.BRANCHES[index][n-n%3-1][lang]
	if n==23: benefit+="   ·   "+game.job(0,16+index)[lang]
	var hint=study_text(index,n)
	if hint!="":
		var j=Study.index(index,n)
		var got=j in game.states[0].findings
		if not learned or got: jewel(x+w-10,y+10,4.,SEA if got else GOLD)
		hint+="\n"
	hit(r,key,caption+"    "+benefit+"\n"+hint+tr2("前置   ","Requires   ")+dep+"\n"+(tr2("已完成","Completed") if learned else tr2("点击规划所需前置，改选保留投入","Click to plan prerequisites. Partial work is kept.")),not learned)

func paths_panel():
	var p=dialog(tr2("知识航图","Atlas of knowledge"),1250,770)
	var t=track_id
	var s=game.states[0]
	var tr=s.tracks[t]
	for i in 2:
		button(Rect2(p.x+i*163,p.y,153,42),"paths"+str(i),[["科技树","Science"],["制度树","Civics"]][i][lang],SIGNS[i+3],t==i)
	button(Rect2(p.x+326,p.y,195,42),"study",tr2("里程碑与法令","Decrees"),"book")
	text_at(p.x+542,p.y+20,344,Game.Paths.AGES[s.era][lang]+tr2("时代    ·    每回合 ","    ·    per turn ")+fmt(inc[3+t]),18,TINTS[3+t],2)
	var first=first_age()
	var enabled=[first>0,first+tree_columns<8,tree_columns<8,tree_columns>4]
	for j in 4:
		button(Rect2(p.x+943+j*57,p.y,50,42),["west","east","less","more"][j],["‹","›","−","+"][j],"",false,enabled[j],[["向前","Previous"],["向后","Next"],["缩小","Zoom out"],["放大","Zoom in"]][j][lang],23)
	tree_box=Rect2(p.x,p.y+63,ATLAS_WIDTH,388)
	plane(tree_box,Color("#071927"),LINE)
	var step=tree_step()
	for j in range(first,first+tree_columns):
		var x=p.x+step*(j-first)
		var at=x+step*.5
		var y=p.y+128
		var col=SEA if j*3+2 in tr.done else (GOLD if j==s.era else MUTED)
		if j%2==0: draw_rect(Rect2(x+2,p.y+66,step-4,382),Color("#6584a913"))
		center(at,p.y+96,step-15,Game.Paths.AGES[j][lang],21,col,true)
		# Top and bottom are alternative prerequisites of the middle node.
		for branch in 2:
			var row=y+208*branch
			var n=j*3+branch
			var link=SEA if n in tr.done else (GOLD if n in tr.queue else Color("#45677b"))
			var edge_y=y+(201 if branch else 97)
			draw_line(Vector2(at,edge_y-8),Vector2(at,edge_y+8),link,2.,true)
			jewel(at,edge_y,3.5,link)
			ribbon(x+11,row,step-22,90,n,tr)
		ribbon(x+14,y+104,step-28,90,j*3+2,tr)
		if j<first+tree_columns-1:
			var mid=Vector2(x+step,y+149)
			draw_line(mid-Vector2(14,0),mid+Vector2(14,0),col,1.5,true)
			jewel(mid.x,mid.y,4,col)
	var notch=ATLAS_WIDTH/8.
	for j in 8:
		var lit=j>=first and j<first+tree_columns
		draw_rect(Rect2(p.x+j*notch,p.y+470,notch-2,5),TINTS[3+t] if lit else Color("#45677b"))
	var y=p.y+524
	if tr.queue.size():
		var route=PackedStringArray()
		var target=tr.queue[0]
		var total=Game.Paths.price(t,target)-tr.spent.get(target,0)
		for n in tr.queue:
			if route.size()<6: route.append(Game.Paths.BRANCHES[t][n][lang])
		var label="   ›   ".join(route)
		if tr.queue.size()>6: label+="   …   "+Game.Paths.BRANCHES[t][tr.queue[-1]][lang]
		text_at(p.x,y,951,label,19,IVORY,0,true)
		var eta=tr2("等待产出","Paused") if inc[3+t]<=0 else tr2("下一项约 %d 回合","Next in ~%d turns")%ceili(float(total)/maxi(inc[3+t],1))
		text_at(p.x+971,y,198,eta,18,GOLD,2)
	else: center(p.x+585,y,940,tr2("此领域已全部完成","Every branch is complete"),23,SEA)
	divider(p.x+3,p.y+559,1164)
	if game.fields:
		var item=tr.queue[0] if tr.queue.size() else -1
		var pointing=under(mouse)[1]
		if pointing.begins_with("node"): item=int(pointing.substr(4))
		var hint=study_text(t,item)
		if hint!="":
			var title=Game.Paths.BRANCHES[t][item][lang]
			text_at(p.x+8,p.y+593,746,tr2("见闻    ","Field notes    ")+title+"     /     "+hint,18,SEA)
			text_at(p.x+758,p.y+593,402,tr2("回合末结算一次，保留最后 1 点研究","Once at turn end. Leaves 1 point to learn."),16,MUTED,2)
			return
	center(p.x+585,p.y+596,1166,tr2("每时代上下两项任选其一，完成中间节点后进入下一时代。点击远处节点规划路线，拖拽平移，滚轮缩放。","Choose a top or bottom branch, then the middle milestone. Click a goal to plan. Drag to pan or scroll to zoom."),18,MUTED)

func open_foreign(j=-1):
	var known=game.states[0].contacts
	guest=j if j in known else (known[0] if known.size() else -1)
	show_panel("foreign")

func status(r):
	if r.war: return tr2("交战","At war")
	if r.ally: return tr2("同盟","Allies")
	if r.friends: return tr2("友好","Friends")
	if r.open: return tr2("通行","Open")
	return tr2("和平","Peace")

func foreign_panel():
	var p=dialog(tr2("万邦使馆","Embassies"),1180,780)
	var s=game.states[0]
	var con=Game.Congress
	var abilities=game.states.size()-1
	for i in abilities:
		var j=i+1
		var r=Rect2(p.x,p.y+i*76,236,68)
		var known=j in s.contacts
		var k=game.states[j].people
		plane(r,TEAL if j==guest or (known and r.has_point(mouse)) else SHADE,GOLD if guest==j else LINE)
		if known:
			portrait(k,Rect2(p.x+5,r.position.y+4,49,60))
			text_at(p.x+69,r.position.y+21,155,Book.NAMES[k][lang],18,IVORY,0,true)
			var relation=con.pair(game,0,j)
			var state=status(relation)+"   "+fmt(relation.trust)
			if game.states[j].fallen: state=tr2("失去城邦","Fallen")
			text_at(p.x+69,r.position.y+47,146,state,15,GOLD)
			hit(r,"guest"+str(j),Book.NAMES[k][lang])
		else:
			jewel(p.x+28,r.position.y+34,6)
			text_at(p.x+50,r.position.y+33,162,tr2("尚未相遇","Unmet realm"),17,MUTED)
	button(Rect2(p.x,p.y+557,236,52),"chamber",tr2("议会与信仰","Congress & faith"),"civic",true)
	if guest<0:
		rose(p+Vector2(663,193),141)
		center(p.x+669,p.y+321,744,tr2("尚未相遇的国度","Beyond the horizon"),33,GOLD,true)
		center(p.x+662,p.y+386,771,tr2("派遣队伍探索。第 30 回合结束，各国使者将交换信函。","Explore to make contact. All envoys exchange letters at the end of turn 30."),19,MUTED)
		return
	var j=guest
	var x=p.x+269
	var y=p.y
	var k=game.states[j].people
	var r=con.pair(game,0,j)
	var foe=game.states[j]
	portrait(k,Rect2(x,y,251,322))
	relief(Rect2(x,y+218,251,104),Color("#04101af9"))
	center(x+125,y+289,238,Book.LEADERS[k][lang],28,IVORY,true)
	var left=x+279
	text_at(left,y+21,312,Book.NAMES[k][lang],30,GOLD,0,true)
	text_at(left+309,y+21,235,status(r)+"   "+fmt(r.trust),21,SEA if r.trust>=0 else Color("#fb9065"),2)
	bar(left,y+54,547,(r.trust+100.)*.005,SEA)
	var relationship=tr2("互赠 %d    交易 %d    失约 %d    传教 %d","Gifts %d    Trades %d    Breaches %d    Missions %d")%[r.gifts,r.trades,r.breach,r.mission]
	text_at(left,y+87,550,relationship,17,MUTED)
	text_at(left,y+125,548,Book.SUMMARY[k][lang],16,IVORY)
	var note=tr2("边境开放","Open borders") if r.open else tr2("边境关闭","Closed borders")
	if r.truce>game.turn: note=tr2("休战至 %d 回合","Truce until turn %d")%r.truce
	if r.war: note=tr2("交战始于第 %d 回合","At war since turn %d")%r.since
	text_at(left,y+166,261,note,17,GOLD)
	text_at(left+263,y+166,285,tr2("国库 %d    影响力 %d","Gold %d    Influence %d")%[s.gold,s.voice],17,IVORY,2)
	for n in 6:
		var action=[0,1,2,3,6,5 if r.war else 4][n]
		var label=con.LABELS[action][lang]
		if action==6: label+=" "+str(con.mission_cost(game,0,j))
		button(Rect2(left+(n%3)*186,y+201+(n/3)*60,176,50),"accord"+str(action),label,"",false,con.allowed(game,0,j,action),con.EXPLAIN[action][lang])
	divider(x,y+356,830)
	text_at(x,y+398,241,tr2("商队交换","Cargo exchange"),23,GOLD,0,true)
	for n in 2:
		button(Rect2(x+285+n*145,y+378,135,43),"goods"+str(n),game.a.GOODS[n+2][lang],["copper","amber"][n],cargo_id==n)
	text_at(x+580,y+398,246,tr2("每回合一次","One trade per turn"),16,MUTED,2)
	text_at(x,y+464,406,tr2("我方库存 %d    对方库存 %d","Our stock %d    Their stock %d")%[s.cargo[cargo_id],foe.cargo[cargo_id]],18,IVORY)
	for n in 2:
		var fee=con.price(game,0,j,cargo_id) if n==0 else con.price(game,j,0,cargo_id)
		button(Rect2(x+409+n*213,y+438,202,51),"accord"+str(7+n),con.LABELS[7+n][lang]+"   "+fmt(fee if n==0 else -fee),"gold",false,con.allowed(game,0,j,7+n,cargo_id),con.EXPLAIN[7+n][lang])
	var hint=tr2("铜矿库存提升编队实力 +3，铜炉坊生产 +2。琥珀库存使各城满意度 +5。","Copper adds 3 strength and 2 work per foundry. Amber gives 5 morale in every city.")
	if foe.fallen: hint=tr2("此文明已失去全部城市。历史关系保留在使馆档案中。","This realm has fallen. Its treaties are now historical records.")
	text_at(x,y+530,832,hint,17,MUTED)
	button(Rect2(x,y+557,822,52),"close",tr2("返回地图","Return to map"),"arrow")


func chamber():
	var p=dialog(tr2("万国会议与信仰","Congress and faith"),1160,756)
	var x=p.x
	var y=p.y
	var s=game.states[0]
	var con=Game.Congress
	var k=s.people
	var ready=game.turn>=con.AMBASSADORS
	portrait(k,Rect2(x,y,211,267))
	var v=x+238
	text_at(v,y+25,280,Book.LEADERS[k][lang],29,IVORY,0,true)
	for i in 3:
		var ty=y+84+i*52
		crest(Vector2(v+16,ty),17,["civic","flag","work"][i],COLORS[3+i])
		text_at(v+53,ty,114,[["信仰","Faith"],["影响力","Influence"],["电力","Power"]][i][lang],18,MUTED)
		text_at(v+156,ty,125,[str(s.faith)+"   "+fmt(extras[0]),str(s.voice)+"   "+fmt(extras[1]),"%d / %d"%[extras[2],extras[3]]][i],18,IVORY,2)
	text_at(v,y+245,276,tr2("主持会议   %d / 5","Chair terms   %d / 5")%s.chairs,18,GOLD)
	divider(x,y+291,511)
	var creed=s.religion
	text_at(x,y+330,491,tr2("信仰   ·   ","Faith   ·   ")+(game.faction(0)[lang] if creed else tr2("尚未创立","Unfounded")),23,GOLD,0,true)
	var local=game.cities.values().filter(func(c):return c.owner==0 and c.faith==0).size()
	var count=game.Crown.progress(game,0)[3]
	text_at(x,y+376,508,tr2("本国认同 %d / %d 城    多数认同 %d / %d 国","Domestic towns %d / %d    Majority realms %d / %d")%[local,s.count,count[0],count[1]],17)
	var delay=maxi(0,s.preach-game.turn)
	var action=tr2("在国内传教   ·   %d 信仰","Domestic mission   ·   %d faith")%con.mission_cost(game,0,0) if creed else tr2("创立信仰   ·   60 信仰","Found a faith   ·   60 faith")
	if delay>0: action=tr2("传教冷却   ·   %d 回合","Mission ready in %d turns")%delay
	var own_temple=game.cities.values().any(func(c):return c.owner==0 and 14 in c.built)
	var ok=(delay==0 and s.count>local and s.faith>=con.mission_cost(game,0,0)) if creed else (own_temple and s.faith>=60)
	button(Rect2(x,y+415,509,48),"creed",action,"civic",true,ok,tr2("建造圣庭后可以立教。国内外传教共享五回合冷却。","Build a sanctuary to found a faith. Missions share a five-turn cooldown."))
	var text=tr2("在市政厅的进阶页建造圣庭。立教后，新建城市自动信奉本教。与邻国开放边境后，可在使馆向其传教。","Build a sanctuary under Special. New towns follow your faith. Open borders for foreign missions at the embassy.")
	draw_multiline_string(font,Vector2(x,y+499),text,HORIZONTAL_ALIGNMENT_LEFT,506,17,3,MUTED)
	button(Rect2(x,y+561,509,47),"foreign",tr2("前往使馆","Embassies"),"gates")
	x+=562
	text_at(x,y+22,263,tr2("下一届会议","Next congress"),25,GOLD,0,true)
	text_at(x+268,y+22,241,tr2("第 %d 回合末","End of turn %d")%con.next_vote(game),19,IVORY,2)
	rule(x,y+52,512)
	var info=tr2("每 12 回合表决一次。选择一项决议，再投入影响力竞选主席。最高者赢得一个席位，所选决议惠及各国至下届会议。","Every 12 turns, bid influence to chair congress. The top bidder earns a seat and their proposal applies globally for one term.")
	draw_multiline_string(font,Vector2(x,y+89),info,HORIZONTAL_ALIGNMENT_LEFT,510,17,4,MUTED)
	for i in 3:
		var j=[2,4,0][i]
		var at=y+179+i*61
		button(Rect2(x,at,510,51),"edict"+str(i),con.SEATS[i][lang]+"    ·    "+[["金币","Gold"],["文化","Culture"],["粮食","Food"]][i][lang]+" +2",SIGNS[j],edict_choice==i,true,tr2("每座城市获得相同加成","Same bonus in each city"))
	text_at(x,y+393,507,(tr2("已投入 %d   ·   追加时更新提案","Committed %d   ·   Adding updates proposal")%s.offer) if ready else tr2("第 30 回合起可投入影响力","Bidding opens on turn 30"),18,GOLD)
	for i in 3:
		var amount=[10,50,s.voice][i]
		button(Rect2(x+i*172,y+415,165,48),"vote"+str(i),[tr2("投 10","Bid 10"),tr2("投 50","Bid 50"),tr2("全部","All in")][i],"flag",false,ready and s.voice>=amount and amount>0,tr2("所投影响力不退还。平票席位空缺。","Non-refundable. Ties leave the seat vacant."))
	if game.ballot.size():
		var b=game.ballot
		var who=game.faction(b[1])[lang] if b[1]>=0 else tr2("空缺","Vacant")
		text_at(x,y+500,510,tr2("第 %d 回合主席    ","Turn %d chair    ")%b[0]+who,18,IVORY)
		text_at(x,y+537,510,tr2("生效决议    ","Active resolution    ")+(con.SEATS[game.edict][lang] if game.edict>=0 else tr2("无","None")),17,MUTED)
		var bids=PackedStringArray()
		for i in game.states.size(): bids.append(game.faction(i)[lang]+"  "+str(b[2][i]))
		hit(Rect2(x,y+476,510,77),"info","\n".join(bids))
	else: text_at(x,y+515,511,tr2("首届会议在第 36 回合末举行。","The first session closes on turn 36."),17,MUTED)
	button(Rect2(x,y+561,509,47),"score",tr2("查看胜利进度","Victory progress"),"trophy")

func standings():
	var final=overlays=="finish"
	var done=not game.results.is_empty()
	var caption=tr2("终局记录","Final results") if done else tr2("胜利进度","Paths to victory")
	if final: caption=tr2("胜利","Victory") if game.won() else tr2("旅途终章","Journey’s end")
	var p=dialog(caption,1190,782,not final)
	var ranking=range(game.states.size())
	ranking.sort_custom(func(a,b):return (game.results[a]>game.results[b]) if done else (game.points(a)>game.points(b)))
	var champion=game.winners[0] if done and not game.winners.is_empty() else 0
	if done and game.won(): champion=0
	var k=game.states[champion].people
	var col=game.ending if done else 5
	var x=p.x
	var y=p.y
	portrait(k,Rect2(x,y,135,170))
	text_at(x+164,y+23,263,game.faction(champion)[lang],27,IVORY,0,true)
	var goal=Game.Crown.NAMES[col][lang]+tr2("胜利"," victory") if col<6 else tr2("失去全部城市","All cities lost")
	var note=tr2("终局   ·   第 %d 回合","Final   ·   Turn %d")%game.final_turn if done else tr2("第 %d 回合结束时计分","Score limit   ·   %d")%game.limit
	text_at(x+164,y+71,268,goal if done else Book.LEADERS[k][lang],20,GOLD)
	text_at(x+164,y+112,269,note,16,MUTED)
	if done:
		var note_winner=tr2("共同胜者 %d","Winners %d")%game.winners.size() if game.winners.size()>1 else Book.LEADERS[k][lang]
		text_at(x+164,y+148,260,note_winner,15,SEA)
	for n in ranking.size():
		var side=ranking[n]
		var state=game.states[side]
		var known=done or not side or side in game.states[0].contacts
		var line=y+210+n*42
		if n%2==0: draw_rect(Rect2(x,line-19,421,38),Color("#92c9e509"))
		var name_text=game.faction(side)[lang] if known else tr2("尚未接触","Unmet")
		if state.fallen and not game.continued: name_text+=tr2("  ·  失城","  ·  Fallen")
		if side in game.winners: icon("trophy",Vector2(x+16,line),19)
		else: center(x+16,line,32,n+1,16,MUTED)
		text_at(x+41,line,249,name_text,17,GOLD if side==0 else IVORY)
		text_at(x+308,line,104,game.results[side] if done else game.points(side),18,GOLD,2)
	var viewed=champion if done else 0
	var progress=[]
	for i in game.states.size():
		progress.append(game.record[i] if done else Game.Crown.progress(game,i))
	var pr=progress[viewed]
	x+=460
	for i in 6:
		var yy=y+i*89
		var r=Rect2(x,yy,650,80)
		var chosen=done and game.ending==i
		plane(r,TEAL if chosen else Color("#11293b"),GOLD if chosen else Color("#355065"))
		crest(Vector2(x+33,yy+39),21,RIBBONS[i],COLORS[i])
		text_at(x+73,yy+21,335,Game.Crown.NAMES[i][lang],19,COLORS[i],0,true)
		var ratio="%d / %d"%pr[i]
		if i<5 and game.a.config.get("scores_only",false): ratio=tr2("积分模式","Score match")
		text_at(x+438,yy+21,189,ratio,17,GOLD,2)
		text_at(x+73,yy+48,556,Game.Crown.GOALS[i][lang],16,IVORY)
		bar(x+73,yy+64,549,float(pr[i][0])/maxi(1,pr[i][1]),COLORS[i])
		var rivals=PackedStringArray()
		for j in ranking:
			if not done and j!=0 and j not in game.states[0].contacts: continue
			var peer=progress[j]
			rivals.append(game.faction(j)[lang]+"   %d / %d"%peer[i])
		hit(r,"info","\n".join(rivals))
	var endline=tr2("悬停查看各国进度。前两项包含研究节点和最终工程。","Hover for rivals. Science and culture include prerequisite nodes and final projects.")
	if done:
		endline=Game.Crown.ENDINGS[col][lang] if col<6 else tr2("最后一座城市易主，文明的故事就此结束。","The last city has changed hands. This chapter is over.")
		if not game.won() and col<6: endline=game.faction(champion)[lang]+tr2("已率先达成目标。"," reached the objective first.")
	center(p.x+555,y+558,1093,endline,18,GOLD,true)
	if final:
		button(Rect2(p.x,y+591,432,48),"leave",tr2("保存并返回主菜单","Save and return to menu"))
		button(Rect2(p.x+455,y+591,655,48),"continue",tr2("继续自由游玩","Keep playing") if not game.states[0].fallen else tr2("你的文明已失去全部城市","Your realm has fallen"),"arrow",true,not game.states[0].fallen)
	else: button(Rect2(p.x+328,y+591,459,48),"close",tr2("返回地图","Return to map"),"arrow",true)

func declaration():
	var p=dialog(tr2("确认宣战","Declare war"),714,457)
	portrait(game.states[guest].people,Rect2(p.x,p.y,124,155))
	text_at(p.x+151,p.y+32,475,game.faction(guest)[lang],25,GOLD,0,true)
	text_at(p.x+151,p.y+87,479,tr2("解除所有条约，好感下降 55。四回合内不能议和。","Treaties end. Trust drops 55. No peace for four turns."),17)
	text_at(p.x+151,p.y+128,479,tr2("背弃友谊将使其他已接触文明的好感下降 15。","Betrayal costs 15 trust with other known realms."),16,MUTED)
	button(Rect2(p.x,p.y+226,304,55),"foreign",tr2("取消","Cancel"))
	button(Rect2(p.x+323,p.y+226,310,55),"declare",tr2("确认宣战","Declare war"),"gates",true)

func contest():
	var v=Game.Encounters.preview(game,0,selected,battle_cell)
	if v.is_empty(): return
	var enemy=game.units.get(v.target,game.cities.get(v.target,{}))
	var u=game.units[selected]
	var p=dialog(tr2("交锋预判","Encounter preview"),830,514)
	for i in 2:
		var ob=u if i==0 else enemy
		var t=game.states[ob.owner].people
		var x=p.x+396*i
		portrait(t,Rect2(x,p.y,95,122))
		text_at(x+116,p.y+14,225,game.faction(ob.owner)[lang],23,GOLD,0,true)
		text_at(x+116,p.y+58,222,place(ob) if ob.has("pop") else game.job(ob.owner,ob.k)[lang],18)
		text_at(x+116,p.y+102,221,tr2("实力  ","Strength  ")+str(v.power if not i else v.defense),18,SEA)
		var loss=v.loss if not i else v.hit
		var max_hp=120. if ob.has("pop") else 100.
		bar(x,p.y+151,349,ob.hp/max_hp,Color("#983934"))
		draw_rect(Rect2(x,p.y+151,349*(ob.hp-loss)/max_hp,5),SEA)
		text_at(x,p.y+180,348,tr2("耐久  %d   →   %d","Health  %d   →   %d")%[ob.hp,ob.hp-loss],19,IVORY)
	var summary=tr2("地形修正 +%d。行动消耗本回合余下移动力。","Terrain +%d. This spends all remaining movement.")%v.terrain
	if v.capture: summary=tr2("将取得该城市的控制权，原有建筑与道路保留。","The city will change hands. Buildings and roads remain.")
	center(p.x+375,p.y+239,751,summary,18,GOLD)
	button(Rect2(p.x,p.y+292,270,53),"close",tr2("撤回","Back"))
	button(Rect2(p.x+293,p.y+292,456,53),"strike",tr2("确认交锋","Confirm encounter"),"gates",true)

func handbook():
	var p=dialog(tr2("远航指南","Campaign guide"),1020,739)
	var rows=[
		["建城与扩张","选择开拓者按 B 建城。按 C 排队生产，L 分配市民、购地和铺路。","Settlement","B founds a city. C queues jobs. L manages workers, land and roads."],
		["时代与法令","点击左上研究卡片规划双树，点击法令搭配政策。45 科技可横渡远洋。","Discovery","Plan a branch in either tree. Decrees add policies. 45 science opens oceans."],
		["特色项目","市政厅的进阶页可建特色设施、编队和圣庭。工业时代注意单城供电。","Projects","Open Special in Council for cohorts, shrines and landmarks. Watch local power."],
		["外交","按 M 前往使馆。赠礼可提高好感。第 30 回合末各方建立联系。","Diplomacy","M opens embassies. Gifts build trust. All envoys meet at the end of turn 30."],
		["交锋","在使馆宣战。选中己方编队并点击相邻目标，先预判，再确认。待命可恢复。","Encounters","Declare at an embassy. Choose a cohort, select a neighbor to preview. Rest to heal."],
		["信仰","圣庭与 60 信仰可以立教。议会中可在本国传教，开放边境可向邻国传教。","Faith","Found with a sanctuary and 60 faith. Spread at home, or abroad with open borders."],
		["会议","在议会投入影响力，得票最高者获得席位。首届在第 36 回合末举行。","Congress","Bid influence to chair a session. First meeting closes at the end of turn 36."],
		["胜利","奖杯显示六项进度。先完成任一路线，或在到期时领先。积分赛单独计分。","Victory","Check six objectives under the trophy. Complete one or lead at the deadline."]]
	rows.insert(1,["城市与地块","按 U 查看各城待办和产出，点击城名定位。Y 查看地块产出，V 查看资源。","City overview","U lists towns and work. Select a name to visit it. Y shows yields, V shows resources."])
	if Wonders.enabled(game):
		rows.insert(3,["世界奇观","选中城市按 O 查看奇观和选址。每城限一座，竞建落选会保留生产力。","Wonders","Select a town and press O to plan a wonder. One per town. Lost races retain work."])
	if game.fields:
		rows[0]=["勘察与建城","开拓者按 L 比较城址，按 B 就地建城。C 安排生产，选中城市按 L 开始乡建。","Settlement","L compares sites, B settles, C queues production. L in a town opens rural works."]
		rows[1]=["乡建与经营","有市民工作才有收益。累计 5 回合后可转为科研或外销。U 查看各城，Y 看产出。","Rural work","Staff a site for 5 turns to specialize. U lists towns. Y shows tile yields."]
		rows[2]=["研究与见闻","按 T 悬停带菱形的知识卡，查看加速条件。转向其他分支不会丢失进度。","Field notes","T shows both trees. Hover a diamond card for its task. Switching keeps progress."]
	if game.passage:
		rows.insert(3,["商路与领席","按 J 签约，每回合入账。去程在本土和无主陆地铺路。声望独占第一且至少 3 点可获领席。","Trade","J opens trade. Earn each turn and pave land. Lead a guild alone with 3+ favor."])
	elif game.windward:
		rows.insert(3,["商路与领席","按 J 签约，依抵达需求选货，返乡入账。商会声望至少 3 点且独占第一可获领席。","Trade","J signs routes. Match demand, return for payment. Lead a guild alone with 3+ favor."])
	for i in rows.size():
		var y=p.y+15+i*(44 if game.windward else 49)
		text_at(p.x,y,152,rows[i][lang*2],19,GOLD,0,true)
		text_at(p.x+158,y,785,rows[i][lang*2+1],18,IVORY)
		rule(p.x,y+24,940,Color("#344e56"))
	button(Rect2(p.x+150,p.y+516,310,49),"help",tr2("键鼠操作","Controls"),"book")
	button(Rect2(p.x+480,p.y+516,310,49),"close",tr2("返回地图","Back"),"arrow",true)
