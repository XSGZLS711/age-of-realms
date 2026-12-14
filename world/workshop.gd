extends RefCounted
# Procedural miniature workshop. Closed skins follow hand-authored profiles.
var verts=PackedVector3Array()
var cols=PackedColorArray()
var normals=PackedVector3Array()
var rng=RandomNumberGenerator.new()
const UP=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const WOOD=Color("#70432c")
const BRASS=Color("#ebb75f")
const LINEN=Color("#ffedc0")
const BLUE=Color("#155274")

func tri(a:Vector3,b:Vector3,c:Vector3,color:Color):
	var n=(c-a).cross(b-a).normalized()
	if n.is_zero_approx(): return
	for v in [a,b,c]:
		verts.append(v)
		cols.append(color)
		normals.append(n)

func quad(a,b,c,d,color):
	tri(a,b,c,color)
	tri(a,c,d,color)

func loft(center:Vector3,profile:Array,tone:Color,sides=8,rough=0.,phase=0.,stretch=1.):
	var prev=[]
	var angles=[]
	for i in sides: angles.append(rng.randf_range(-1.,1.)*rough)
	for band in profile:
		var pts=[]
		for i in sides:
			var a=TAU*i/sides+phase
			var r=band[1]*(1.+angles[i]+rng.randf_range(-.38,.38)*rough)
			pts.append(center+Vector3(cos(a)*r,band[0]+r*rough*rng.randf_range(-.43,.43),sin(a)*r*stretch))
		if not prev.is_empty():
			for i in sides:
				var j=(i+1)%sides
				var paint=tone*band[2]*(1.+angles[i]*.51)
				if tone.g>tone.r and tone.g>tone.b:
					for pair in [[prev[i],prev[j],pts[j]],[prev[i],pts[j],pts[i]]]:
						var flat=(pair[2]-pair[0]).cross(pair[1]-pair[0]).normalized()
						for v in pair:
							var radial=v-center
							radial.y=.065
							normals.append(flat.lerp(radial.normalized(),.55).normalized())
							verts.append(v)
							cols.append(paint)
				else: quad(prev[i],prev[j],pts[j],pts[i],paint)
		prev=pts

func stone(p,size,color):
	var a=rng.randf()*TAU
	var lean=Vector3(.22,0.,.16)*size
	var prev=[]
	var radii=[]
	for i in 10: radii.append(rng.randf_range(.76,1.17)*size)
	for band in [[-.44,1.05,.68],[.12,1.07,.76],[.41,.94,.92],[.47,.84,.74],[.52,.91,1.],[.75,.69,.97],[.821,.56,1.19],[.883,.0,1.1]]:
		var pts=[]
		for i in 10:
			var q=a+i*PI*.2
			var h=band[0]+.171*cos(q+.5)+sin(3.*q)*.074
			pts.append(p+Vector3(cos(q),0.,.74*sin(q))*radii[i]*band[1]+(lean+UP*size)*h)
		if prev.size():
			for i in 10:
				var j=(i+1)%10
				quad(prev[i],prev[j],pts[j],pts[i],color*band[2])
		prev=pts

func pine(snow=false):
	loft(Vector3.ZERO,[[-.08,.043,1],[.53,.022,1]],WOOD,6)
	var c=Color("#235b47") if not snow else Color("#496e66")
	for i in 5:
		var r=.192-i*.027
		loft(UP*(.12+i*.123),[[.0,.045,.8],[.018,r,.57],[.093,r*.82,.88],[.275,.008,1.17]],c.lightened(i*.029),11,.24,i*1.17)
		# Independent flared branch fans break the canopy silhouette.
		for j in 12:
			var d=X.rotated(UP,j*2.4+i*1.22)
			var from=UP*(.265+i*.123)
			var tip=from+d*r*rng.randf_range(1.04,1.42)-UP*r*.71
			var mid=from.lerp(tip,.70)
			var side=d.cross(UP)*r*.41
			var tone=c.lightened(.035*i+.055*rng.randf())
			if snow: tone=Color("#c6dbdc")
			tri(from,mid+side,tip,tone)
			tri(from,tip,mid-side,tone.darkened(.12))
			for k in [-1.,1.]:
				var frond=tip.lerp(mid,.2)+side*k*.7
				var top=mid+UP*.033
				tri(from,top,frond,tone.lightened(.103))
				tri(top,tip,frond,tone.lightened(.062))
		if snow: loft(UP*(.205+i*.123),[[0.,r*.86,.84],[.048,r*.68,.88],[.205,.006,1.]],Color("#edf6ff"),9,.19)

