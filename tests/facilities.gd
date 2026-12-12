extends SceneTree
const Sim=preload("../scripts/simulation.gd")
const Store=preload("../scripts/storage.gd")
const Cam=preload("../scripts/view.gd")
const Ops=preload("../scripts/operations.gd")
const Facilities=preload("../scripts/facilities.gd")
var failures=0

func check(ok,label):
	if not ok:
		failures+=1
		push_error(label)
	print("PASS " if ok else "FAIL ",label)

func find(s,k):
	for e in s.entities.values():
		if e.k==k: return e
	return {}

func _init():
	for i in 8:
		var arena=Sim.new(0,1,i)
		var good=true
		for k in Facilities.TYPES:
			var sites=arena.entities.values().filter(func(e):return e.k==k)
			if sites.size()!=2: good=false
			for b in sites:
				var path=arena.nav.path(arena.starts[0],b.p)
				if not path or path[-1].distance_to(b.p)>3.6: good=false
		check(good,"seven reachable mirrored facilities on map "+str(i))
	var s=Sim.new()
	var a=s.entities[5]
	var oil=find(s,"derrick")
	check(not Facilities.assign(s,a,oil),"capture requires research")
	var camp=s.add("camp",0,Vector2(12,86))
	s.enqueue(camp,"capture")
	camp.work=s.duration("capture",0)-1
	s.economy.progress(s,camp)
	check(not Facilities.assign(s,s.entities[4],oil),"vehicles cannot capture")
	a.p=s.nav.nearest(oil.p,a.p)
	s.entities[2].mode="idle"
	check(Facilities.assign(s,a,oil),"infantry accepted")
	for i in 33: s.step()
	s.order([a.id],"idle",a.p)
	s.step()
	check(oil.progress==0 and oil.side==-1,"interruption resets progress")
	Facilities.assign(s,a,oil)
	for i in 50: s.step()
	var cam=Cam.new()
	var path="user://capture-test.ch"
	Store.save_match(s,cam,path)
	var resumed=Store.restore(cam,path)
	check(resumed.entities[oil.id].progress==50,"mid capture save")
	for i in 49: resumed.step()
	check(resumed.entities[oil.id].side==-1,"no early transfer")
	resumed.step()
	check(resumed.entities[oil.id].side==0 and resumed.teams[0].earned==1000,"10 second capture pays once")
	for i in 119: resumed.step()
	check(resumed.teams[0].earned==1000,"no early rent")
	resumed.step()
	check(resumed.teams[0].earned==1200,"12 second rent")
	oil=resumed.entities[oil.id]
	var rival=resumed.entities[12]
	resumed.bots.clear()
	resumed.teams[1].tech.capture=true
	rival.p=resumed.nav.nearest(oil.p,oil.p)
	resumed.entities[a.id].p=Vector2(20,80)
	resumed.entities[a.id].mode="idle"
	for u in resumed.entities.values():
		if u.side==0 and not u.base: u.p=Vector2(12,86)
		if u.side==1 and u.k=="rig": resumed.remove(u)
	var earned=resumed.teams[1].earned
	Facilities.assign(resumed,rival,oil)
	for i in 100: resumed.step()
	check(oil.side==1 and resumed.teams[1].earned==earned,"recapture grants no initial bonus")
	oil.hp-=24
	oil.repair=true
	resumed.step()
	check(oil.hp==884,"new owner repairs")
	resumed.remove(oil)
	check(resumed.nav.passable(oil.p),"destroyed site releases footprint")
	var t=s.teams[0]
	var factory=s.add("factory",0,Vector2(31,90))
	s.refresh()
	var cash=t.cash
	var price=s.price("tank",0)
	s.enqueue(factory,"tank")
	for k in Facilities.TYPES:
		var b=find(s,k)
		b.side=0
		b.due=s.tick+1
	s.refresh()
	s.cancel(factory)
	check(t.cash==cash and s.price("tank",0)==roundi(price*.9),"refinery discount and original price refund")
	check(t.supply==42,"power station")
	var radar=find(s,"relaypost")
	s.vision()
	check(s.seen(0,radar.p),"radar vision")
	a.mode="idle"
	a.hp-=10
	var tank=s.entities[4]
	tank.hp-=10
	var hp=a.hp
	var armor=tank.hp
	s.tick=89
	var before=t.earned
	s.step()
	check(a.hp==hp+2 and tank.hp==armor+4,"hospital and garage regeneration")
	check(t.earned==before+850,"depot and derrick deposits")
	var ops=Ops.new()
	ops.reset(0)
	ops.brush=8
	ops.paint(Vector2(38,70))
	check(ops.validate()=="" and ops.draft.facilities.size()==1,"workshop facility placement")
	ops.save_map()
	ops.reset(0)
	ops.load_map()
	var custom=Sim.new(0,1,0,1,false,1729,{"region":ops.region(s.maps),"starts":ops.starts()})
	check(find(custom,"derrick").p==Vector2(38,70) and not find(custom,"depot"),"load and play a manual workshop layout")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ops.filename()))
	var ai=Sim.new()
	ai.teams[1].tech.capture=true
	Facilities.dispatch(ai,1,[12])
	check(ai.entities[12].mode=="capture","AI dispatch")
	ai.bots.clear()
	for i in 310: ai.step()
	check(ai.entities.values().any(func(e):return e.side==1 and e.has("facility")),"AI reaches and secures a facility")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	cam.free()
	quit(failures)
