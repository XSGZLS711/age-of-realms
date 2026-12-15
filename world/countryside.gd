extends "res://world/greatworks.gd"
# All moving parts use local pivots. Crop rows and the orchard follow the
# ground sample by sample. The pier and the derrick have separate bearings.
const LIME=Color("#e9d8aa")
const HARVEST=Color("#edae32")
const LINEN_BLUE=Color("#277786")
const TILL=Color("#7b4a2b")
const CRIMSON=Color("#cf4124")

func pad(pos,r):
	loft(pos,[[-.22,r,.66],[-.01,r,.88],[.007,r*.91,1.],[.008,0.,.93]],SLATE,10,.08)

func orchard_tree(p,ripe,i):
	beam(p-UP*.09,p+UP*.23,.021,WOOD)
	for j in 3:
		var limb=p+radial(j*2.1+i)*.078+UP*(.184+.032*j)
		beam(p+UP*.093,limb,.012,OAK)
		var leaf=[Color("#396a37"),Color("#87a535"),Color("#608723"),Color("#94b447")][(i+j)%4]
		loft(limb,[[-.057,.055,.76],[.012,.109,.87],[.079,.087,1.04],[.115,.009,1.13]],leaf,8,.23,i)
		for t in 3:
			var fruit=limb+radial(t*2.094+i)*.098+UP*.023
			loft(fruit,[[-.023,.004,.88],[0.,.024,1],[.026,.004,1.1]],(CRIMSON if t else HARVEST) if ripe else Color("#ffbbae"),5)

func produce(p,tone):
	loft(p,[[-.01,.061,1],[.073,.067,.87],[.073,0.,1]],OAK,4,0.,PI*.25)
	for level in [.012,.059]:
		ring(p+UP*level,UP,.063,.006,PALE,4)
	for j in 6:
		var a=p+UP*(.083+.013*sin(j*4.))+radial(j)*.032
		loft(a,[[-.016,0.,1],[0.,.024,.9],[.023,.005,1.15]],tone,6)

func hoist(p):
	loft(p,[[0.,.10,1],[.025,.107,.89],[.04,.046,1],[.43,.038,1]],WOOD,8)
	for i in [-1,1]:
		var q=p+X*.19*i-Z*.08
		beam(q,p+UP*.34,.023,OAK)
		beam(q,p,.021,WOOD)
	for i in 3: ring(p+UP*(.23+.035*i),UP,.047,.01,BRASS,8)

func market(p,tone):
	for j in [-1.,1.]:
		for s in [-1.,1.]:
			var a=p+Vector3(j*.223,0,s*.135)
			beam(a-UP*.093,a+UP*.225,.013,OAK)
		beam(p+Vector3(j*.227,.222,-.15),p+Vector3(j*.227,.222,.15),.011,WOOD)
	for j in 10:
		var q=p+X*(j-5)*.051
		var color=tone if j%2 else LINEN
		for s in [-1.,1.]:
			var u=q+UP*.30
			var v=q+UP*.224+Z*.168*s
			quad(u,u+X*.052,v+X*.052,v,color)
			quad(v,v+X*.052,v+X*.052-UP*.038,v-UP*.038,color.darkened(.085))
		beam(q+UP*.094-Z*.106,q+UP*.094+Z*.106,.035,OAK,4)
	for j in 4: produce(p+X*(.116*j-.173)+UP*.11,[HARVEST,JADE,CRIMSON,BRASS][j])

func mill_body(ripe):
	pad(Vector3.ZERO,.203)
	loft(Vector3.ZERO,[[0.,.176,.79],[.06,.179,1],[.375,.128,1],[.399,.132,.8],[.425,.152,1]],LIME,14)
	for y in [.069,.34,.418]: ring(UP*y,UP,.173-y*.067,.013,OAK,15)
	for j in 8:
		var p=radial(j*PI/4.)*.154
		beam(p+UP*.229,p+UP*.293,.017,SHADE,4)
		if j%2==0: beam(p+UP*.251,p+UP*.283,.018,LAMP,4)
	beam(Z*.175,Z*.168+UP*.125,.045,WOOD,6)
	loft(UP*.409,[[0.,.184,.68],[.034,.187,.97],[.099,.151,1],[.153,.109,1],[.211,.019,1.15]],RED,14)
	beam(UP*.595,UP*.685,.011,BRASS)
	beam(UP*.416,UP*.416+Z*.223,.026,WOOD)
	if ripe:
		for j in 3:
			var p=radial(3.36+j*.46)*.327
			loft(p,[[-.07,.076,.78],[.116,.073,.96],[.146,.041,1.2],[.159,.002,1]],HARVEST,8,.09)
			ring(p+UP*.06,UP,.077,.008,WOOD,9)

