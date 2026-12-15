extends RefCounted
const Atlas=preload("res://core/atlas.gd")
const PALETTE=["#438a91","#7fb399","#9aba59","#dcb45b","#51753c","#397547","#968774","#97a459","#e2bb72","#dbe6e5","#689160"]
const HEIGHT=[-0.93,-0.38,0.17,0.16,0.235,0.205,2.07,0.61,0.22,0.23,0.095]
const SX=14
const SZ=12
const STEP=Vector2(Atlas.DX/SX,1.5/SZ)
var nx:int
var nz:int
var heights=PackedFloat32Array()
var channel=PackedFloat32Array()
var current=PackedFloat32Array()
var colors=PackedColorArray()
var mats=[]
var sea_material:ShaderMaterial
var texture:ImageTexture
var a
var root:Node3D

func mat(s:Shader):
	var m=ShaderMaterial.new()
	m.shader=s
	m.set_shader_parameter("dimensions",Vector2(a.w,a.h))
	m.set_shader_parameter("vision",texture)
	m.set_shader_parameter("pigments",preload("res://assets/art/swatch.png"))
	mats.append(m)
	return m

func reveal(game,all=false):
	var img=Image.create(a.w,a.h,false,Image.FORMAT_RG8)
	for i in a.n:
		img.set_pixel(i%a.w,i/a.w,Color.WHITE if all else Color(game.seen[0][i],game.visible[0][i],0))
	if texture==null: texture=ImageTexture.create_from_image(img)
	else: texture.update(img)

func draw_channels():
	channel.resize(nx*nz)
	current.resize(nx*nz)
	for i in a.n:
		var j=a.river[i]
		if j<0: continue
		var l=a.pos[i]
		var v=a.pos[j]-l
		var side=v.orthogonal().normalized()*sin(i*77.53)*.29
		for step in 20:
			var t=step*.05
			var p=l+v*t+side*sin(t*PI)
			var ix=roundi(p.x/STEP.x)
			var iy=roundi(p.y/STEP.y)
			for y in range(iy-4,iy+5):
				for x in range(ix-4,ix+5):
					if y<0 or y>=nz or x<0 or x>=nx: continue
					var d=p.distance_to(Vector2(x,y)*STEP)
					var k=y*nx+x
					var strength=1.-smoothstep(.075,.365,d)
					if strength>channel[k]:
						channel[k]=strength
						current[k]=fposmod((float(a.coast_steps[i])-t)*.2,1.)

func generate(game,holder,report=Callable()):
	a=game.a
	root=holder
	nx=a.w*SX
	nz=(a.h-1)*SZ+1
	reveal(game)
	draw_channels()
	var peaks=a.noise_at(907,1.9)
	var broad=a.noise_at(856,0.76)
	var rock=a.noise_at(419,4.8)
	var palette=PackedColorArray()
	var base=PackedFloat32Array()
	for i in a.n:
		var b=a.biome[i]
		palette.append(Color(PALETTE[b])*(1.0+.083*sin(i*3.7)))
		base.append(HEIGHT[b]*(1.0+.19*sin(i*41.31)))
	heights.resize(nx*nz)
	colors.resize(nx*nz)
	for y in nz:
		if report.is_valid() and y%20==0:
			report.call(.06+.38*y/nz)
			await root.get_tree().process_frame
		var row=mini(y/SZ,a.h-2)
		var bottom=float(y-row*SZ)/SZ
		var odd=row&1
		for x in nx:
			# Triangular interpolation of three hex centres, with eased biome boundaries.
			var left=float(x)/SX-.5*odd-.5*bottom
			var col=floori(left)
			var u=left-col
			var v=bottom
			var p0=row*a.w+clampi(col,0,a.w-1)
			var p1=row*a.w+clampi(col+1,0,a.w-1)
			var p2=(row+1)*a.w+clampi(col+odd,0,a.w-1)
			if u+v>1.0:
				p0=(row+1)*a.w+clampi(col+odd+1,0,a.w-1)
				u=1.0-bottom
				v=1.0-(left-col)
			var w=1.-u-v
			var weights=Vector3(w,u,v)
			var sharpen=weights*weights
			weights=weights.lerp(sharpen/maxf(.01,sharpen.x+sharpen.y+sharpen.z),.58)
			var h=Vector3(base[p0],base[p1],base[p2]).dot(weights)
			var p=Vector2(x,y)*STEP
			var grain=rock.get_noise_2dv(p)
			var ridges=peaks.get_noise_2dv(p)
			var noise=broad.get_noise_2dv(p)
			var c=palette[p0]*weights.x+palette[p1]*weights.y+palette[p2]*weights.z
			var idx=y*nx+x
			colors[idx]=c*(1.+.145*noise+.08*ridges+.044*grain)
			var rugged=smoothstep(.24,1.4,h)
			h+=noise*.116+ridges*.054+grain*.025+(.29*grain+.51*ridges+.28*noise)*rugged
			if h>.71:
				var gully=1.-absf(peaks.get_noise_2d(p.x*.95+noise*.39,p.y*1.4+noise*.32))
				h+=smoothstep(.71,1.66,h)*(.52*gully*gully-.235+.15*grain)
			if channel[idx]>0.: h=minf(h,lerpf(.29,-.19,channel[idx])+.02*grain)
			heights[idx]=h
	var earth=mat(preload("res://world/earth.gdshader"))
	sea_material=mat(preload("res://world/sea.gdshader"))
	for iz in range(0,nz-1,120):
		for ix in range(0,nx-1,140):
			chunk(ix,iz,mini(141,nx-ix),mini(121,nz-iz),earth,sea_material)
			if report.is_valid():
				report.call(.44+.36*(float(iz)+120.*ix/nx)/nz)
				await root.get_tree().process_frame

