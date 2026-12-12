extends Node
var app
var failures=0

func check(passed,what):
	if not passed:
		failures+=1
		push_error(what)
	print("PASS " if passed else "FAIL ",what)

func snap(key):
	await get_tree().process_frame
	await get_tree().process_frame
	var captures=OS.get_environment("CH_CAPTURE")
	if captures and not key in captures.split(","): return
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var folder=OS.get_environment("CH_SCREENSHOTS")
		if folder=="": folder="user://"
		app.get_viewport().get_texture().get_image().save_png(folder.path_join(key+".png"))

func click(pos,index=1,release=null,shift=false,ctrl=false,double=false,alt=false):
	var e=InputEventMouseButton.new()
	e.position=pos
	e.button_index=index
	e.double_click=double
	e.alt_pressed=alt
	e.shift_pressed=shift
	e.ctrl_pressed=ctrl
	e.pressed=true
	app._input(e)
	e.pressed=false
	if release!=null: e.position=release
	app._input(e)

func middle_drag(start:Vector2,finish:Vector2,rotate=false):
	var button=InputEventMouseButton.new()
	button.position=start
	button.button_index=MOUSE_BUTTON_MIDDLE
	button.shift_pressed=rotate
	button.pressed=true
	app._input(button)
	var motion=InputEventMouseMotion.new()
	motion.position=finish
	motion.relative=finish-start
	motion.button_mask=MOUSE_BUTTON_MASK_MIDDLE
	app._input(motion)
	button.position=finish
	button.pressed=false
	app._input(button)

func key(k,ctrl=false,alt=false):
	var e=InputEventKey.new()
	e.keycode=k
	e.alt_pressed=alt
	e.ctrl_pressed=ctrl
	e.pressed=true
	app._input(e)

func action_center(name):
	for pair in app.hud.actions:
		if pair[1]==name: return pair[0].get_center()
	return Vector2(-1,-1)

func action_size(name):
	for pair in app.hud.actions:
		if pair[1]==name: return pair[0].size
	return Vector2.ZERO

func on_canvas():
	var bounds=app.get_viewport().get_visible_rect()
	for pair in app.hud.actions:
		if not bounds.encloses(pair[0]): return false
		if app.hud.action_at(pair[0].get_center())!=pair[1]: return false
	return true

