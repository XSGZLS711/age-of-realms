extends SceneTree
const Sound=preload("res://ui/music.gd")

func _initialize():
	call_deferred("exercise")

func exercise():
	var music=Sound.new()
	root.add_child(music)
	assert(music.suite.stream_count==3 and music.library.windward==music.suite)
	for i in 3:
		var part=music.suite.get_sync_stream(i)
		assert(absf(part.get_length()-72.)<.02 and part.loop)
	assert(music.library.inbound!=music.library.outbound)
	for key in ["inbound","outbound"]:
		assert(absf(music.library[key].get_length()-2.)<.02)
	music.arrange(0,false,3.)
	var early=music.suite.get_sync_stream_volume(1)
	assert(music.suite.get_sync_stream_volume(2)<-75.)
	music.arrange(7,true,.1)
	assert(music.suite.get_sync_stream_volume(2)<-20.)
	music.arrange(7,true,8.)
	assert(music.suite.get_sync_stream_volume(1)>early+12.)
	assert(music.suite.get_sync_stream_volume(2)>-5.)
	music.arrange(7,false,3.)
	assert(music.suite.get_sync_stream_volume(2)<-75.)
	music.toggle()
	assert(not music.enabled and music.suite.get_sync_stream_volume(1)<-75.)
	music.free()
	print("PASS 72 s synchronized score, age dynamics, travel mix and distinct departure/return signals")
	quit()
