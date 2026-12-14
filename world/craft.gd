extends "res://world/workshop.gd"
# Construction details are built in local coordinates, except ground-following roads and crops.
const OAK=Color("#9e6135")
const SLATE=Color("#72604c")
const PALE=Color("#d8bc86")

func beam(a:Vector3,b:Vector3,r:float,tone:Color,n=5):
	if a.is_equal_approx(b): return
	var axis=(b-a).normalized()
	var cross=axis.cross(UP if absf(axis.y)<.93 else X).normalized()*r
	for i in n:
		var v=cross.rotated(axis,TAU*i/n)
		var w=cross.rotated(axis,TAU*(i+1)/n)
		quad(a+v,a+w,b+w,b+v,tone)

func top(a,b,c,d,tone):
	if (c-a).cross(b-a).y<0: quad(d,c,b,a,tone)
	else: quad(a,b,c,d,tone)

func yaw_from(first,at,angle):
	for j in range(first,verts.size()):
		verts[j]=at+(verts[j]-at).rotated(UP,angle)
		normals[j]=normals[j].rotated(UP,angle)

func rib(t,k,side):
	var w=pow(maxf(0.,1.-t*t),.71)
	return Vector3(t*(.49+.078*k),-.063+k*.226+.157*t*t*t*t,side*w*(.049+.177*sqrt(k)))

func cloth(u,v):
	var curve=sin(PI*u)
	return Vector3(-.245+u*(.53-.087*v)+.042*v,.267+.50*v+u*.054-.054*curve*(1.-v),.013+.146*curve*(.68+.32*sin(PI*v))+.13*(u-.5))

func skiff(colors):
	for i in 20:
		var a=-1.+i*.10
		var b=a+.10
		for side in [-1.,1.]:
			for j in 6:
				var lo=[0.,.27,.51,.6,.84,.93][j]
				var hi=[.27,.51,.6,.84,.93,1.][j]
				var tone=[WOOD,OAK,BRASS,colors,OAK,BRASS][j]
				quad(rib(a,lo,side),rib(b,lo,side),rib(b,hi,side),rib(a,hi,side),tone)
			var p=rib(a,1.,side)
			var q=rib(b,1.,side)
			beam(p,q,.009,BRASS)
			if i%2==0: beam(rib(a,.21,side),p,.009,WOOD)
		top(rib(a,.93,-1.),rib(b,.93,-1.),rib(b,.93,1.),rib(a,.93,1.),OAK.lightened(.14 if i%2 else .21))
	beam(UP*.13,UP*.925,.018,WOOD,7)
	beam(cloth(0.,1.)-X*.047,cloth(1.,1.)+X*.047,.012,WOOD)
	beam(cloth(0.,0.),cloth(1.,0.),.009,WOOD)
	for i in 12:
		for j in 10:
			var u=i/12.
			var v=j/10.
			var tone=LINEN.darkened(.066 if i%2 else .0)
			if i in [0,11] or j==0: tone=colors
			elif i in [1,10]: tone=BRASS
			elif absf(i-5.5)+absf(j-4.5)<4.1: tone=colors
			if absf(i-5.5)+absf(j-4.5)<1.6: tone=BRASS
			quad(cloth(u,v),cloth(u+1./12.,v),cloth(u+1./12.,v+.1),cloth(u,v+.1),tone)
	for side in [-1.,1.]:
		beam(UP*.87,rib(.91,1.,side),.0056,PALE)
		beam(UP*.834,rib(-.87,1.,side),.0056,PALE)
		beam(rib(.87,.77,side),Vector3(.685,.33,.0),.015,WOOD)
		beam(rib(-.57,1.,side),rib(-.61,1.,side)+UP*.096,.013,WOOD)
	for i in 3:
		var station=X*(-.34+i*.112)+UP*.168
		beam(station-Z*.144,station+Z*.144,.021,WOOD,4)
	loft(X*.545+UP*.25,[[0.,.014,1],[.117,.02,.85],[.163,.003,1.]],BRASS)
	tri(UP*.91,UP*.812,Vector3(-.258,.845,-.066),Color("#c35131"))
	yaw_from(0,Vector3.ZERO,.39)