func sails():
	for j in 4:
		var d=X.rotated(Z,PI*j/2)
		var across=d.cross(Z)
		beam(-d*.04,d*.394,.011,WOOD)
		for i in 6:
			var a=d*(.082+.05*i)
			var b=a+d*.05
			var c=a+across*(.045+.011*i)+Z*.025
			var e=b+across*(.056+.011*i)+Z*.025
			quad(a,b,e,c,LINEN if i<5 else RED)
			beam(a,c,.0045,OAK)
			beam(c,e,.0045,WOOD)
		beam(d*.382,d*.382+across*.111+Z*.025,.007,OAK)
	ring(Vector3.ZERO,Z,.072,.007,BRASS,14)
	beam(-Z*.041,Z*.043,.036,BRASS,10)

func at_ground(land,origin,p):
	return land.point(Vector2(origin.x+p.x,origin.z+p.z),.017)-origin

func patch(land,cell,origin,level,orchard):
	var spin=(cell%6)*PI/3.+.203
	var along=radial(spin)
	var width=along.cross(UP)
	for i in 14:
		var u=(i-7.)*.089
		var length=.656-.41*absf(u)
		var soil=TILL.lightened(.02*(i%3))
		var crop=[Color("#9fac32"),Color("#bac94b"),Color("#dcab42"),Color("#edd068")][(i/4+cell)%4]
		if level: crop=[HARVEST,Color("#f2cc56"),Color("#cf9127"),Color("#edaf37")][(i/4+cell)%4]
		for j in 9:
			var loc=width*u+along*((j-4.5)*length/4.5)
			var d=along*length/4.5
			var a=at_ground(land,origin,loc)
			var b=at_ground(land,origin,loc+width*.089)
			var c=at_ground(land,origin,loc+width*.089+d)
			var e=at_ground(land,origin,loc+d)
			if minf(minf(a.y,b.y),minf(c.y,e.y))+origin.y<.069: continue
			top(a,b,c,e,soil if not orchard else Color("#829046"))
			if i in [3,10] or j==4: continue
			if orchard:
				if i%3==0 and j in [1,3,6] and loc.length()>.21: orchard_tree(a,level,j+i)
				continue
			var v=UP*(.033+.013*sin(i*7.+j*.6))
			var tone=crop.lightened(.036*sin(j*2.1))
			top(a,a+v+width*.012,e+v+width*.012,e,tone.darkened(.21))
			top(a+v+width*.012,b+v-width*.008,c+v-width*.008,e+v+width*.012,tone)
			for t in 3:
				var q=a.lerp(b,.24*t+.165)+v
				var ear=q+UP*(.021+.012*cos(j*1.37+t))
				tri(q,ear,q+d*.72,tone.lightened(.28))
	for signum in [-1.,1.]:
		var prev=null
		for i in 9:
			var off=width*((i-4.)*.153)
			var a=at_ground(land,origin,off+along*signum*(.69-.4*off.length()))
			if a.y+origin.y<.08 or i==4:
				prev=null
				continue
			beam(a-UP*.037,a+UP*.093,.011,WOOD)
			if prev!=null:
				for h in [.039,.077]: beam(prev+UP*h,a+UP*h,.006,PALE)
			prev=a

