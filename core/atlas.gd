extends RefCounted
# Odd-r point-up cells. Each tile has a stable row-major id.
const SEA=0
const REEF=1
const MEADOW=2
const STEPPE=3
const FOREST=4
const JUNGLE=5
const PEAK=6
const HILL=7
const DUNE=8
const ICE=9
const MARSH=10
const COST=[99,99,1,1,2,2,99,2,1,2,2]
const NAMES=[["远洋","Ocean"],["浅海","Shoals"],["草原","Meadow"],["平原","Prairie"],["森林","Forest"],["雨林","Rainforest"],["山脉","Alpine peaks"],["丘陵","Hills"],["沙漠","Desert"],["雪原","Snowfield"],["沼泽","Marsh"]]
const GOODS=[["",""],["小麦","Wheat"],["铜矿","Copper"],["琥珀","Amber"],["鱼群","Fish"]]
const BASE=[Vector3i(0,0,0),Vector3i(1,0,1),Vector3i(3,0,0),Vector3i(2,1,0),Vector3i(1,2,0),Vector3i(2,1,1),Vector3i(0,0,0),Vector3i(0,3,0),Vector3i(0,1,1),Vector3i(0,1,0),Vector3i(2,0,1)]
const BONUS=[Vector3i.ZERO,Vector3i(2,0,0),Vector3i(0,2,0),Vector3i(0,0,3),Vector3i(2,0,0)]
const DX=1.7320508075688772
var w:int
var h:int
var n:int
var key:int
var style:int
var biome=PackedInt32Array()
var goods=PackedInt32Array()
var river=PackedInt32Array()
var elevation=PackedFloat32Array()
var near=[]
var starts=[]
var pos=PackedVector2Array()
var coast_steps=PackedInt32Array()
var config:Dictionary

func cell(x:int,y:int)->int:
	return y*w+x if x>=0 and y>=0 and x<w and y<h else -1

func axial(i:int)->Vector2i:
	var r=i/w
	return Vector2i(i%w-(r>>1),r)

func distance(a:int,b:int)->int:
	var d=axial(a)-axial(b)
	return maxi(maxi(absi(d.x),absi(d.y)),absi(d.x+d.y))

func closest(p:Vector2)->int:
	var row=roundi(p.y/1.5)
	var best=-1
	var d=1.001
	for y in range(row-1,row+2):
		var x=roundi(p.x/DX-0.5*(y&1))
		var j=cell(x,y)
		if j>=0 and pos[j].distance_squared_to(p)<d:
			best=j
			d=pos[j].distance_squared_to(p)
	return best

# Immutable, geometry-only neighborhoods. Reused by sight and route scoring.
var circles={}
func radius(i:int,r:int)->Array:
	var key_id=i+r*n
	if circles.has(key_id): return circles[key_id]
	var a=[]
	var y=i/w
	for v in range(maxi(y-r,0),mini(y+r+1,h)):
		for u in range(maxi(i%w-r,0),mini(i%w+r+1,w)):
			var j=v*w+u
			if distance(i,j)<=r: a.append(j)
	a.make_read_only()
	circles[key_id]=a
	return a

func walk(i:int)->bool:
	return i>=0 and i<n and COST[biome[i]]<99

func income(i:int)->Vector3i:
	return BASE[biome[i]]+BONUS[goods[i]]+Vector3i(1 if river[i]>=0 else 0,0,0)

func noise_at(offset:int,freq:float)->FastNoiseLite:
	var noise=FastNoiseLite.new()
	noise.seed=key+offset
	noise.frequency=freq
	noise.fractal_octaves=3
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return noise