func villa(p,s,roof,angle,tower=false):
	var first=verts.size()
	home(p,s,roof,tower)
	var w=.125*s
	var d=.088*s
	var h=(.405 if tower else .167)*s
	for side in [-1.,1.]:
		for sx in [-1.,1.]:
			var pt=p+X*w*sx+Z*d*side
			beam(pt-UP*.036,pt+UP*h,.008*s,WOOD,4)
		var door=p+Z*side*(d+.002)
		quad(door-X*.024*s,door+X*.024*s,door+X*.024*s+UP*.092*s,door-X*.024*s+UP*.092*s,WOOD)
		beam(door+Vector3(-.03,.101,0)*s,door+Vector3(.03,.101,0)*s,.009*s,PALE)
		if tower:
			var mid=door+UP*h*.54
			beam(mid-X*w,mid+X*w,.015*s,OAK)
			for i in [-1.,0.,1.]:
				var jamb=mid+X*w*.68*i
				quad(jamb-X*.017*s,jamb+X*.017*s,jamb+Vector3(.017,-.068,0)*s,jamb+Vector3(-.017,-.068,0)*s,SLATE)
		var base=p+Z*side*d*1.05
		beam(base-X*w,base+X*w,.028*s,SLATE,5)
	yaw_from(first,p,angle)

func strip(land,p,q):
	var start=land.anchor(p)
	var finish=land.anchor(q)
	var x=Vector2(start.x,start.z)
	var z=Vector2(finish.x,finish.z)
	var tangent=(z-x).normalized()
	var right=tangent.orthogonal()
	var bend=sin((p+q)*79.7)*.089
	var last=[]
	var prev_bridge=false
	for i in 33:
		var t=i/32.
		var pos=x.lerp(z,t)+right*sin(t*PI)*bend
		var bridge=land.height(pos)<.063
		var row=[]
		for j in [-1.,-.75,-.48,.48,.75,1.]:
			var loc=pos+right*j*(.081 if not bridge else .106)
			var pt=land.point(loc,.021)
			pt.y=maxf(.087,pt.y)
			row.append(pt)
		if last.size():
			if bridge or prev_bridge:
				top(last[0],row[0],row[5],last[5],OAK if i%2 else Color("#bc8655"))
				for k in [0,5]:
					if i%3==0: beam(row[k]-UP*.15,row[k]+UP*.074,.013,WOOD,5)
					beam(last[k]+UP*.051,row[k]+UP*.051,.008,WOOD,4)
			else:
				for j in 5:
					var tone=[SLATE,Color("#c99c68"),PALE,Color("#c99c68"),SLATE][j]
					top(last[j],row[j],row[j+1],last[j+1],tone.lightened(.06*sin(i*2.7)))
		last=row
		prev_bridge=bridge

func field_plot(land,p):
	var mid=land.a.pos[p]
	var across=Vector2.from_angle(p*2.43)
	var along=across.orthogonal()
	var wheat=land.a.goods[p]==1 or land.a.biome[p]==land.a.STEPPE
	var rows=[Color("#c3a340"),Color("#ebc569"),Color("#e0b74d")] if wheat else [Color("#9ba443"),Color("#acc457"),Color("#beb85a")]
	for i in 12:
		for j in 11:
			var here=mid+across*(i-6.)*.088+along*(j-5.5)*.078
			var d=across*.088
			var h=along*.078
			if land.height(here)<.074 or land.height(here+d+h)<.074: continue
			if land.height(here)>.49: continue
			var a=land.point(here,.021)
			var b=land.point(here+d,.021)
			var c=land.point(here+d+h,.021)
			var e=land.point(here+h,.021)
			top(a,b,c,e,Color("#9c703e"))
			if i==5: continue
			var tone=rows[(i/3)%3].lightened(.06*sin(j*.87))
			top(a.lerp(b,.06)+UP*.011,a.lerp(b,.90)+UP*.011,e.lerp(c,.90)+UP*.011,e.lerp(c,.06)+UP*.011,tone)
			for k in 3:
				var stem=a.lerp(b,.13+.25*k)
				var ear=stem+UP*(.039+.009*cos(j*23.5+k))
				top(stem,ear,ear+(e-a),stem+(e-a),tone.lightened(.16))
	for edge in [-1.,1.]:
		var last=null
		for t in 6:
			var pos=mid+along*edge*.46+across*(t-2.5)*.215
			if land.height(pos)<.08 or land.height(pos)>.46:
				last=null
				continue
			var post=land.point(pos)
			beam(post-UP*.014,post+UP*.078,.011,WOOD)
			if last!=null: beam(last+UP*.048,post+UP*.048,.0075,OAK)
			last=post
