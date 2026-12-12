extends Node3D
const Sim=preload("simulation.gd")
const World=preload("world.gd")
const View=preload("view.gd")
const Hud=preload("hud.gd")
const Sound=preload("sound.gd")
const Storage=preload("storage.gd")
var sim
var world
var cam=View.new()
var hud=Hud.new()
var sound=Sound.new()
var ops=preload("operations.gd").new()
var state="menu"
var previous="menu"
var faction=0
var rival_offset=1
var theater=0
var difficulty=0
var chosen=[]
var groups={}
var formation="Box"
var locked_offsets={}
var last_focus=-2.0
enum MouseScheme { RIGHT, CLASSIC, ALTERNATE }
var mouse_scheme=MouseScheme.RIGHT
var classic:bool:
	get: return mouse_scheme!=MouseScheme.ALTERNATE
var left_orders:bool:
	get: return mouse_scheme==MouseScheme.CLASSIC
var wheel_origin=null
var wheel_moved=false
var drag_alt=false
var drag_ctrl=false
var drag_shift=false
var box_started=false
var rapid_origin=null
var scrolling=false
var selection_key=0
var selection_time=-1.0
var drag=null
var map_drag=false
var mouse=Vector2.ZERO
var mode=""
var blueprint=""
var relocation=0
var selection_menu="build"
var notes=[]
var markers=[]
const GAME_SPEEDS=[0.5,0.75,1.0,1.25,1.5,1.75,2.0]
var game_speed=1.0
var elapsed=0.0
var debug=false
var low=false
var shadows=true
var detail=1
const UI_SCALES=[50,60,75,85,100,110,125,135,150]
var ui_percent=100
var ui_scale=1.0
var monitor=-1
var monitor_check=0.0
var density=1.0
var vsync=false
var samples=4
var renderer=""
var software=false
var adapter=""
var assets={"models":World.Models.new(),"maps":{}}
var attack_warn=-500
var tick_ms=0.0
var test_mode=false
var display_time=0.0
var preview_auto=true

func _ready():
	get_tree().auto_accept_quit=false
	var args=OS.get_cmdline_user_args()
	test_mode="--smoke" in args or "--benchmark" in args or "--display-test" in args or "--atlas-test" in args
	var window=get_window()
	if DisplayServer.get_name()=="headless":
		window.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	if DisplayServer.get_name()!="headless" and not test_mode and not OS.has_feature("editor") and window.mode==Window.MODE_WINDOWED and not "--resolution" in OS.get_cmdline_args() and window.size==Vector2i(1440,810):
		var area=DisplayServer.screen_get_usable_rect(window.current_screen)
		var target=(Vector2(area.size)*0.8).min(Vector2(3840,2400))
		window.size=Vector2i(target)
		window.position=area.get_center()-window.size/2
	add_child(cam)
	add_child(sound)
	var layer=CanvasLayer.new()
	add_child(layer)
	hud.game=self
	layer.add_child(hud)
	load_options()
	adapter=RenderingServer.get_video_adapter_name()
	var device=adapter.to_lower()
	software="llvmpipe" in device or "softpipe" in device or "swiftshader" in device or "basic render" in device
	if test_mode:
		# Scripted drivers inject events directly. Live desktop input can
		# otherwise change selection between an assertion and a screenshot.
		if not "--display-test" in args: set_process_input(false)
		if DisplayServer.get_name()=="X11":
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		mouse_scheme=MouseScheme.RIGHT
		game_speed=1.0
		detail=1
		ui_percent=100
		vsync=false
		samples=4
	configure_rendering()
	window.size_changed.connect(update_layout)
	update_layout()
	ops.setup(test_mode)
	lobby()
	if test_mode:
		var script="play" if "--smoke" in args else ("render" if "--benchmark" in args else "display")
		if "--atlas-test" in args: script="atlas"
		var check=load("res://tests/"+script+".gd").new()
		add_child(check)
		check.run(self)

func configure_rendering():
	var viewport=get_viewport()
	# Keep native 3D resolution, even after a driver fallback. Report the
	# problem explicitly instead of silently trading away image quality.
	viewport.scaling_3d_scale=1.0
	viewport.msaa_3d={2:Viewport.MSAA_2X,4:Viewport.MSAA_4X,8:Viewport.MSAA_8X}[samples]
	renderer=("CPU fallback  •  "+adapter.get_slice(" ",0)) if software else ("GPU  •  "+adapter)
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
		# A second 60 Hz display can throttle the 240 Hz panel with GL VSync.
		Engine.max_fps=0 if vsync else 240
	hud.queue_redraw()

static func display_density(dpi:int,os_scale:float) -> float:
	return clampf(maxf(os_scale,roundf(dpi/36.0)/4.0),1.0,1.5)

