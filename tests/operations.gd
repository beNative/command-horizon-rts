extends SceneTree
const Sim=preload("../scripts/simulation.gd")
const Workshop=preload("../scripts/operations.gd")
const Store=preload("../scripts/storage.gd")
const View=preload("../scripts/view.gd")
var failures=0

func check(ok,label):
	if not ok:
		failures+=1
		push_error(label)
	print("PASS " if ok else "FAIL ",label)

func _init():
	for i in 3:
		var s=Sim.new(i,(i+1)%3,Sim.MISSIONS[i][1],1,false,1729,{"mission":i})
		var first=["solar","forge","reclaim"][i]
		var second=["relay","salvage","prefab"][i]
		check(s.requirement(second,0).begins_with("Requires"),"branch prerequisite "+second)
		s.teams[0].tech[first]=true
		check(s.requirement(second,0)=="" and s.requirement(["forge","reclaim","solar"][i],0)=="Faction exclusive","exclusive research "+first)
		var hp=s.entities[1].hp
		s.entities[1].hp-=180
		var cash=s.teams[0].cash
		check(s.activate(0) and not s.activate(0),"ability cooldown "+str(i))
		s.refresh()
		check([s.teams[0].supply==37,s.entities[1].hp==hp,s.teams[0].cash==cash+400][i],"HQ ability "+str(i))
		s.tick=[350,600,800][i]
		s.scenario_tick()
		check(s.entities.values().filter(func(e):return not e.has("facility")).size()==18,"scripted arrivals "+str(i))
		if i==0: s.teams[0].earned=3000
		if i==1: s.tick=1800
		if i==2: s.remove(s.entities[8])
		s.scenario_tick()
		check(s.winner==0,"mission completion "+str(i))
	for count in [4,6,8]:
		var s=Sim.new(0,1,1,1,false,1729,{"count":count,"allies":true,"style":3})
		for i in 60: s.step()
		check(s.teams.size()==count and s.enemy_base(0)%2==1,"team layout "+str(count))
		for i in range(1,count,2):
			check(s.winner<0,"remaining hostile HQ "+str(i))
			s.remove(s.entities[1+i*7])
		check(s.winner==0,"last opposing HQ "+str(count))
	var op=Workshop.new()
	op.setup(true)
	op.reset(3)
	check(not op.valid({}) and op.validate()=="","workshop schema")
	op.brush=0
	op.paint(Vector2(22,85))
	check(op.validate()!="","reject blocked start")
	op.brush=7
	op.paint(Vector2(22,85))
	op.draft.weather=2
	var s=Sim.new(0,1,3,1,false,1729,{"region":op.region(Sim.new().maps),"starts":op.starts()})
	var cam=View.new()
	var path="user://workshop-roundtrip.ch"
	for b in s.nav.bridges.duplicate():
		for j in 4: s.event("impact",Vector2(56,b),0,3.)
	s.event("impact",Vector2(34,80),0,3.)
	check(s.nav.bridges.size()==1 and s.nav.path(Vector2(30,85),Vector2(75,22))[-1]==Vector2(75,22),"reroute through final bridge")
	var saved=Store.save_match(s,cam,path)
	var loaded=Store.restore(cam,path)
	check(saved and loaded.nav.bridges==s.nav.bridges and loaded.scars==s.scars and loaded.maps[3].forecast=="Rain","save custom weather and destruction")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	cam.free()
	quit(failures)
