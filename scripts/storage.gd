extends RefCounted
const PATH="user://skirmish.ch"
const Sim=preload("simulation.gd")
const VERSION=2

static func save_match(s,cam,path=PATH):
	var data={"version":VERSION,"map":s.theater,"level":s.difficulty,"tick":s.tick,"next":s.next_id,"teams":s.teams,"entities":s.entities,"ruins":s.ruins,"shots":s.shots,"seams":s.nav.seams,"sight":[s.fog[0].get_data(),s.fog[1].get_data()],"bot":s.bots[1].state,"random":s.rng.state,"bookmarks":cam.bookmarks,"camera":[cam.goal,cam.zoom,cam.heading,cam.tilt_target],"revision":s.nav.revision}
	var file=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file: return false
	file.store_var(data)
	file.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK

static func restore(cam,path=PATH):
	var file=FileAccess.open(path,FileAccess.READ)
	if not file: return
	var data=file.get_var(false)
	if not data is Dictionary or data.get("version")!=VERSION: return
	var s=Sim.new(data.teams[0].f,data.teams[1].f,data.map,data.level)
	s.entities=data.entities
	for e in s.entities.values():
		e.merge({"waypoints":[],"pace":0.0,"cruise":0.0,"arrival":Vector2.ZERO})
	s.teams=data.teams
	s.tick=data.tick
	s.next_id=data.next
	s.shots=data.shots
	s.ruins=data.get("ruins",{})
	s.nav=Sim.Navigation.new(s.maps[data.map])
	s.nav.seams=data.seams
	for e in s.entities.values():
		if e.base: s.nav.occupy(e.p,e.r,true)
	s.nav.revision=data.revision
	for side in 2: s.restore_sight(side,data.sight[side])
	s.bots[1].state=data.bot
	s.rng.state=data.random
	cam.bookmarks=data.get("bookmarks",{})
	cam.goal=data.camera[0]
	cam.zoom=data.camera[1]
	cam.heading=data.camera[2]
	cam.tilt_target=data.camera[3] if data.camera.size()>3 else 0.0
	s.refresh()
	return s
