extends SceneTree
const Sim=preload("../scripts/simulation.gd")

func _init():
	var failed=0
	var count=Sim.new().maps.size()
	for m in 12+2*(count-2):
		var a=m%3
		var b=(a+(1 if m<6 else 2))%3
		var theater=m%2 if m<12 else 2+(m-12)%(count-2)
		var s=Sim.new(a,b,theater,1,true,1729+m)
		var start=Time.get_ticks_msec()
		for n in 9000:
			s.step()
			if s.winner>=0: break
		if s.winner==-1: failed+=1
		print(JSON.stringify({"match":m,"map":theater,"sides":[a,b],"winner":s.winner,"tick":s.tick,"earned":[s.teams[0].earned,s.teams[1].earned],"waves":[s.bots[0].state.wave,s.bots[1].state.wave],"expand":[s.bots[0].state.expand,s.bots[1].state.expand],"tech":[s.teams[0].tech.size(),s.teams[1].tech.size()],"ms":Time.get_ticks_msec()-start}))
	quit(failed)
