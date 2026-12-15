extends "res://ui/council.gd"

func dialog(title,w,h,allow_close=true):
	draw_rect(Rect2(Vector2.ZERO,size),Color("#030f1d80"))
	hits.clear()
	var pos=(size-Vector2(w,h))*.5+Vector2(0,12*exp(-25.*(time-layer_time)))
	plane(Rect2(pos,Vector2(w,h)),NAVY,GOLD,true)
	center(pos.x+w*.5,pos.y+53,w-140,title,32,IVORY,true)
	divider(pos.x+34,pos.y+96,w-68)
	if allow_close: button(Rect2(pos.x+w-64,pos.y+26,38,38),"close","","close",false,true,tr2("关闭  Esc","Close  Esc"))
	return pos+Vector2(40,116)

var fast_picture=false

func preferences():
	var in_game=page=="play"
	var p=dialog(tr2("游戏设置","Settings"),520,631 if in_game else 514)
	var rows=[["lang",tr2("语言    ·    简体中文","Language    ·    English")],["sound",tr2("音乐与音效    ·    ","Audio    ·    ")+(tr2("开启","On") if audio.enabled else tr2("关闭","Off"))],["screen",tr2("切换全屏","Toggle fullscreen")],["help",tr2("操作指南","Controls")]]
	if in_game:
		if game.saga: rows[3]=["guide",tr2("远航指南","Campaign guide")]
		rows.append(["load",tr2("读取存档","Load game")])
		rows.append(["leave",tr2("保存并返回主菜单","Save and return to menu")])
	rows.insert(3,["quality",tr2("画质    ·    ","Graphics    ·    ")+(tr2("流畅","Performance") if fast_picture else tr2("精细","High detail"))])
	for i in rows.size():
		var tip=tr2("切换画质。流畅模式降低三维渲染分辨率，界面保持清晰。","Switch detail. Performance scales the 3D scene and keeps the UI sharp.") if rows[i][0]=="quality" else ""
		button(Rect2(p.x,p.y+10+i*58,440,45),rows[i][0],rows[i][1],"",false,true,tip)
	center(p.x+220,p.y+rows.size()*58+42,444,"Godot Engine    ·    godotengine.org/license",14,MUTED)

func study():
	var p=dialog(tr2("学术与法令","Scholarship and decrees"),1096,765)
	var s=game.states[0]
	var laws=Game.Mandates
	for i in 2:
		var x=p.x+i*522
		var value=[s.science,s.culture][i]
		var l=game.level(value)
		crest(Vector2(x+18,p.y+16),18,SIGNS[i+3],TINTS[i+3])
		text_at(x+48,p.y+16,320,[["科技","Science"],["文化","Culture"]][i][lang]+"   "+str(value)+"    "+fmt(inc[3+i]),21,TINTS[3+i])
		for j in 5:
			var y=p.y+56+j*44
			var clr=SEA if l>j else (GOLD if j==l else MUTED)
			if j<4: draw_line(Vector2(x+17,y+10),Vector2(x+17,y+54),clr,1.,true)
			jewel(x+17,y+10,6,clr)
			text_at(x+40,y+10,127,[game.DISC,game.CIV][i][j][lang],18,clr)
			text_at(x+170,y+10,231,STUDY[i][j][lang],15,MUTED)
			text_at(x+405,y+10,70,game.NEED[j],17,clr,2)
		divider(x,p.y+275,485)
		text_at(x,p.y+307,219,[["研究方向","Research focus"],["社会法令","Decree"]][i][lang],22,GOLD,0,true)
		var fee=laws.fee(s,i)
		var delay=s.term[i]-game.turn
		var note=tr2("首次选择免费","First choice free") if not fee else tr2("改选花费 25 金币","Switch for 25 gold")
		if delay>0: note=tr2("还需 %d 回合可改选","Change in %d turns")%delay
		text_at(x+220,p.y+307,262,note,16,MUTED,2)
		for k in 3:
			var r=Rect2(x,p.y+339+k*78,486,70)
			var ok=laws.eligible(game,0,i,k)
			var key="law"+str(i)+str(k)
			var current=s.active[i]==k
			var tone=Color("#215957") if current else Color("#172d3e")
			if r.has_point(mouse) and ok: tone=TEAL
			if pressed==key: tone=tone.darkened(.24)
			plane(r,tone,SEA if current else (GOLD if ok else Color("#3d5159")))
			var y=r.position.y
			crest(Vector2(x+35,y+35),21,laws.ICONS[i][k],TINTS[i+3] if ok or current else MUTED)
			text_at(x+72,y+22,215,laws.NAMES[i][k][lang],19,IVORY if current or ok else MUTED,0,true)
			text_at(x+72,y+48,394,laws.NOTES[i][k][lang],16,IVORY if current else MUTED)
			var msg=tr2("施行中","Active") if current else tr2("选择","Adopt")
			if not current and not ok:
				if l<=k: msg=tr2("需 %d 点","Need %d")%Game.NEED[k]
				elif delay>0: msg=tr2("暂不可选","On hold")
				else: msg=tr2("金币不足","Need gold")
			text_at(x+285,y+22,182,msg,16,SEA if current else (GOLD if ok else MUTED),2)
			hit(r,key,laws.NOTES[i][k][lang]+"\n"+msg,ok)
	center(p.x+508,p.y+604,1006,tr2("里程碑自动生效。每列可选一项，施行六回合后方可更换。","Milestones apply automatically. Choose one per column. Each change binds for six turns."),17,GOLD)