func run(g):
	app=g
	await snap("menu")
	var basis=g.ui_scale
	var extent=g.hud.size
	check(extent.is_equal_approx(g.get_viewport().get_visible_rect().size),"HUD uses the whole viewport")
	check(g.display_density(252,1)==1.5 and g.display_density(96,1)==1 and g.display_density(224,2)==1.5,"DPI defaults limit automatic enlargement")
	check(g.get_viewport().msaa_3d==Viewport.MSAA_4X and g.get_viewport().scaling_3d_scale==1.0,"native rendering and 4x MSAA")
	var launch_size=action_size("start")
	key(KEY_MINUS,true)
	key(KEY_MINUS,true)
	await snap("small_menu")
	check(action_size("start").is_equal_approx(launch_size*0.75) and on_canvas(),"75% title menu and targets")
	key(KEY_HOME,true)
	for i in 4: key(KEY_EQUAL,true)
	await snap("large_menu")
	check(g.ui_percent==150 and on_canvas(),"150% menu layout and Ctrl+plus")
	click(action_center("settings"))
	await snap("scale")
	check(g.state=="settings" and on_canvas(),"large settings fit the display")
	for profile in [2,0,1]:
		click(action_center("detail"))
		check(g.world.detail==profile,"detail profile "+str(profile))
	click(action_center("slower"))
	check(g.game_speed==0.75,"menu game speed")
	click(action_center("normal_speed"))
	check(g.classic and not g.left_orders,"right-click orders with classic scrolling by default")
	for scheme in [1,2,0]:
		click(action_center("scheme"))
		check(g.mouse_scheme==scheme,"mouse scheme "+str(scheme))
	click(action_center("msaa"))
	check(g.samples==8 and g.get_viewport().msaa_3d==Viewport.MSAA_8X,"MSAA selection")
	click(action_center("msaa"))
	click(action_center("msaa"))
	click(action_center("vsync"))
	check(g.vsync,"enable VSync")
	click(action_center("vsync"))
	check(not g.vsync and g.samples==4,"restore rendering defaults")
	click(action_center("smaller"))
	await get_tree().process_frame
	await get_tree().process_frame
	check(g.ui_percent==135,"scale setting applies immediately")
	click(action_center("scale_reset"))
	key(KEY_ESCAPE)
	await get_tree().process_frame
	await get_tree().process_frame
	check(g.ui_percent==100 and g.state=="menu","scale reset")
	var heading=g.cam.heading
	for name in ["zoom_in","turn_left","tilt_up"]: click(action_center(name))
	check(g.cam.zoom<19 and g.cam.heading>heading and g.cam.tilt_target>0 and not g.preview_auto,"menu zoom, rotation and tilt buttons")
	click(action_center("view_reset"))
	click(extent*Vector2(0.65,0.5),MOUSE_BUTTON_WHEEL_UP)
	check(g.cam.zoom<19,"wheel zoom in preview")
	click(action_center("view_reset"))
	check(g.cam.zoom==19 and g.cam.tilt_target==0,"preview reset")
	click(action_center("start"))
	check(g.state=="play","deploy via menu")
	await snap("opening")
	var s=g.sim
	var cam=g.cam
	click(cam.screen(s.entities[4].p,0.6))
	check(g.chosen==[4],"select Bastion")
	click(cam.screen(Vector2(34,84)))
	check(not g.chosen and s.entities[4].mode!="move","left click on ground only deselects")
	g.select([4])
	click(cam.screen(Vector2(34,84)),2)
	check(g.chosen==[4] and s.entities[4].mode=="move","right click moves selected unit")
	click(cam.screen(Vector2(35,81)),2,null,true)
	check(s.entities[4].waypoints.size()==1,"Shift and right click queue another destination")
	g.handle("scheme")
	key(KEY_X)
	click(cam.screen(Vector2(34,84)))
	check(s.entities[4].mode=="move","classic left-click move")
	click(extent*0.5+Vector2(-29,-244),1,extent*0.5+Vector2(420,81))
	check(g.chosen.size()>=2,"box select")
	key(KEY_2,true)
	key(KEY_H)
	key(KEY_2)
	check(g.chosen.size()>=2,"group recall")
	key(KEY_B)
	await snap("build")
	click(action_center("plant"))
	check(g.blueprint=="plant","build button")
	cam.update(1,false)
	var spot=cam.screen(Vector2(15,86))
	var motion=InputEventMouseMotion.new()
	motion.position=spot
	g._input(motion)
	await snap("placement")
	click(spot)
	check(s.entities.values().any(func(e):return e.side==0 and e.k=="plant" and e.p==Vector2(15,86)),"place plant")
	key(KEY_H)
	key(KEY_Z)
	check(s.entities[1].queue.size()==1,"queue hauler")
	for i in 115: s.step()
	check(s.teams[0].has.has("plant") and s.teams[0].pop>=7,"construction and training")
	check(s.teams[0].earned>0,"ore delivery")
	check(s.entities[4].p.distance_to(Vector2(34,84))<2,"motion")
	click(g.hud.map_rect().position+Vector2(123,84)*basis)
	check(cam.goal.distance_to(Vector2(67,46))<2,"minimap")
	click(Vector2(421,316),4)
	check(cam.zoom<32,"zoom")
	key(KEY_ESCAPE)
	var frozen=s.tick
	await snap("pause")
	check(g.state=="pause" and frozen==s.tick,"pause")
	click(action_center("settings"))
	await snap("settings")
	check(g.state=="settings","settings")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	key(KEY_F1)
	await snap("manual")
	key(KEY_ESCAPE)
	key(KEY_H)
	cam.update(1,false)
	for item in [["factory",31,90],["camp",22,94],["heli",26,91],["lancer",19,83],["turret",30,79]]:
		s.add(item[0],0,Vector2(item[1],item[2]))
	for i in 8: s.add("scout",1,Vector2(35+i%3,78+i*1.6))
	for i in 14: s.step()
	key(KEY_TAB)
	await snap("contact")
	s.entities[8].hp=1
	s.combat.hit(s,s.entities[8],{"source":4,"side":0,"kind":"shell","power":5})
	g.events()
	await snap("victory")
	check(g.state=="end" and s.winner==0,"victory screen")
	g.start()
	g.set_process(false)
	g.notes.clear()
	g.select([])
	var here=cam.screen(g.sim.HQ[0])
	var shift=Vector2(83,-42)
	g.handle("scheme")
	middle_drag(here,here+shift)
	check(cam.screen(g.sim.HQ[0]).distance_to(here+shift)<0.1 and not cam.grabbed,"middle button map grab and release")
	var angle=cam.yaw
	g.mouse_scheme=g.MouseScheme.CLASSIC
	middle_drag(here,here+shift)
	check(angle!=cam.yaw and cam.tilt<0,"classic wheel drag rotates and tilts")
	click(here,MOUSE_BUTTON_MIDDLE)
	check(cam.heading==cam.DEFAULT_HEADING and cam.tilt_target==0,"wheel click resets camera")
	key(KEY_EQUAL)
	key(KEY_Q,false,true)
	key(KEY_PAGEDOWN)
	check(cam.zoom<32 and cam.heading>cam.DEFAULT_HEADING and cam.tilt_target<0,"keyboard zoom, rotation and tilt")
	key(KEY_R)
	cam.update(1,false)
	check(is_equal_approx(cam.yaw,cam.DEFAULT_HEADING),"reset shortcut")
	click(here,MOUSE_BUTTON_WHEEL_UP,null,true)
	click(here,MOUSE_BUTTON_WHEEL_DOWN,null,false,true)
	check(is_equal_approx(cam.heading,cam.DEFAULT_HEADING+PI/12) and cam.tilt_target<0 and cam.zoom==32,"wheel modifiers turn and tilt independently")
	key(KEY_R)
	cam.update(1,false)
	var anchor=cam.screen(Vector2(24,85))
	for j in 7: click(anchor,MOUSE_BUTTON_WHEEL_UP)
	cam.update(1,false)
	check(cam.screen(Vector2(24,85)).distance_to(anchor)<0.2,"wheel zoom stays under cursor")
	cam.center_at(Vector2(22,82.4),true)
	g.hud.queue_redraw()
	await snap("closeup")
	var original=cam.zoom
	click(action_center("build"),MOUSE_BUTTON_WHEEL_DOWN)
	check(cam.zoom==original,"HUD blocks wheel input")
	click(action_center("view_reset"))
	cam.update(1,false)
	check(cam.zoom==cam.DEFAULT_ZOOM,"minimap reset")
	for name in ["zoom_in","turn_left","tilt_up"]: click(action_center(name))
	cam.update(1,false)
	check(cam.size<32 and cam.yaw>cam.DEFAULT_HEADING and cam.tilt>0 and g.chosen.is_empty(),"battlefield camera buttons")
	key(KEY_R)
	g.mouse=Vector2(855,520)
	cam.center_at(Vector2(56,56),true)
	g.sim.add("scout",0,Vector2(50,56))
	g.sim.vision()
	g.world.update(0,0)
	cam.zoom=16
	cam.snap()
	g.hud.queue_redraw()
	await snap("crossing")
	cam.zoom=6.4
	cam.heading=1.89
	cam.tilt_target=-10
	cam.snap()
	cam.center_at(Vector2(28.3,82.6),true)
	g.world.update(0,0)
	g.hud.queue_redraw()
	await snap("convoy")
	g.sim.add("scout",0,Vector2(35,76))
	g.sim.vision()
	cam.zoom=16
	cam.heading=0.37
	cam.snap()
	cam.center_at(Vector2(35,70),true)
	g.world.update(0,0)
	g.hud.queue_redraw()
	await snap("ridge")
	key(KEY_F6,true)
	key(KEY_V)
	cam.center_at(Vector2(49,59),true)
	key(KEY_F6)
	cam.update(1,false)
	check(cam.focus.distance_to(Vector2(35,70))<0.01 and cam.cinematic,"recall bookmarked position and lens")
	var group=[]
	for i in 7:
		var u=g.sim.add("scout" if i%2 else "tank",0,Vector2(32+2.6*(i%3),52+2.6*floori(i/3.0)))
		group.append(u.id)
	g.sim.vision()
	g.world.update(0,0)
	g.select(group)
	key(KEY_SPACE)
	key(KEY_SPACE)
	check(cam.zoom<32 and cam.goal.distance_to(Vector2(34,55))<2,"double Space frames selection")
	key(KEY_C)
	check(cam.following,"follow shortcut")
	key(KEY_R)
	cam.heading=0.16
	cam.zoom=24
	cam.tilt_target=2
	cam.snap()
	cam.center_at(Vector2(42,55),true)
	g.hud.queue_redraw()
	await snap("orders")
	click(action_center("Wedge"))
	check(g.formation=="Wedge","formation button")
	key(KEY_M)
	g.notes.clear()
	g.mouse=cam.screen(Vector2(46,55))
	g.hud.queue_redraw()
	await snap("formation")
	var layout_ok=true
	var anchored=true
	var scaled=true
	var button_size=action_size("move")
	var map_size=g.hud.map_rect().size
	var ground=Vector2(35,53)
	var screen_pos=cam.screen(ground)
	for i in range(-4,5):
		key(KEY_HOME,true)
		for j in absi(i): key(KEY_MINUS if i<0 else KEY_EQUAL,true)
		g.hud.queue_redraw()
		await get_tree().process_frame
		await get_tree().process_frame
		var m=g.hud.map_rect()
		layout_ok=layout_ok and on_canvas() and g.hud.map_world(m.get_center()).distance_to(Vector2(56,56))<0.01 and not g.hud.playfield(m.get_center())
		anchored=anchored and screen_pos.distance_to(g.hud.project_ui(ground)*g.ui_scale)<0.01
		scaled=scaled and m.size.is_equal_approx(map_size*g.ui_scale/basis) and action_size("follow").is_equal_approx(Vector2(99,32)*g.ui_scale)
		if i<0: scaled=scaled and action_size("move").is_equal_approx(button_size*g.ui_scale/basis)
		if i==-4: await snap("minimum_orders")
		if i==-2: await snap("small_orders")
		if i==2: await snap("large_orders")
		if i==4: await snap("max_orders")
	check(is_equal_approx(g.ui_scale,basis*1.5) and g.ui_percent==150,"scale percentages apply independently of DPI")
	check(anchored,"scaled overlay remains on the original world anchor")
	check(scaled,"command cards, selection panel buttons and minimap follow scale")
	check(layout_ok,"all interface scales preserve button targets and minimap projection")
	click(action_center("Line"))
	check(g.formation=="Line","scaled formation click")
	key(KEY_ESCAPE)
	click(g.hud.map_rect().get_center())
	check(cam.goal.distance_to(Vector2(56,56))<0.01,"scaled minimap navigation")
	key(KEY_B)
	g.hud.queue_redraw()
	await snap("large_build")
	check(on_canvas(),"150% build cards stay on screen")
	key(KEY_HOME,true)
	cam.center_at(Vector2(42,55),true)
	g.select(group)
	g.formation="Wedge"
	key(KEY_M)
	g.mouse=cam.screen(Vector2(46,55))
	g.hud.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	click(g.mouse)
	click(cam.screen(Vector2(59,55)),MOUSE_BUTTON_LEFT,null,true)
	var lead=g.sim.entities[group[0]]
	check(lead.waypoints.size()==1 and lead.mode=="move","queue a second leg with Shift")
	for i in 14: g.sim.step()
	g.world.update(0,0)
	g.hud.queue_redraw()
	await snap("waypoints")
	key(KEY_MINUS,true)
	key(KEY_MINUS,true)
	await snap("small_waypoints")
	click(action_center("stop"))
	key(KEY_HOME,true)
	check(lead.mode=="idle" and lead.waypoints.is_empty(),"stop clears pending route")
	g.set_process(true)
	g.sim.remove(g.sim.entities[1])
	g.events()
	await snap("defeat")
	check(g.state=="end" and g.sim.winner==1,"defeat screen")
	await mouse_checks(g)
	await speed_checks(g)
	await scenery_checks(g)
	await industry_checks(g)
	await operation_checks(g)
	await capture_checks(g)
	print("PLAY FAILURES ",failures)
	g.set_process(false)
	await g.sound.drain()
	get_tree().quit(failures)

