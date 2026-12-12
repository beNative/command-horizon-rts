extends SceneTree
const Sim=preload("../scripts/simulation.gd")
const Store=preload("../scripts/storage.gd")
const View=preload("../scripts/view.gd")
var failures=0

func check(result,message):
	print("PASS " if result else "FAIL ",message)
	if not result: failures+=1

func _init():
	var s=Sim.new()
	s.bots.clear()
	check(s.site("plant",0,s.HQ[0])!="","reject occupied footprint")
	check(s.site("plant",0,Vector2(56,44))!="","reject river")
	check(s.site("plant",0,Vector2(32,69))!="","reject cliff")
	check(s.site("plant",0,Vector2(9,10))!="","reject unexplored")
	check(s.requirement("tank",0)=="" and s.requirement("factory",0)!="","prerequisite")
	var route=s.nav.path(Vector2(30,85),Vector2(78,28))
	var crossed=false
	var legal=true
	for p in route:
		if p.x==56: crossed=true
		if not s.nav.passable(p): legal=false
	check(crossed and legal and route[-1]==Vector2(78,28),"route crosses bridge")
	var b=s.build("camp",0,Vector2(15,87))
	for i in 80: s.step()
	var prev=s.teams[0].cash
	check(s.enqueue(b,"lancer"),"queue Lancer")
	s.cancel(b)
	check(s.teams[0].cash==prev and b.work==0 and b.queue.is_empty(),"cancel and refund")
	var turret=s.add("turret",0,Vector2(25,77))
	s.add("factory",0,Vector2(17,95))
	s.refresh()
	check(s.teams[0].low,"negative power")
	s.enqueue(b,"lancer")
	for i in 40: s.step()
	check(b.work==10,"brownout throttles production")
	var plant=s.add("plant",0,Vector2(31,83))
	for i in 38: s.step()
	check(s.entities.values().any(func(e):return e.k=="lancer"),"Lancer trained")
	var lab=s.add("lab",0,Vector2(29,90))
	s.enqueue(lab,"focus")
	check(not s.enqueue(lab,"focus"),"reject duplicate research")
	for i in 182: s.step()
	check(s.teams[0].tech.has("focus"),"research completes")
	plant.hp-=240
	plant.repair=true
	for i in 32: s.step()
	check(plant.hp==plant.maxhp,"repair")
	s.sell(turret)
	check(not s.entities.has(turret.id) and s.nav.passable(turret.p),"salvage restores navigation")
	var scout=s.add("scout",0,Vector2(79,45))
	s.vision()
	s.remove(scout)
	s.vision()
	check(not s.seen(0,Vector2(79,45)) and s.fog[0].get_pixel(79,45).r>0,"explored terrain retained")
	var edge_case=Sim.new()
	edge_case.entities.clear()
	edge_case.add("scout",0,Vector2(1,111))
	edge_case.add("scout",0,Vector2(111,1))
	edge_case.vision()
	var radius=roundi(edge_case.db.scout.get("see",13)*edge_case.faction(0).sight)
	var exact=true
	for y in 113:
		for x in 113:
			var p=Vector2(x,y)
			var inside=minf(p.distance_squared_to(Vector2(1,111)),p.distance_squared_to(Vector2(111,1)))<=radius*radius
			if edge_case.seen(0,p)!=inside: exact=false
	check(exact,"cached sight circles clip exactly at map boundaries")
	var air=s.add("jet",1,Vector2(20,83))
	check(not s.combat.valid(s,s.entities[4],air) and s.combat.valid(s,s.add("aa",0,Vector2(21,80)),air),"air counters")
	var dust=Sim.new(2,0)
	var hub=dust.add("supply",0,Vector2(17,90))
	var moved=dust.build("supply",0,Vector2(15,87),hub.id)
	check(not moved.is_empty() and moved.id==hub.id and dust.nav.passable(Vector2(17,90)),"Dust hub relocation")
	var v=View.new()
	var a=Sim.new(0,2,1,2)
	for i in 451: a.step()
	var path="user://continuity-test.ch"
	v.incline(17)
	check(Store.save_match(a,v,path),"write save")
	v.reset_view()
	var restored=Store.restore(v,path)
	check(is_equal_approx(v.tilt_target,17),"restore camera tilt")
	check(restored.tick==451 and restored.teams==a.teams,"restore state")
	for i in 320:
		a.step()
		restored.step()
	check(a.entities==restored.entities and a.teams==restored.teams and a.shots==restored.shots and a.rng.state==restored.rng.state,"deterministic continuation")
	check(a.fog[0].get_data()==restored.fog[0].get_data() and a.fog[1].get_data()==restored.fog[1].get_data(),"save preserves explored terrain and current sight")
	# Industrial research and deliveries
	var industry=Sim.new()
	var company=industry.teams[0]
	company.cash=10000
	var station=industry.add("plant",0,Vector2(12,86))
	var research=industry.add("lab",0,Vector2(36,83))
	var nexus=industry.add("core",0,Vector2(32,92))
	industry.refresh()
	var original_power=company.supply
	var original_time=industry.duration("tank",0)
	var original_load=industry.capacity(0)
	check(not industry.enqueue(nexus,"automation") and not industry.enqueue(nexus,"freight"),"nexus research requires lab prerequisites")
	for k in ["grid","yield","automation","freight"]:
		var facility=research if k in ["grid","yield"] else nexus
		check(industry.enqueue(facility,k),"unlock "+k)
		facility.work=industry.duration(k,0)-1
		industry.economy.progress(industry,facility)
		industry.refresh()
	check(company.supply==original_power+8 and industry.grid_output(station.k,0)==40,"grid tuning updates existing plants")
	check(industry.duration("tank",0)==roundi(original_time*.8) and industry.duration("plant",0)==s.duration("plant",0),"automation speeds production only")
	var hauler=industry.entities[2]
	hauler.seam=0
	hauler.p=industry.nav.seams[0].p
	var stock=industry.nav.seams[0].ore
	industry.economy.collect(industry,hauler)
	check(hauler.cargo==original_load+50 and stock-industry.nav.seams[0].ore==hauler.cargo,"freight withdraws exact ore load")
	var depot=industry.add("supply",0,hauler.p+Vector2(3,0))
	hauler.wait=0
	industry.economy.collect(industry,hauler)
	check(company.earned==roundi((original_load+50)*1.4) and depot.has("delivery_tick"),"local delivery applies extraction bonus once")
	check(Store.save_match(industry,v,path) and Store.restore(v,path).teams[0].tech==company.tech,"industrial upgrades survive save and restore")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	v.free()
	print("CHECK FAILURES ",failures)
	quit(failures)