func update_layout():
	var window=get_window()
	monitor=window.current_screen
	var extent=window.get_visible_rect().size
	if extent.x<1 or extent.y<1: return
	hud.size=extent
	var pixels=Vector2(window.size)
	var stretch=maxf(0.01,minf(pixels.x/extent.x,pixels.y/extent.y))
	# UI size follows the monitor's DPI up to the point where even the
	# largest preset fits. Moving between screens never changes the preference.
	density=display_density(DisplayServer.screen_get_dpi(monitor),DisplayServer.screen_get_scale(monitor))
	if DisplayServer.get_name()=="headless": density=stretch
	ui_scale=ui_percent*0.01*minf(1.0,density/stretch)
	hud.actions.clear()
	hud.queue_redraw()

func log_event(kind):
	print(JSON.stringify({"event":kind,"map":sim.theater,"faction":sim.teams[0].f,"tick":sim.tick,"winner":sim.winner}))

func resize_ui(delta:int):
	var i=UI_SCALES.find(ui_percent)
	var value=100 if delta==0 else UI_SCALES[clampi(i+delta,0,UI_SCALES.size()-1)]
	ui_percent=value
	update_layout()
	if not test_mode:
		var cfg=ConfigFile.new()
		cfg.load("user://options.cfg")
		cfg.set_value("display","scale",value)
		cfg.save("user://options.cfg")

func change_speed(step:int):
	var index=GAME_SPEEDS.find(game_speed)
	game_speed=1.0 if step==0 else GAME_SPEEDS[clampi(index+step,0,GAME_SPEEDS.size()-1)]
	hud.queue_redraw()
	if not test_mode:
		var cfg=ConfigFile.new()
		cfg.load("user://options.cfg")
		cfg.set_value("game","speed",game_speed)
		cfg.save("user://options.cfg")

func load_options(save=false):
	var cfg=ConfigFile.new()
	if save:
		if test_mode: return
		cfg.set_value("display","scale",ui_percent)
		cfg.set_value("game","speed",game_speed)
		cfg.set_value("input","mouse_scheme",mouse_scheme)
		cfg.set_value("graphics","msaa",samples)
		cfg.set_value("graphics","vsync",vsync)
		for key in ["speed","edges","zoom_speed","cinematic","response"]: cfg.set_value("camera",key,cam.get(key))
		cfg.set_value("graphics","shadows",shadows)
		cfg.set_value("graphics","detail",detail)
		cfg.set_value("audio","levels",sound.levels)
		cfg.save("user://options.cfg")
	elif cfg.load("user://options.cfg")==OK:
		var saved_speed=cfg.get_value("game","speed",1.0)
		if saved_speed in GAME_SPEEDS: game_speed=float(saved_speed)
		var percent=cfg.get_value("display","scale",100)
		if percent in UI_SCALES: ui_percent=int(percent)
		# Existing Alternate users already use right-click and WASD.
		var fallback=MouseScheme.RIGHT if cfg.get_value("input","classic",true) else MouseScheme.ALTERNATE
		mouse_scheme=cfg.get_value("input","mouse_scheme",fallback)
		var aa=cfg.get_value("graphics","msaa",4)
		if aa in [2,4,8]: samples=int(aa)
		vsync=cfg.get_value("graphics","vsync",false)
		cam.cinematic=cfg.get_value("camera","cinematic",true)
		cam.response=cfg.get_value("camera","response",1.0)
		cam.zoom_speed=cfg.get_value("camera","zoom_speed",1.0)
		cam.speed=cfg.get_value("camera","speed",1.0)
		cam.edges=cfg.get_value("camera","edges",true)
		shadows=cfg.get_value("graphics","shadows",true)
		detail=clampi(cfg.get_value("graphics","detail",1),0,2)
		sound.levels=cfg.get_value("audio","levels",sound.levels)
		sound.mix(false)

func lobby():
	var s=Sim.new(faction,(faction+rival_offset)%3,theater,difficulty)
	for item in [["plant",15,86],["factory",31,90],["camp",22,94],["turret",30,79],["radar",17,92],["heli",28,90],["tank",30,85],["aa",23,80]]:
		s.add(item[0],0,Vector2(item[1],item[2]))
	cam.goal=Sim.HQ[0]
	cam.tilt_target=0
	preview_auto=true
	cam.zoom=19 if theater<2 else 29
	cam.heading=0.55
	switch(s,"menu")

