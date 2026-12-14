extends "res://world/craft.gd"
# Local-coordinate profiles. The two bearings have independent pivots in settlements.gd.
const MARBLE=Color("#f4dfb2")
const TERRACOTTA=Color("#b84d2e")
const PATINA=Color("#318080")
const SHADE=Color("#403942")
const BASALT=Color("#645450")
const WINE=Color("#a52937")
const GILT=Color("#ffbf44")

func radial(angle):
	return Vector3(cos(angle),0.,sin(angle))

func scale_local(s):
	for i in verts.size(): verts[i]*=s

func ring(p,normal,r,width,tone,steps=32):
	normal=normal.normalized()
	var d=normal.cross(X if absf(normal.x)<.9 else UP).normalized()*r
	for j in steps:
		var left=d.rotated(normal,TAU*j/steps)
		var right=d.rotated(normal,TAU*(j+1)/steps)
		beam(p+left,p+right,width,tone,5)

func plinth(p,r,h=0.,sides=16):
	loft(p,[[h-.46,r*.96,1],[h-.04,r,.76],[h-.023,r,1],[h-.023,r*.93,.75],[h,r*.93,1],[h,.0,1.08]],PALE,sides)

func spire(p,r,h):
	loft(p,[[0,r,.82],[.21*h,r,.94],[.26*h,r*1.21,1.3],[.36*h,r*.8,.99],[.65*h,r*.59,1.1],[h,.0,1.12]],GILT,10)

func dome(p,r,tone):
	var profile=[[0,r,1],[.052*r,1.06*r,.68],[.12*r,1.06*r,.85]]
	for j in 10:
		var a=(j+1)*PI*.05
		profile.append([(.12+sin(a))*r,cos(a)*r,.86+.017*j])
	loft(p,profile,tone,24)
	for i in 12:
		var side=radial(i*TAU/12.)
		for j in 8:
			var a=j*PI/16
			var b=a+PI/16
			var at=p+UP*r*.12
			beam(at+(UP*sin(a)+side*cos(a))*r,at+(UP*sin(b)+side*cos(b))*r,.0045,BRASS,4)
	loft(p,[[.025*r,1.08*r,1],[.084*r,1.08*r,1]],GILT,24)
	spire(p+UP*r*1.05,.021,.112)

func drape(p,side,w,h,tone):
	var across=side.cross(UP)*w*.5
	var bottom=p-UP*h+side*.016
	beam(p-across*1.3,p+across*1.3,.007,GILT)
	for i in 8:
		var a=across*(i*.25-1.)
		var b=across*(i*.25-.75)
		var u=bottom+a+side*sin(i*1.64)*.009+UP*.023*absf(i-4)*.25
		var v=bottom+b+side*sin((i+1)*1.64)*.009+UP*.023*absf(i-3)*.25
		quad(p+b,p+a,u,v,BRASS if i in [0,7] else tone)
		beam(u,v,.004,GILT,4)
	var center=bottom+UP*h*.58+side*.018
	for j in 4:
		var wide=across*.72
		var tall=UP*w*.46
		var d=[wide,tall,-wide,-tall,wide]
		tri(center,center+d[j],center+(d[j]+d[j+1])*.27,GILT)
		tri(center,center+(d[j]+d[j+1])*.27,center+d[j+1],GILT)

