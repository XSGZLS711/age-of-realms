extends "res://world/countryside.gd"
# Port exchanges and road markets share the same footprint and guild colors.
const VERMILION=Color("#c24a27")
const HOUSE=[Color("#a93821"),Color("#176d68"),Color("#424797")]
const CANVAS=[Color("#d05426"),Color("#0c937e"),Color("#4c55aa")]

func exchange(h,water):
	rng.seed=1424+h
	var dye=HOUSE[h]
	if water:
		for j in 24:
			var u=(j-11.5)*.058
			var w=sqrt(.53-u*u)
			beam(Vector3(-w,-.052,u),Vector3(w,-.052,u),.047,OAK.lightened(.08*(j%3)),4)
		for j in 12:
			var foot=radial(j*TAU/12.)*.675
			beam(foot-UP*.29,foot+UP*.09,.036,WOOD,7)
			ring(foot+UP*.067,UP,.038,.007,PALE,8)
			if j%3==0: lantern(foot+UP*.126,.041)
	else:
		loft(Vector3.ZERO,[[-.46,.65,.76],[-.07,.662,.92],[-.045,.696,.93],[-.012,.682,1.],[-.01,0.,1.]],PALE,12,.024)
		for i in 16:
			var v=radial(i*PI/8.)
			beam(v*.62-UP*.056,v*.62+UP*.03,.032,BASALT)
			if i%3==0: cypress(v*.622,.85)
	var core=-Z*.163
	drum(core,.291,.113,PALE)
	for i in 8:
		var d=radial((i+.5)*PI/4.)
		var pt=core+d*.241+UP*.10
		column(pt,.024,.29,LINEN)
		beam(pt+UP*.273,core+d.rotated(UP,PI/4.)*.241+UP*.373,.022,WOOD)
		if i%2: lantern(pt+d*.047+UP*.204,.036)
	loft(core,[[.095,.168,1.],[.37,.147,.87]],dye,8)
	eaves(core+UP*.37,.376,.168,dye,8)
	if h==0:
		drum(core+UP*.48,.155,.227,LINEN)
		for j in 8:
			var p=core+radial(j*PI/4.)*.151
			beam(p+UP*.54,p+UP*.65,.017,BLUE)
		eaves(core+UP*.688,.224,.209,dye,8)
		spire(core+UP*.865,.034,.185)
	elif h==1:
		beam(core+UP*.45,core+UP*.856,.047,WOOD)
		for d in [-1,1]:
			beam(core+UP*.51+X*.149*d,core+UP*.822,.022,OAK)
		beam(core+UP*.811-X*.32,core+UP*.99+X*.498,.027,WOOD)
		beam(core+UP*.99+X*.49,core+UP*.648+X*.49,.006,BRASS)
		lantern(core+UP*.6+X*.49,.057)
	else:
		loft(core,[[.476,.205,.89],[.55,.198,.91],[.636,.157,1.],[.702,.064,1.1],[.705,.001,1.]],TEAL_TILE,16)
		for j in 8:
			var d=radial(j*PI/4.)
			beam(core+UP*.54+d*.201,core+UP*.635+d*.157,.008,BRASS)
			beam(core+UP*.635+d*.157,core+UP*.712+d*.052,.008,BRASS)
		spire(core+UP*.699,.028,.157)
		ring(core+UP*.884,X,.086,.012,GILT)
		ring(core+UP*.884,Z,.086,.012,GILT)
	for j in [-1.,1.]:
		var p=Vector3(j*.294,0.,.269)
		var start=verts.size()
		market(p,dye if j<0 else VERMILION)
		yaw_from(start,p,j*.29)
		beam(Vector3(.44*j,0.,-.23),Vector3(.44*j,.616,-.23),.013,WOOD)
		lantern(Vector3(.44*j,.624,-.23),.032)
		produce(Vector3(.53*j,0.,-.067),HARVEST)
		produce(Vector3(.485*j,0.,.057),CRIMSON)
		for k in 6:
			var a=Vector3(.44*j,.578,-.23).lerp(Vector3(.58*j,.244,.183),k/6.)
			var b=Vector3(.44*j,.578,-.23).lerp(Vector3(.58*j,.244,.183),(k+1)/6.)
			a.y-=sin(PI*k/6.)*.066
			b.y-=sin(PI*(k+1)/6.)*.066
			beam(a,b,.005,PALE)
			tri(a,b,(a+b)*.5-UP*.086+X*.03,[LINEN,dye,GILT][k%3])
		beam(Vector3(.58*j,0.,.183),Vector3(.58*j,.29,.183),.01,OAK)
	pad(Z*.485,.057)
	lantern(Z*.485+UP*.057,.045)

func vane(h):
	for d in [-1.,1.]:
		var side=Vector3(.44*d,.594,-.23)
		var tone=HOUSE[h]
		for j in 9:
			var p=side+X*.025*j+Z*sin(j*.52)*.04-UP*.017*j/9.
			var q=side+X*.025*(j+1)+Z*sin((j+1)*.52)*.04-UP*.017*(j+1)/9.
			quad(p,q,q-UP*.121,p-UP*.121,tone if j not in [1,2,7] else LINEN)
			quad(p-UP*.121,q-UP*.121,q-UP*.133,p-UP*.133,BRASS)

