extends Node
var score=AudioStreamPlayer.new()
var sfx=AudioStreamPlayer.new()
var enabled=true
var title=""
var library={}

func _ready():
	for key in ["harbor","voyage","city","walk","tap","turn","learn","win","loss"]:
		library[key]=load("res://assets/audio/"+key+".wav")
	score.volume_db=-12.
	sfx.volume_db=-8.
	add_child(score)
	add_child(sfx)
	score.finished.connect(func():
		if enabled: score.play())

func music(key):
	if DisplayServer.get_name()=="headless": return
	if title==key and score.playing: return
	title=key
	score.stream=library[key]
	if enabled: score.play()

func cue(key):
	if DisplayServer.get_name()=="headless": return
	if enabled:
		sfx.stream=library[key]
		sfx.play()

func toggle():
	enabled=not enabled
	if not enabled:
		score.stop()
		sfx.stop()
	else: music(title)

func _exit_tree():
	score.stop()
	sfx.stop()