func mouse_checks(g):
	g.start()
	g.set_process(false)
	var s=g.sim
	var cam=g.cam
	var a=s.add("tank",0,Vector2(39,53))
	var b=s.add("tank",0,Vector2(45,53))
	var c=s.add("troop",0,Vector2(43,58))
	var far=s.add("tank",0,Vector2(101,12))
	var air=s.add("heli",0,Vector2(41,49))
	var foe=s.add("scout",1,Vector2(50,53))
	s.vision()
	g.world.update(0,0)
	cam.center_at(Vector2(43,54),true)
	g.select([])
	g.hud.queue_redraw()
	await snap("input")
	var first=cam.screen(a.p,0.6)
	var second=cam.screen(b.p,0.6)
	var enemy=cam.screen(foe.p,0.6)
	var empty=cam.screen(Vector2(47,59))
	click(first)
	click(second,1,null,true)
	check(g.chosen==[a.id,b.id],"Shift-click adds a friendly unit")
	click(first,1,null,true)
	check(g.chosen==[b.id],"Shift-click removes a selected unit")
	click(first,1,null,false,false,true)
	check(g.chosen==[a.id,b.id],"double click matches units on screen only")
	key(KEY_E)
	check(g.chosen==[a.id,b.id],"E selects matching visible types")
	key(KEY_E)
	check(g.chosen.has(far.id) and not g.chosen.has(c.id),"double E matches across the map")
	key(KEY_W)
	check(g.chosen==[air.id],"W selects aircraft")
	key(KEY_Q)
	check(g.chosen.has(c.id) and g.chosen.has(air.id) and not g.chosen.has(far.id),"Q selects combat units in view")
	key(KEY_Q)
	check(g.chosen.has(far.id) and not g.chosen.has(foe.id),"double Q selects the army")
	var rect=Rect2(first,Vector2.ZERO).expand(second).grow(11)
	click(rect.end,1,rect.position)
	check(g.chosen==[a.id,b.id] and a.mode=="idle" and b.mode=="idle","reverse drag selects without ordering")
	var p=cam.screen(c.p,0.8)
	click(p-Vector2(10,10),1,p+Vector2(10,10),true)
	check(g.chosen==[a.id,b.id,c.id],"Shift-drag extends the selection")
	key(KEY_A)
	check(g.mode=="advance","A arms attack move")
	key(KEY_A)
	check(g.mode=="","A toggles targeting off")
	key(KEY_F,true)
	click(empty)
	check((a.goal-b.goal).is_equal_approx(a.p-b.p),"Ctrl F holds relative positions")
	key(KEY_F,true)
	key(KEY_S)
	check(not g.locked_offsets and a.mode=="idle","release formation and stop")
	click(empty)
	click(cam.screen(Vector2(50,60)),1,null,false,false,false,true)
	check(a.waypoints.size()==1,"Alt-click appends waypoint")
	click(empty,1,null,false,true)
	check(a.mode=="force" and a.target==0,"Ctrl-click targets empty ground")
	click(enemy)
	check(a.mode=="attack" and a.target==foe.id,"classic left-click on visible rival")
	key(KEY_M)
	click(empty,2)
	check(g.mode=="" and g.chosen.size()==3,"right click cancels targeting before deselecting")
	var before=cam.focus
	var press=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_RIGHT
	press.pressed=true
	press.position=empty
	g._input(press)
	var motion=InputEventMouseMotion.new()
	motion.position=empty+Vector2(120,0)
	motion.button_mask=MOUSE_BUTTON_MASK_RIGHT
	g._input(motion)
	for i in 8: g.rapid_scroll(1.0/60)
	press.pressed=false
	press.position=motion.position
	g._input(press)
	check(cam.focus.distance_to(before)>2 and not g.scrolling and g.chosen.size()==3 and a.target==foe.id,"right drag scrolls without changing orders or selection")
	click(empty,2)
	check(g.chosen.is_empty(),"right click clears selection")
	cam.center_at(before,true)
	g.handle("scheme")
	click(first)
	click(empty,2)
	check(g.chosen==[a.id] and a.mode=="move","alternate right click issues movement")
	g.mouse_scheme=g.MouseScheme.CLASSIC
	cam.center_at(s.HQ[0],true)
	g.select([1])
	g.hud.queue_redraw()
	await snap("rally")
	click(action_center("rally"))
	check(g.mode=="rally","production rally button")
	click(cam.screen(Vector2(34,84)))
	check(s.entities[1].rally.distance_to(Vector2(34,84))<0.05,"classic rally point")
	g.select([2])
	click(cam.screen(s.nav.seams[0].p))
	check(s.entities[2].mode=="mine" and s.entities[2].seam==0,"classic ore assignment")
	g.select([a.id])
	var goal=a.goal
	click(g.hud.map_rect().get_center(),2)
	check(g.chosen==[a.id] and a.goal==goal and cam.focus.distance_to(Vector2(56,56))<0.01,"right radar jump preserves orders and selection")
	g.select([1])
	var hq=s.entities[1]
	s.enqueue(hq,"rig")
	s.enqueue(hq,"rig")
	hq.work=3
	g.hud.queue_redraw()
	await snap("queue")
	var cash=s.teams[0].cash
	click(action_center("refund-1"))
	check(hq.work==3 and hq.queue.size()==1 and s.teams[0].cash>cash,"remove queued item without resetting production")
	click(action_center("refund-0"))
	check(hq.work==0 and hq.queue.is_empty(),"cancel active production")

