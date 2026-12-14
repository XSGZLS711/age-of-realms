extends "res://world/landmarks.gd"
# Volumes, setbacks, frames and lit apertures share the same local scale as the old town.
const ROOFS=["#b04323","#9b5333","#355b42","#bb782c","#464f95","#946141","#395268","#386456"]
const GLASS=Color("#438293")
const LAMP=Color("#ffe38c")

func terrace(p,r,y,tone,sides):
	loft(p,[[y-.11,r*.76,.7],[y-.027,r,.87],[y-.014,r,1.14],[y,r*.97,.91],[y+.01,0.,1]],tone,sides,.0,PI/sides)

func lantern(p,r):
	loft(p,[[-r,r*.45,.77],[-r*.5,r,1],[r*.55,r,1.09],[r,r*.43,1]],LAMP,6)
	loft(p,[[r*.9,r,1.],[r*1.4,0.,1]],BRASS,6)

func eaves(p,r,h,tone,n):
	# A bowed roof with lifted corners and a separate gilt edge.
	for i in n:
		var a=radial(i*TAU/n)
		var b=radial((i+1)*TAU/n)
		for j in 6:
			var u=j/6.
			var v=(j+1)/6.
			var low=p+a.lerp(b,u)*r+UP*h*(.32*pow(absf(2.*u-1.),2))
			var next=p+a.lerp(b,v)*r+UP*h*(.32*pow(absf(2.*v-1.),2))
			var crown=p+UP*h
			var q=crown+a.lerp(b,u)*(.27*r)
			var w=crown+a.lerp(b,v)*(.27*r)
			var m=low.lerp(q,.54)-UP*h*.24
			var z=next.lerp(w,.54)-UP*h*.24
			top(low,next,z,m,tone)
			top(m,z,w,q,tone.lightened(.09))
			beam(low,next,.005,BRASS,4)
			beam(low,m,.0032,SLATE,4)
			if j==0: lantern(low-UP*.026,.012)
	loft(p,[[.98*h,r*.29,1.],[h*1.16,0.,1]],tone,n)

func landmark(k,era,c,tone):
	var roof=Color(ROOFS[k])
	if era==0 and 12 not in c.built:
		plinth(Vector3.ZERO,.313,.032,10)
		loft(Vector3.ZERO,[[.032,.20,.76],[.202,.20,1],[.21,.218,1.06]],PALE,10)
		for i in 10: beam(radial(.2*PI*i)*.207,radial(.2*PI*i)*.207+UP*.213,.013,WOOD,6)
		if k in [2,6,7]: eaves(UP*.187,.284,.21,roof,6)
		else: loft(Vector3.ZERO,[[.196,.269,.69],[.213,.272,1.06],[.36,.08,.93],[.414,.0,1.2]],roof,12)
		beam(UP*.365,UP*.60,.008,BRASS)
		drape(UP*.578,X,.141,.118,tone)
		return
	if k in [0,4,5] and era<5:
		palace(c.pop,tone)
		if k==4:
			ring(UP*.67,Vector3(.3,.66,.56),.224,.012,BRASS)
			ring(UP*.67,Vector3(.4,.1,.76),.231,.009,GILT)
		elif k==5:
			for i in [-1,1]:
				var q=X*i*.302
				loft(q,[[0,.058,1],[.51,.035,1],[.526,.064,1],[.57,.04,1],[.68,.032,.9]],PALE,8)
				dome(q+UP*.68,.046,tone)
	elif era<5:
		var sides=[12,4,8,10,12,6,6,4][k]
		var stories=2+int(era>=2)+int(k==7)
		plinth(Vector3.ZERO,.376,.058,8)
		for i in stories:
			var r=.274-.039*i
			var base=UP*(.063+.194*i)
			loft(base,[[0.,r,.85],[.161,r*.93,1.],[.18,r*1.08,1.17]],MARBLE if k!=2 else OAK,sides,.0,PI/sides)
			for j in sides:
				var d=radial(j*TAU/sides)
				var jamb=d.cross(UP)*(.27*r)
				var front=base+d*r*(cos(PI/sides)+.014)
				quad(front-jamb+UP*.026,front+jamb+UP*.026,front+jamb+UP*.132,front-jamb+UP*.132,tone)
				beam(front-jamb,front-jamb+UP*.18,.009,BRASS)
				beam(front+jamb,front+jamb+UP*.18,.009,BRASS)
				lantern(front+UP*.094+d*.009,.012)
			if k in [2,6,7]: eaves(base+UP*.159,r*1.49,.13 if i<stories-1 else .234,roof,sides)
			else: terrace(base,r*1.18,.192,roof,sides)
		if k==3: dome(UP*(.065+.194*stories),.139,BRASS)
		else: spire(UP*(.1+.194*stories),.02,.24)
	else:
		var main=8+(era-5)*4
		cascade(Vector3.ZERO,main,.177,GLASS,k,era)
		for i in 4:
			var height=3+(k+i)%5
			cascade(radial(PI*.5*i+.34)*.257,height,.086,tone.lightened(.15),k,era)
		if era>=7:
			ring(UP*1.19,Vector3(.19,1.,.12),.232,.012,GILT)
			ring(UP*1.23,Vector3(.19,1.,.12),.205,.006,LAMP)
	if era==4:
		for i in 2:
			var q=Vector3(.32-.07*i,0,-.196)
			loft(q,[[0,.048,.8],[.43,.031,1],[.45,.039,1.12],[.49,.035,1]],TERRACOTTA,10)

