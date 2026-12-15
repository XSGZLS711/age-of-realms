extends Control
const NAVY=Color("#0c1c2cf7")
const SHADE=Color("#0a1522e9")
const TEAL=Color("#165365")
const LINE=Color("#957947")
const GOLD=Color("#e3bf7c")
const IVORY=Color("#fff3d8")
const MUTED=Color("#acbbc4")
const SEA=Color("#82dbcd")
const ROSE=preload("res://assets/icons/rose.svg")
var thrones=[]
const Book=preload("res://core/lineages.gd")
var nation=0
var format_id=0
const ART=preload("res://assets/art/dawn.png")
const PAPER=preload("res://assets/art/swatch.png")
const MINIATURES=preload("res://assets/art/estuary.png")
const TINTS=[Color("#b2d37c"),Color("#eda772"),Color("#ffce6c"),Color("#71cfe3"),Color("#c8a4e4")]
const SIGNS=["food","work","gold","tech","civic"]
var icons={}
var font=SystemFont.new()
var title_font=SystemFont.new()
var hits=[]
var mouse=Vector2(-1,-1)
var pressed=""
var highlights={}

func fade_buttons(dt,key):
	for old in highlights.keys():
		if old==key: continue
		highlights[old]-=dt*6.5
		if highlights[old]<=0.: highlights.erase(old)
	if key!="": highlights[key]=minf(1.,highlights.get(key,0.)+dt*10.)

var time=0.
var last_motion=0.
var lang=0
var overlays=""
var page="menu"
var seed_text="8135"
var options=[1,0,2,1,1]
var editing=false
var flash=""
var flash_end=0.
var flash_lang=0
var saved=false
var manual=false
var chapter_saved=false
var chapter_manual=false
var chapter_latest=false
var audio=preload("res://ui/music.gd").new()
var mini=Rect2()
var curtain=0.
var layer_time=0.
var testing=false
var clipped_labels={}

func prepare():
	for i in 8: thrones.append(load("res://assets/art/envoy%d.webp"%i))
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if DisplayServer.get_name()!="headless":
		font.font_names=PackedStringArray(["PingFang SC","Microsoft YaHei UI","Noto Sans CJK SC","Arial"])
		title_font.font_names=PackedStringArray(["Songti SC","STSong","SimSun","Noto Serif CJK SC","Georgia","Times New Roman"])
	for key in ["raise","lower","mill","sky","light","kiln","theater","copper","amber","fish","food","work","gold","tech","civic","flag","town","eye","map","trophy","gates","book","save","load","arrow","grid","list","dice","close","labor","lock","route","sail","claim"]:
		icons[key]=load("res://assets/icons/"+key+".svg")
	add_child(audio)
	audio.music("harbor")

func tr2(cn,en):
	return cn if lang==0 else en

func text_at(x,y,w,content,pt=18,tint=IVORY,align=0,serif=false):
	var face=title_font if serif else font
	var s=str(content)
	var px=int(pt)
	while px>12 and face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w-1: px-=1
	# Record any overflow even when the minimum readable font has been reached.
	if testing and px==12 and face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
		var key="%s / %s / %s / %s"%[page,overlays,lang,s]
		if not clipped_labels.has(key):
			clipped_labels[key]=w
			print("LABEL OVERFLOW ",key," width ",w)
	var baseline=y+(face.get_ascent(px)-face.get_descent(px))*.5
	draw_string(face,Vector2(roundf(x),roundf(baseline)),s,align,w,px,tint)

func center(x,y,w,s,pt=18,tint=IVORY,serif=false):
	text_at(x-w*.5,y,w,s,pt,tint,HORIZONTAL_ALIGNMENT_CENTER,serif)

func icon(key,p,s=24,colour=GOLD):
	if key=="": return
	draw_texture_rect(icons[key],Rect2(p-Vector2.ONE*s*.5,Vector2.ONE*s),false,colour)

func rose(p,s):
	draw_texture_rect(ROSE,Rect2(p-Vector2.ONE*s*.5,Vector2.ONE*s),false)

func rule(x,y,w,color=LINE):
	draw_line(Vector2(x,y),Vector2(x+w,y),color,1.,true)

func jewel(x,y,r,col=GOLD):
	draw_colored_polygon(PackedVector2Array([Vector2(x-r,y),Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r)]),col)

func divider(x,y,w):
	rule(x,y,w*.5-12)
	rule(x+w*.5+12,y,w*.5-12)
	jewel(x+w*.5,y,5)
	jewel(x,y,2.4)
	jewel(x+w,y,2.4)