func scoreboard():
	if game.scenario:
		charter_progress()
		return
	var final=overlays=="finish"
	var text=tr2("文明积分","Standings")
	if final:
		text=tr2("海湾的荣光","A golden coast") if game.results[0]==game.results.max() else tr2("新王朝崛起","Another dynasty rises")
	var p=dialog(text,698,543,not final)
	var roster=[]
	for i in game.states.size():
		roster.append([i,game.results[i] if final else game.points(i)])
	roster.sort_custom(func(a,b):return a[1]>b[1])
	for j in roster.size():
		var i=roster[j][0]
		var y=p.y+24+j*61
		var known=final or i==0 or game.states[0].contacts.has(i)
		icon("town",Vector2(p.x+21,y),28,GOLD if i==0 else MUTED)
		text_at(p.x+54,y,262,game.faction(i)[lang] if known else tr2("未接触的文明","Unmet realm"),21)
		if known: text_at(p.x+332,y,165,str(game.states[i].count)+tr2(" 座城市"," city" if game.states[i].count==1 else " cities"),17,MUTED)
		text_at(p.x+485,y,120,roster[j][1],23,GOLD,2)
		rule(p.x,y+30,618)
	center(p.x+309,p.y+278,618,tr2("计分依据为城市、人口、建筑、科技、文化和国库。","Score includes cities, people, buildings, science, culture and treasury."),16,MUTED)
	if final:
		button(Rect2(p.x,p.y+330,240,52),"leave",tr2("返回主菜单","Main menu"))
		button(Rect2(p.x+264,p.y+330,354,52),"continue",tr2("继续自由游玩","Keep playing"),"arrow",true)
	else:
		center(p.x+309,p.y+345,616,tr2("第 60 回合结束时，得分最高的文明获胜。","The highest score at the end of turn 60 wins."),20,IVORY)

func panel():
	match overlays:
		"prefs": preferences()
		"production": production()
		"score","finish": scoreboard()
		"study": study()
		"load":
			var p=dialog(tr2("读取存档","Load game"),508,475)
			button(Rect2(p.x,p.y+13,428,54),"resume",tr2("最近的自动存档","Last autosave"),"load",false,saved)
			button(Rect2(p.x,p.y+89,428,54),"restore",tr2("手动存档","Manual save"),"save",false,manual)
			button(Rect2(p.x,p.y+165,428,54),"chapter_auto",tr2("河口诸城  ·  自动存档","Estuary  ·  Autosave"),"light",false,chapter_saved)
			button(Rect2(p.x,p.y+241,428,54),"chapter_slot",tr2("河口诸城  ·  手动存档","Estuary  ·  Manual save"),"save",false,chapter_manual)
			center(p.x+214,p.y+324,430,tr2("读取后将替换当前进度","Loading replaces the current session"),16,MUTED)
		"help":
			var p=dialog(tr2("航行手册","Field guide"),785,695)
			var lines=[["选择开拓者，按 B 建城。每座城市默认先建粮仓。","Select a settler and press B to found a city. A granary is queued first."],["右键已探索地块跨回合行军，数字标出各回合终点，X 取消。","Right-click a charted tile to travel. Numbers mark turn ends. X cancels."],["用探索队开图。人口达到 2 后可生产开拓者，城间至少相隔 4 格。","Explore with scouts. At 2 population, train settlers. Allow 4 tiles between towns."],["浅海自动登船，上下船消耗 2 移动力。测绘完成后可横渡远洋。","Board or land for 2 movement. Cartography unlocks the open ocean."],["WASD 或拖拽平移，滚轮缩放，Q / E 旋转，R / F 改变角度。","WASD or drag to pan, scroll to zoom. Q / E rotates, R / F tilts."],["Tab 切换队伍，H 回首都，G 切网格，V 显示资源，Enter 结束回合。","Tab cycles parties, H goes home, G toggles grid, V shows resources, Enter ends turn."],["F5 保存，F9 打开读档界面，Esc 打开设置或关闭面板。","F5 saves, F9 loads, Esc opens settings or closes a panel."],["按 L 管理辖地和修路。第 60 回合结算积分后可继续探索。","L manages workers and roads. Scores settle on turn 60. Free play follows."]]
			lines.append(["C 进入市政厅选址与排序。F10 进入或退出观景模式。","C opens the council for planning and queues. F10 toggles scenic mode."])
			if page!="play" or game.saga: lines[7]=["L 管理辖地，M 出使，T 研究，I 议会，F1 远航指南。","L land, M embassies, T research, I congress, F1 guide."]
			if page=="play" and game.fields: lines[0]=["开拓者按 L 勘察，按 B 建城。城市按 L 乡建。工队和市政可并行。","L surveys with a settler. B founds a town. L in town opens rural projects."]
			for i in lines.size():
				jewel(p.x+8,p.y+24+i*51,4)
				text_at(p.x+28,p.y+24+i*51,674,lines[i][lang],18)
			button(Rect2(p.x+202,p.y+485,300,47),"prefs",tr2("返回设置","Settings"))
		"journal":
			var p=dialog(tr2("大事记","Chronicle"),610,640)
			if not game.events.size(): center(p.x+265,p.y+141,480,tr2("首座城市正等待奠基。","Your first city awaits."),21,MUTED)
			for i in mini(10,game.events.size()):
				var e=game.events[i]
				text_at(p.x,p.y+26+i*47,112,tr2("第 %d 回合","Turn %d")%e[0],17,GOLD)
				text_at(p.x+120,p.y+26+i*47,405,message(e),18)
				rule(p.x,p.y+49+i*47,530)