func switch(s,scene):
	if world:
		remove_child(world)
		world.queue_free()
	sim=s
	sound.set_faction(s.teams[0].f)
	state=scene
	world=World.new()
	add_child(world)
	world.detail=detail
	world.setup(s,state=="menu",assets)
	world.sun.shadow_enabled=shadows
	cam.preview=state=="menu"
	cam.snap()
	chosen=[]
	groups={}
	locked_offsets.clear()
	formation="Box"
	last_focus=-2.0
	notes=[]
	markers=[]
	drag=null
	rapid_origin=null
	scrolling=false
	map_drag=false
	selection_menu="build"
	clear_mode()
	elapsed=0
	low=false
	attack_warn=-500
	sound.mix(false)
	world.update(0,0)
	hud.reset_map()
	log_event(scene)

func start(settings={}):
	var game=Sim.new(faction,(faction+rival_offset)%3,theater,difficulty,false,1729,settings)
	cam.bookmarks.clear()
	cam.goal=game.starts[0]+Vector2(1,-2)
	cam.tilt_target=0
	cam.heading=cam.DEFAULT_HEADING
	cam.zoom=cam.DEFAULT_ZOOM
	switch(game,"play")
	chosen=[1]
	notify(game.objective() if settings else "Build a flux plant and barracks. Train haulers at HQ.")

func notify(message):
	notes.push_front([message,display_time+5.5])
	if notes.size()>3: notes.pop_back()

func clear_mode():
	blueprint=""
	relocation=0
	mode=""
	world.place("",Vector2.ZERO,false)

func selected():
	return sim.entities.get(chosen[0],{}) if chosen.size() else {}

func select(ids):
	clear_mode()
	if ids!=chosen:
		locked_offsets.clear()
		cam.following=false
		cam.target_lift=0.0
		last_focus=-2.0
	chosen=ids
	selection_menu="build" if ids.is_empty() else "commands"
	if ids.size():
		sound.play("voices/select" if not selected().base else "ui/click")

func pick(pos,side=-1):
	var best={}
	var distance=INF
	for e in sim.entities.values():
		if (side==0 and e.side!=0) or (side==1 and sim.allied(0,e.side)) or not sim.visible(0,e): continue
		var p=world.display_point(e)
		var h=sim.alt(e)*0.74 if not e.air else 3.8
		if cam.is_position_behind(Vector3(p.x,h,p.y)): continue
		var center=cam.screen(p,h)
		var d=pos.distance_to(center)
		if d<maxf(15,(e.r+0.38)*hud.size.y/cam.size) and d<distance:
			best=e
			distance=d
	return best

func on_screen(u):
	var p=world.display_point(u)
	if cam.is_position_behind(Vector3(p.x,sim.alt(u),p.y)): return false
	var at=cam.screen(p,sim.alt(u))
	return get_viewport().get_visible_rect().has_point(at) and hud.playfield(at)

func box_members(end):
	var rect=Rect2(drag,end-drag).abs()
	var units=[]
	var structures=[]
	for u in sim.entities.values():
		if u.side or not on_screen(u): continue
		var point=cam.screen(world.display_point(u),sim.alt(u))
		if rect.has_point(point):
			if u.base: structures.append(u.id)
			else: units.append(u.id)
	# A rectangle across a base should not pull buildings into a marching group.
	return units if units or not classic else structures

func merge_selection(ids,append):
	if ids.is_empty():
		if not append: select([])
		return
	var result=[]
	if append and not chosen.is_empty() and selected().base==sim.entities[ids[0]].base:
		result=chosen.duplicate()
	for id in ids:
		if not result.has(id): result.append(id)
	select(result)

func select_types(types,whole,append=false,air_only=false):
	var ids=[]
	for u in sim.entities.values():
		if u.side or (not whole and not on_screen(u)): continue
		if types:
			if not types.has(u.k): continue
		elif u.base or u.k=="rig" or (air_only and not u.air): continue
		ids.append(u.id)
	if ids: merge_selection(ids,append)

func finish_drag(end,append,double,waypoint=false,force=false):
	var start=drag
	if box_started or start.distance_to(end)>=maxf(3.0,5.0*ui_scale):
		merge_selection(box_members(end),append)
	elif hud.playfield(end) and get_viewport().get_visible_rect().has_point(end):
		var obj=pick(end)
		if classic and force and chosen and not selected().base:
			force_order(cam.ground(end),obj)
		elif left_orders and waypoint and chosen and not selected().base:
			command(cam.ground(end),{},true)
		elif obj and obj.side==0:
			if double: select_types([obj.k],false,append)
			elif append and chosen.has(obj.id):
				var ids=chosen.duplicate()
				ids.erase(obj.id)
				select(ids)
			else: merge_selection([obj.id],append)
		elif left_orders and chosen:
			if not selected().base or sim.db[selected().k].has("make"):
				command(cam.ground(end),obj,append)
			elif not append: select([])
		elif not append: select([])
	drag=null

