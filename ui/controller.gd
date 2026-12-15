extends "res://ui/court.gd"
var legacy_match=false
var pan_active=false
var fresh_seed=false
var progress=0.
var autosave="user://auto.save"
var manualsave="user://campaign.save"
var primary_auto="user://auto.save"
var primary_manual="user://campaign.save"
var chapter_auto="user://estuary_auto.save"
var chapter_slot="user://estuary.save"
var landscape=false

func _ready():
	prepare()
	if testing:
		primary_auto="user://test_auto.save"
		primary_manual="user://test_manual.save"
		chapter_auto="user://test_estuary_auto.save"
		chapter_slot="user://test_estuary_manual.save"
	update_files()
	queue_redraw()

func update_files():
	var normal=Game.slot_time(primary_auto)
	var chapter=Game.slot_time(chapter_auto)
	saved=normal>=0
	manual=Game.slot_time(primary_manual)>=0
	chapter_saved=chapter>=0
	chapter_manual=Game.slot_time(chapter_slot)>=0
	chapter_latest=chapter_saved and chapter>=normal

func _draw():
	hits.clear()
	if landscape and page=="play": return
	match page:
		"menu": menu()
		"setup": new_world()
		"play":
			if overlays not in ["dedication","routes"]: hud()
		"loading":
			cover()
			var pos=size*Vector2(.235,.5)
			rose(pos-Vector2(0,60),92)
			center(pos.x,pos.y+42,468,tr2("绘制山川与洋流","Charting mountains and seas"),31,IVORY,true)
			divider(pos.x-160,pos.y+91,320)
			bar(pos.x-160,pos.y+123,320,progress,SEA)
			var step=tr2("勘定疆界","Surveying") if progress<.08 else (tr2("雕刻地貌","Sculpting terrain") if progress<.44 else (tr2("描绘海岸","Mapping coasts") if progress<.81 else tr2("栽种植被","Planting forests")))
			center(pos.x,pos.y+157,380,step+"    "+str(roundi(progress*100.))+"%",17,MUTED)
	if overlays=="routes": charter_panel()
	elif overlays!="": panel()
	tooltip()
	if curtain>0.: draw_rect(Rect2(Vector2.ZERO,size),Color(.02,.052,.083,curtain))

func _process(dt):
	time+=dt
	curtain=maxf(0.,curtain-dt*2.5)
	mouse=get_local_mouse_position()
	if page=="play":
		if overlays=="":
			var d=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
			d+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
			if d.length_squared()>0: stage.pan(d*stage.zoom*dt*.85)
			stage.tilt=clampf(stage.tilt+(int(Input.is_key_pressed(KEY_R))-int(Input.is_key_pressed(KEY_F)))*dt*40.,32.,78.)
			hover=stage.pick(mouse) if under(mouse)[1]=="" and not dragging else -1
		if overlays=="dedication": pilot_flight(dt)
		stage.update_cam(dt)
		audio.listen(game,stage,dt)
	var h=under(mouse)
	fade_buttons(dt,h[1] if h[3] else "")
	mouse_default_cursor_shape=CURSOR_POINTING_HAND if h[3] and not h[1] in ["panel","info"] else CURSOR_ARROW
	queue_redraw()

func choose(id,travel=true):
	scouting.clear()
	var ob=game.units.get(id,game.cities.get(id,{}))
	if ob.is_empty() or ob.owner!=0: return
	if studio: studio.park()
	managing=false
	blueprint=-1
	preview_target=-1
	selected=id
	tile=ob.p
	trails=game.range_of(id)
	if travel: stage.look(tile)
	last_motion=time

func cycle(ready=false):
	var list=[]
	for u in game.units.values():
		if u.owner==0 and (not ready or (u.ap>0 and not u.wait and u.route.is_empty())): list.append(u.id)
	if list.size(): choose(list[(list.find(selected)+1)%list.size()])
	else: toast(tr2("没有可行动的队伍","No available parties"))

func save_slot(path):
	if not game.save_game(path):
		toast(tr2("未能写入存档","Save failed"))
		return false
	update_files()
	return true

