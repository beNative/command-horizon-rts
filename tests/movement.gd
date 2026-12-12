extends SceneTree
const Sim=preload("../scripts/simulation.gd")
const View=preload("../scripts/view.gd")
const Storage=preload("../scripts/storage.gd")
var failures=0

func check(ok,message):
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",message)

func squad(s,n):
	var ids=[]
	for i in n:
		var e=s.add("tank" if i%2 else "scout",0,Vector2(33+2.7*(i%3),52+2.7*floori(i/3.0)))
		ids.append(e.id)
	return ids

func crossing(shape):
	var s=Sim.new()
	s.bots.clear()
	for e in s.entities.values():
		if e.side and not e.base: s.remove(e)
	var ids=squad(s,9)
	var start=Vector2(43,56)
	s.order(ids,"move",start,0,shape)
	s.order(ids,"move",Vector2(72,56),0,shape,true)
	var end=Vector2(77,42)
	s.order(ids,"move",end,0,shape,true)
	var legal=true
	var visited={}
	for id in ids: visited[id]=[]
	for i in 550:
		s.step()
		for id in ids:
			var u=s.entities[id]
			if not s.nav.passable(u.p): legal=false
			if u.waypoints.size()<=1 and visited[id].is_empty(): visited[id].append(u.p)
			if u.waypoints.is_empty() and visited[id].size()==1: visited[id].append(u.p)
		if ids.all(func(id):return s.entities[id].mode=="idle"): break
	var formed=true
	for id in ids:
		var e=s.entities[id]
		if e.mode!="idle" or e.p.distance_to(e.goal)>0.65 or visited[id].size()!=2 or visited[id][0].x>=56 or visited[id][1].x<=56:
			print(shape," ",id," ",e.mode," at ",e.p," goal ",e.goal," via ",visited[id])
			formed=false
	check(legal,shape+" stays on navigable cells")
	check(formed,shape+" crosses the bridge and reforms after two queued turns")

func _init():
	for shape in Sim.Formation.SHAPES: crossing(shape)
	var s=Sim.new()
	var full=[]
	for i in 125: full.append({"p":Vector2(45,34),"r":1.0})
	for shape in Sim.Formation.SHAPES:
		var plan=Sim.Formation.layout(full,Vector2(111,111),shape,false)
		var fits=true
		for slot in plan.slots:
			if slot.x<0.999 or slot.y<0.999 or slot.x>111.001 or slot.y>111.001: fits=false
		check(fits,shape+" fits a full army at a corner")
	var ids=squad(s,7)
	var first=s.entities[ids[0]]
	var slow=s.entities[ids[1]]
	s.order(ids,"move",Vector2(56,44),0,"Line")
	var used=[]
	for id in ids:
		var p=s.entities[id].goal
		if s.nav.passable(p) and not p.round() in used: used.append(p.round())
	check(used.size()==ids.size(),"blocked slots reserve distinct reachable cells")
	s.order(ids,"move",Vector2(110,110),0,"Wedge")
	check(ids.all(func(id):return s.entities[id].goal.x<=111 and s.entities[id].goal.y<=111),"edge destinations stay on map")
	s.order(ids,"move",Vector2(44,55),0,"Line")
	check(first.cruise==slow.cruise and first.cruise==s.db.tank.speed,"mixed formation shares maximum pace")
	s.step()
	var initial=slow.pace
	for i in 4: s.step()
	check(initial>0 and slow.pace>initial,"vehicles accelerate from rest")
	s.order(ids,"advance",Vector2(72,56),0,"Column",true)
	var v=View.new()
	v.remember(7)
	var path="user://route-test.ch"
	Storage.save_match(s,v,path)
	v.bookmarks.clear()
	var copy=Storage.restore(v,path)
	for i in 170:
		s.step()
		copy.step()
	check(copy.entities==s.entities and v.bookmarks.has(7),"waypoints, movement and saved views survive save and restore")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	v.free()
	s.order(ids,"move",Vector2(32,78),0,"Box",true)
	s.order(ids,"move",Vector2(40,76),0,"Line")
	check(ids.all(func(id):return s.entities[id].waypoints.is_empty()),"new order replaces the queue")
	quit(failures)
