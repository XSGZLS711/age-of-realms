extends Node3D
const Surface=preload("res://world/surface.gd")
var land=Surface.new()
var cam=Camera3D.new()
var sun=DirectionalLight3D.new()
var target=Vector3.ZERO
var focus=Vector3.ZERO
var yaw=0.
var rot=0.
var zoom=8.65
var tilt=46.
var game
var grid=false
var models=preload("res://world/settlements.gd").new()
var timer=0.
var night=false
var env=Environment.new()

func build(sim,report=Callable()):
	game=sim
	var sky=WorldEnvironment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#bc9d68")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#c3dbff")
	env.ambient_light_energy=.418
	env.ssao_enabled=true
	env.ssao_radius=.32
	env.ssao_intensity=3.0
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sky.environment=env
	add_child(sky)
	sun.light_color=Color("#fff0d5")
	sun.light_energy=1.29
	sun.shadow_enabled=true
	sun.shadow_blur=1.12
	sun.directional_shadow_max_distance=59.
	sun.directional_shadow_split_1=.59
	sun.directional_shadow_split_2=.77
	sun.directional_shadow_split_3=.87
	sun.shadow_bias=.025
	sun.shadow_normal_bias=.455
	sun.rotation_degrees=Vector3(-41,-48,0)
	add_child(sun)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=zoom
	cam.far=130.
	add_child(cam)
	cam.current=true
	await land.generate(game,self,report)
	add_child(models)
	await models.populate(land,game,report)
	look(game.a.starts[0],true)

# Scale only the 3D render target. Canvas text, hex outlines and pointer
# coordinates keep the same resolution, even in a resized Retina window.
func set_performance(fast):
	env.ssao_enabled=not fast
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL if fast else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur=.82 if fast else 1.12
	var vp=get_viewport()
	vp.msaa_3d=Viewport.MSAA_DISABLED if fast else Viewport.MSAA_4X
	vp.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if fast else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.scaling_3d_scale=.82 if fast else 1.

func look(i,immediate=false):
	var p=game.a.pos[i]
	target=Vector3(p.x,0,p.y)
	if immediate:
		focus=target
		update_cam(1.)

func toggle_grid():
	grid=not grid
	for i in 2: land.mats[i].set_shader_parameter("show_grid",grid)

func zoom_at(pixel:Vector2,factor):
	var viewport=cam.get_viewport().get_visible_rect().size
	var next=clampf(zoom*factor,3.5,29.)
	pan((pixel-viewport*.5)*(zoom-next)/viewport.y)
	zoom=next

func pan(d:Vector2):
	var right=Vector3(cos(rot),0,-sin(rot))
	var down=Vector3(sin(rot),0,cos(rot))
	target+=right*d.x+down*d.y/sin(deg_to_rad(tilt))
	target.x=clampf(target.x,1.,game.a.w*1.732-2.)
	target.z=clampf(target.z,1.,game.a.h*1.5-2.)

func update_cam(dt):
	timer+=dt
	var blend=models.night
	sun.light_energy=lerpf(1.29,.38,blend)
	sun.light_color=Color("#fff0d5").lerp(Color("#779eed"),blend)
	env.ambient_light_color=Color("#c3dbff").lerp(Color("#6788c1"),blend)
	env.ambient_light_energy=lerpf(.418,.31,blend)
	var k=1.-exp(-dt*10.)
	rot=lerp_angle(rot,yaw,k)
	focus=focus.lerp(target,k)
	var old=cam.size
	cam.size=lerpf(cam.size,zoom,k)
	if (old>=17.)!=(cam.size>=17.): models.update_lod(cam.size)
	var angle=deg_to_rad(tilt)
	cam.position=focus+Vector3(sin(rot)*cos(angle),sin(angle),cos(rot)*cos(angle))*40.
	cam.look_at(focus,Vector3.UP)
	sun.rotation_degrees.y=-48.+sin(timer*.04)*5.

func pick(screen:Vector2)->int:
	var start=cam.project_ray_origin(screen)
	var ray=cam.project_ray_normal(screen)
	var t=(3.4-start.y)/ray.y
	for i in 50:
		var loc=start+ray*t
		var p=Vector2(loc.x,loc.z)
		var id=game.a.closest(p)
		if id>=0 and loc.y<=(maxf(0.,land.height(p)) if game.seen[0][id] else 0.): return id
		t+=.105
	return -1


func twilight():
	night=not night
	models.glow_target=1. if night else 0.