func speed_checks(g):
	var reference=null
	for speed in g.GAME_SPEEDS:
		g.start()
		g.set_process(false)
		g.game_speed=speed
		var before=g.display_time
		for i in 60: g._process(0.05/speed)
		if reference==null: reference=g.sim.entities.duplicate(true)
		check(g.sim.tick==30 and g.sim.entities==reference and is_equal_approx(g.display_time-before,3.0/speed),"fixed simulation and independent UI clock at "+str(speed)+"x")
	g.hud.queue_redraw()
	await snap("tempo")
	click(action_center("slower"))
	check(g.game_speed==1.75,"live speed button")
	key(KEY_ESCAPE)
	g._process(1.0)
	check(g.sim.tick==30,"pause freezes accelerated match")
	g.change_speed(1)
	g.change_speed(1)
	check(g.game_speed==2.0,"maximum speed")
	g.change_speed(0)
	check(g.game_speed==1.0,"normal speed reset")

func scenery_checks(g):
	g.theater=3
	g.start()
	g.set_process(false)
	var p=Vector2(35,76)
	var i=g.sim.nav.rock_count
	g.sim.add("scout",0,p+Vector2(0,6))
	g.sim.vision()
	g.cam.zoom=12
	g.cam.heading=-0.68
	g.cam.tilt_target=13
	g.cam.snap()
	g.cam.center_at(p,true)
	g.world.update(0,0)
	await snap("street")
	var house=g.world.sites[i][0]
	var original=house.mesh
	g.sim.event("impact",p,0,2.0)
	g.world.update(0,0)
	g.world.update(0.35,0)
	check(house.scale.y<1 and house.mesh==original,"collapse progresses on the match clock")
	g.world.update(0.35,0)
	check(g.sim.ruins.has(i) and house.mesh!=original and g.sim.nav.terrain_blocked(p),"visible settlement becomes rubble without opening a path")
	g.world.update(2,0)
	await snap("rubble")
	g.start()
	check(g.world.sites[i][0].mesh==original,"cached village resets in a fresh match")
	var unit=g.sim.add("tank",0,Vector2(27,82))
	unit.prev=unit.p+Vector2(0,0.4)
	unit.hp=unit.maxhp*0.25
	g.world.update(0.05,0.5)
	var state=g.world.nodes[unit.id]
	check(is_equal_approx(state.travel,0.2) and state.motion.z>0.5,"moving damaged vehicle updates tread phase and scorch marks")
	for shot in [[5,Vector2(56,2),"falls"],[7,Vector2(34,3),"rail"]]:
		g.theater=shot[0]
		g.start()
		g.sim.add("scout",0,shot[1]+Vector2(-5,3))
		g.sim.vision()
		g.cam.zoom=10
		g.cam.heading=0.1
		g.cam.snap()
		g.cam.center_at(shot[1],true)
		g.hud.queue_redraw()
		g.world.update(0,0)
		await snap(shot[2])