func plane(r:Rect2,color,border=LINE,decor=false):
	var cut=8. if decor else 4.
	var pts=PackedVector2Array()
	for v in [Vector2(cut,0),Vector2(r.size.x-cut,0),Vector2(r.size.x,cut),Vector2(r.size.x,r.size.y-cut),Vector2(r.size.x-cut,r.size.y),Vector2(cut,r.size.y),Vector2(0,r.size.y-cut),Vector2(0,cut)]:
		pts.append(v+r.position)
	draw_colored_polygon(pts,color)
	pts.append(pts[0])
	draw_polyline(pts,border,1.3,true)
	if decor:
		draw_rect(r.grow(-5),Color(border,.39),false,1.)
		for x in [r.position.x+6,r.end.x-6]:
			for y in [r.position.y+6,r.end.y-6]: jewel(x,y,3.6,border)

func vignette(which,r:Rect2,offset=.5):
	var cell=MINIATURES.get_size()/Vector2(4,2)
	var corner=Vector2(which%4,which/4)*cell+Vector2(5,5)
	var span=cell-Vector2(10,10)
	var crop=r.size*minf(span.x/r.size.x,span.y/r.size.y)
	draw_texture_rect_region(MINIATURES,r,Rect2(corner+(span-crop)*Vector2(.5,offset),crop))
	draw_rect(r,Color("#341e13"),false,2.)
	draw_rect(r.grow(1),LINE,false,1.)

func relief(r:Rect2,shade:Color):
	var a=r.position
	var b=r.end
	draw_polygon(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]),PackedColorArray([Color(shade,0.),Color(shade,0.),shade,shade]))

func crest(p,r,glyph,tint):
	draw_circle(p+Vector2(0,1),r+2,Color("#080f17"),true,-1,true)
	draw_circle(p,r,Color("#132b38"),true,-1,true)
	draw_arc(p,r,0.,TAU,42,LINE,1.7,true)
	draw_arc(p,r,-2.8,-.44,19,GOLD,1.4,true)
	draw_arc(p,r-3,.0,TAU,40,Color(tint,.35),.95,true)
	icon(glyph,p,r*1.24,tint)

func brocade(rect:Rect2):
	var p=rect.position
	for i in int(rect.size.x/16.):
		var x=p.x+8.+16.*i
		var y=p.y+5.
		draw_polyline(PackedVector2Array([Vector2(x-8,y),Vector2(x,y-4),Vector2(x+8,y),Vector2(x,y+4),Vector2(x-8,y)]),Color("#d2a96b6a"),1.,true)
		jewel(x,y,1.5,LINE)

func hit(r,key,tip="",ok=true):
	hits.append([r,key,tip,ok])

func under(p):
	for i in range(hits.size()-1,-1,-1):
		if hits[i][0].has_point(p): return hits[i]
	return [Rect2(),"","",false]

func button(r,key,label,ico="",primary=false,ok=true,tip="",pt=18):
	var hot=r.has_point(mouse) and ok
	var base=Color("#c89b55") if primary else Color("#152c40f5")
	if not ok: base=Color("#152330d5")
	else:
		var amt=highlights.get(key,0.)
		if not hot and amt>=1.: amt=0.
		base=base.lerp(Color("#ebc687") if primary else TEAL,amt)
	if pressed==key: base=base.darkened(.22)
	var col=(NAVY if primary else IVORY) if ok else Color("#81909a")
	plane(r,base,(GOLD if hot or primary else LINE) if ok else Color("#55606a"))
	if ok:
		relief(r.grow(-2),Color("#69311550") if primary else Color("#04122268"))
		rule(r.position.x+5,r.position.y+2,r.size.x-10,Color("#fff9c784") if primary else Color("#aec9cd39"))
	if primary and ok:
		draw_rect(r.grow(-4),Color("#6846248a"),false,1.)
		if r.size.y>52:
			jewel(r.position.x+6,r.position.y+6,3.,IVORY)
			jewel(r.end.x-6,r.end.y-6,3.,IVORY)
	var p=r.get_center()
	if ico!="":
		icon(ico,Vector2(r.position.x+28,p.y) if label!="" else p,24,col if primary or not ok else GOLD)
	if label!="":
		var offset=14 if ico!="" else 0
		center(p.x+offset,p.y,r.size.x-20-offset*2,label,pt,col)
	hit(r,key,tip if tip!="" else label,ok)