func chunk(ox,oz,w,h,earth,sea):
	var verts=PackedVector3Array()
	var water=PackedVector3Array()
	var norms=PackedVector3Array()
	var pigment=PackedColorArray()
	var depth=PackedColorArray()
	var idx=PackedInt32Array()
	var wet=PackedInt32Array()
	for y in h:
		for x in w:
			var k=(oz+y)*nx+ox+x
			var p=Vector2(ox+x,oz+y)*STEP
			var ht=heights[k]
			verts.append(Vector3(p.x,ht,p.y))
			water.append(Vector3(p.x,.001,p.y))
			var l=heights[maxi(0,k-1)]-heights[mini(k+1,heights.size()-1)]
			var z=heights[maxi(0,k-nx)]-heights[mini(k+nx,heights.size()-1)]
			norms.append(Vector3(l,.25,z).normalized())
			pigment.append(colors[k])
			depth.append(Color(clampf(.06-ht,0.,1.),.5+.5*cos(TAU*current[k]),channel[k],.5+.5*sin(TAU*current[k])))
			if x+1<w and y+1<h:
				var j=y*w+x
				var tri=PackedInt32Array([j,j+1,j+w,j+1,j+w+1,j+w])
				idx.append_array(tri)
				if minf(minf(ht,heights[k+1]),minf(heights[k+nx],heights[k+nx+1]))<.05: wet.append_array(tri)
	emit(verts,norms,pigment,idx,earth)
	if wet.size(): emit(water,[],depth,wet,sea)

func emit(v,n,c,t,material):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_INDEX]=t
	if n.size(): arrays[Mesh.ARRAY_NORMAL]=n
	arrays[Mesh.ARRAY_COLOR]=c
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=material
	if not n.size(): node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)

func height(p:Vector2)->float:
	var g=p/STEP
	var x=clampi(floori(g.x),0,nx-2)
	var y=clampi(floori(g.y),0,nz-2)
	var k=y*nx+x
	return lerpf(lerpf(heights[k],heights[k+1],g.x-x),lerpf(heights[k+nx],heights[k+nx+1],g.x-x),g.y-y)

func point(p:Vector2,offset=0.0)->Vector3:
	return Vector3(p.x,maxf(0.,height(p))+offset,p.y)

func anchor(i:int)->Vector3:
	var p=a.pos[i]
	if a.biome[i]<=Atlas.REEF: return Vector3(p.x,.012,p.y)
	if a.river[i]>=0:
		var tangent=(a.pos[a.river[i]]-p).normalized().orthogonal()
		var left=p+tangent*.39
		var right=p-tangent*.39
		p=left if height(left)>height(right) else right
	return point(p)
