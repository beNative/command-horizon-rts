extends RefCounted
const PATH="user://skirmish.ch"
const Sim=preload("simulation.gd")
const VERSION=2

static func save_match(s,cam,path=PATH):
	var data={"version":VERSION,"map":s.theater,"level":s.difficulty,"tick":s.tick,"next":s.next_id,"teams":s.teams,"entities":s.entities,"ruins":s.ruins,"shots":s.shots,"seams":s.nav.seams,"sight":[s.fog[0].get_data(),s.fog[1].get_data()],"bot":s.bots[1].state,"random":s.rng.state,"bookmarks":cam.bookmarks,"camera":[cam.goal,cam.zoom,cam.heading,cam.tilt_target],"revision":s.nav.revision}
	data.options=s.options
	data.fallen=s.fallen
	data.powers=s.powers
	data.scars=s.scars
	data.bridge_hits=s.bridge_hits
	data.sight=[]
	for image in s.fog: data.sight.append(image.get_data())
	data.commanders={}
	for side in s.bots: data.commanders[side]=s.bots[side].state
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
	var s=Sim.new(data.teams[0].f,data.teams[1].f,data.map,data.level,false,1729,data.get("options",{}))
	s.fallen=data.get("fallen",{})
	s.powers=data.get("powers",{})
	s.scars=data.get("scars",[])
	s.bridge_hits=data.get("bridge_hits",{})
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
	for b in s.bridge_hits:
		if s.bridge_hits[b]>=4: s.nav.collapse(b)
	for e in s.entities.values():
		if e.base: s.nav.occupy(e.p,e.r,true)
	s.nav.revision=data.revision
	for side in s.teams.size(): s.restore_sight(side,data.sight[side])
	for side in s.bots: s.bots[side].state=data.get("commanders",{}).get(side,data.bot)
	s.rng.state=data.random
	cam.bookmarks=data.get("bookmarks",{})
	cam.goal=data.camera[0]
	cam.zoom=data.camera[1]
	cam.heading=data.camera[2]
	cam.tilt_target=data.camera[3] if data.camera.size()>3 else 0.0
	s.refresh()
	return s
