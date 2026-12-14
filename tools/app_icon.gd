extends SceneTree
# Assemble PNG representations in the ICNS container without depending on IconServices.
func _init():
	var data=FileAccess.get_file_as_string("res://assets/icons/rose.svg")
	var f=FileAccess.open("res://build/Realms.icns",FileAccess.WRITE)
	f.big_endian=true
	f.store_buffer("icns".to_ascii_buffer())
	f.store_32(0)
	var tags={"icp4":16,"icp5":32,"icp6":64,"ic07":128,"ic08":256,"ic09":512,"ic10":1024,"ic11":32,"ic12":64,"ic13":256,"ic14":512}
	for tag in tags:
		var im=Image.new()
		im.load_svg_from_string(data,tags[tag]/128.)
		var rep=im.save_png_to_buffer()
		f.store_buffer(tag.to_ascii_buffer())
		f.store_32(rep.size()+8)
		f.store_buffer(rep)
	var length=f.get_position()
	f.seek(4)
	f.store_32(length)
	f.close()
	quit()