func cascade(p,floors,r,glass,style,era):
	var start=verts.size()
	var sides=[8,4,6,8,10,6,4,4][style]
	var height=.068
	for f in floors:
		var base=p+UP*f*height
		var w=r*(1.-.115*(f/4))
		var pane=glass.lerp(Color("#b9eef1"),.18+.09*sin(f*.42))
		loft(base,[[0,w*1.024,.79],[.012,w*1.024,1.24],[.013,w*.95,.87],[height,w*.95,1.1]],pane,sides,.0,PI/sides)
		for a in sides:
			var d=radial(a*TAU/sides)
			var offset=base+d*w*cos(PI/sides)
			var tangent=d.cross(UP)*w*sin(PI/sides)
			var light=LAMP if (a+f*7+style)%4 in [0,1] else GLASS.lightened(.22)
			quad(offset-tangent*.78+UP*.019,offset+tangent*.78+UP*.019,offset+tangent*.78+UP*.044,offset-tangent*.78+UP*.044,light)
			if f%4==0: beam(base+d.rotated(UP,PI/sides)*w,base+d.rotated(UP,PI/sides)*w+UP*height*mini(floors-f,4),.006,MARBLE,4)
		if f>0 and f%4==0 or f==floors-1: terrace(base,w*1.09,height,MARBLE,sides)
	var peak=p+UP*(height*floors)
	loft(peak,[[0,r*.46,.79],[.052,r*.365,1.03],[.065,0.,1]],SHADE,8)
	if floors>6:
		spire(peak+UP*.03,r*.16,.23)
		lantern(peak+UP*.27,.013)
	yaw_from(start,p,style*.36+.29)

func parapet(land,center):
	for i in 48:
		var a=radial(TAU*i/48.)*.868
		var b=radial(TAU*(i+1)/48.)*.868
		var h=land.height(Vector2(center.x+a.x,center.z+a.z))-center.y
		var l=land.height(Vector2(center.x+b.x,center.z+b.z))-center.y
		if minf(h,l)+center.y<.049 or absf(h-l)>.117 or i%12==0: continue
		a.y=h
		b.y=l
		quad(a-UP*.05,b-UP*.05,b+UP*.106,a+UP*.106,PALE)
		beam(a+UP*.1,b+UP*.1,.023,MARBLE,4)
		if i%4==1:
			loft(a,[[-.062,.062,1],[.151,.055,.94],[.162,.067,1.2],[.192,.068,1.],[.19,0.,.88]],MARBLE,7)
			loft(a,[[.193,.076,.85],[.276,0.,1.03]],TERRACOTTA,7)

func procession(people,era,tone):
	for j in (3+people%2):
		var at=radial(j*TAU/(3+people%2))*.21
		person(at,tone if j%2==0 else tone.lightened(.25),true)
		var embroidery=GILT if era>2 else PALE
		loft(at,[[.164,.103,.95],[.177,.101,1.14]],embroidery,10)
		for sign_x in [-1,1]:
			var base=at+X*sign_x*.11+UP*.284
			beam(base,base+Vector3(.01,-.077,.059),.025,LINEN)
		if era>4: loft(at,[[.352,.081,.9],[.386,.078,1]],GLASS,9)
	var color=tone.lightened(.06)
	beam(Vector3.ZERO,UP*.805,.012,BRASS,7)
	drape(UP*.795,X,.21,.256,color)
	spire(UP*.795,.023,.135)
	if people%2: ring(UP*.81,Z,.046,.008,BRASS,12)
	if era>=6: ring(UP*.93,UP,.115,.016,LAMP,16)
	scale_local(.91)

func commuter(tone,era):
	if era<4:
		person(Vector3.ZERO,tone,true)
		person(Vector3(.16,0,-.21),MARBLE,false)
		scale_local(.186)
		return
	for j in 2:
		var p=Z*(j*.085)
		loft(p,[[0,.037,.75],[.024,.037,1],[.043,.029,1.14],[.047,0.,1]],tone,8,0.,.393,1.27)
		loft(p,[[.017,.038,1],[.03,.036,1]],LAMP,8,0.,.393,1.27)
	for j in [-1.,1.]: lantern(-Z*.043+UP*.017+X*.017*j,.008)
