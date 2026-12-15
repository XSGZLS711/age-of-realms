extends Node
var score=AudioStreamPlayer.new()
var sfx=AudioStreamPlayer.new()
var ensemble=preload("res://ui/ensemble.gd").new()
var enabled=true
var title=""
var library={}
var beds={}
var amplitudes={}
var region=""
var sample_in=0.
const ENVIRONMENTS=["surf","grove","brook","square"]

func _ready():
	for key in ["harbor","voyage","city","walk","tap","turn","learn","win","loss"]:
		library[key]=load("res://assets/audio/"+key+".wav")
	for key in ENVIRONMENTS:
		var layer=AudioStreamPlayer.new()
		var track=load("res://assets/audio/"+key+".wav").duplicate()
		track.loop_mode=AudioStreamWAV.LOOP_FORWARD
		track.loop_begin=0
		track.loop_end=track.get_length()*track.mix_rate
		layer.stream=track
		layer.volume_db=-70.
		beds[key]=layer
		amplitudes[key]=0.
		add_child(layer)
	score.volume_db=-12.
	sfx.volume_db=-8.
	add_child(score)
	add_child(sfx)
	add_child(ensemble)
	score.finished.connect(func():
		if enabled: score.play())

func landscape(game,cell):
	if cell<0 or not game.visible[0][cell]: return ""
	if game.memory[0].pop[cell]: return "square"
	var a=game.a
	if a.biome[cell]<=a.REEF: return "surf"
	if a.river[cell]>=0 or a.biome[cell]==a.MARSH: return "brook"
	if a.biome[cell] in [a.FOREST,a.JUNGLE]: return "grove"
	return ""

func listen(game,stage,dt):
	if not enabled or DisplayServer.get_name()=="headless": return
	if game.saga and score.playing: ensemble.follow(game.states[0].era,score.get_playback_position())
	sample_in-=dt
	if sample_in<=0.:
		var cell=game.a.closest(Vector2(stage.focus.x,stage.focus.z))
		region=landscape(game,cell) if stage.cam.size<19. else ""
		sample_in=.15
		if region!="" and not beds[region].playing: beds[region].play()
	for key in beds:
		var goal=.19 if key==region else 0.
		amplitudes[key]=move_toward(amplitudes[key],goal,dt*.14)
		beds[key].volume_db=linear_to_db(maxf(.0001,amplitudes[key]))
		if not amplitudes[key] and beds[key].playing: beds[key].stop()

func quiet():
	ensemble.stop()
	ensemble.bar=-1
	for key in beds:
		beds[key].stop()
		amplitudes[key]=0.
		beds[key].volume_db=-70.
	region=""
	sample_in=0.

func music(key):
	if DisplayServer.get_name()=="headless": return
	if title==key and score.playing: return
	title=key
	quiet()
	score.stream=library[key]
	if enabled: score.play()

func cue(key):
	if DisplayServer.get_name()=="headless": return
	if enabled:
		sfx.stream=library.get(key,library["turn"])
		sfx.play()

func toggle():
	enabled=not enabled
	if not enabled:
		quiet()
		score.stop()
		sfx.stop()
	else: music(title)

func _exit_tree():
	quiet()
	score.stop()
	sfx.stop()

func chime(index):
	if not enabled or DisplayServer.get_name()=="headless": return
	var name_key="dedication"+str(index)
	if not library.has(name_key):
		library[name_key]=preload("res://ui/chimes.gd").render(index)
	cue(name_key)