func crown(tropical=false):
	loft(Vector3.ZERO,[[-.09,.045,1],[.49,.025,1]],WOOD,6)
	var c=Color("#276f43") if tropical else Color("#668939")
	for i in 6:
		var p=UP*(.35+.09*sin(2.*i))+Vector3(cos(i*2.4),0,sin(i*2.4))*.149
		if i==5: p=UP*.56
		var r=.184 if tropical else .159
		loft(p,[[-.10,.035,1],[-.043,r,.69],[.06,r,.94],[.139,r*.57,1.11],[.16,0.,1.17]],c.lightened(rng.randf()*.13),7,.26,i)
		for j in 13:
			var d=X.rotated(UP,j*2.4+i*.83)
			var pt=p+d*r*.82+UP*rng.randf_range(.051,.115)
			var tangent=d.cross(UP)*.05
			var leaf=(c.lightened(rng.randf()*.19))
			tri(pt-tangent,pt+UP*.073,pt+d*.076,leaf)
			tri(pt+d*.076,pt+UP*.073,pt+tangent,leaf.darkened(.07))
			var t=pt+UP*.058
			for axis in [-1.,1.]:
				tri(t,t+axis*tangent-d*.027,t+axis*tangent*1.23+d*.048-UP*.021,leaf.lightened(.095))
	if tropical:
		for i in 11:
			var d=X.rotated(UP,i*2.4)
			var tangent=d.cross(UP)*.052
			var p=UP*.61
			var end=d*.37+UP*.46
			var mid=d*.16+UP*.7
			tri(p,mid+tangent,end,Color("#69983d"))
			tri(p,end,mid-tangent,Color("#417c36"))

func grass(dry=false,reeds=false):
	var c=Color("#ca9736") if dry else Color("#73982c")
	for i in (22 if reeds else 14):
		var p=Vector3(rng.randf_range(-.105,.105),-.024,rng.randf_range(-.105,.105))
		var tilt=X.rotated(UP,i*2.4)
		var end=p+UP*rng.randf_range(.062,.147)*(2.3 if reeds else 1.)+tilt*.056
		tri(p-tilt*.016,end,p+tilt*.016,c.lightened(rng.randf()*.26))
		if reeds and i%4==0: tri(end-X*.012,end+UP*.07,end+X*.012,WOOD)
		elif i%4==0:
			var flower=LINEN if i==4 else (Color("#e4a138") if dry else Color("#dae9ff"))
			for k in 4:
				var d=X.rotated(UP,k*PI*.5)
				tri(end,end+d*.018+UP*.013,end+d.cross(UP)*.016+UP*.012,flower)

func home(p:Vector3,s:float,roof:Color,tower=false):
	var w=.125*s
	var d=.088*s
	var h=(.405 if tower else .167)*s
	var base=p-UP*.121
	var top=p+UP*h
	var wall=Color("#f4d9a1")
	var corners=[-X*w-Z*d,X*w-Z*d,X*w+Z*d,-X*w+Z*d]
	for i in 4:
		var a=corners[i]
		var b=corners[(i+1)%4]
		quad(base+a,base+b,top+b,top+a,wall)
		var t=(b-a).normalized()*.018*s
		for n in [0.25,0.73]:
			var at=p+a.lerp(b,n)*1.012+UP*(h-.085*s)
			quad(at-t,at+t,at+t+UP*.049*s,at-t+UP*.049*s,Color("#503a31"))
			tri(at-t+UP*.049*s,at+t+UP*.049*s,at+UP*.063*s,WOOD)
		quad(top+a*1.03-UP*.018,top+b*1.03-UP*.018,top+b*1.03,top+a*1.03,WOOD)
		var apex=top+UP*(.19 if tower else .098)*s
		var ridge=X*w*(0.0 if tower else .65)
		var u=apex+ridge*signf(a.x)
		var v=apex+ridge*signf(b.x)
		quad(top+a*1.19,top+b*1.19,v,u,roof)
		for k in [0.25,.5,.75]:
			var q=(top+a*1.19).lerp(u,k)
			var r=(top+b*1.19).lerp(v,k)
			quad(q,r,r+UP*.005,q+UP*.005,roof.darkened(.23))
	if tower:
		loft(top+UP*(.19*s),[[0,.013,1],[.184,.009,1]],BRASS,5)
		var f=top+UP*(.19*s+.174)
		quad(f,f+Vector3(.15,-.025,.036),f+Vector3(.118,-.099,.025),f-UP*.079,BLUE)
	else:
		loft(top+X*.063,[[.018,.026,1],[.131,.027,1],[.145,.033,.73],[.155,.003,1]],wall,4,.0,.78)