func industry_checks(g):
	g.theater=3
	g.start()
	g.set_process(false)
	var s=g.sim
	var w=g.world
	var factory=s.add("factory",0,Vector2(31,90),true)
	var plant=s.add("plant",0,Vector2(31,83))
	var supply=s.add("supply",0,Vector2(25,92))
	s.refresh()
	s.vision()
	g.cam.zoom=18
	g.cam.snap()
	g.cam.center_at(Vector2(28,87),true)
	g.select([factory.id])
	factory.build=roundi(factory.duration*.53)
	w.update(0,0)
	var state=w.nodes[factory.id]
	check(state.scaffold.visible and not state.door.visible,"frame phase shows scaffold and crane")
	g.hud.queue_redraw()
	await snap("frame")
	factory.build=0
	factory.hp=factory.maxhp
	s.teams[0].tech={"grid":true,"automation":true,"freight":true}
	s.refresh()
	s.enqueue(factory,"tank")
	factory.work=s.duration("tank",0)-1
	s.tick=440
	supply.delivery_tick=430
	w.update(.1,0)
	check(not state.scaffold and state.door.scale.y<.1,"factory shutter opens at production end")
	check(w.nodes[plant.id].upgrade and w.nodes[supply.id].upgrade and state.upgrade,"visible industrial upgrades")
	check(w.nodes[supply.id].parcel.visible,"delivered cargo travels on supply belt")
	check(w.climate.wet>.9 and w.climate.streaks.visible,"meadow rain and wet terrain")
	g.hud.queue_redraw()
	await snap("rain")
	s.economy.progress(s,factory)
	var unit=s.entities[s.next_id-1]
	w.update(0,0)
	check(unit.k=="tank" and w.display_point(unit).distance_to(factory.p)<3,"new vehicle emerges through the bay")
	s.tick+=15
	w.update(.1,0)
	check(w.display_point(unit)==unit.p and state.door.scale.y==1,"vehicle clears shutter")
	for shot in [[137,"mist"],[148,"sunset"],[218,"night"]]:
		s.tick=shot[0]*s.RATE
		w.update(.1,0)
		g.hud.queue_redraw()
		await snap(shot[1])
	check(w.climate.night>.95 and w.lamps[0].visible,"night lights enabled")
	for shot in [[0,"Sandstorm"],[2,"Snow"]]:
		g.theater=shot[0]
		g.start()
		g.sim.tick=440
		g.world.update(.1,0)
		g.hud.queue_redraw()
		check(g.world.climate.weather==shot[1] and g.world.climate.strength>.9,"regional "+shot[1])
		await snap(shot[1])