func bar(x,y,w,fraction,tint):
	draw_rect(Rect2(x-1,y-1,w+2,7),Color("#050e16"))
	draw_rect(Rect2(x,y,w,5),Color("#425364"))
	draw_rect(Rect2(x,y,w*clampf(fraction,0.,1.),5),tint)
	rule(x,y,w*clampf(fraction,0.,1.),tint.lightened(.48))

func toast(s):
	flash=s
	flash_lang=lang
	flash_end=time+2.6

func show_panel(id):
	overlays=id
	highlights.clear()
	editing=false
	layer_time=time
	hits.clear()
	queue_redraw()

func cover():
	var z=maxf(size.x/ART.get_width(),size.y/ART.get_height())
	var dims=ART.get_size()*z
	draw_texture_rect(ART,Rect2((size-dims)*.5,dims),false)
	var corners=PackedVector2Array([Vector2.ZERO,Vector2(size.x*.68,0),size*Vector2(.68,1),Vector2(0,size.y)])
	draw_polygon(corners,PackedColorArray([Color("#040f1def"),Color("#091d3000"),Color("#07101b00"),Color("#060f1bf5")]))
	draw_rect(Rect2(20,20,size.x-40,size.y-40),Color(GOLD,.49),false,1.)
	for x in [20,size.x-20]:
		for y in [20,size.y-20]: jewel(x,y,5)

func menu():
	cover()
	var x=size.x*.224
	var y=size.y*.5-277
	rose(Vector2(x,y-15),86)
	divider(x-162,y+54,324)
	center(x,y+119,530,tr2("万 象 纪 元","AGE OF REALMS"),80,IVORY,true)
	center(x,y+190,455,tr2("A G E   O F   R E A L M S","万   象   纪   元"),24,GOLD,true)
	var names=[tr2("新建游戏","New game"),tr2("河口诸城  ·  剧本","Estuary  ·  Scenario"),tr2("继续旅程","Continue"),tr2("读取存档","Load game"),tr2("游戏设置","Settings"),tr2("退出游戏","Quit")]
	for i in names.size():
		var enabled=i!=2 or saved or chapter_saved
		var hint=tr2("尚无自动存档","No autosave") if not enabled else ""
		if i==1: hint=tr2("从第 38 回合接手曦港，建立城际商路。使用独立剧本存档。","Take over Dawnhaven on turn 38 and connect a second town. Separate saves.")
		if i==2 and chapter_latest: hint=tr2("继续河口诸城剧本","Resume Estuary")
		button(Rect2(x-151,y+250+i*61,302,48),["new","scenario","latest","load","prefs","quit"][i],names[i],["flag","light","arrow","book","work","close"][i],i==0,enabled,hint,20)
	button(Rect2(size.x-168,44,122,39),"lang",tr2("English","简体中文"))
	text_at(52,size.y-50,340,str(ProjectSettings.get_setting("application/config/version"))+"    /    "+tr2("沃野行记","Fieldwork"),15,MUTED)
	text_at(size.x-490,size.y-50,434,tr2("曦港   ·   澄湾盟","DAWNHAVEN    /    TIDE LEAGUE"),16,IVORY,2,true)

func new_world():
	cover()
	var x=size.x*.5-345
	var y=size.y*.5-361
	plane(Rect2(x-268,y,536,722),NAVY,GOLD,true)
	rose(Vector2(x,y+60),58)
	center(x,y+130,440,tr2("绘制新世界","Chart a world"),37,IVORY,true)
	divider(x-220,y+176,440)
	var labels=[["大陆形态","Landmass"],["世界尺寸","World size"],["电脑对手","Rivals"],["气候","Climate"],["资源丰度","Resources"]]
	var sets=[[["盘古大陆","Pangaea"],["多大陆","Continents"],["群岛","Islands"],["内陆海","Inland sea"],["随机世界","Random"]],[["标准  60 × 40","Standard  60 × 40"],["大型  72 × 48","Large  72 × 48"]],[["1","1"],["2","2"],["3","3"],["4","4"],["5","5"],["6","6"],["7","7"]],[["干旱","Arid"],["温和","Temperate"],["湿润","Humid"]],[["稀少","Scarce"],["标准","Normal"],["富饶","Abundant"]]]
	for i in 5:
		var yy=y+222+i*59
		text_at(x-216,yy,155,labels[i][lang],19,MUTED)
		button(Rect2(x-55,yy-18,36,36),"prev"+str(i),"‹","",false,true,labels[i][lang],26)
		button(Rect2(x+180,yy-18,36,36),"opt"+str(i),"›","",false,true,labels[i][lang],26)
		center(x+80,yy,190,sets[i][options[i]][lang],20)
	text_at(x-216,y+517,136,tr2("地图种子","World seed"),19,MUTED)
	button(Rect2(x-55,y+496,189,42),"seed",seed_text+("|" if editing and fmod(time,1.)<.5 else ""),"",false,true,tr2("点击后输入数字","Click and type digits"))
	button(Rect2(x+156,y+496,60,42),"roll","","dice",false,true,tr2("生成随机种子","Roll a seed"))
	divider(x-216,y+563,432)
	center(x,y+592,432,tr2("六线胜利   ·   %d 回合","Six victories   ·   %d turns")%(180 if format_id==1 else 120) if format_id<2 else tr2("积分赛   ·   120 回合","Score match   ·   120 turns"),17,GOLD)
	choose_leader(x+290,y)
	button(Rect2(x-216,y+631,130,52),"back",tr2("返回","Back"))
	button(Rect2(x-64,y+631,280,52),"start",tr2("启程","Begin voyage"),"arrow",true,not seed_text.is_empty(),"",21)


