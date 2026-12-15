extends SceneTree
const Realm=preload("res://core/realm.gd")
func _init():
	var sim=Realm.new()
	sim.start({"seed":8135,"width":72,"height":48,"style":1,"climate":1,"wealth":2,"players":3})
	var first=sim.found(0,1)
	var c=sim.cities[first]
	assert(not sim.buy(1,first) and not sim.buy(0,first))
	sim.states[0].gold=120
	assert(sim.buy(0,first) and sim.states[0].gold==48)
	assert(c.built.has(0) and not sim.buy(0,first))
	var path="user://validation.save"
	assert(sim.save_game(path))
	var saved=sim.snapshot().duplicate(true)
	sim.advance()
	assert(sim.save_game(path))
	var broken=FileAccess.open(path,FileAccess.READ_WRITE)
	broken.seek(47)
	broken.store_32(0x11111111)
	broken.close()
	var other=Realm.new()
	assert(not other.restore(path))
	assert(other.restore(path+".bak") and other.snapshot()==saved)
	var backup=FileAccess.get_sha256(path+".bak")
	assert(other.save_game(path) and Realm.new().restore(path))
	assert(FileAccess.get_sha256(path+".bak")==backup)
	assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(path))==OK)
	assert(Realm.slot_time(path)==FileAccess.get_modified_time(path+".bak"))
	assert(Realm.new().restore(path+".bak"))
	assert(other.save_game(path) and FileAccess.get_sha256(path+".bak")==backup)
	print("PASS backup remains available when the primary is missing or corrupt")
	for i in 78:
		if other.results.size(): other.continued=true
		other.advance()
		for u in other.units.values():
			assert(other.a.walk(u.p) or other.a.biome[u.p]==other.a.REEF or (other.a.biome[u.p]==other.a.SEA and other.states[u.owner].science>=45))
			assert(other.visible[u.owner][u.p])
		for town in other.cities.values():
			assert(town.pop>0 and town.pop<=other.housing(town))
			assert(town.work>=0)
	print("PASS 72x48, 78 turns, spending, invalid save rejection and backup restore")
	quit()