func tooltip():
	if flash_lang==lang and flash_end>time and overlays!="dedication":
		var r=Rect2(size.x*.5-230,86,460,48)
		plane(r,NAVY,GOLD)
		center(r.get_center().x,r.get_center().y,431,flash,18)
		return
	if time-last_motion<.52 or moving: return
	var h=under(mouse)
	var s=h[2]
	if h[1]=="" and page=="play" and hover>=0 and overlays=="": s=field_info(hover)
	if s=="" or h[1]=="panel": return
	var lines=s.split("\n")
	var w=130.
	for l in lines: w=maxf(w,font.get_string_size(l,0,-1,16).x+38.)
	w=minf(w,520.)
	var height=lines.size()*27.+19.
	var p=mouse+Vector2(16,22)
	if p.y+height>size.y-10: p.y=mouse.y-height-13
	p.x=minf(p.x,size.x-w-10.)
	plane(Rect2(p,Vector2(w,height)),SHADE,LINE)
	for j in lines.size(): text_at(p.x+15,p.y+23+27*j,w-30,lines[j],16,IVORY if j else GOLD)

func charter_progress():
	var final=overlays=="finish"
	var title=tr2("河口诸城   ·   通商协定","Estuary   ·   The Compact")
	if final: title=tr2("协定达成   ·   河口繁荣","Compact fulfilled") if game.won() else tr2("协定未能达成","Compact unmet")
	var p=dialog(title,822,606,not final)
	var progress=game.handover_result if game.results.size() else Game.Estuary.progress(game)
	vignette(3,Rect2(p.x,p.y+2,256,296))
	text_at(p.x+285,p.y+21,444,tr2("在第 60 回合末同时达成以下目标","Meet all three goals at the end of turn 60"),21,GOLD,0,true)
	for i in 3:
		var y=p.y+78+i*85
		var goal=Game.Estuary.TARGETS[i]
		var tone=SEA if progress[i]>=goal else GOLD
		crest(Vector2(p.x+308,y+11),19,["route","labor","town"][i],tone)
		text_at(p.x+344,y,248,Game.Estuary.GOALS[i][lang],19)
		text_at(p.x+633,y,101,"%d   /   %d"%[progress[i],goal],19,tone,2)
		bar(p.x+345,y+23,387,float(progress[i])/goal,tone)
	text_at(p.x,p.y+337,741,tr2("用开拓者在四格外建城。按 L 从城心铺路，连通两座城市。","Found a town at least four steps away. Press L to lay a road from one center to the other."),17,IVORY)
	text_at(p.x,p.y+369,741,tr2("在新城按 C 建造两个区域，利用国库加速生产。剧本按协定目标结算。","Press C to build two districts in the new town. Spend gold to finish early. The compact decides victory."),17,MUTED)
	if final:
		button(Rect2(p.x,p.y+405,300,48),"leave",tr2("返回主菜单","Main menu"))
		button(Rect2(p.x+320,p.y+405,420,48),"continue",tr2("继续自由游玩","Keep playing"),"arrow",true)
	else: button(Rect2(p.x+213,p.y+405,312,48),"close",tr2("返回地图","Return to map"),"arrow",true)
