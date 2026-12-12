extends "play.gd"

func run(g):
	app=g
	await snap("lobby")
	click(action_center("theater"))
	for step in [1,-1]:
		key(KEY_HOME,true)
		for j in 4: key(KEY_EQUAL if step>0 else KEY_MINUS,true)
		await snap("atlas-large" if step>0 else "atlas-small")
		check(on_canvas() and action_center("map-7").x>0,"selector at %d%%"%g.ui_percent)
	key(KEY_HOME,true)
	key(KEY_ESCAPE)
	await snap("closed")
	check(g.state=="menu" and g.theater==0,"cancel map selection")
	for i in g.sim.maps.size():
		click(action_center("theater"))
		await snap("atlas" if i==0 else "picker-%d"%i)
		check(g.state=="atlas" and on_canvas(),"battlefield selector %d"%i)
		var began=Time.get_ticks_msec()
		click(action_center("map-"+str(i)))
		print("Map build ms ",Time.get_ticks_msec()-began)
		await snap("preview-%d"%i)
		check(g.state=="menu" and g.theater==i and g.sim.theater==i and g.assets.maps.size()<=2,"select "+g.sim.maps[i].name)
		g.preview_auto=false
		g.cam.preview=false
		g.cam.goal=Vector2(48,58)
		g.cam.zoom=45
		g.cam.heading=0.36
		g.cam.snap()
		g.hud.hide()
		await snap("land-%d"%i)
		var nav=g.sim.nav
		var h=nav.hills[nav.rock_count] if nav.rock_count<nav.hills.size() else nav.hills[4]
		g.cam.goal=Vector2(h.x,h.z)
		g.cam.zoom=19
		g.cam.tilt_target=-10
		g.cam.snap()
		await snap("site-%d"%i)
		g.hud.show()
		click(action_center("start"))
		await snap("deploy-%d"%i)
		check(g.state=="play" and g.sim.theater==i,"deploy "+g.sim.maps[i].name)
		g.lobby()
		await get_tree().process_frame
		await get_tree().process_frame
	print("ATLAS FAILURES ",failures)
	g.set_process(false)
	await g.sound.drain()
	get_tree().quit(failures)
