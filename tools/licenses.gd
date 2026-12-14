extends SceneTree
func _init():
	var out=FileAccess.open("res://GODOT-LICENSES.txt",FileAccess.WRITE)
	out.store_line(Engine.get_license_text())
	var notices=Engine.get_license_info()
	for notice in notices.keys():
		out.store_line("\n"+notice+"\n"+notices[notice])
	for entry in Engine.get_copyright_info():
		out.store_line("\n"+entry.name)
		for part in entry.parts:
			for c in part.copyright: out.store_line(c)
			out.store_line(part.license)
	out.close()
	quit()