func operation_checks(g):
	g.lobby()
	g.hud.queue_redraw()
	await snap("newmenu")
	for page in ["operations","campaign","mission-0"]:
		click(action_center(page))
		g.hud.queue_redraw()
		await snap(page)
	check(g.state=="play" and g.sim.mission==0 and g.sim.requirement("lab",0)=="Campaign locked","mission briefing deploys restricted tech")
	g.sim.teams[0].earned=3000
	g.sim.step()
	g.events()
	check(g.state=="end" and g.ops.unlocked==1,"campaign victory unlocks next mission")
	g.lobby()
	g.handle("custom")
	g.hud.queue_redraw()
	await snap("setup")
	for action in ["players","players","players","alliance","style","cash","launch"]:
		click(action_center(action))
		g.hud.queue_redraw()
		await snap("setup-"+action)
	var arena=g.sim
	check(arena.teams.size()==8 and arena.bots.size()==7 and arena.teams[0].cash==5000,"eight commander skirmish")
	if arena.teams.size()==8:
		check(arena.seen(0,arena.starts[2]) and not arena.combat.valid(arena,arena.entities[4],arena.entities[15]),"allied vision and targeting")
		for i in 200: arena.step()
		var path="user://test-arena.ch"
		g.Storage.save_match(arena,g.cam,path)
		var loaded=g.Storage.restore(g.cam,path)
		for i in 35:
			arena.step()
			loaded.step()
		check(loaded.entities==arena.entities and loaded.teams==arena.teams,"eight commander save continuation")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	g.lobby()
	g.handle("editor")
	g.hud.queue_redraw()
	await snap("editor")
	check(on_canvas(),"workshop fits viewport")
	click(action_center("paint")+Vector2(-106,0))
	check(g.ops.draft.hills.size()==1,"paint mirrored hill")
	g.handle("save-map")
	g.handle("undo")
	g.handle("load-map")
	check(g.ops.draft.hills.size()==1,"JSON map round trip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.ops.filename()))
	g.handle("test-map")
	check(g.state=="play" and g.sim.options.has("region"),"test workshop map")
	var s=g.sim
	var b=s.nav.bridges[0]
	for i in 4: s.event("impact",Vector2(56,b),0,3.)
	g.world.update(1.,0.)
	check(not s.nav.passable(Vector2(56,b)) and not g.world.decks[b].visible,"collapsed deck closes navigation")

func capture_checks(g):
	g.theater=0
	g.start()
	g.set_process(false)
	var s=g.sim
	var oil=s.entities.values().filter(func(e):return e.k=="derrick")[0]
	var troop=s.entities[5]
	troop.p=s.nav.nearest(oil.p,oil.p)
	troop.prev=troop.p
	s.teams[0].tech.capture=true
	s.vision()
	g.cam.zoom=12
	g.cam.snap()
	g.cam.center_at(oil.p,true)
	g.world.update(0,0)
	g.mouse_scheme=g.MouseScheme.RIGHT
	g.select([troop.id])
	g.hud.queue_redraw()
	await snap("derrick")
	click(g.cam.screen(oil.p,1.85),2)
	check(troop.mode=="capture","right click captures neutral oil derrick")
	for i in 50: s.step()
	g.world.update(.1,0)
	g.hud.queue_redraw()
	await snap("capturing")
	check(oil.progress==50,"visible capture progress")
	for i in 50: s.step()
	g.events()
	g.world.update(.1,0)
	g.hud.queue_redraw()
	await snap("secured")
	check(oil.side==0 and g.world.nodes[oil.id].owner_id==0,"derrick ownership updates flag")