func force_order(point,obj):
	point=point.clamp(Vector2.ONE,Vector2.ONE*111)
	var ids=chosen.filter(func(id):return sim.db[sim.entities[id].k].has("damage"))
	if not ids: return
	sim.order(ids,"force",obj.get("p",point),obj.get("id",0))
	markers.append([obj.get("p",point),display_time,"attack"])
	sound.play("voices/attack")
	clear_mode()

func rapid_scroll(dt):
	var delta=mouse-rapid_origin
	var strength=clampf((delta.length()-4.0)/113.0,0.0,1.0)
	cam.advance(dt,delta.normalized()*strength,2.4)

func command(point,enemy={},append=false):
	if chosen.is_empty(): return
	point=point.clamp(Vector2.ONE,Vector2.ONE*111)
	var what=mode if mode else "move"
	if selected().base and not sim.db[selected().k].has("make"):
		notify("Select mobile units or a production building")
		return
	if enemy.has("facility") and not mode and not selected().base:
		for id in chosen:
			var unit=sim.entities[id]
			if unit.k in sim.Facilities.INFANTRY:
				if not sim.Facilities.assign(sim,unit,enemy):
					if enemy.side>=0: break
					notify("Research Capture Building at the barracks")
				else: notify("Capturing "+sim.db[enemy.k].name)
				return
		if enemy.side<0:
			notify("Select a Ranger or Lancer to capture")
			return
	var target=0
	if not enemy.is_empty() and not sim.allied(0,enemy.side) and not selected().base:
		what="attack"
		target=enemy.id
	if enemy.is_empty() and selected().k=="rig":
		for i in sim.nav.seams.size():
			if sim.nav.seams[i].p.distance_to(point)<3:
				what="mine"
				target=i+1
				break
	if what=="mine":
		sim.order(chosen.filter(func(id):return sim.entities[id].k=="rig"),what,point,target)
	else: sim.order(chosen,what,point,target,locked_offsets if locked_offsets else formation,append)
	sound.play("voices/attack" if what in ["attack","advance"] else "voices/move")
	markers.append([point,display_time,what])
	clear_mode()

func center(fit=false,track=false):
	if chosen.is_empty(): return
	var point=Vector2.ZERO
	var height=0.0
	for id in chosen:
		var u=sim.entities[id]
		point+=world.display_point(u)
		height+=sim.alt(u)
	point/=chosen.size()
	height/=chosen.size()
	if fit:
		var radius=0.0
		for id in chosen:
			var u=sim.entities[id]
			radius=maxf(radius,point.distance_to(u.p)+u.r+absf(sim.alt(u)-height))
		cam.zoom=clampf(radius*3.6+2.0,7.5,cam.MAX_ZOOM)
	if track: cam.track(point,height)
	else: cam.center_at(point,false,height if fit else 0.0)

