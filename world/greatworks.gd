extends "res://world/architecture.gd"
# Miniatures in world space. The same geometry is shown on the council's turntable.
const TEAL_TILE=Color("#168d93")
const JADE=Color("#438041")
const SPRING=Color("#3ac7d1")
const INDIGO=Color("#334478")
const INNER=Color("#502d26")
const RED=Color("#ad3f27")

func draw_work(k,paint):
	rng.seed=5817+k
	match k:
		19: hanging_gardens()
		20: wind_hall(paint)
		21: astrarium()
		22: sailgate(paint)
		23: bell_tower()
		24: glasshouse()

func drum(at,r,h,tone,sides=16):
	loft(at,[[0,r,.89],[.06*h,r,1.13],[.11*h,r*.946,.74],[.87*h,r*.946,.95],[.896*h,r,1.18],[.985*h,r,1.06],[h,r*.94,1],[h,0,.9]],tone,sides)

func column(at,w,h,tone):
	loft(at,[[0,w*1.54,.83],[.1*h,w*1.54,.93],[.15*h,w,1],[.84*h,w*.88,1],[.9*h,w*1.47,1.14],[h,w*1.47,1.04]],tone,8)
	loft(at,[[h*.76,w*.966,1],[h*.8,w*.966,1.05]],GILT,8)

func open_arch(a,b,rise,width,stone):
	var mid=(a+b)*.5
	var d=(b-a)*.5
	for i in 15:
		var t=PI*i/15.
		var u=PI*(i+1)/15.
		var p=mid+d*cos(t)+UP*rise*sin(t)
		var q=mid+d*cos(u)+UP*rise*sin(u)
		beam(p,q,width,stone if i%2 else stone.darkened(.11),7)
		beam(p+UP*width,q+UP*width,width*.19,BRASS)

func hanging_gardens():
	plinth(Vector3.ZERO,.79,.058,24)
	for tier in 3:
		var at=UP*(.06+tier*.203)
		var r=.69-tier*.155
		var n=20-tier*4
		gallery(at,r*.91,.195,n,Color("#b97045"))
		terrace(at,r,.202,MARBLE,24)
		drum(at+UP*.209,r*.94,.014,JADE,24)
		for j in n:
			var d=radial(j*TAU/n)
			var base=at+d*(r-.082)+UP*.214
			if j%(n/4)==0:
				var ortho=d.cross(UP)
				for step in 6:
					var p=base+d*(step*.013)+UP*.014
					var plus=p+d*.166-UP*.21
					var sideways=ortho*(.014*(step-2.5))
					beam(p+sideways,plus+sideways,.009,SPRING.lightened(step*.057),5)
					if step in [0,5]: beam(p+sideways-d*.038,plus+sideways,.014,MARBLE)
			elif j%2: cypress(base,.48+.13*sin(j))
			else:
				loft(base,[[0,.046,.7],[.067,.06,.92],[.128,.002,1.11]],JADE.lightened(.12),7,.17)
				lantern(base+UP*.126,.014)
	var top_at=UP*.684
	drum(top_at,.252,.05,MARBLE)
	for i in 8: column(top_at+radial(TAU*i/8.)*.157,.021,.277,MARBLE)
	loft(top_at,[[.04,.122,1],[.051,.12,1],[.051,.0,1]],SPRING,20)
	eaves(top_at+UP*.267,.264,.156,TEAL_TILE,8)
	spire(top_at+UP*.433,.034,.147)

func wind_hall(paint):
	plinth(Vector3.ZERO,.77,.05,24)
	drum(UP*.047,.606,.064,RED)
	drum(UP*.108,.52,.051,MARBLE)
	drum(UP*.151,.33,.06,PATINA)
	for j in 16:
		var a=TAU*j/16.
		var h=.56-.28*sin(a)
		var next_h=.56-.28*sin(a+TAU/16.)
		var l=radial(a)*.63+UP*.046
		var r=radial(a+TAU/16.)*.63+UP*.046
		column(l,.038,h,MARBLE)
		var crown=l+UP*h
		var end=r+UP*next_h
		open_arch(crown-UP*.111,end-UP*.111,.106,.019,MARBLE)
		beam(crown,end,.036,RED,7)
		beam(crown+UP*.03,end+UP*.03,.01,GILT)
		lantern(crown+UP*.061,.022)
		if j%3==0: drape(crown-UP*.03+radial(a)*.036,radial(a),.09,h*.58,paint)
	for j in range(-5,6):
		var p=UP*.14+X*j*.043-Z*.259
		var h=.82-absf(j)*.082
		loft(p,[[0,.019,.61],[h-.035,.019,1],[h,.025,1.19],[h+.01,0.,.52]],GILT,9)
	for d in [-1.,1.]:
		spire(Vector3(.29*d,.18,-.259),.064,.76)
	for i in 3:
		ring(UP*(.229+.024*i),UP,.152+.019*i,.009,GILT,28)