func loading_status(value):
	progress=clampf(value,0.,1.)

func begin(path="",chapter=false):
	var next=Game.new()
	var recovered=false
	if not path.is_empty():
		if not next.restore(path):
			if not next.restore(path+".bak"):
				toast(tr2("无法读取该存档","Could not open this save"))
				return
			recovered=true
	blueprint=-1
	show_panel("")
	progress=0.
	page="loading"
	audio.quiet()
	await get_tree().process_frame
	await get_tree().process_frame
	if stage!=null:
		stage.free()
		stage=null
	if chapter:
		if not await Game.Estuary.begin(next,loading_status):
			page="menu"
			audio.music("harbor")
			toast(tr2("剧本生成失败","Could not assemble scenario"))
			return
	elif path=="":
		next.start({"saga":not legacy_match,"limit":(180 if format_id==1 else 120),"scores_only":format_id==2,"nation":nation,"seed":int(seed_text),"width":[60,72][options[1]],"height":[40,48][options[1]],"style":options[0],"climate":options[3],"wealth":options[4],"players":options[2]+2})
	game=next
	resources=false
	show_yields=false
	survey_tiles.clear()
	ledger_rows.clear()
	ledger_page=0
	ledger_sort=0
	guest=-1
	works_page=0
	edict_choice=game.states[0].proposal
	track_id=0
	tree_columns=5
	tree_x=0.
	autosave=chapter_auto if game.scenario else primary_auto
	manualsave=chapter_slot if game.scenario else primary_manual
	stage=Stage.new()
	get_parent().add_child(stage)
	stage.visible=false
	await stage.build(game,loading_status)
	stage.set_performance(fast_picture)
	loading_status(1.)
	await get_tree().process_frame
	stage.visible=true
	selected=-1
	hover=-1
	managing=false
	blueprint=-1
	landscape=false
	tile=-1
	page="play"
	curtain=1.
	audio.music("windward" if game.windward else "voyage")
	if game.cities.size() and game.states[0].count:
		for c in game.cities.values():
			if c.owner==0:
				choose(c.id)
				break
	else: choose(1)
	if game.scenario:
		stage.zoom=6.1
		stage.yaw=.37
		stage.tilt=42.
		stage.look(tile,true)
	refresh_view()
	if path=="": save_slot(autosave)
	if recovered: toast(tr2("已恢复上一次备份","Restored previous backup"))
	if game.results.size() and not game.continued: show_panel("finish")

func end_turn():
	if game.states.size()>=5:
		moving=true
		toast(tr2("各国正在行动…","Resolving rival turns…"))
		await get_tree().process_frame
		await get_tree().process_frame
		moving=false
	if not game.advance(): return
	flash_end=0.
	refresh_view()
	if game.units.has(selected):
		tile=game.units[selected].p
		if game.last_runs.has(selected): stage.look(tile)
	for id in game.last_runs:
		var steps=game.last_runs[id]
		if stage.models.party_nodes.has(id): stage.models.march(id,steps)
	if game.last_runs.size():
		moving=true
		await get_tree().create_timer(.21*longest_run()).timeout
		moving=false
	save_slot(autosave)
	if game.results.size() and not game.continued:
		show_panel("finish")
		audio.cue("win" if game.won() else "loss")
		return
	var sound="turn"
	var completed=-1
	for entry in game.events:
		if entry[0]!=game.turn-1: break
		if entry[1]=="outbuilt": toast(message(entry))
		if entry[1]=="wonder" and entry[3]==0: completed=entry[2]
	if completed>=0 and visit_work(completed,true): return
	for e in game.events:
		if e[0]!=game.turn-1: break
		if e[1] in ["field","mastery"]:
			field_ping(e[3],message(e))
			sound="city"
		if e[1]=="build": sound="city"
		if e[1]=="returned": sound="inbound"
		if e[1] in ["tech","civic"]: sound="learn"
	if game.windward and game.states[0].delivery.get("turn",0)==game.turn-1:
		var d=game.states[0].delivery
		sound="inbound"
		toast((tr2("商队返乡   ·   全程合计  ","Home   ·   Trip total  ") if game.passage else tr2("商队返乡   ·   ","Caravan home   ·   "))+manifest_text(d.gain))
	audio.cue(sound)