func handle(key):
	var obj=selected()
	if obj.is_empty() and key in ["sell","repair","relocate","cancel","guard","advance","hold","move","patrol","stop"]: return
	sound.play("ui/click")
	if key in Sim.Formation.SHAPES:
		locked_offsets.clear()
		formation=key
		return
	match key:
		"slower": change_speed(-1)
		"faster": change_speed(1)
		"normal_speed": change_speed(0)
		"smaller": resize_ui(-1)
		"larger": resize_ui(1)
		"scale_reset": resize_ui(0)
		"lens":
			cam.cinematic=not cam.cinematic
			cam.pose()
		"follow":
			if cam.following: cam.following=false
			elif not obj.is_empty() and not obj.base: center(false,true)
		"ability":
			if sim.activate(0): notify(sim.SKILLS[faction]+" activated")
		"start": start(sim.options if state=="end" else {})
		"operations","campaign","custom","editor":
			state=key
			if key=="editor" and not ops.draft: ops.reset(theater)
		"op-back": state="menu"
		"players": ops.count=2 if ops.count==8 else ops.count+2
		"alliance": ops.allies=not ops.allies
		"cash": ops.money=(ops.money+1)%4
		"style": ops.style=(ops.style+1)%4
		"income": ops.income=not ops.income
		"launch": start(ops.settings())
		"facility-kind":
			if ops.brush==8: ops.kind=(ops.kind+1)%ops.Facilities.TYPES.size()
			ops.brush=8
			ops.message="Click map to place. Click facility again to cycle."
		"slot": ops.slot=ops.slot%3+1
		"save-map": ops.save_map()
		"load-map": ops.load_map()
		"folder": OS.shell_open(ProjectSettings.globalize_path("user://"))
		"undo":
			if ops.undo:
				ops.draft=ops.undo.pop_back()
				ops.rebuild()
		"bend":
			ops.draft.bend={0:6,6:-6,-6:0}[ops.draft.bend] if ops.draft.bend in [0,6,-6] else 0
			ops.rebuild()
		"weather": ops.draft.weather=(ops.draft.weather+1)%ops.WEATHER.size()
		"biome": ops.draft.map=(ops.draft.map+1)%sim.maps.size()
		"paint": ops.paint(hud.board_point(mouse))
		"test-map":
			ops.message=ops.validate()
			if not ops.message:
				theater=ops.draft.map
				start({"region":ops.region(sim.maps),"starts":ops.starts()})
		"menu":
			var workshop=sim.options.has("region")
			lobby()
			if workshop: state="editor"
		"exit": shutdown()
		"faction":
			faction=(faction+rival_offset)%3
			lobby()
		"rival":
			rival_offset=3-rival_offset
			lobby()
		"theater":
			state="atlas"
		"level": difficulty=(difficulty+1)%3
		"pause":
			cancel_drag()
			clear_mode()
			state="pause"
			sound.mix(false)
		"resume": state="play"
		"settings","help":
			cancel_drag()
			previous=state
			state=key
		"back":
			if state=="atlas":
				state="menu"
				return
			load_options(true)
			state=previous
		"scheme": mouse_scheme=(mouse_scheme+1)%MouseScheme.size()
		"detail":
			detail=(detail+1)%3
			world.detail=detail
			world.update(0,elapsed*Sim.RATE)
		"msaa":
			samples=2 if samples==8 else samples*2
			configure_rendering()
		"vsync":
			vsync=not vsync
			configure_rendering()
		"shadows":
			shadows=not shadows
			world.sun.shadow_enabled=shadows
		"edge": cam.edges=not cam.edges
		"view_reset","zoom_in","zoom_out","turn_left","turn_right","tilt_up","tilt_down":
			camera_action(key)
		"fullscreen":
			var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		"save":
			if Storage.save_match(sim,cam): notify("Skirmish saved")
			else: notify("Could not write save")
			state="play"
		"load":
			var restored=Storage.restore(cam)
			if restored:
				faction=restored.teams[0].f
				rival_offset=posmod(restored.teams[1].f-faction,3)
				difficulty=restored.difficulty
				theater=restored.theater
				if restored.options.has("region"):
					var data=restored.options.region
					ops.reset(theater)
					for field in ["bridges","lane","ore","hills","sites","trees","bend","facilities"]: ops.draft[field]=data.get(field,[])
					ops.draft.home=[int(restored.starts[0].x),int(restored.starts[0].y)]
					ops.draft.weather=ops.WEATHER.find(data.forecast)
					ops.rebuild()
				switch(restored,"play")
				notify("Skirmish restored")
			else: notify("No compatible save found")
		"build","commands":
			clear_mode()
			selection_menu=key
		"hq":
			select([1])
			center()
		"army": select(sim.entities.keys().filter(func(id):
			var e=sim.entities[id]
			return e.side==0 and not e.base and e.k!="rig"))
		"repair": obj.repair=not obj.repair
		"sell":
			sim.sell(obj)
			select([])
		"cancel": sim.cancel(obj)
		"stop","hold":
			clear_mode()
			sim.order(chosen,"idle" if key=="stop" else "hold",Vector2.ZERO)
		"rally","move","advance","guard","patrol":
			clear_mode()
			mode=key
		"relocate":
			relocation=obj.id
			blueprint="supply"
		_:
			if key.begins_with("mission-"):
				var index=int(key.get_slice("-",1))
				if index<=ops.unlocked:
					theater=Sim.MISSIONS[index][1]
					start({"mission":index})
			elif key.begins_with("brush-"): ops.brush=int(key.get_slice("-",1))
			elif key.begins_with("refund-") and obj.get("base",false):
				sim.cancel(obj,int(key.trim_prefix("refund-")))
			elif key.begins_with("map-") and state=="atlas":
				theater=int(key.trim_prefix("map-"))
				lobby()
			elif key.begins_with("option"):
				var i=int(key.right(1))
				var signum=1 if key[6]=="+" else -1
				if i<4: sound.levels[i]=clampf(sound.levels[i]+signum*0.1,0,1)
				elif i==6: cam.response=clampf(cam.response+signum*0.25,0.5,2)
				elif i==5: cam.zoom_speed=clampf(cam.zoom_speed+signum*0.25,0.5,2)
				else: cam.speed=clampf(cam.speed+signum*0.25,0.5,2)
				sound.mix(false)
			elif key in sim.BUILD:
				clear_mode()
				blueprint=key
			elif sim.db.has(key) and not obj.is_empty():
				if not sim.enqueue(obj,key):
					notify("Queue unavailable")
					sound.play("ui/error")

func camera_action(action:String):
	preview_auto=false
	match action:
		"view_reset": cam.reset_view()
		"zoom_in": cam.zoom_center(1.6)
		"zoom_out": cam.zoom_center(-1.6)
		"turn_left": cam.turn(PI/6)
		"turn_right": cam.turn(-PI/6)
		"tilt_up": cam.incline(8)
		"tilt_down": cam.incline(-8)