func gallery(p,r,h,n,tone,flags=false):
	loft(p,[[0,r*.83,1],[.04,r*.84,.55],[h-.024,r*.81,.93],[h-.017,r*1.09,.64],[h,r*1.09,1],[h,0,1.04]],tone,n*2)
	for j in n:
		var a=radial(TAU*j/n)
		var b=radial(TAU*(j+1)/n)
		var left=a*r
		var right=b*r
		var half=(right-left)*.5
		var center=p+(left+right)*.5+UP*(h-half.length()-.011)
		var post=p+left
		loft(post,[[0,.024,1],[.023,.025,.86],[.028,.015,1],[h-.042,.013,1],[h-.036,.024,.92],[h-.01,.027,1.15]],MARBLE,7)
		for k in 8:
			var t=PI*k/8
			var y=t+PI/8
			var x0=center+half*cos(t)
			var x1=center+half*cos(y)
			var q=x0+UP*half.length()*sin(t)
			var s=x1+UP*half.length()*sin(y)
			quad(q,s,x1+UP*half.length(),x0+UP*half.length(),MARBLE.darkened(.08 if k%2 else 0.))
			beam(q,s,.007,PALE,4)
		if flags and j%3==0: drape(post+UP*(h-.01)+a*.031,a,.074,.9*h,tone)

func cypress(p,s):
	loft(p,[[-.12,.025,1],[.11*s,.018,1]],WOOD,5)
	for j in 3:
		var at=p+UP*s*(.042+.096*j)
		var radius=(.086-j*.015)*s
		loft(at,[[0,.025,.55],[.069*s,radius,.74],[.156*s,.83*radius,.93],[.257*s,.31*radius,1.03],[.28*s,0.,1.08]],Color("#305837").lightened(.045*j),9,.25,j)

func palace(pop,tone):
	var p=Vector3.ZERO
	plinth(p,.345,.053,12)
	gallery(p+UP*.053,.259,.225,12,tone,true)
	loft(p,[[.276,.235,1],[.319,.209,.91],[.319,.169,1.07],[.348,.169,1],[.349,0.,1.07]],MARBLE,16)
	gallery(p+UP*.349,.146,.172,12,tone)
	dome(p+UP*.521,.162,GILT if pop>2 else PATINA)
	for j in 4:
		var at=radial(j*PI*.5+.785)*.274
		loft(at,[[0,.065,1],[.296,.054,1],[.319,.066,.73],[.345,.061,1],[.348,0.,1.06]],MARBLE,8)
		if pop>=4: dome(at+UP*.345,.065,tone)
		else: spire(at+UP*.345,.035,.112)
	for i in 7:
		var a=Z*(.31+.023*i)
		var h=.088-.018*i
		top(a-X*.078+UP*h,a+X*.078+UP*h,a+X*.078+Z*.024+UP*h,a-X*.078+Z*.024+UP*h,MARBLE)
		quad(a-X*.078+UP*(h-.02),a+X*.078+UP*(h-.02),a+X*.078+UP*h,a-X*.078+UP*h,PALE)
	if pop<3: scale_local(.81)
	yaw_from(0,p,-.14)

func mill():
	plinth(Vector3.ZERO,.397,.026,12)
	villa(-Z*.086,1.9,TERRACOTTA,0.)
	villa(-X*.266,1.22,TERRACOTTA,-.28)
	villa(X*.252-Z*.18,1.06,TERRACOTTA,1.57)
	for j in 3:
		cypress(Vector3(-.33+j*.26,0,-.307),1.12+j*.13)
	for x in [-.12,.12]:
		beam(Vector3(x,.008,.147),Vector3(x,.237,.181),.024,WOOD)
		beam(Vector3(x,.008,.304),Vector3(x,.237,.181),.021,OAK)
	beam(Vector3(-.145,.211,.181),Vector3(.145,.211,.181),.022,BRASS)
	for i in 16:
		var u=Vector3(-.096,.063,.046+.036*i)
		var v=u+X*.192
		top(u,v,v+Z*.037,u+Z*.037,Color("#55b9be").lightened(.09*sin(3.*i)))
		for a in [u,v]: beam(a,a+Z*.037,.021,BASALT)

func wheel():
	for j in [-1.,1.]:
		var pivot=X*.067*j
		ring(pivot,X,.174,.013,WOOD,22)
		ring(pivot,X,.138,.009,OAK,22)
		for k in 12: beam(pivot,pivot+Z.rotated(X,k*PI/6.)*.154,.011,OAK)
	for i in 22:
		var p=Z.rotated(X,i*PI/11)
		quad(p*.147-X*.08,p*.147+X*.08,p*.19+X*.08,p*.19-X*.08,PALE)