func longest_run():
	var n=1
	for path in game.last_runs.values(): n=maxi(n,path.size()-1)
	return n

func go(i):
	if not game.units.has(selected) or i==tile: return
	var route=game.move(0,selected,i) if trails.has(i) else game.order_route(0,selected,i)
	if route.is_empty():
		toast(tr2("请选择已探索且可达的地块，远洋需要测绘","Choose a charted route. Oceans require Cartography."))
		return
	tile=game.units[selected].p
	if route.size()==1:
		toast(tr2("路线已保存，下一回合启程","Order saved for the next turn"))
		refresh_view()
		return
	moving=true
	audio.cue("walk")
	stage.look(tile)
	stage.land.reveal(game)
	await stage.models.march(selected,route).finished
	refresh_view()
	moving=false

func locate(k):
	var c=game.cities[selected]
	candidates.clear()
	var best=-999
	for pos in Districts.sites(game,c,k):
		var delta=Districts.preview(game,c,k,pos)
		candidates[pos]=delta
		var score=delta.delta[Districts.axis(k)]*12
		for v in delta.delta: score+=v
		if score>best:
			best=score
			parcel=pos
	if candidates.is_empty(): return
	blueprint=k
	managing=true
	stage.look(c.p)
	stage.zoom=9.3
	stage.pan(Vector2(1.58,0.))
	show_panel("")

func stop_planning():
	if studio: studio.park()
	blueprint=-1
	managing=false
	candidates.clear()
	if game.cities.has(selected): stage.look(game.cities[selected].p)

