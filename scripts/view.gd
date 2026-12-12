extends Camera3D

const MIN_ZOOM := 5.0
const MAX_ZOOM := 76.0
const DEFAULT_ZOOM := 32.0
const DEFAULT_HEADING := 0.43
const EDGE_WIDTH := 24.0
const PAN_RATE := 0.93
const ROTATION_RATE := 1.65

var focus := Vector2(22,85)
var goal := focus
var preview := false
var preview_offset := 0.34
var cinematic := true
var following := false
var response := 1.0
var bookmarks := {}
var lift := 0.0
var target_lift := 0.0
var tilt := 0.0
var tilt_target := 0.0
var heading := DEFAULT_HEADING
var yaw := heading
var zoom := DEFAULT_ZOOM
var speed := 1.0
var zoom_speed := 1.0
var edges := true
var velocity := Vector2.ZERO
var zoom_anchor := Vector2.ZERO
var anchored := false
var edge_time := 0.0
var grabbed := false
var rotating := false
var last_pointer := Vector2.ZERO

func _ready():
	projection=Camera3D.PROJECTION_ORTHOGONAL
	near=1.0
	far=160.0
	current=true
	snap()

func snap():
	end_drag()
	following=false
	lift=0
	target_lift=0
	velocity=Vector2.ZERO
	anchored=false
	edge_time=0.0
	yaw=heading
	tilt=tilt_target
	zoom=clampf(zoom,MIN_ZOOM,MAX_ZOOM)
	size=zoom
	focus=bounded(goal)
	goal=focus
	pose()

func pitch_for(span:float,offset:float) -> float:
	# Leave enough depth behind the lowest edge at strategic zoom.
	return clampf(38+span*0.33+offset,maxf(22,span*0.57),78)

func pose():
	rotation=Vector3(-deg_to_rad(pitch_for(size,tilt)),yaw,0)
	# Keep the world span at the pivot identical across lenses. A longer
	# focal length at strategic zoom limits perspective distortion.
	var distance=83.0
	if cinematic:
		var lens=lerpf(27,11,smoothstep(5,32,size))
		distance=size/(2*tan(deg_to_rad(lens*0.5)))
		projection=PROJECTION_PERSPECTIVE
		fov=lens
		near=maxf(0.25,distance-size*1.35-9)
		far=distance+size*2.15+15
	else:
		projection=PROJECTION_ORTHOGONAL
		near=1
		far=160
	position=Vector3(focus.x,lift,focus.y)+transform.basis.z*distance
	if preview:
		position+=Vector3.UP*1.4-transform.basis.x*size*preview_offset

func turn(radians:float):
	anchored=false
	heading+=radians

func incline(degrees:float):
	anchored=false
	tilt_target=pitch_for(zoom,tilt_target+degrees)-(38+zoom*0.33)

func zoom_center(steps:float):
	anchored=false
	zoom=clampf(zoom*exp(-0.15*steps*zoom_speed),MIN_ZOOM,38.0 if preview else MAX_ZOOM)

func bounded(p:Vector2) -> Vector2:
	# Leave the outermost playable cells reachable even at close zoom.
	var pad=minf(12.0,minf(size,zoom)*0.16)
	return p.clamp(Vector2.ONE*pad,Vector2.ONE*(112.0-pad))

func remember(slot:int):
	bookmarks[slot]=[goal,zoom,heading,tilt_target,target_lift,cinematic]

func recall(slot:int):
	if not bookmarks.has(slot): return false
	var saved=bookmarks[slot]
	stop_motion()
	following=false
	goal=saved[0]
	zoom=saved[1]
	heading=saved[2]
	tilt_target=saved[3]
	target_lift=saved[4]
	cinematic=saved[5]
	return true

func track(p:Vector2,height:float):
	following=true
	anchored=false
	velocity=Vector2.ZERO
	goal=bounded(p)
	target_lift=height

func center_at(p:Vector2,instant=false,height=0.0):
	following=false
	target_lift=height
	velocity=Vector2.ZERO
	anchored=false
	edge_time=0.0
	goal=bounded(p)
	if instant:
		lift=target_lift
		focus=goal
		pose()

func stop_motion():
	end_drag()
	goal=focus
	heading=yaw
	tilt_target=tilt
	zoom=size
	anchored=false
	edge_time=0.0
	velocity=Vector2.ZERO

func begin_drag(pointer:Vector2,rotate:bool):
	stop_motion()
	if not rotate:
		following=false
		# Flatten the pivot without jumping when leaving an elevated target.
		var p=ground(get_viewport().get_visible_rect().size*0.5)
		center_at(p,true)
	grabbed=true
	rotating=rotate
	last_pointer=pointer

func drag_to(pointer:Vector2):
	if not grabbed: return
	if rotating:
		turn((last_pointer.x-pointer.x)*0.006)
		incline((pointer.y-last_pointer.y)*0.15)
		yaw=heading
		tilt=tilt_target
		pose()
	else:
		# Project both points through the actual camera, including tilt and zoom.
		center_at(focus+ground(last_pointer)-ground(pointer),true)
	last_pointer=pointer

func end_drag():
	grabbed=false
	rotating=false

