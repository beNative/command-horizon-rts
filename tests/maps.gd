extends SceneTree
const Sim=preload("../scripts/simulation.gd")
const Store=preload("../scripts/storage.gd")
const View=preload("../scripts/view.gd")
var failures=0

func check(result,message):
	print("PASS " if result else "FAIL ",message)
	if not result: failures+=1

func _init():
	var cam=View.new()
	var path="user://map-roundtrip.ch"
	for i in Sim.new().maps.size():
		var s=Sim.new(0,1,i)
		var nav=s.nav
		var title=s.maps[i].name
		var start=nav.nearest(s.HQ[0],s.HQ[0])
		check(not nav.path(start,s.HQ[1]).is_empty(),title+" HQ route")
		var valid=true
		for e in s.entities.values():
			if nav.terrain_blocked(e.p): valid=false
		check(valid,title+" clear deployment")
		valid=true
		for b in nav.bridges:
			for x in range(50,63):
				if not nav.passable(Vector2(x,b)): valid=false
		check(valid,title+" bridge access")
		valid=true
		for seam in nav.seams:
			if not nav.passable(seam.p) or nav.path(start,seam.p).is_empty():
				print("ore ",seam.p)
				valid=false
		check(valid,title+" ore access")
		check(Store.save_match(s,cam,path) and Store.restore(cam,path).theater==i,title+" save and restore")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	cam.free()
	quit(failures)