func building(kind,land,p,origin,level,paint):
	match kind:
		1:
			patch(land,p,origin,level,false)
			mill_body(level)
		2:
			patch(land,p,origin,level,true)
			villa(Vector3.ZERO,.94,RED,.36)
			produce(Vector3(.16,.016,.138),CRIMSON)
			beam(-X*.12,UP*.453-X*.12,.009,WOOD)
		3:
			for j in 4:
				var d=Vector3(-j*.033,j*.062,-j*.041)
				var r=.63-j*.124
				loft(d,[[-.28,r*.88,.54],[.007,r,.81],[.044,r-.04,1.],[.045,.0,.97]],Color("#b49578").lightened(j*.076),9,.09,.19,.77)
			hoist(UP*.236-X*.08-Z*.105)
			villa(Vector3(.275,.097,.098),.85,LINEN_BLUE,-.53)
			for i in 11:
				var q=radial(.44+i*.211+float(p%3)*.2)*.51
				q=at_ground(land,origin,q)
				stone(q,.059+.03*(i%3),Color("#d8b38d") if i%4 else Color("#8c5734"))
			if level: market(Vector3(-.2,.111,.238),TEAL_TILE)
		4:
			for t in 16:
				var q=X*(t-8.)*.071+UP*.101-Z*.168
				beam(q-Z*.157,q+Z*.157,.046,OAK.lightened(.05*(t%4)),4)
			for i in 4:
				for s in [-1.,1.]:
					var q=Vector3(-.545+.343*i,0,-.164+s*.146)
					beam(q-UP*.226,q+UP*.199,.026,WOOD)
					ring(q+UP*.176,UP,.026,.006,PALE,6)
			villa(Vector3(-.273,.139,-.179),1.27,LINEN_BLUE,0.)
			if level: market(Vector3(.225,.139,-.179),RED)
			for i in 9:
				var q=Vector3(.49+.063*sin(i*.48),.011,-.04+.071*i)
				loft(q,[[-.038,.023,1],[0.,.033,.89],[.035,0.,1.12]],LINEN if i%2 else RED,7)
		5:
			pad(Vector3.ZERO,.499)
			villa(Vector3(-.19,.015,-.14),1.55,RED,-.39)
			villa(Vector3(.134,.011,-.21),1.11,TEAL_TILE,.1,true)
			market(Vector3(.099,.023,.169),RED)
			if level: market(Vector3(-.27,.012,.307),TEAL_TILE)
			beam(Vector3(.32,.0,-.066),Vector3(.32,.652,-.066),.013,WOOD)
			lantern(Vector3(.32,.663,-.066),.038)
	if kind in [1,2,5]:
		var q=at_ground(land,origin,Vector3(-.409,0,.31))
		for j in 2: produce(q+X*(.116*j),HARVEST if kind==1 else CRIMSON)

func rig(k,tone):
	match k:
		1: sails()
		2,5: drape(Vector3.ZERO,Z,.219,.094,tone)
		3:
			beam(-X*.217,X*.413,.023,WOOD)
			beam(UP*.119,X*.38,.007,PALE)
			beam(UP*.119,-X*.193,.007,PALE)
			beam(-X*.189-UP*.08,-X*.189+UP*.034,.052,BASALT)
			beam(UP*.119,Vector3.ZERO,.016,OAK)
			for i in [-1.,1.]: beam(X*.355+Z*.017*i,X*.355+Z*.017*i-UP*.258,.005,WOOD)
			loft(X*.355-UP*.266,[[-.06,.053,.76],[.015,.07,1],[.016,0.,.89]],OAK,9)
			ring(X*.355-UP*.275,UP,.067,.006,BRASS,9)
		4:
			skiff(tone)
			scale_local(.544)

func scaffold(stage,paint):
	pad(Vector3.ZERO,.42)
	for i in 4:
		var d=radial(PI*.25+i*PI*.5)*.377
		var e=d.rotated(UP,PI*.5)
		var h=.225+stage*.186
		beam(d-UP*.113,d+UP*(h+.058),.021,WOOD)
		beam(d+UP*h,e+UP*h,.015,OAK)
		beam(d+UP*h,e,.012,OAK)
		if stage: beam(d,e+UP*h,.01,PALE)
	for i in 7:
		var q=Z*.349+UP*.029*(i%3)+X*(i/3)*.058
		beam(q-X*.367,q+X*.152,.026,OAK,7)
	if stage: villa(Vector3.ZERO,.9,paint,.18)
	beam(-X*.277,-X*.277+UP*.601,.012,WOOD)
	drape(-X*.277+UP*.591,Z,.244,.113,paint)
