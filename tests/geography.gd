extends SceneTree
const Atlas=preload("res://core/atlas.gd")
func _init():
	for mode in 5:
		for s in 6:
			var a=Atlas.new()
			a.build({"seed":4701+s,"width":60,"height":40,"style":mode,"climate":s%3,"wealth":1,"players":4})
			var counts={}
			var rivers=0
			for i in a.n:
				assert(a.closest(a.pos[i])==i)
				for j in a.near[i]:
					assert(a.distance(i,j)==1 and a.near[j].has(i))
				counts[a.biome[i]]=counts.get(a.biome[i],0)+1
				if a.river[i]>=0:
					assert(a.coast_steps[i]>a.coast_steps[a.river[i]])
					rivers+=1
			assert(counts.size()>=10 and rivers>0)
			for i in a.starts:
				assert(a.walk(i))
				assert(a.near[i].any(func(j):return a.walk(j)))
			if s==0: print("mode ",mode," ",counts," rivers ",rivers," starts ",a.starts)
	print("PASS 30 maps")
	quit()