func keyboard(e):
	var k=e.keycode
	if e.ctrl_pressed and k in [KEY_EQUAL,KEY_PLUS,KEY_KP_ADD,KEY_MINUS,KEY_KP_SUBTRACT,KEY_HOME]:
		resize_ui(0 if k==KEY_HOME else (-1 if k in [KEY_MINUS,KEY_KP_SUBTRACT] else 1))
		return
	if k==KEY_F11:
		handle("fullscreen")
		return
	if k==KEY_ESCAPE:
		match state:
			"settings","help": handle("back")
			"atlas","operations": state="menu"
			"campaign","editor","custom": state="operations"
			"pause": handle("resume")
			"play":
				if mode or blueprint: clear_mode()
				else: handle("pause")
		return
	if state=="play" and classic and not e.alt_pressed and chosen and not selected().base:
		if k==KEY_A:
			if mode=="advance": clear_mode()
			else: handle("advance")
			return
		if k==KEY_S:
			handle("stop")
			return
		if k==KEY_F and e.ctrl_pressed:
			if locked_offsets: locked_offsets.clear()
			else:
				var pivot=Vector2.ZERO
				for id in chosen: pivot+=sim.entities[id].p
				pivot/=chosen.size()
				for id in chosen: locked_offsets[id]=sim.entities[id].p-pivot
			notify("Formation locked" if locked_offsets else "Formation released")
			return
	if state=="play" and classic and not e.alt_pressed and k in [KEY_Q,KEY_W,KEY_E]:
		var whole=selection_key==k and display_time-selection_time<0.42
		selection_key=k
		selection_time=display_time
		var types=[]
		if k==KEY_E:
			if not chosen: return
			for id in chosen:
				var kind=sim.entities[id].k
				if not types.has(kind): types.append(kind)
		select_types(types,whole,e.shift_pressed,k==KEY_W)
		return
	if state in ["menu","play"] and drag==null and not map_drag and not cam.grabbed:
		match k:
			KEY_PLUS,KEY_EQUAL,KEY_KP_ADD: camera_action("zoom_in")
			KEY_MINUS,KEY_KP_SUBTRACT: camera_action("zoom_out")
			KEY_PAGEUP: camera_action("tilt_up")
			KEY_PAGEDOWN: camera_action("tilt_down")
			KEY_Q,KEY_E:
				preview_auto=false
				cam.turn(deg_to_rad(4 if k==KEY_Q else -4))
			KEY_R: camera_action("view_reset")
			KEY_V: handle("lens")
	if state!="play":
		if k==KEY_ENTER and state=="menu": start()
		return
	if k>=KEY_F6 and k<=KEY_F8 and not cam.grabbed:
		var slot=k-KEY_F6+6
		if e.ctrl_pressed:
			cam.remember(slot)
			notify("Camera view saved   •   F%d"%slot)
		elif not cam.recall(slot): notify("Save this view with Ctrl + F%d"%slot)
		return
	if k>=KEY_0 and k<=KEY_9:
		if e.ctrl_pressed: groups[k]=chosen.duplicate()
		elif groups.has(k):
			var ids=groups[k].filter(func(id):return sim.entities.has(id) and sim.entities[id].side==0)
			merge_selection(ids,e.shift_pressed)
			if selection_key==k and display_time-selection_time<0.42: center()
			selection_time=display_time
			selection_key=k
		return
	match k:
		KEY_H,KEY_HOME: handle("hq")
		KEY_SPACE:
			center(display_time-last_focus<0.42)
			last_focus=display_time
		KEY_C: handle("follow")
		KEY_L:
			if not chosen.is_empty() and not selected().base:
				locked_offsets.clear()
				formation=Sim.Formation.SHAPES[(Sim.Formation.SHAPES.find(formation)+1)%4]
				selection_menu="commands"
		KEY_TAB: handle("army")
		KEY_B: handle("build")
		KEY_F5: handle("save")
		KEY_F9: handle("load")
		KEY_F3: debug=not debug
		KEY_F1: handle("help")
		KEY_P,KEY_PAUSE: handle("pause")
		KEY_X,KEY_G,KEY_T,KEY_M,KEY_F:
			if not chosen.is_empty() and not selected().base:
				handle({KEY_X:"stop",KEY_G:"guard",KEY_T:"patrol",KEY_M:"move",KEY_F:"advance"}[k])
		KEY_Z:
			if not selected().is_empty() and selected().base:
				var options=sim.db[selected().k].get("make",[])
				if options.size(): sim.enqueue(selected(),options[0])