func academy():
	plinth(Vector3.ZERO,.481,.049)
	gallery(UP*.049,.366,.212,16,PATINA)
	loft(UP*.261,[[0,.278,1],[.058,.267,.92],[.058,0.,1]],MARBLE,16)
	for j in 3:
		var d=radial(j*TAU/3+.54)
		var place=d*.366+UP*.18
		gallery(place,.112,.159,9,BLUE)
		dome(place+UP*.159,.124,PATINA)
	loft(UP*.319,[[0,.138,1],[.048,.133,.96],[.131,.065,.82],[.179,.057,1],[.19,0.,1]],PALE,16)
	for j in range(4):
		var d=radial(PI*j*.5+.54)
		beam(UP*.337+d*.16,UP*.626+d*.218,.018,GILT,6)

func orrery():
	loft(Vector3.ZERO,[[-.078,0,1],[-.054,.06,1],[0,.08,1],[.055,.058,1],[.078,0,1]],GILT,16)
	beam(-UP*.306,UP*.318,.011,GILT)
	for axis in [UP,X,Vector3(.55,.66,.46).normalized(),Vector3(-.44,.88,.23).normalized()]:
		ring(Vector3.ZERO,axis,.234,.012,BRASS,32)
	for i in 16:
		var d=radial(i*PI/8.)
		beam(d*.223,d*(.274 if i%4==0 else .248),.006,GILT)

func beacon(tone):
	plinth(Vector3.ZERO,.286,.104,10)
	var p=UP*.104
	loft(p,[[0,.197,1],[.049,.19,.86],[.063,.174,1],[.534,.108,1],[.568,.157,.72],[.591,.154,1],[.591,0.,1]],MARBLE,16)
	for i in 3:
		var r=.178-i*.018
		loft(p+UP*(.078+.139*i),[[0,r,1],[.069,r-.009,1]],TERRACOTTA,16)
		loft(p+UP*(.15+.139*i),[[0,r-.007,1],[.012,r-.007,.84]],PALE,16)
	for j in 8:
		var d=radial(j*PI/4)
		beam(p+UP*.59+d*.111,p+UP*.743+d*.111,.012,SHADE)
		beam(p+UP*.59+d*.149,p+UP*.65+d*.149,.007,WOOD)
		if j%2==0: drape(p+UP*.191+d*.177,d,.07,.168,tone)
	ring(p+UP*.65,UP,.149,.007,BRASS)
	loft(p,[[.592,.062,1],[.636,.085,1],[.727,.049,1]],Color("#fff19b")*1.36,10)
	dome(p+UP*.738,.132,PATINA)
	for j in 24:
		var a=Vector3(-.52+.045*j,.087,.263)
		beam(a,a+Z*.20,.029,OAK if j%3 else PALE,5)
		if j%5==0: beam(a-UP*.21,a+UP*.092,.021,WOOD)
	for i in [-1.,1.]: villa(X*.3*i+Z*.094+UP*.083,.76,TERRACOTTA,.21)

