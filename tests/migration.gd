extends SceneTree
const Game=preload("res://core/realm.gd")
func _init():
	var old=Game.new()
	old.start({"seed":8135,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":2})
	old.found(0,1)
	old.advance()
	var data=old.snapshot().duplicate(true)
	data.version=1
	for key in ["memory","roads"]: data.erase(key)
	for u in data.units.values():
		u.erase("route")
		u.ap/=2
	for c in data.cities.values():
		for key in ["areas","plots","locks","influence"]: c.erase(key)
	var file="user://legacy.save"
	var f=FileAccess.open(file,FileAccess.WRITE)
	var bytes=var_to_bytes(data)
	f.store_32(bytes.size())
	f.store_buffer(bytes)
	f.store_pascal_string(bytes.hex_encode().sha256_text())
	f.close()
	var cases=[file]
	cases.append_array(OS.get_cmdline_user_args())
	for path in cases:
		var g=Game.new()
		var source=bytes_to_var(g.read_payload(path)).version
		assert(g.restore(path))
		assert(g.snapshot().version==8 and not g.passage and g.windward==(source>=7) and g.fields==(source>=6) and g.Wonders.enabled(g)==(source>=5) and g.memory[0].turn[g.units[2].p]==g.turn)
		assert(g.units[2].route is Array and g.units[2].ap<=2*g.speed(0,4))
		assert(g.advance() and g.save_game("user://converted.save"))
		var copy=Game.new()
		assert(copy.restore("user://converted.save") and copy.snapshot()==g.snapshot())
		print("PASS migrated v",source," -> v8, advanced and reopened turn ",copy.turn)
		if source==7 and FileAccess.file_exists(path+".later"):
			var original=Game.new()
			assert(original.restore(path+".later"))
			for n in 19: assert(copy.advance())
			assert(copy.snapshot()==original.snapshot())
			print("PASS v7 in-flight contract, 20 turns identical to previous engine")
	quit()