func astrarium():
	plinth(Vector3.ZERO,.77,.059,12)
	gallery(UP*.046,.565,.285,16,INDIGO,true)
	terrace(Vector3.ZERO,.624,.328,PALE,16)
	gallery(UP*.336,.395,.296,12,PATINA)
	dome(UP*.627,.394,INDIGO)
	for j in 6:
		var p=radial(j*TAU/6.+.26)*.59+UP*.06
		drum(p,.097,.319,MARBLE,8)
		column(p+UP*.31,.05,.236,PALE)
		lantern(p+UP*.56,.042)
		dome(p+UP*.568,.068,TEAL_TILE)
	var axis=Vector3(.73,.65,.12).normalized()
	ring(UP*.935,axis,.447,.014,GILT,44)
	ring(UP*.935,axis,.488,.008,BRASS,44)
	for i in 12:
		var dir=axis.cross(Z).normalized().rotated(axis,TAU*i/12.)
		lantern(UP*.935+dir*.469,.02)

func sailgate(paint):
	for s in [-1.,1.]:
		var at=X*s*.441
		plinth(at,.293,.064,10)
		drum(at+UP*.061,.241,.195,SLATE,10)
		gallery(at+UP*.248,.153,.346,8,RED)
		eaves(at+UP*.58,.267,.127,TEAL_TILE,8)
		drum(at+UP*.696,.097,.21,MARBLE,8)
		eaves(at+UP*.891,.161,.164,TEAL_TILE,8)
		spire(at+UP*1.046,.031,.172)
		for face in [-1.,1.]:
			var base=at+X*.073*s+Z*.182*face
			beam(base,base+UP*.871,.01,GILT)
			for k in 7:
				var l=k/7.
				var r=(k+1)/7.
				var a=base+UP*(.3+.561*l)+Z*.046*face*sin(PI*l)
				var b=base+UP*(.3+.561*r)+Z*.046*face*sin(PI*r)
				quad(a,b,b+X*s*.223*(1.-r),a+X*s*.223*(1.-l),LINEN if k%3 else paint)
	for s in [-1.,1.]:
		var p=UP*.347+Z*s*.084
		open_arch(p-X*.346,p+X*.346,.282,.047,MARBLE)
	beam(UP*.577-X*.449,UP*.577+X*.449,.049,RED,7)
	ring(UP*.655,Z,.102,.016,GILT)
	lantern(UP*.655,.047)

func bell_tower():
	plinth(Vector3.ZERO,.746,.045,16)
	gallery(UP*.039,.531,.237,16,RED,true)
	terrace(Vector3.ZERO,.559,.29,MARBLE,16)
	for j in 3:
		var p=UP*(.299+j*.252)
		var r=.382-.068*j
		drum(p,r*.676,.207,RED,8)
		for i in 8:
			var d=radial(i*TAU/8.)
			column(p+d*r*.785,.018,.18,MARBLE)
			lantern(p+d*r*.671+UP*.107,.024)
		eaves(p+UP*.158,r*1.19,.109,Color("#204c5c"),8)
	var tip=UP*1.056
	for j in 6: column(tip+radial(TAU*j/6.)*.115,.014,.214,RED)
	loft(tip,[[.035,.084,1],[.061,.069,.75],[.143,.054,.98],[.167,.0,.88]],BRASS,14)
	eaves(tip+UP*.192,.268,.15,TEAL_TILE,8)
	spire(tip+UP*.334,.036,.198)
	for i in 8: cypress(radial(i*PI/4.+.2)*.591+UP*.04,.78)

func glasshouse():
	plinth(Vector3.ZERO,.778,.046,24)
	for i in 6:
		var side=radial(TAU*i/6.)
		var at=side*.509+UP*.034
		drum(at,.206,.121,MARBLE,12)
		dome(at+UP*.12,.184,Color("#459e86"))
	gallery(UP*.04,.442,.36,14,TEAL_TILE)
	var center=UP*.372
	for i in 24:
		var east=radial(TAU*i/24.)
		var west=radial(TAU*(i+1)/24.)
		for j in 9:
			var lo=PI*.5*j/9.
			var hi=PI*.5*(j+1)/9.
			var a=center+east*.49*cos(lo)+UP*.687*sin(lo)
			var b=center+west*.49*cos(lo)+UP*.687*sin(lo)
			var c=center+west*.49*cos(hi)+UP*.687*sin(hi)
			var d=center+east*.49*cos(hi)+UP*.687*sin(hi)
			quad(a,b,c,d,Color("#30889b").lerp(Color("#9ae0bd"),.08*j+.08*sin(i*4+j)))
			beam(a,d,.008,MARBLE if i%3==0 else PATINA)
			beam(a,b,.006,BRASS)
	for i in 6:
		var direction=radial(i*TAU/6.)
		var foot=direction*.654+UP*.09
		var head=direction*.34+UP*.919
		beam(foot,head,.023,MARBLE)
		lantern(head,.031)
	ring(UP*1.077,UP,.166,.022,GILT)
	spire(UP*1.017,.042,.247)
