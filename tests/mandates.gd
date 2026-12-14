extends SceneTree
const Game=preload("res://core/realm.gd")
const Law=Game.Mandates
func _init():
	var g=Game.new()
	g.start({"seed":8135,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":2})
	var c=g.cities[g.found(0,1)]
	var s=g.states[0]
	assert(not Law.pass_law(g,0,0,0) and not Law.pass_law(g,1,4,0) and not Law.pass_law(g,-1,1,0))
	s.science=245
	s.culture=244
	var previous=g.yields_of(c)[2]
	s.culture=245
	assert(g.yields_of(c)[2]==previous+1)
	var initial=g.yields_of(c)
	assert(Law.pass_law(g,0,0,0) and g.yields_of(c)[0]==initial[0]+3)
	assert(Law.pass_law(g,0,1,0) and g.yields_of(c)[1]==initial[1]+2)
	assert(s.gold==25 and not Law.pass_law(g,0,0,1))
	assert(g.save_game("user://charter.save"))
	var b=Game.new()
	assert(b.restore("user://charter.save") and g.snapshot()==b.snapshot())
	for i in 6: g.advance()
	var gold=s.gold
	assert(Law.pass_law(g,0,0,1) and s.gold==gold-25 and not Law.pass_law(g,0,0,1))
	s.gold=24
	assert(not Law.pass_law(g,0,1,2) and s.gold==24)
	s.gold=25
	assert(Law.pass_law(g,0,1,2) and s.gold==0)
	assert(Law.effects(g,c)==[0,2,-2,0,2] and Law.morale(g,c)==4)
	for i in 15: g.advance()
	assert(g.states[1].active[0]>=0)
	print("PASS programmes, threshold, treasury, lock-in, effects, restoration, AI policy")
	quit()