func foundry():
	plinth(Vector3.ZERO,.466,.036,10)
	villa(-Z*.06,1.85,BASALT,.0)
	villa(X*.256+Z*.144,1.13,TERRACOTTA,PI/2.)
	villa(-X*.274+Z*.091,1.24,BASALT,.0)
	for j in 3:
		var p=Vector3(-.21+j*.21,0.,-.217)
		var h=[.65,.83,.51][j]
		loft(p,[[-.09,.118,1],[.241,.105,.76],[h-.077,.063,1.15],[h-.051,.083,.92],[h,.08,1],[h,.056,.77],[h-.1,.053,.53],[h-.1,0.,.14]],Color("#ab5234"),12)
		for k in 6:
			var r=.111-k*.008
			loft(p+UP*(.21+float(k)*(h-.29)*.2),[[0,r,1],[.017,r,1]],BASALT if k<5 else PALE,12)
	for j in 3:
		var p=X*(j-1)*.134+Z*.15
		loft(p,[[0,.085,1],[.147,.078,1],[.197,.062,1],[.242,0.,.92]],BASALT,8)
		quad(p+Z*.085-X*.039,p+Z*.085+X*.039,p+Z*.085+X*.039+UP*.136,p+Z*.085-X*.039+UP*.136,Color("#ff8126")*1.4)
		for i in 7:
			var d=radial(i*PI/7)
			beam(p+X*d.x*.056+Z*.086+UP*(.126+.057*d.z),p+X*d.x*.05+Z*.09+UP*.13,.009,TERRACOTTA)
	for i in 16:
		var p=Vector3(.28*cos(i*2.4),.05,.30+.063*sin(i*2.4))
		stone(p,.041+.013*(i%3),Color("#874731") if i%3 else BASALT)

func theater():
	plinth(Vector3.ZERO,.51,.037,24)
	for j in 28:
		var a=radial(PI*.967+PI*1.066*j/28)
		var b=radial(PI*.967+PI*1.066*(j+1)/28)
		var step=j%7==0
		for k in 7:
			var r=.142+k*.047
			var p=UP*(.059+.036*k)
			var tone=MARBLE if step else (PALE if k%2 else Color("#d2835a"))
			quad(p+a*r-UP*.039,p+a*r,p+b*r,p+b*r-UP*.039,tone.darkened(.20))
			top(p+a*r,p+b*r,p+b*(r+.047),p+a*(r+.047),tone)
			if not step and (k+j)%3==0:
				var at=p+(a+b)*.5*(r+.029)
				loft(at,[[0,.018,1],[.035,.014,.8],[.055,0.,1]],BLUE if j%2 else WINE,5)
		quad(a*.47-UP*.16,b*.47-UP*.16,b*.47+UP*.282,a*.47+UP*.282,MARBLE)
		beam(a*.461+UP*.296,b*.461+UP*.296,.021,BRASS)
		if j%2==0:
			loft(a*.446+UP*.279,[[0,.034,1],[.019,.031,.73],[.034,.021,1],[.175,.018,1],[.194,.028,.84],[.21,.026,1]],MARBLE)
			beam(a*.451+UP*.49,radial(PI*.967+PI*1.066*(j+2)/28)*.451+UP*.49,.03,TERRACOTTA)
			if j%4==0: drape(a*.41+UP*.485,-a,.082,.163,WINE)
	for i in 4:
		beam(X*-.25+Z*(.26+i*.042)+UP*.078,X*.25+Z*(.26+i*.042)+UP*.078,.032,OAK)
	for s in [-1.,1.]: cypress(X*.386*s+Z*.201,.98)

func stakes(tone):
	for j in 8:
		var a=radial(j*PI*.25)*.316
		var b=radial((j+1)*PI*.25)*.316
		beam(a-UP*.25,a+UP*.232,.019,WOOD)
		beam(a+UP*.166,b+UP*.166,.011,OAK)
		beam(a,b+UP*.166,.009,PALE)
	for j in 6: beam(X*-.16+UP*.061+Z*j*.04,X*.146+UP*.061+Z*j*.04,.021,OAK)
	beam(-Z*.15,-Z*.15+UP*.54,.012,BRASS)
	drape(-Z*.132+UP*.53,Z,.146,.184,tone)