func order(key):
	if moving or page=="loading": return
	if overlays=="routes":
		last_motion=time
		charter_action(key)
		return
	if page=="play" and overlays=="" and game.windward:
		if key=="trade":
			route_lens()
			return
		if key.begins_with("marketPin"):
			route_lens(int(key.substr(9)))
			return
	if overlays=="dedication":
		if key=="stay_flight":
			var town=flight_city.id
			leave_flight(true)
			choose(town,false)
		elif key=="end_flight": leave_flight()
		return
	last_motion=time
	if key!="seed": editing=false
	if key.begins_with("people"):
		nation=int(key.substr(6))
		return
	if key.begins_with("format"):
		format_id=int(key.right(1))
		return
	if page=="play":
		if key=="cities" and not managing:
			ledger_page=0
			census()
			if ledger_rows.is_empty(): toast(tr2("建城后可查看城市总览","Found a city first"))
			else: show_panel("cities")
			return
		if overlays=="cities" and key.begins_with("town"):
			if key in ["townNext","townPrev"]:
				ledger_page=clampi(ledger_page+(1 if key=="townNext" else -1),0,maxi(0,(ledger_rows.size()-1)/5))
			elif key.begins_with("townSort"):
				ledger_sort=int(key.right(1))
				ledger_page=0
				census()
			else:
				var id=int(key.substr(9 if key.begins_with("townFocus") else 8))
				if not game.cities.has(id) or game.cities[id].owner!=0: return
				if key.begins_with("townFocus"):
					game.focus(0,id)
					refresh_view()
					census()
					for j in ledger_rows.size():
						if ledger_rows[j].id==id: ledger_page=j/5
				else:
					choose(id)
					works_page=0
					show_panel("production" if key.begins_with("townWork") else "")
			return
	if page=="play" and game.saga:
		if key=="gallery" or key=="museum":
			museum_from_city=key=="gallery"
			if museum_from_city and game.cities.has(selected):
				var c=game.cities[selected]
				for k in Wonders.IDS:
					if c.areas.has(k) or Game.Districts.sites(game,c,k).size():
						monument=k
						break
			show_panel("wonders")
			return
		if key.begins_with("exhibit"):
			monument=int(key.substr(7))
			if studio: studio.show_work(monument)
			return
		if key=="spin":
			if studio: studio.spinning=not studio.spinning
			return
		if key=="wonder_back":
			show_panel("production" if museum_from_city else "")
			return
		if key=="wonder_tour":
			visit_work(monument,false)
			return
		if key=="wonder_focus":
			var holder=Wonders.winner(game,monument)
			if not holder.is_empty() and game.memory[0].area[holder.areas[monument]]==monument:
				show_panel("")
				if holder.owner==0: choose(holder.id,false)
				stage.look(holder.areas[monument])
				stage.zoom=4.6
			return
		if key=="wonder_tech":
			var req=Wonders.NEED[monument-19]
			if req[0]>=0 and Game.Paths.set_route(game.states[0],req[0],req[1]):
				audio.cue("learn")
				toast(tr2("已规划研究路线","Research route planned"))
			return
		if key.begins_with("paths"):
			open_tree(int(key.right(1)))
			return
		if key.begins_with("works"):
			works_page=int(key.right(1))
			return
		if key.begins_with("guest"):
			guest=int(key.right(1))
			return
		if key.begins_with("goods"):
			cargo_id=int(key.right(1))
			return
		if key.begins_with("node"):
			if Game.Paths.set_route(game.states[0],track_id,int(key.substr(4))):
				audio.cue("learn")
			return
		if key.begins_with("accord") or key=="declare":
			var act=4 if key=="declare" else int(key.right(1))
			if act==4 and key!="declare":
				show_panel("war")
				return
			if Game.Congress.act(game,0,guest,act,cargo_id):
				refresh_view()
				if key=="declare": show_panel("foreign")
				audio.cue("turn")
			return
		if key.begins_with("edict"):
			edict_choice=int(key.right(1))
			return
		if key.begins_with("vote"):
			var amount=[10,50,game.states[0].voice][int(key.right(1))]
			if Game.Congress.bid(game,0,edict_choice,amount): audio.cue("turn")
			return
		match key:
			"creed":
				var religion=game.states[0].religion
				var ok=Game.Congress.mission(game,0,0) if religion else Game.Crown.found_creed(game,0)
				if ok:
					refresh_view()
					audio.cue("learn")
				return
			"foreign": open_foreign(guest)
			"chamber","guide": show_panel(key)
			"west","east": scroll_tree(-1 if key=="west" else 1)
			"more","less": set_columns(tree_columns+(-1 if key=="more" else 1),tree_box.size.x*.5)
			"promote":
				if Game.Encounters.promote(game,0,selected):
					refresh_view()
					audio.cue("city")
			"strike":
				show_panel("")
				moving=true
				audio.cue("turn")
				await stage.models.encounter(selected,battle_cell).finished
				if Game.Encounters.strike(game,0,selected,battle_cell):
					refresh_view()
				moving=false
				return
	if key.begins_with("law"):
		var track=int(key.substr(3,1))
		var k=int(key.right(1))
		if game.Mandates.pass_law(game,0,track,k):
			refresh_view()
			audio.cue("learn")
		return
	if key=="survey_city":
		if scouting.is_empty(): inspect_ring()
		else: scouting.clear()
		return
	if key.begins_with("survey_at") and not scouting.is_empty():
		var i=int(key.substr(9))
		if scouting.has(i): survey_target=i
		return
	if key=="settle_here" and scouting.has(survey_target):
		var location=survey_target
		scouting.clear()
		if location==tile: order("found")
		else: go(location)
		return
	if key in ["resources","yields","turn","wait","found","halt"]: scouting.clear()
	if key.begins_with("rural") and managing:
		var k=int(key.substr(5))
		if Field.start(game,0,selected,parcel,k):
			refresh_view()
			audio.cue("city")
			field_ping(parcel,Field.NAMES[k][lang]+tr2(" 开工"," started"))
		return
	if key in ["stop_crew","locate_crew","crew_mode"] and managing and game.cities.has(selected):
		var c=game.cities[selected]
		if key=="locate_crew" and c.crew.size():
			parcel=c.crew.p
			stage.look(parcel)
			stage.zoom=7.0
		elif key=="stop_crew" and Field.stop(game,0,selected):
			refresh_view()
			toast(tr2("已撤工，未用款项已返还","Work stopped. Unused gold returned."))
		elif key=="crew_mode" and Field.mode(game,0,selected):
			refresh_view()
			audio.cue("learn")
			field_ping(c.p,Field.MODES[c.use_mode][lang])
		return
	if key.begins_with("district"):
		locate(int(key.substr(8)))
		return
	if key in ["reserve","abort"]:
		if key=="reserve":
			if not game.plan_area(0,selected,blueprint,parcel): return
			audio.cue("city")
			refresh_view()
		var return_book=key=="abort" and blueprint in Wonders.IDS
		stop_planning()
		show_panel("wonders" if return_book else "production")
		return
	if key.begins_with("up") or key.begins_with("down"):
		game.reorder(0,selected,int(key.right(1)),-1 if key.begins_with("up") else 1)
		return
	if blueprint>=7 and key in ["turn","land","production","home","next","pending"]: stop_planning()
	if key.begins_with("plot") and managing:
		parcel=int(key.substr(4))
		return
	if key.begins_with("obj"):
		var id=int(key.substr(3))
		var ob=game.units.get(id,game.cities.get(id,{}))
		if not ob.is_empty() and ob.owner!=0 and game.saga:
			contact_at(ob.p)
			return
		choose(id)
		return
	if key.begins_with("opt") or key.begins_with("prev"):
		var i=int(key.right(1))
		options[i]=posmod(options[i]+(1 if key.begins_with("opt") else -1),[5,2,7,3,3][i])
		return
	if key.begins_with("add"):
		game.plan(0,selected,int(key.substr(3)))
		refresh_view()
		return
	if key.begins_with("remove"):
		game.cancel(0,selected,int(key.right(1)))
		refresh_view()
		return
	match key:
		"lang": lang=1-lang
		"new":
			page="setup"
			curtain=.35
		"prefs","journal","production","load","help","score","study": show_panel(key)
		"close": show_panel("")
		"quit": get_tree().quit()
		"back": page="menu"
		"seed":
			editing=true
			fresh_seed=true
		"roll": seed_text=str(randi_range(1000,999999999))
		"start":
			if not seed_text.is_empty(): begin()
		"scenario": begin("",true)
		"latest": begin(chapter_auto if chapter_latest else primary_auto)
		"resume": begin(primary_auto)
		"restore": begin(primary_manual)
		"chapter_auto": begin(chapter_auto)
		"chapter_slot": begin(chapter_slot)
		"save":
			if save_slot(manualsave): toast(tr2("已手动存档","Game saved"))
		"sound": audio.toggle()
		"quality":
			fast_picture=not fast_picture
			if stage: stage.set_performance(fast_picture)
		"screen":
			var w=get_window()
			w.mode=Window.MODE_WINDOWED if w.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
		"leave":
			if not save_slot(autosave): return
			stage.free()
			stage=null
			game=null
			overlays=""
			page="menu"
			curtain=.45
			audio.music("harbor")
		"continue":
			if game.states[0].fallen: return
			game.continued=true
			game.resume_orders()
			refresh_view()
			if game.units.has(selected): tile=game.units[selected].p
			show_panel("")
			save_slot(autosave)
		"turn": end_turn()
		"dusk": stage.twilight()
		"grid": stage.toggle_grid()
		"resources","yields":
			if managing: return
			if key=="resources":
				resources=not resources
				show_yields=false
			else:
				resources=false
				show_yields=not show_yields
			survey()
		"rush":
			if game.buy(0,selected):
				audio.cue("city")
				refresh_view()
			else: toast(tr2("请检查国库和部署空间","Check gold and deployment space"))
		"land":
			if game.cities.has(selected):
				managing=not managing
				if managing:
					flash_end=0.
					var town=game.cities[selected]
					var worked=game.workforce(town)
					parcel=worked[0] if worked.size() else town.p
					if town.crew.size(): parcel=town.crew.p
					stage.look(town.p)
					stage.zoom=clampf(stage.zoom,9.4,12.) if game.fields else clampf(stage.zoom,10.8,13.)
					if game.fields: stage.pan(Vector2(1.,0.))
		"pave","claim","lock":
			if not managing or not game.cities.has(selected): return
			var ok=false
			match key:
				"pave": ok=Land.pave(game,0,selected,parcel)
				"claim": ok=Land.annex(game,0,selected,parcel)
				"lock": ok=Land.assign(game,0,selected,parcel)
			if ok:
				refresh_view()
				if key!="lock": audio.cue("city")
			else: toast(tr2("请检查地块条件、市民和金币","Check the plot, workers and treasury"))
		"rotate": stage.yaw+=PI/3.
		"home":
			for c in game.cities.values():
				if c.owner==0:
					choose(c.id)
					return
			choose(1)
		"next": cycle()
		"pending": cycle(true)
		"found":
			var c=game.found(0,selected)
			if c>=0:
				choose(c)
				refresh_view()
				if game.fields: toast(tr2("按 L 规划乡建，工队可与市政项目同时施工","Press L to plan a rural site alongside city production."))
				audio.cue("city")
			else: toast(tr2("需要开拓者、移动力与合适的建城位置","An active settler and a valid site are required"))
		"focus":
			game.focus(0,selected)
			refresh_view()
		"halt":
			if game.halt(0,selected):
				refresh_view()
				toast(tr2("已取消路线","Route cancelled"))
		"wait":
			if game.units.has(selected):
				game.halt(0,selected)
				game.units[selected].wait=true
				cycle(true)
		"scout":
			var best=-1
			var max_score=-1.
			for j in trails:
				if j==tile: continue
				var score=game.a.distance(j,tile)*.3
				for p in game.a.radius(j,5):
					if not game.seen[0][p]: score+=1.
				if score>max_score:
					max_score=score
					best=j
			if best>=0: go(best)
		"jump":
			var rel=(mouse-mini.position)/mini.size
			var a=game.a
			stage.look(clampi(int(rel.y*a.h),0,a.h-1)*a.w+clampi(int(rel.x*a.w),0,a.w-1))

