extends SceneTree
# This longer exploratory survey is separate from the release checks. Run with
# godot --headless --script tests/market_survey.gd --quit-after 5
const Game=preload("res://core/realm.gd")

# -- --passage compares progressive contracts with version 7 settlement.
var compare_legacy=OS.get_cmdline_user_args().has("--passage")

func simulate(index,enabled):
	var g=Game.new()
	var seed_id=56112+index*1709
	g.start({"saga":true,"windward":enabled or compare_legacy,"passage":enabled,"nation":index,"limit":120,"seed":seed_id,
		"width":60 if index<4 else 72,"height":40 if index<4 else 48,
		"style":index%4,"climate":1,"wealth":1,"players":4})
	var founding=g.found(0,1)
	assert(founding>0 and g.passage==enabled and g.windward==(enabled or compare_legacy))
	var terrain=[g.a.starts.duplicate(),g.a.biome.duplicate(),g.a.goods.duplicate(),g.a.river.duplicate()]
	var choices=g.Convoy.chart(g,g.cities[founding]).size() if enabled else 0
	var sent=[0,0,0]
	var overseas=0
	var neutral=0
	var open_chairs=0
	var all_chairs=0
	var step=0
	while g.results.is_empty() and step<120:
		g.automate(0)
		assert(g.advance())
		for v in g.convoys.values():
			assert(v.step>=0 and v.step<g.Convoy.duration(v))
			if v.step!=1: continue
			sent[v.kind]+=1
			if v.path.any(func(p):return g.a.biome[p]<=1): overseas+=1
			if v.house>=0: neutral+=1
		if step%10==4:
			assert(g.Convoy.validate(g.snapshot(),g.a.n))
		if enabled and step>=10:
			for h in 3:
				all_chairs+=1
				if g.Convoy.leader(g,h)<0: open_chairs+=1
		step+=1
	var trips=0
	for s in g.states: trips+=s.trips
	assert(not g.results.is_empty())
	if not enabled and not compare_legacy: assert(trips==0 and g.fairs.is_empty() and g.convoys.is_empty())
	return {"seed":seed_id,"terrain":terrain,"turns":step,"end":g.ending,"turn":g.final_turn,
		"choices":choices,"departures":sent,"water":overseas,"guild":neutral,
		"trips":trips,"vacant":open_chairs,"chairs":all_chairs}

func _init():
	for i in 8:
		var a=simulate(i,true)
		var b=simulate(i,false)
		assert(a.terrain==b.terrain)
		a.erase("terrain")
		a.control_turn=b.turn
		a.control_end=b.end
		a.control_trips=b.trips
		print("PAIR ",JSON.stringify(a))
	print("PASS 8 paired campaigns, verified matching starting terrain, resources and rivers")
	quit()
