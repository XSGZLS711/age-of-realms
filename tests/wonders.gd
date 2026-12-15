extends SceneTree
const Game=preload("res://core/realm.gd")
const Wonders=Game.Wonders
func world():
	var g=Game.new()
	g.start({"seed":8135,"saga":true,"nation":4,"limit":120,"width":60,"height":40,"style":1,"climate":1,"wealth":1,"players":2})
	for i in 2:
		var id=g.found(i,1+i*2)
		assert(id>0 and g.cancel(i,id,0))
	return g

func competition(tie):
	var g=world()
	var towns=g.cities.values()
	for c in towns:
		var p=c.plots[0]
		g.a.biome[p]=g.a.MEADOW
		assert(g.Province.assign(g,c.owner,c.id,p))
		assert(not g.plan_area(c.owner,c.id,19,p))
		assert(g.Province.assign(g,c.owner,c.id,p))
		assert(not g.plan_area(1-c.owner,c.id,19,p))
		assert(not g.plan(c.owner,c.id,19))
		assert(g.plan_area(c.owner,c.id,19,p) and not g.plan_area(c.owner,c.id,19,p))
		assert(g.plan(c.owner,c.id,0) and g.price(c)==0)
		g.states[c.owner].gold=999
		assert(not g.buy(c.owner,c.id))
		c.work=g.COST[19]+(0 if tie else c.owner)
		assert(not g.finish_project(c))
	if tie:
		# Turn 1 + ID 19 => side 0 even when enumeration starts with side 1.
		g.cities.erase(towns[0].id)
		g.cities[towns[0].id]=towns[0]
	Wonders.resolve(g)
	var win=towns[0 if tie else 1]
	var loss=towns[1 if tie else 0]
	assert(Wonders.winner(g,19)==win and win.work==(0 if tie else 1))
	assert(19 not in loss.built and not loss.areas.has(19))
	assert(loss.work==g.COST[19] and loss.queue==[0] and win.queue==[0])
	assert(not g.plan_area(loss.owner,loss.id,19,loss.plots[0]))
	var snapshot=g.snapshot().duplicate(true)
	Wonders.resolve(g)
	assert(snapshot==g.snapshot())
	Game.Encounters.conquer(g,loss.owner,win)
	assert(Wonders.winner(g,19).owner==loss.owner and 19 in win.areas)

func _init():
	competition(false)
	competition(true)
	var g=world()
	var c=g.cities.values()[0]
	var p=Game.Districts.sites(g,c,19)[0]
	assert(not g.plan_area(0,c.id,20,p))
	var snapshot=g.snapshot().duplicate(true)
	var trial=Game.Districts.preview(g,c,19,p)
	assert(trial.gross[0]>=5 and not trial.is_empty() and snapshot==g.snapshot())
	assert(g.plan_area(0,c.id,19,p) and Game.Districts.used(c)==0)
	assert(g.memory[0].area[p]==-19)
	assert(g.cancel(0,c.id,0) and g.memory[0].area[p]==0)
	assert(g.plan_area(0,c.id,19,p) and g.save_game("user://qa-wonder.save"))
	var twin=Game.new()
	assert(twin.restore("user://qa-wonder.save") and twin.snapshot()==g.snapshot())
	for turn in 40:
		assert(g.advance() and twin.advance())
		assert(g.snapshot()==twin.snapshot())
		if 19 in c.built: break
	assert(19 in c.built and g.housing(c)>=6 and g.memory[0].area[p]==19)
	assert(g.save_game("user://qa-wonder.save") and twin.restore("user://qa-wonder.save") and twin.snapshot()==g.snapshot())
	for k in Wonders.IDS:
		var model=world()
		var town=model.cities.values()[0]
		var q=town.plots[0]
		model.a.biome[q]=model.a.REEF if k==22 else model.a.MEADOW
		for track in 2: Game.Paths.apply(model,0,track,99000)
		var adjacent=town.plots.filter(func(v):return model.a.near[q].has(v))[0]
		if k==21: model.a.biome[adjacent]=model.a.HILL
		if k==24:
			town.areas[8]=adjacent
			town.built.append(8)
		var before=model.yields_of(town)
		var estimate=Game.Districts.preview(model,town,k,q)
		assert(not estimate.is_empty())
		assert(model.plan_area(0,town.id,k,q))
		assert(Game.Districts.sites(model,town,20).is_empty())
		town.work=Game.COST[k]
		Wonders.resolve(model)
		assert(k in town.built)
		var after=model.yields_of(town)
		for j in 5: assert(after[j]-before[j]==estimate.delta[j])
		if k==22: assert(Game.Crown.commerce(model,0)[1]>=5)
		if k==24: assert(Game.Crown.supplies(model,town)[0]>=7)
	g=world()
	for n in 48:
		g.automate(0)
		if not g.advance(): break
	var built=[]
	for town in g.cities.values():
		for k in town.built:
			if k not in Wonders.IDS: continue
			assert(k not in built)
			built.append(k)
	assert(built.size()>=2)
	print("PASS six wonders, site preview, ties, work retention, conquest, deterministic replay and AI ",built)
	quit()
