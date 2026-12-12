extends SceneTree
const Sim=preload("../scripts/simulation.gd")

func _init():
	var s=Sim.new()
	s.bots.clear()
	for side in 2:
		var army=[]
		for i in 100:
			var p=Vector2(12+2*(i%10),26+2*floori(i/10.0))
			if side: p=Vector2(112,112)-p
			var e=s.add(["troop","tank","scout","lancer"][i%4],side,s.nav.nearest(p,p))
			army.append(e.id)
		s.order(army,"move",s.HQ[1-side])
	var timings=[]
	var initial=OS.get_static_memory_usage()
	var start=Time.get_ticks_usec()
	for i in 240:
		var t=Time.get_ticks_usec()
		s.step()
		timings.append((Time.get_ticks_usec()-t)/1000.0)
	var total=Time.get_ticks_usec()-start
	timings.sort()
	print(JSON.stringify({"ticks":240,"units":s.teams[0].pop+s.teams[1].pop,"mean_ms":total/240000.0,"p95_ms":timings[227],"max_ms":timings.back(),"static_memory_delta_bytes":OS.get_static_memory_usage()-initial}))
	quit()