func person(p,c,scout):
	for signx in [-1,1]:
		loft(p+X*signx*.041+Z*signx*.02,[[.0,.038,1],[.09,.028,.86],[.195,.039,1]],Color("#49332d"),6)
	loft(p,[[.10,.11,1],[.15,.106,.85],[.235,.077,.97],[.29,.105,1.1],[.325,.054,1]],c,9,.08)
	loft(p,[[.193,.095,1],[.215,.094,1]],WOOD,8)
	loft(p,[[.30,.04,1],[.34,.066,1],[.413,.061,1],[.429,.002,1]],Color("#cd8556"))
	loft(p,[[.382,.094,1],[.401,.103,.78],[.413,.065,1],[.46,.044,1.05],[.47,0.,1.2]],c if scout else LINEN)
	loft(p-X*.115,[[0,.01,1],[.38,.009,1]],WOOD,5)
	loft(p-Z*.08,[[.185,.076,.86],[.29,.077,1],[.314,.027,1]],Color("#b47943"),6)
	for signx in [-1,1]:
		loft(p+X*signx*.096,[[.18,.027,1],[.275,.038,1],[.295,.008,1]],c.lightened(.22),6)

func caravan(scout=false):
	if scout:
		person(-X*.13,BLUE,true)
		person(X*.12-Z*.12,Color("#387265"),true)
	else:
		person(-X*.28+Z*.09,BLUE,false)
		person(X*.28-Z*.11,BLUE,false)
		for i in 10:
			var a=i*PI/10.
			var b=(i+1)*PI/10.
			var q=Vector3(.165*cos(a),.21+.17*sin(a),0.)
			var r=Vector3(.165*cos(b),.21+.17*sin(b),0.)
			quad(q-Z*.24,q+Z*.24,r+Z*.24,r-Z*.24,LINEN if i%3 else LINEN.darkened(.095))
			tri(q-Z*.24,r-Z*.24,UP*.21-Z*.24,WOOD)
		for signx in [-1,1]:
			var p=X*.174*signx
			quad(p-Z*.25+UP*.088,p+Z*.25+UP*.088,p+Z*.25+UP*.213,p-Z*.25+UP*.213,WOOD)
			for signz in [-1,1]:
				var hub=p*1.12+Z*.154*signz+UP*.098
				for i in 12:
					var a=Z.rotated(X,i*TAU/12.)
					var b=Z.rotated(X,(i+1)*TAU/12.)
					quad(hub+a*.092,hub+b*.092,hub+b*.071,hub+a*.071,BRASS)
					tri(hub,hub+a*.08,hub+a*.08+UP*.014,WOOD)
	var rod=Z*-.18
	loft(rod,[[.03,.015,1],[.755,.011,1]],BRASS,6)
	var f=rod+UP*.737
	quad(f,f+X*.23+Z*.07,f+X*.213+Z*.07-UP*.15,f-UP*.15,BLUE)
	tri(f+X*.23+Z*.07,f+X*.34,f+X*.213+Z*.07-UP*.15,BRASS)

func mesh():
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_COLOR]=cols
	data[Mesh.ARRAY_NORMAL]=normals
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return m
