extends SceneTree
# An opening made with the same orders available to a human, then a passive control.
const Sim=preload("../scripts/simulation.gd")

func _init():
	var errors=0
	for active in [true,false]:
		var s=Sim.new(0,1,0,0 if active else 2)
		for n in 6000:
			if s.winner>=0: break
			if active:
				if n==0:
					s.build("plant",0,Vector2(15,86))
					s.build("camp",0,Vector2(22,94))
					s.enqueue(s.entities[1],"rig")
					s.enqueue(s.entities[1],"rig")
				if n==80: s.build("factory",0,Vector2(31,90))
				if n==270: s.build("supply",0,Vector2(17,73))
				if n>=440 and n%30==0 and not s.teams[0].has.has("lab"): s.build("lab",0,Vector2(14,94))
				if n==280:
					for b in s.entities.values():
						if b.side==0 and b.k in ["factory","camp"]: s.order([b.id],"move",Vector2(31,77))
				if n%30==0:
					for k in ["lab","factory","camp"]:
						for e in s.entities.values():
							if e.side==0 and e.k==k and e.queue.is_empty():
								match k:
									"lab": s.enqueue(e,"focus" if s.teams[0].tech.has("armor") else "armor")
									"factory": s.enqueue(e,"aa" if n%300==0 else ("siege" if n%120==0 else "tank"))
									"camp": s.enqueue(e,"lancer" if n%90==0 else "troop")
				if n==500: s.build("turret",0,Vector2(29,78))
				if n==680: s.build("factory",0,Vector2(39,81))
				if n==735: s.build("plant",0,Vector2(16,80))
				if n==815: s.build("turret",0,Vector2(36,77))
				if n>655 and n%420==0:
					var ids=[]
					for e in s.entities.values():
						if e.side==0 and not e.base and e.k!="rig": ids.append(e.id)
					s.order(ids,"advance",s.HQ[1])
			s.step()
		print(JSON.stringify({"active":active,"winner":s.winner,"tick":s.tick,"earned":s.teams[0].earned,"kills":s.teams[0].kills}))
		if s.winner!=(0 if active else 1): errors+=1
	quit(errors)