func key_input(e):
	if overlays=="routes":
		if e.keycode in [KEY_ESCAPE,KEY_J]: leave_routes()
		elif charters.size()>1 and e.keycode in [KEY_LEFT,KEY_RIGHT]: charter_action("destBack" if e.keycode==KEY_LEFT else "destNext")
		return
	if overlays=="dedication":
		if e.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: leave_flight()
		return
	if e.keycode==KEY_F10 and page=="play" and overlays=="":
		landscape=not landscape
		hits.clear()
		return
	if landscape:
		if e.keycode==KEY_ESCAPE: landscape=false
		elif e.keycode==KEY_N: stage.twilight()
		elif e.keycode==KEY_Q: stage.yaw-=PI/3.
		elif e.keycode==KEY_E: stage.yaw+=PI/3.
		return
	if e.keycode==KEY_ESCAPE:
		if overlays=="finish": return
		if overlays=="wonders":
			order("wonder_back")
			return
		if overlays!="": show_panel("")
		elif blueprint>=7 and page=="play": order("abort")
		elif not scouting.is_empty() and page=="play": scouting.clear()
		elif managing and page=="play": managing=false
		elif editing: editing=false
		elif page=="setup": order("back")
		elif page=="play": show_panel("prefs")
		return
	if overlays=="cities" and e.keycode==KEY_U:
		show_panel("")
		return
	if overlays!="": return
	if editing and page=="setup":
		if e.keycode==KEY_BACKSPACE:
			seed_text=seed_text.left(-1)
			fresh_seed=false
		elif e.keycode==KEY_ENTER: editing=false
		elif e.unicode>=48 and e.unicode<=57:
			if fresh_seed: seed_text=""
			fresh_seed=false
			if seed_text.length()<9: seed_text+=String.chr(e.unicode)
		return
	if page!="play": return
	match e.keycode:
		KEY_ENTER,KEY_KP_ENTER: order("turn")
		KEY_TAB: order("next")
		KEY_L: order("survey_city" if game.fields and game.units.has(selected) and game.units[selected].k==5 else "land")
		KEY_C:
			if game.cities.has(selected): order("production")
		KEY_B: order("found")
		KEY_X: order("halt")
		KEY_N: order("dusk")
		KEY_G: order("grid")
		KEY_V: order("resources")
		KEY_Y: order("yields")
		KEY_U: order("cities")
		KEY_J:
			if game.windward: order("trade")
		KEY_H: order("home")
		KEY_Q: stage.yaw-=PI/3.
		KEY_E: stage.yaw+=PI/3.
		KEY_O:
			if Wonders.enabled(game) and not managing: order("gallery" if game.cities.has(selected) else "museum")
		KEY_M:
			if game.saga: order("foreign")
		KEY_T:
			if game.saga: order("paths0")
		KEY_I:
			if game.saga: order("chamber")
		KEY_F1: order("guide" if game.saga else "help")
		KEY_F5: order("save")
		KEY_F9: order("load")
		KEY_SPACE: order("wait")

