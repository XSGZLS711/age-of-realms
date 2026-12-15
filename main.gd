extends Node
const Desk=preload("res://ui/controller.gd")
func _ready():
	get_window().min_size=Vector2i(960,600)
	var hud=Desk.new()
	hud.testing=OS.has_feature("editor") and (OS.get_cmdline_user_args().has("--qa") or FileAccess.file_exists("res://.qa"))
	add_child(hud)
	if hud.testing:
		var suite=load("res://tests/windward.gd" if OS.get_cmdline_user_args().has("--windward") else "res://tests/live.gd" if OS.get_cmdline_user_args().has("--chronicle") or FileAccess.file_exists("res://.chronicle") else "res://tests/play.gd").new()
		add_child(suite)
		suite.run(hud)
