extends Node
# Real frame throughput, including simulation, input polling, and UI redraw.
func run(game):
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--map="):
			game.theater=clampi(int(arg.trim_prefix("--map=")),0,game.sim.maps.size()-1)
	if "--night-rain" in OS.get_cmdline_user_args(): game.theater=3
	game.start()
	var sim=game.sim
	sim.bots.clear()
	# Stage peak precipitation after dusk without waiting for a full cycle.
	var storm="--night-rain" in OS.get_cmdline_user_args()
	if storm: sim.tick=218*sim.RATE
	for side in 2:
		var ids=[]
		for i in 100:
			var p=Vector2(29+2*(i%10),46+2*floori(i/10.0))
			if side: p=Vector2(112,112)-p
			var e=sim.add(["tank","troop","scout","lancer"][i%4],side,sim.nav.nearest(p,p))
			ids.append(e.id)
		sim.order(ids,"advance",sim.HQ[1-side])
	game.cam.goal=Vector2(56,56)
	game.cam.zoom=32 if storm else 47
	game.cam.update(1,false)
	game.debug=true
	for i in 15: await get_tree().process_frame
	var start=Time.get_ticks_usec()
	var begin_count=sim.teams[0].pop+sim.teams[1].pop
	var frames=0
	var draws=0.0
	var times=[]
	var last=start
	while Time.get_ticks_usec()-start<5500000:
		await get_tree().process_frame
		frames+=1
		var now=Time.get_ticks_usec()
		times.append((now-last)/1000.0)
		last=now
		draws+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var seconds=(Time.get_ticks_usec()-start)/1000000.0
	times.sort()
	print(JSON.stringify({"weather":game.world.climate.caption,"zoom":game.cam.zoom,"map":sim.maps[sim.theater].name,"p95_ms":times[floori(frames*0.95)],"p99_ms":times[floori(frames*0.99)],"msaa":game.samples,"vsync":game.vsync,"dpi":DisplayServer.screen_get_dpi(game.monitor),"ui_scale":game.ui_scale,"canvas":str(game.hud.size),"draws_per_frame":draws/frames,"scale_3d":get_viewport().scaling_3d_scale,"resolution":str(DisplayServer.window_get_size()),"units_start":begin_count,"units_end":sim.teams[0].pop+sim.teams[1].pop,"frames":frames,"seconds":seconds,"fps":frames/seconds,"renderer":RenderingServer.get_video_adapter_name()}))
	await RenderingServer.frame_post_draw
	var folder=OS.get_environment("CH_SCREENSHOTS")
	if folder=="": folder="user://"
	get_viewport().get_texture().get_image().save_png(folder.path_join("stress.png"))
	game.set_process(false)
	await game.sound.drain()
	get_tree().quit()