func zoom_at(pointer:Vector2,steps:float):
	if grabbed or is_zero_approx(steps): return
	if preview or following:
		zoom_center(steps)
		return
	zoom_anchor=pointer
	anchored=true
	goal=focus
	velocity=Vector2.ZERO
	edge_time=0
	# Opposite wheel steps cancel exactly. Keep fractional touchpad input.
	zoom=clampf(zoom*exp(-0.15*steps*zoom_speed),MIN_ZOOM,MAX_ZOOM)

func reset_view():
	following=false
	target_lift=0.0
	anchored=false
	heading=0.55 if preview else DEFAULT_HEADING
	zoom=19.0 if preview else DEFAULT_ZOOM
	tilt_target=0.0

func edge_vector(p:Vector2,extent:Vector2) -> Vector2:
	if p.x<0 or p.y<0 or p.x>extent.x or p.y>extent.y: return Vector2.ZERO
	var edge=Vector2(
		smoothstep(extent.x-EDGE_WIDTH,extent.x,p.x)-smoothstep(EDGE_WIDTH,0,p.x),
		smoothstep(extent.y-EDGE_WIDTH,extent.y,p.y)-smoothstep(EDGE_WIDTH,0,p.y))
	return edge.limit_length()

func update(dt:float,active:bool,allow_edge=true,classic=false):
	var camera_keys=not classic or Input.is_key_pressed(KEY_ALT)
	if grabbed: return
	if active and camera_keys and DisplayServer.window_is_focused():
		if Input.is_key_pressed(KEY_Q): turn(dt*ROTATION_RATE)
		if Input.is_key_pressed(KEY_E): turn(-dt*ROTATION_RATE)
	var direction=Vector2.ZERO
	var boost=1.0
	if active and not preview and DisplayServer.window_is_focused():
		if (camera_keys and Input.is_key_pressed(KEY_W)) or Input.is_key_pressed(KEY_UP): direction.y-=1
		if (camera_keys and Input.is_key_pressed(KEY_S)) or Input.is_key_pressed(KEY_DOWN): direction.y+=1
		if (camera_keys and Input.is_key_pressed(KEY_A)) or Input.is_key_pressed(KEY_LEFT): direction.x-=1
		if (camera_keys and Input.is_key_pressed(KEY_D)) or Input.is_key_pressed(KEY_RIGHT): direction.x+=1
		if Input.is_key_pressed(KEY_SHIFT): boost=1.85
		var edge=Vector2.ZERO
		if edges and allow_edge and not anchored and direction==Vector2.ZERO:
			edge=edge_vector(get_viewport().get_mouse_position(),get_viewport().get_visible_rect().size)
		edge_time=edge_time+dt if edge!=Vector2.ZERO else 0.0
		direction+=edge*smoothstep(0.035,0.16,edge_time)
	else:
		edge_time=0.0
	advance(dt,direction,boost)

func advance(dt:float,direction:Vector2,boost:float):
	var old_ground=ground(zoom_anchor) if anchored else Vector2.ZERO
	lift=lerpf(lift,target_lift,1-exp(-16*dt))
	if absf(lift-target_lift)<0.001: lift=target_lift
	tilt=lerpf(tilt,tilt_target,1-exp(-18*dt))
	if absf(tilt-tilt_target)<0.001: tilt=tilt_target
	yaw=lerp_angle(yaw,heading,1-exp(-18*dt))
	if absf(angle_difference(yaw,heading))<0.00001: yaw=heading
	size=exp(lerpf(log(size),log(zoom),1-exp(-18*dt)))
	if absf(size-zoom)<0.002: size=zoom
	pose()
	if anchored:
		# Compensate every interpolated frame, including the changing pitch.
		focus=bounded(focus+old_ground-ground(zoom_anchor))
		goal=focus
		if size==zoom: anchored=false

	# Integrate the exponential velocity curve analytically, so both braking
	# distance and acceleration are consistent across different frame rates.
	var desired=direction.limit_length()*speed*boost*PAN_RATE
	if not desired.is_zero_approx():
		following=false
		target_lift=0.0
	var rate=(32.0 if desired.is_zero_approx() else 17.0)*response
	var decay=exp(-dt*rate)
	var delta=desired*dt+(velocity-desired)*(1-decay)/rate
	velocity=desired+(velocity-desired)*decay
	if velocity.length_squared()<0.000001: velocity=Vector2.ZERO
	if not delta.is_zero_approx():
		# Equal perceived screen speed along both axes, at any yaw and zoom.
		delta.y/=sin(-rotation.x)
		goal=bounded(focus+delta.rotated(-yaw)*size)
		focus=goal
	else:
		goal=bounded(goal)
		focus=bounded(focus.lerp(goal,1-exp(-16*dt)))
		if focus.distance_squared_to(goal)<0.000001: focus=goal
	pose()

func ground(mouse:Vector2) -> Vector2:
	var o=project_ray_origin(mouse)
	var d=project_ray_normal(mouse)
	var p=o-d*o.y/d.y
	return Vector2(p.x,p.z)

func screen(p,height=0.0):
	return unproject_position(Vector3(p.x,height,p.y))
