extends SceneTree
const View=preload("../scripts/view.gd")
var failures=0
var cam=View.new()

func check(ok:bool,what:String):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failures+=1

func _init():
	call_deferred("exercise")

func reset_camera(angle=0.43,span=32.0):
	cam.goal=Vector2(56,56)
	cam.heading=angle
	cam.zoom=span
	cam.snap()

func exercise():
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.add_child(cam)
	await process_frame
	var pointer=Vector2(1140,322)
	var max_error=0.0
	for angle in [0.0,0.43,1.9,-2.8]:
		reset_camera(angle)
		var pin=cam.ground(pointer)
		for step in [2.0,0.25,4.0,-0.5,-5.75]:
			cam.zoom_at(pointer,step)
			for i in 32:
				cam.advance(1.0/60,Vector2.ZERO,1)
				max_error=maxf(max_error,pointer.distance_to(cam.screen(pin)))
	check(max_error<0.08,"cursor anchor through pitch, wheel reversals and rotations (max %.4f px)"%max_error)
	check(is_equal_approx(cam.zoom,32.0),"reciprocal zoom including fractional wheel input")
	cam.zoom_at(pointer,500)
	check(cam.zoom==cam.MIN_ZOOM,"close limit")
	cam.zoom_at(pointer,-500)
	check(cam.zoom==cam.MAX_ZOOM,"wide limit")
	cam.reset_view()
	cam.advance(1,Vector2.ZERO,1)
	check(is_equal_approx(cam.size,32.0) and is_equal_approx(cam.yaw,cam.DEFAULT_HEADING),"reset zoom and yaw")
	var extent=Vector2(1600,900)
	check(cam.edge_vector(Vector2(50,90),extent).is_zero_approx(),"no movement away from edges")
	var slow=cam.edge_vector(Vector2(16,410),extent).x
	var fast=cam.edge_vector(Vector2(1,410),extent).x
	check(fast<slow and slow<0 and fast< -0.98,"edge speed ramps")
	check(is_equal_approx(cam.edge_vector(Vector2.ZERO,extent).length(),1.0),"corner speed limited")
	check(cam.projection==Camera3D.PROJECTION_PERSPECTIVE,"perspective default")
	var strategic_fov=cam.fov
	reset_camera(0.7,6)
	check(cam.fov>strategic_fov and cam.screen(cam.focus).distance_to(extent*0.5)<0.1,"wider angle at close zoom preserves the pivot")
	cam.track(Vector2(49,50),3.8)
	cam.zoom_at(pointer,1)
	cam.advance(1,Vector2.ZERO,1)
	check(cam.screen(Vector2(49,50),3.8).distance_to(extent*0.5)<0.1,"zoom holds tracked aircraft in frame")
	cam.advance(0.05,Vector2.LEFT,1)
	check(not cam.following,"panning releases tracking")
	# Orthographic projection keeps a constant pixel scale away from center.
	cam.cinematic=false
	var lengths=[]
	for rate in [15,30,60,144]:
		reset_camera(0.8,24)
		var start=cam.screen(cam.focus)
		for i in rate: cam.advance(1.0/rate,Vector2.RIGHT,1.0)
		for i in rate: cam.advance(1.0/rate,Vector2.ZERO,1.0)
		lengths.append(start.distance_to(cam.screen(Vector2(56,56))))
	check(lengths.max()-lengths.min()<0.1,"consistent travel at 15 through 144 FPS")
	reset_camera(-1.6,14)
	for i in 60: cam.advance(1.0/60,Vector2.UP,1)
	for i in 60: cam.advance(1.0/60,Vector2.ZERO,1)
	var delta=cam.screen(Vector2(56,56))-extent*0.5
	check(absf(delta.x)<0.1 and absf(delta.y-lengths[0])<0.1,"equal vertical and horizontal screen speeds at different zoom and yaw")
	check(cam.projection==Camera3D.PROJECTION_ORTHOGONAL,"classic lens")
	cam.cinematic=true
	cam.pose()
	var pin=cam.ground(pointer)
	cam.begin_drag(pointer,false)
	var end=Vector2(813,543)
	cam.drag_to(end)
	check(cam.screen(pin).distance_to(end)<0.1,"middle drag follows cursor")
	cam.end_drag()
	var pos=cam.focus
	var yaw=cam.yaw
	cam.begin_drag(end,true)
	cam.drag_to(pointer)
	cam.end_drag()
	check(cam.focus==pos and cam.yaw!=yaw,"rotation keeps center")
	cam.incline(-900)
	check(is_equal_approx(cam.pitch_for(cam.zoom,cam.tilt_target),22),"minimum pitch")
	cam.incline(900)
	check(is_equal_approx(cam.pitch_for(cam.zoom,cam.tilt_target),78),"maximum pitch")
	cam.snap()
	var start=cam.screen(pin)
	for i in 12:
		cam.turn(PI/6)
		cam.update(1,false)
	check(cam.screen(pin).distance_to(start)<0.05,"full orbit returns to same screen position")
	cam.center_at(Vector2(-500,800),true)
	check(cam.focus.x>0 and cam.focus.y<112,"map limits")
	quit(failures)