func contact_at(i):
	var target=Game.Encounters.rival(game,0,i)
	if target.is_empty(): return false
	var check=Game.Encounters.preview(game,0,selected,i)
	if not check.is_empty():
		battle_cell=i
		show_panel("contest")
	elif Game.Congress.pair(game,0,target.owner).war:
		toast(tr2("需相邻且有行动力。争夺城市请使用特色编队。","Move adjacent with actions left. Only cohorts can take cities."))
	else: open_foreign(target.owner)
	return true

func tap_map(p,move_click):
	if landscape: return
	var i=stage.pick(p)
	if i<0: return
	if managing:
		if game.a.distance(game.cities[selected].p,i)<=5: parcel=i
		else: toast(tr2("请点选城心五格内的地块","Choose a tile within five steps of town"))
		last_motion=time
		return
	if not scouting.is_empty():
		if not move_click:
			if scouting.has(i): survey_target=i
			else: toast(tr2("请选择有产出数字的城址，或按 L 返回","Select a marked site or press L to return"))
			return
		scouting.clear()
	if game.saga and contact_at(i): return
	if move_click:
		go(i)
		return
	if game.visible[0][i]:
		var u=game.at(i,game.units)
		var c=game.at(i,game.cities)
		if not u.is_empty() and u.owner==0 and (selected!=u.id or c.is_empty()):
			choose(u.id)
			return
		if not c.is_empty() and c.owner==0:
			choose(c.id)
			return
	if trails.has(i) and i!=tile:
		go(i)
		return
	var owned=game.memory[0].town[i]
	if owned and game.cities[owned].owner==0 and game.memory[0].area[i]:
		choose(owned)
		order("production")
		return
	trails.clear()
	scouting.clear()
	tile=i
	selected=-1