func build(options:Dictionary):
	circles.clear()
	config=options.duplicate()
	key=options.seed
	w=options.width
	h=options.height
	n=w*h
	var rng=RandomNumberGenerator.new()
	rng.seed=key
	style=options.style if options.style<4 else rng.randi_range(0,3)
	var land=noise_at(0,0.051)
	var wet=noise_at(293,0.083)
	var rise=noise_at(145,0.106)
	var lat=noise_at(778,0.067)
	near.clear()
	starts.clear()
	elevation.resize(n)
	biome.resize(n)
	goods.resize(n)
	river.resize(n)
	river.fill(-1)
	pos.resize(n)
	coast_steps.resize(n)
	coast_steps.fill(999)
	var queue=[]
	for i in n:
		var x=i%w
		var y=i/w
		var u=(x+0.5)/w*2.0-1
		var v=(y+0.5)/h*2.0-1
		var p=Vector2((x+0.5*(y&1))*DX,1.5*y)
		pos[i]=p
		var ns=[]
		for j in [cell(x+1,y),cell(x-1,y),cell(x+(y&1),y+1),cell(x+(y&1)-1,y+1),cell(x+(y&1),y-1),cell(x+(y&1)-1,y-1)]:
			if j>=0: ns.append(j)
		near.append(ns)
		var d=sqrt(u*u+v*v*0.82)
		var e=land.get_noise_2dv(p)*0.61
		match style:
			0: e+=0.60-0.75*d
			1: e+=0.29-0.23*d-0.48*exp(-85.0*pow(u+0.12*sin(5*v),2))
			2: e+=0.005+0.21*rise.get_noise_2dv(p)
			3: e+=minf(0.31,(d-0.38)*1.7)
		e-=maxf(0.0,maxf(absf(u),absf(v))-0.84)*3.7
		if x==0 or y==0 or x==w-1 or y==h-1: e=-0.42
		var moisture=wet.get_noise_2dv(p)+(options.climate-1)*0.16
		var warmth=1-absf(v)+lat.get_noise_2dv(p)*0.27
		var high=rise.get_noise_2dv(p)+maxf(e,0)*0.46
		var b=MEADOW
		if e<0:
			b=SEA
			queue.append(i)
			coast_steps[i]=0
		elif high>0.51: b=PEAK
		elif warmth<0.234: b=ICE
		elif high>0.305: b=HILL
		elif moisture< -0.25 and warmth>0.47: b=DUNE
		elif moisture>0.23 and e<0.116: b=MARSH
		elif moisture>0.19 and warmth>0.69: b=JUNGLE
		elif moisture>0.085: b=FOREST
		elif moisture< -0.056: b=STEPPE
		biome[i]=b
		elevation[i]=e
		goods[i]=0
	var cursor=0
	while cursor<queue.size():
		var i=queue[cursor]
		cursor+=1
		for j in near[i]:
			if coast_steps[j]>coast_steps[i]+1:
				coast_steps[j]=coast_steps[i]+1
				queue.append(j)
			if biome[i]==SEA and biome[j]>REEF: biome[i]=REEF
	for i in n:
		var b=biome[i]
		if rng.randf()<[0.08,0.18,0.31][options.wealth]:
			if b==REEF: goods[i]=4
			elif b in [MEADOW,STEPPE]: goods[i]=1
			elif b==HILL or b==DUNE: goods[i]=2
			elif b in [JUNGLE,FOREST,MARSH]: goods[i]=3
	# Trace a drainage forest. Each link reduces distance to sea, so cycles are impossible.
	queue.reverse()
	var springs=[]
	for i in queue:
		if coast_steps[i]<3 or biome[i]==PEAK or biome[i]==ICE: continue
		if springs.any(func(k): return distance(k,i)<6): continue
		springs.append(i)
		var at=i
		while coast_steps[at]>0 and river[at]<0:
			var best=-1
			var score=999.0
			for j in near[at]:
				if coast_steps[j]>=coast_steps[at]: continue
				var val=elevation[j]+rng.randf()*0.31+(4 if biome[j]==PEAK else 0)
				if val<score:
					best=j
					score=val
			if best<0 or biome[best]==PEAK: break
			river[at]=best
			at=best
	# Guarantee enough viable, well-spaced capitals even on an archipelago.
	for owner in options.players:
		var best=-1
		var top=-1e8
		for i in n:
			if not walk(i) or biome[i] in [ICE,MARSH,DUNE]: continue
			var sep=100
			for start in starts: sep=mini(sep,distance(i,start))
			if sep<7: continue
			var count=0
			var score=rng.randf()*2.0+minf(sep,15)*0.85
			if biome[i] in [MEADOW,STEPPE]: score+=5
			if river[i]>=0: score+=7
			if coast_steps[i]<=2: score+=4
			var kinds={}
			for j in near[i]:
				if walk(j): count+=1
				kinds[biome[j]]=true
				var out=income(j)
				score+=minf(4,out.x+out.y+out.z)*0.45
			score+=kinds.size()*1.35
			if count<4: score-=30
			if score>top:
				top=score
				best=i
		assert(best>=0)
		starts.append(best)
