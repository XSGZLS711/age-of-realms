extends "res://ui/registry.gd"

# Keep camera state out of the simulation. The camera circles the actual
# district node, so hills, other cities and the chosen time of day survive.
const DEDICATIONS=[
	["一渠引泉，十里成田。","One stream feeds a thousand fields."],
	["风替远行者，把故乡的歌带回长廊。","The wind brings a traveller's song home."],
	["把星辰的行迹，写进城中的藏书。","The paths of the stars fill our shelves."],
	["万里潮汐，同过一门。","A single gate welcomes a thousand tides."],
	["第一声钟响，百工开门。","At the first bell, every workshop opens."],
	["长夜最深处，温室正逢春。","Inside the glass, the longest night is spring."]]
const FLIGHT_TIME=7.5
var flight_pose={}
var flight_t=0.
var flight_new=false
var flight_city
var flight_output=[]
var flight_anchor=Vector3.ZERO
var flight_yaw=.0

func visit_work(k,built_now):
	if not k in Wonders.IDS or not flight_pose.is_empty(): return false
	var c=Wonders.winner(game,k)
	if c.is_empty() or c.owner!=0: return false
	var cell=c.areas[k]
	if not game.visible[0][cell] or not stage.models.wards.has(cell): return false
	flight_pose={"target":stage.target,"yaw":stage.yaw,"zoom":stage.zoom,"tilt":stage.tilt,"grid":stage.grid}
	flight_new=built_now
	flight_city=c
	flight_output=Districts.output(game,c,k,cell)
	flight_anchor=stage.models.wards[cell][0].position
	var radial=flight_anchor-stage.land.anchor(c.p)
	flight_yaw=atan2(radial.x,radial.z)
	monument=k
	flight_t=0.
	if stage.grid: stage.toggle_grid()
	show_panel("dedication")
	pilot_flight(0.)
	stage.focus=stage.target
	stage.rot=stage.yaw
	stage.update_cam(1.)
	audio.chime(k-19)
	return true

func leave_flight(land_here=false):
	if flight_pose.is_empty(): return
	if stage.grid!=flight_pose.grid: stage.toggle_grid()
	stage.yaw=flight_pose.yaw
	stage.tilt=flight_pose.tilt
	stage.target=flight_pose.target
	stage.zoom=flight_pose.zoom
	if land_here:
		stage.target=flight_anchor
		stage.zoom=5.2
	if not land_here:
		stage.focus=stage.target
		stage.rot=stage.yaw
		stage.update_cam(1.)
	flight_pose.clear()
	show_panel("" if flight_new or land_here else "wonders")
	flight_city=null

func pilot_flight(dt):
	flight_t+=dt
	if flight_t>=FLIGHT_TIME:
		leave_flight()
		return
	var fraction=flight_t/FLIGHT_TIME
	var sweep=smoothstep(0.,1.,fraction)
	stage.yaw=flight_yaw+lerpf(-.82,.93,sweep)
	stage.tilt=lerpf(53.,33.,smoothstep(0.,.63,fraction))+7.*smoothstep(.76,1.,fraction)
	stage.zoom=lerpf(5.4,2.84,smoothstep(0.,.54,fraction))+.42*smoothstep(.79,1.,fraction)
	stage.target=flight_anchor+Vector3.UP*(.29+.10*sweep)

func dedication():
	var x=size.x*.5
	var y=size.y
	var age=flight_t/FLIGHT_TIME
	var idx=monument-19
	var tint=TINTS[Wonders.AXIS[idx]]
	draw_rect(Rect2(0,0,size.x,81),NAVY)
	rule(0,80,size.x,GOLD)
	rose(Vector2(47,40),49)
	text_at(90,40,334,place(flight_city),25,IVORY,0,true)
	center(x,40,610,tr2("世 界 奇 观    ·    落 成","W O R L D   W O N D E R   /   C O M P L E T E") if flight_new else tr2("世 界 奇 观    ·    巡 礼","W O R L D   W O N D E R   /   V I S I T"),21,GOLD,true)
	button(Rect2(size.x-211,21,180,40),"end_flight",tr2("跳过   Esc","Skip   Esc") if flight_new else tr2("返回图鉴   Esc","Return   Esc"),"close",false,true,tr2("恢复原来的视角","Restore previous view"),17)
	relief(Rect2(0,y-321,size.x,151),Color("#071522f0"))
	draw_rect(Rect2(0,y-170,size.x,170),Color("#071522f0"))
	divider(x-277,y-166,554)
	crest(Vector2(x,y-166),26,Wonders.SIGNS[idx],tint)
	center(x,y-108,684,Game.LABELS[monument][lang],39,IVORY,true)
	center(x,y-62,677,DEDICATIONS[idx][lang],21,GOLD,true)
	text_at(42,y-109,255,tr2("此处每回合产出","Site output per turn"),16,MUTED)
	var col=58
	for i in 5:
		if flight_output[i]<=0: continue
		icon(SIGNS[i],Vector2(col,y-68),30,TINTS[i])
		text_at(col+22,y-68,60,fmt(flight_output[i]),22,TINTS[i])
		col+=104
	button(Rect2(size.x-221,y-110,184,53),"stay_flight",tr2("驻足此地","Stay here"),"map",true,true,tr2("结束环视，保留此地视角","Finish the tour here"))
	rule(0,y-6,size.x,LINE)
	draw_rect(Rect2(0,y-7,size.x*age,3),GOLD)
	var alpha=1.-smoothstep(0.,.42,flight_t)
	if alpha>.001: draw_rect(Rect2(Vector2.ZERO,size),Color("#061523",alpha))