func _input(e):
	if moving or page=="loading": return
	if tree_event(e): return
	if e is InputEventKey and e.pressed and not e.echo:
		key_input(e)
		return
	if e is InputEventMagnifyGesture and page=="play" and overlays=="":
		stage.zoom_at(e.position,1./e.factor)
	if e is InputEventPanGesture and page=="play" and overlays=="":
		stage.pan(e.delta*stage.zoom*.026)
	if e is InputEventMouseMotion:
		last_motion=time
		if pan_active and (dragging or press_point.distance_to(e.position)>5.):
			dragging=true
			stage.pan(-e.relative*stage.cam.size/size.y)
	if not e is InputEventMouseButton: return
	mouse=e.position
	var key=under(mouse)
	var board=page=="play" and overlays=="" and key[1]==""
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if board and e.pressed: stage.zoom_at(e.position,.88 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.13)
		return
	if e.pressed:
		press_point=mouse
		pressed=key[1] if key[3] else ""
		pan_active=board
		dragging=false
	else:
		pan_active=false
		var old=pressed
		pressed=""
		if dragging:
			dragging=false
			return
		if key[3] and old==key[1] and key[1] not in ["info","panel"] and e.button_index==MOUSE_BUTTON_LEFT:
			audio.cue("tap")
			order(key[1])
		elif board and old=="" and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			tap_map(mouse,e.button_index==MOUSE_BUTTON_RIGHT)