func _input(e):
	if not sim: return
	if e is InputEventKey and e.pressed:
		if not e.echo or e.keycode in [KEY_EQUAL,KEY_PLUS,KEY_KP_ADD,KEY_MINUS,KEY_KP_SUBTRACT,KEY_PAGEUP,KEY_PAGEDOWN]:
			keyboard(e)
		return
	if e is InputEventGesture and hud.camera_area(e.position) and drag==null and not map_drag:
		preview_auto=false
		if e is InputEventMagnifyGesture and e.factor>0:
			cam.zoom_at(e.position,log(e.factor)/0.15)
		elif e is InputEventPanGesture:
			cam.zoom_at(e.position,-e.delta.y*0.45)
		return
	if not e is InputEventMouse: return
	mouse=e.position
	if e is InputEventMouseMotion:
		if rapid_origin!=null:
			if not (e.button_mask&MOUSE_BUTTON_MASK_RIGHT):
				cancel_drag()
			elif not scrolling and mouse.distance_to(rapid_origin)>maxf(4,6*ui_scale):
				scrolling=true
				cam.stop_motion()
				Input.set_default_cursor_shape(Input.CURSOR_MOVE)
			return
		if drag!=null and mouse.distance_to(drag)>=maxf(3.0,5.0*ui_scale): box_started=true
		if map_drag: cam.center_at(hud.map_world(mouse),true)
		if cam.grabbed:
			if e.button_mask&MOUSE_BUTTON_MASK_MIDDLE:
				if wheel_origin!=null and not wheel_moved:
					wheel_moved=mouse.distance_to(wheel_origin)>maxf(3.0,4*ui_scale)
					if not wheel_moved: return
				cam.drag_to(mouse)
			else: cancel_drag()
		return
	if rapid_origin!=null:
		if e.button_index==MOUSE_BUTTON_RIGHT and not e.pressed:
			if not scrolling and mouse.distance_to(rapid_origin)<=maxf(4,6*ui_scale):
				if mode or blueprint: clear_mode()
				elif left_orders: select([])
				elif state=="play" and hud.playfield(mouse):
					command(cam.ground(mouse),pick(mouse,1),e.shift_pressed or e.alt_pressed)
			elif scrolling: cam.stop_motion()
			cancel_drag()
		return
	if e.button_index==MOUSE_BUTTON_MIDDLE:
		if not e.pressed:
			var reset=cam.grabbed and wheel_origin!=null and not wheel_moved
			wheel_origin=null
			cam.end_drag()
			if reset: camera_action("view_reset")
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		elif drag==null and not map_drag and hud.camera_area(mouse):
			preview_auto=false
			wheel_origin=mouse if classic and state=="play" else null
			wheel_moved=false
			cam.begin_drag(mouse,state=="menu" or classic or e.shift_pressed or e.alt_pressed)
			Input.set_default_cursor_shape(Input.CURSOR_MOVE if cam.rotating else Input.CURSOR_DRAG)
		return
	if cam.grabbed: return
	if not e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if drag!=null and state=="play": finish_drag(mouse,drag_shift or e.shift_pressed,hud.double_click,drag_alt or e.alt_pressed,drag_ctrl or e.ctrl_pressed)
			map_drag=false
		return
	var left=e.button_index==MOUSE_BUTTON_LEFT
	var right=e.button_index==MOUSE_BUTTON_RIGHT
	if left:
		var action=hud.action_at(mouse)
		if action!="":
			if action!="disabled":
				var before=state
				handle(action)
				if before!=state: hud.actions.clear()
			else: sound.play("ui/error")
			return
	if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if drag==null and not map_drag and hud.camera_area(mouse):
			preview_auto=false
			var steps=(e.factor if e.factor>0 else 1.0)*(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
			if e.shift_pressed: cam.turn(steps*PI/12)
			elif e.ctrl_pressed: cam.incline(steps*5)
			else: cam.zoom_at(mouse,steps)
		return
	if state!="play": return
	if right and classic and hud.map_rect().has_point(mouse) and not mode and not blueprint:
		if left_orders or not chosen: cam.center_at(hud.map_world(mouse),true)
		else: command(hud.map_world(mouse),{},e.shift_pressed or e.alt_pressed)
		return
	if right and classic:
		drag=null
		map_drag=false
		rapid_origin=mouse
		return
	if right and (mode or blueprint):
		clear_mode()
		return
	if hud.map_rect().has_point(mouse):
		if left and not mode:
			map_drag=true
			cam.center_at(hud.map_world(mouse),true)
		elif right or left: command(hud.map_world(mouse),{},e.shift_pressed or e.alt_pressed)
		return
	if not hud.playfield(mouse): return
	var p=cam.ground(mouse)
	if left and blueprint:
		var reason=sim.site(blueprint,0,p.round(),relocation)
		if reason:
			notify(reason)
			sound.play("ui/error")
		elif not sim.build(blueprint,0,p,relocation).is_empty():
			sound.play("effects/build")
			if not e.shift_pressed or relocation: clear_mode()
	elif right or (left and mode): command(p,pick(mouse,1),e.shift_pressed or e.alt_pressed)
	elif left:
		cam.stop_motion()
		drag=mouse
		box_started=false
		drag_alt=e.alt_pressed
		drag_ctrl=e.ctrl_pressed
		drag_shift=e.shift_pressed
		hud.double_click=e.double_click

func events():
	for ev in sim.events:
		if ev[0]=="captured" and (ev[2]==0 or ev[3][1]==0):
			notify(sim.db[ev[3][0]].name+(" secured" if ev[2]==0 else " lost"))
		if ev[0]=="reinforce": notify("Scouting party arrived" if not ev[3] else "Hostile reinforcements incoming")
		if ev[0]=="collapse":
			hud.reset_map()
			notify("Bridge lost • routes recalculated")
		if ev[2]==0:
			match ev[0]:
				"ready","upgrade":
					notify(sim.db[ev[3]].name+" complete")
					sound.play("voices/online")
				"income": sound.play("ui/income")
				"unit": sound.play("ui/ready")
		if not sim.seen(0,ev[1]): continue
		world.effect(ev)
		if cam.focus.distance_to(ev[1])<cam.size:
			if ev[0]=="fire": sound.play("effects/fire")
			if ev[0]=="death": sound.play("effects/boom")
	if sim.teams[0].low and not low:
		sound.play("voices/low")
		notify("Low power • towers offline, production at 25%")
	low=sim.teams[0].low
	var engine=false
	for e in sim.entities.values():
		if e.side==0 and e.base and e.hurt==sim.tick and sim.tick-attack_warn>120:
			sound.play("voices/warning")
			notify("Base under attack")
			attack_warn=sim.tick
		if e.r>0.6 and e.p!=e.prev and e.p.distance_to(cam.focus)<14 and sim.visible(0,e): engine=true
	sound.mix(engine)
	chosen=chosen.filter(func(id):return sim.entities.has(id) and sim.entities[id].side==0)
	if chosen.is_empty() and cam.following:
		cam.following=false
		cam.target_lift=0.0
	if relocation and not sim.entities.has(relocation): clear_mode()
	if sim.winner>=0:
		if sim.winner==0: ops.complete(sim.mission)
		state="end"
		cancel_drag()
		log_event("end")
		sound.mix(false)
		sound.play("voices/win" if sim.winner==0 else "voices/loss")

func _process(dt):
	display_time+=dt
	if display_time>=monitor_check:
		monitor_check=display_time+0.4
		if get_window().current_screen!=monitor: update_layout()
	while notes.size() and notes.back()[1]<display_time: notes.pop_back()
	while markers.size() and markers.front()[1]+0.72<display_time: markers.pop_front()
	if state=="menu":
		cam.preview_offset=285.0*ui_scale/hud.size.y
		if preview_auto: cam.heading=0.52+sin(display_time*0.16)*0.28
		cam.update(dt,not test_mode,false)
		world.update(dt,0)
	elif state=="play":
		if cam.following and not cam.grabbed: center(false,true)
		if scrolling: rapid_scroll(dt)
		else: cam.update(dt,not test_mode and drag==null and not map_drag and rapid_origin==null,not hud.over_map_panel(mouse) and hud.action_at(mouse)=="",classic)
		# Only match time accelerates. Camera, clicks and HUD stay on wall time.
		var match_dt=dt*game_speed
		elapsed+=match_dt
		var tick_length=1.0/Sim.RATE
		while elapsed+1e-10>=tick_length and state=="play":
			var t=Time.get_ticks_usec()
			sim.step()
			tick_ms=(Time.get_ticks_usec()-t)/1000.0
			events()
			elapsed=maxf(0,elapsed-tick_length)
		world.update(match_dt,elapsed*Sim.RATE)
		var p=cam.ground(mouse).round()
		if blueprint and hud.playfield(mouse):
			world.place(blueprint,p,sim.site(blueprint,0,p,relocation)=="")
		else: world.place("",p,false)
	hud.queue_redraw()

func cancel_drag():
	wheel_origin=null
	drag=null
	rapid_origin=null
	scrolling=false
	map_drag=false
	cam.end_drag()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _notification(what):
	if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_node_ready():
		cancel_drag()
		cam.stop_motion()
	if what==NOTIFICATION_WM_CLOSE_REQUEST: shutdown()

func shutdown():
	if sound.muted: return
	set_process(false)
	set_process_input(false)
	await sound.drain()
	get_tree().quit()
