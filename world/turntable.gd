extends SubViewport
# A separate illuminated studio. It never touches the main camera or fog texture.
const Sculptor=preload("res://world/greatworks.gd")
var specimen=MeshInstance3D.new()
var current=-1
var stock={}
var spinning=true
var angle=.38

func _ready():
	size=Vector2i(880,566)
	own_world_3d=true
	transparent_bg=true
	msaa_3d=Viewport.MSAA_4X
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#d4e8ff")
	env.ambient_light_energy=.57
	env.ssao_enabled=true
	env.ssao_radius=.11
	env.ssao_intensity=2.5
	var camera=Camera3D.new()
	camera.environment=env
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=1.98
	camera.far=12.
	add_child(camera)
	camera.current=true
	camera.position=Vector3(0.,2.09,3.29)
	camera.look_at(Vector3(0,.43,0),Vector3.UP)
	for main in [true,false]:
		var sun=DirectionalLight3D.new()
		sun.rotation_degrees=Vector3(-43.,-32.,0.) if main else Vector3(-17.,133.,0.)
		sun.light_color=Color("#fff0da") if main else Color("#c6edff")
		sun.light_energy=1.18 if main else .81
		sun.shadow_enabled=main
		sun.directional_shadow_max_distance=8.
		sun.shadow_normal_bias=.3
		add_child(sun)
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.71
	specimen.material_override=mat
	add_child(specimen)

func show_work(k):
	if not stock.has(k):
		var model=Sculptor.new()
		model.draw_work(k,Color("#8f3436"))
		for j in model.verts.size(): model.verts[j].y=maxf(model.verts[j].y,-.062)
		model.drum(Vector3.DOWN*.115,.791,.065,Color("#634431"),32)
		model.ring(Vector3.DOWN*.093,Vector3.UP,.797,.011,model.GILT,48)
		stock[k]=model.mesh()
	if k!=current:
		current=k
		specimen.mesh=stock[k]
		angle=.36
		specimen.rotation.y=angle
	render_target_update_mode=SubViewport.UPDATE_ALWAYS

func park():
	render_target_update_mode=SubViewport.UPDATE_DISABLED

func _process(delta):
	if render_target_update_mode==SubViewport.UPDATE_DISABLED or not spinning: return
	angle+=delta*.218
	specimen.rotation.y=angle
