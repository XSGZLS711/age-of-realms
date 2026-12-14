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

func preferences():
	var in_game=page=="play"
	var p=dialog(tr2("游戏设置","Settings"),520,573 if in_game else 456)
	var rows=[["lang",tr2("语言    ·    简体中文","Language    ·    English")],["sound",tr2("音乐与音效    ·    ","Audio    ·    ")+(tr2("开启","On") if audio.enabled else tr2("关闭","Off"))],["screen",tr2("切换全屏","Toggle fullscreen")],["help",tr2("操作指南","Controls")]]
	if in_game:
		rows.append(["load",tr2("读取存档","Load game")])
		rows.append(["leave",tr2("保存并返回主菜单","Save and return to menu")])
	for i in rows.size(): button(Rect2(p.x,p.y+10+i*58,440,45),rows[i][0],rows[i][1])
	center(p.x+220,p.y+rows.size()*58+42,444,"Godot Engine    ·    godotengine.org/license",14,MUTED)

func study():
	var p=dialog(tr2("科技与社会制度","Research and civics"),810,609)
	for i in 2:
		var x=p.x+i*380
		var value=[game.states[0].science,game.states[0].culture][i]
		var l=game.level(value)
		icon(SIGNS[i+3],Vector2(x+13,p.y+19),29,TINTS[3+i])
		text_at(x+43,p.y+20,300,[["科技","Science"],["文化","Culture"]][i][lang]+"   "+str(value)+"    "+fmt(inc[3+i]),21,TINTS[3+i])
		for j in 5:
			var y=p.y+56+j*75
			var clr=SEA if l>j else (GOLD if j==l else MUTED)
			jewel(x+7,y+16,5,clr)
			text_at(x+28,y+16,240,[game.DISC,game.CIV][i][j][lang],19,clr)
			text_at(x+245,y+16,94,game.NEED[j],17,clr,2)
			text_at(x+28,y+44,309,STUDY[i][j][lang],16,MUTED)
	center(p.x+364,p.y+442,702,tr2("各城积累科技与文化，达到门槛后自动获得全境加成。","Cities contribute to both tracks. Each milestone automatically benefits all cities."),17,GOLD)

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
		text_at(p.x+54,y,262,game.FACTIONS[i][lang] if known else tr2("未接触的文明","Unmet realm"),21)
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
	if flash_end>time:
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