# A two-sided draft harness and pack animal. The head and neck are separately
# angled so that the silhouette reads from the orthographic camera.
func mule(p):
	var chestnut=Color("#915632")
	var dark=Color("#432d23")
	loft(p,[[.132,0.,1],[.164,.068,.78],[.22,.092,.97],[.265,.071,1.06],[.282,.031,1.13],[.287,0,1]],chestnut,12,.035,0,1.71)
	for i in [-1.,1.]:
		for j in [-1.,1.]:
			var hip=p+Vector3(.041*i,.19,.093*j)
			var knee=hip+Vector3(.009*i,-.096,.021*i*j)
			var foot=p+Vector3(.057*i,.01,j*.115+.014*i)
			beam(hip,knee,.023,chestnut,7)
			beam(knee,foot,.014,dark,6)
			loft(foot,[[-.008,.023,.54],[.021,.019,1],[.023,.001,1]],dark,7)
	var poll=p+Vector3(.012,.351,.157)
	var nose=p+Vector3(.026,.29,.251)
	beam(p+UP*.205+Z*.08,poll,.061,chestnut,8)
	beam(p+UP*.267+Z*.064,poll+UP*.021-Z*.025,.026,dark)
	beam(poll,nose,.057,chestnut,10)
	loft(nose,[[-.042,.01,.76],[0.,.046,1],[.034,.032,1],[.038,.0,1]],PALE,9)
	for side in [-1.,1.]:
		var ear=poll+X*side*.028+UP*.025
		var eye=poll+X*side*.05+Z*.034
		loft(ear,[[0.,.018,1],[.047,.015,.91],[.092,.0,1]],dark,6)
		loft(eye,[[-.01,.0,1],[.002,.011,1],[.012,.0,.8]],SHADE,5)
		beam(eye-UP*.013,nose+X*side*.049,.008,WOOD)
		beam(nose+X*side*.049,p+X*side*.11-Z*.196+UP*.197,.006,WOOD)
	beam(nose-X*.052+Z*.036,nose+X*.052+Z*.036,.009,BRASS)
	beam(p+UP*.241-Z*.147,p+UP*.078-Z*.196,.016,dark)
	loft(p,[[.191,.098,1],[.239,.095,1],[.285,.064,.94],[.295,.0,1]],BLUE,10,.0,.0,.77)
	beam(p-X*.098+UP*.243,p+X*.098+UP*.243,.044,OAK)
	for i in [-1.,1.]: beam(p+X*i*.11+UP*.201,p+X*i*.11-Z*.338+UP*.152,.009,WOOD)

func expedition(scout):
	caravan(scout)
	if not scout:
		mule(Z*.395)
		var q=Z*.244
		for n in 14:
			var a=n*PI/14.
			var b=(n+1)*PI/14.
			var v=q+Vector3(.164*cos(a),.212+.167*sin(a),0.)
			var w=q+Vector3(.164*cos(b),.212+.167*sin(b),0.)
			beam(v,w,.008,PALE,5)
			tri(v,w,q+UP*.216,Color("#a87344") if n%3 else WOOD)
		for k in 4:
			var y=.099+.029*k
			beam(Vector3(-.17,y,.25),Vector3(.17,y,.25),.016,OAK)
		for j in [-1.,1.]:
			for side in [-1.,1.]:
				var hub=X*.205*side+Z*.154*j+UP*.098
				ring(hub,X,.089,.011,WOOD,14)
				for i in 9: beam(hub,hub+Z.rotated(X,TAU*i/9.)*.086,.006,OAK)
	else:
		mule(Vector3(-.052,0.,-.405))
		for v in [-X*.13,X*.12-Z*.12]:
			beam(v+Vector3(-.085,.284,.018),v+Vector3(-.115,.243,.076),.025,PALE)
			beam(v+Vector3(-.115,.243,.076),v+Vector3(.105,.272,.067),.031,LINEN,8)
			quad(v-X*.06+UP*.296+Z*.08,v+X*.076+UP*.285+Z*.08,v+X*.068+UP*.179+Z*.124,v-X*.076+UP*.191+Z*.119,PALE)
			for side in [-1.,1.]:
				beam(v+UP*.29+X*.081*side,v+UP*.35+X*.1*side,.011,GILT)
	yaw_from(0,Vector3.ZERO,.98)