func freighter(tone):
	skiff(tone)
	yaw_from(0,Vector3.ZERO,-.39)
	# Staysail, pennants, tethered deck cargo and transom light.
	var topmast=UP*.818+X*.022
	var prow=Vector3(.645,.326,0.)
	for j in 10:
		var low=Vector3(.25,.334,0.).lerp(prow,j/10.)
		var high=Vector3(.25,.334,0.).lerp(prow,(j+1)/10.)
		low.z+=.062*sin(j*PI/10.)
		high.z+=.062*sin((j+1)*PI/10.)
		tri(topmast,low,high,LINEN if j not in [0,1,8,9] else tone)
	for j in [-1,1]:
		produce(Vector3(-.253,.18,j*.097),HARVEST)
	beam(Vector3(-.424,.22,0.),Vector3(-.424,.422,0.),.011,WOOD)
	lantern(Vector3(-.424,.471,0.),.036)

func wagon(tone):
	# Paired wheels live on a separate axle, allowing distance-based rotation.
	for j in range(-4,5):
		var p=Vector3(j*.057,.172,0.)
		beam(p-Z*.16,p+Z*.16,.038,PALE if j%2 else OAK,4)
	for sign_x in [-1.,1.]:
		beam(Vector3(.177*sign_x,.112,-.205),Vector3(.177*sign_x,.112,.205),.018,WOOD)
		beam(Vector3(-.259,.25,.149*sign_x),Vector3(.245,.25,.149*sign_x),.045,OAK,4)
		beam(Vector3(-.259,.303,.149*sign_x),Vector3(.245,.303,.149*sign_x),.014,BRASS,5)
		beam(Vector3(.155,.197,.123*sign_x),Vector3(.48,.178,.123*sign_x),.012,WOOD)
	for j in 10:
		var a=Vector3(-.26+j*.048,.279,0.)
		for i in 16:
			var p=a+Vector3(0.,sin(i*PI/16.)*.204,cos(i*PI/16.)*.195)
			var q=a+Vector3(0.,sin((i+1)*PI/16.)*.204,cos((i+1)*PI/16.)*.195)
			quad(p,q,q+X*.049,p+X*.049,tone if (j%4)<2 else LINEN)
			if j in [0,4,9]: beam(p,q,.008,WOOD,4)
	beam(Vector3(-.24,.225,-.122),Vector3(-.24,.638,-.122),.012,OAK)
	tri(Vector3(-.24,.629,-.122),Vector3(-.489,.55,-.089),Vector3(-.24,.515,-.122),tone)
	lantern(Vector3(.247,.316,.121),.031)
	produce(Vector3(.291,.201,0.),HARVEST)

func wagon_wheel():
	ring(Vector3.ZERO,Z,.108,.015,WOOD,18)
	ring(Vector3.ZERO,Z,.12,.006,BRASS,18)
	for i in 8:
		beam(Vector3.ZERO,X.rotated(Z,i*TAU/8.)*.105,.009,OAK,4)
	beam(-Z*.028,Z*.029,.026,BRASS,8)

func pony(tone):
	var coat=Color("#984c2d")
	var sock=Color("#4e322b")
	var at=Vector3(.507,.21,0.)
	loft(at,[[-.08,.037,.8],[-.045,.141,.94],[.022,.168,1.],[.085,.119,1.03],[.092,0.,1.]],coat,12,0.,0.,.54)
	beam(at+X*.08,at+Vector3(.151,.152,0.),.058,coat,10)
	beam(at+Vector3(.14,.144,0.),at+Vector3(.244,.103,0.),.049,coat,8)
	beam(at+Vector3(.219,.102,0.),at+Vector3(.257,.086,0.),.034,sock,8)
	beam(at-X*.157,at+Vector3(-.208,-.139,0.),.026,sock)
	beam(at+Vector3(.041,.07,0.),at+Vector3(.122,.17,0.),.024,sock)
	for d in [-1.,1.]:
		beam(at+Vector3(.142,.16,.025*d),at+Vector3(.123,.218,.036*d),.013,coat)
		beam(at+Vector3(.175,.145,.046*d),at+Vector3(.18,.149,.048*d),.011,SHADE)
		beam(at+Vector3(.219,.099,.04*d),at+Vector3(-.064,.005,.086*d),.006,LINEN)
		beam(at+Vector3(.039,-.047,.077*d),at+Vector3(.037,.09,.051*d),.016,tone)
		beam(at+Vector3(.039,.09,.051*d),at+Vector3(.006,.1,0.),.015,GILT)

func shin():
	beam(Vector3.ZERO,Vector3(.012,-.093,0.),.02,Color("#974927"),7)
	beam(Vector3(.012,-.093,0.),Vector3(-.004,-.156,0.),.014,WOOD,7)
	beam(Vector3(-.004,-.156,0.),Vector3(.015,-.169,0.),.02,SHADE,7)