func portrait(which,r:Rect2):
	var cell=thrones[which].get_size()
	var corner=Vector2(4,4)
	var span=cell-Vector2(8,8)
	var crop=r.size*minf(span.x/r.size.x,span.y/r.size.y)
	draw_texture_rect_region(thrones[which],r,Rect2(corner+(span-crop)*Vector2(.5,.28),crop))
	draw_rect(r.grow(1),LINE,false,1.4)

func choose_leader(x,y):
	var w=667.
	plane(Rect2(x,y,w,722),Color("#0b1d2dfb"),GOLD,true)
	text_at(x+32,y+46,290,tr2("选择文明","Choose a realm"),29,IVORY,0,true)
	text_at(x+328,y+46,306,tr2("沃野行记   /   八方领袖","FIELDWORK   /   EIGHT REALMS"),15,GOLD,2)
	divider(x+32,y+83,w-64)
	portrait(nation,Rect2(x+34,y+107,207,271))
	relief(Rect2(x+34,y+299,207,79),Color("#030c17ef"))
	center(x+138,y+351,192,Book.LEADERS[nation][lang],24,IVORY,true)
	crest(Vector2(x+295,y+135),24,Book.SEALS[nation],Color(Book.EDGES[nation]))
	text_at(x+334,y+135,286,Book.NAMES[nation][lang],31,IVORY,0,true)
	var notes=Book.STORIES[nation][lang]
	draw_multiline_string(font,Vector2(x+267,y+194),notes,HORIZONTAL_ALIGNMENT_LEFT,369,17,3,MUTED)
	rule(x+267,y+248,367)
	text_at(x+267,y+278,365,Book.HOMES[nation][lang]+"     /     "+Book.COHORTS[nation][lang],21,GOLD,0,true)
	draw_multiline_string(font,Vector2(x+267,y+318),Book.SUMMARY[nation][lang],HORIZONTAL_ALIGNMENT_LEFT,369,17,3,IVORY)
	for i in 8:
		var r=Rect2(x+33+i*76,y+407,68,91)
		portrait(i,r)
		if i==nation or r.has_point(mouse):
			draw_rect(r.grow(2),GOLD if i==nation else SEA,false,3)
		else: draw_rect(r,Color("#08142739"))
		if pressed=="people"+str(i): draw_rect(r,SHADE)
		center(r.get_center().x,y+520,74,Book.LEADERS[i][lang],15,GOLD if i==nation else IVORY)
		hit(r.grow(3),"people"+str(i),Book.NAMES[i][lang]+"   ·   "+Book.LEADERS[i][lang]+"\n"+Book.SUMMARY[i][lang])
	divider(x+32,y+552,w-64)
	for i in 3:
		button(Rect2(x+33+i*202,y+581,193,50),"format"+str(i),[["标准   ·   120","Standard · 120"],["长局   ·   180","Long · 180"],["积分   ·   120","Score · 120"]][i][lang],"",format_id==i)
	var hint=tr2("科研、文化、统治、宗教、外交均可提前获胜。到期按积分结算。","Five early victories. Score decides any unresolved game at the limit.")
	if format_id==2: hint=tr2("保留所有系统，结局取决于最终积分或唯一存续文明。","All systems remain active. Highest score or last standing wins.")
	center(x+w*.5,y+662,601,hint,16,MUTED)
