extends RefCounted

const SHAPES=["Box","Line","Column","Wedge"]

# Local x runs along the front. Local y measures depth behind it.
static func offsets(n:int,shape:String,spacing:float):
	var width=ceili(sqrt(n))
	match shape:
		"Line": width=mini(n,16)
		"Column": width=ceili(n/16.0)
		"Wedge": width=mini(n,15)
	var slots=PackedVector2Array()
	var center=Vector2.ZERO
	var rank_start=0
	var depth=0
	for i in n:
		var col=i%width
		var row=floori(float(i)/width)
		var count=mini(width,n-row*width)
		var offset=Vector2(col-(count-1)*0.5,row)
		if shape=="Wedge" and n<=15:
			var rank=ceili(col*0.5)
			offset=Vector2(rank*(1 if col%2 else -1),rank)
		elif shape=="Wedge":
			# Fill successive ranks so even a full army fits the map.
			var rank_size=mini(mini(2*depth+1,15),n-rank_start)
			offset=Vector2(i-rank_start-(rank_size-1)*0.5,depth)
			if i+1==rank_start+rank_size:
				rank_start=i+1
				depth+=1
		center+=offset
		slots.append(offset)
	for i in n: slots[i]=(slots[i]-center/n)*spacing
	return slots

static func start(e,append:bool):
	if append and e.mode in ["move","advance"]:
		return e.goal if e.waypoints.is_empty() else e.waypoints.back().goal
	return e.p

static func layout(units:Array,p:Vector2,shape,append:bool):
	var center=Vector2.ZERO
	var spacing=1.35
	for e in units:
		center+=start(e,append)
		spacing=maxf(spacing,e.r*2.52)
	center/=units.size()
	var forward=center.direction_to(p)
	if forward.is_zero_approx(): forward=Vector2.UP
	var lateral=Vector2(-forward.y,forward.x)
	var locked=shape is Dictionary
	var slots=PackedVector2Array() if locked else offsets(units.size(),shape,spacing)
	if locked:
		for e in units: slots.append(shape[e.id])
	var lo=Vector2.ZERO
	var hi=Vector2.ZERO
	for i in slots.size():
		var v=slots[i]
		if not locked: slots[i]=lateral*v.x-forward*v.y
		lo=lo.min(slots[i])
		hi=hi.max(slots[i])
	# Shift the entire group inward at the map edge.
	var pivot=p.clamp(Vector2.ONE-lo,Vector2.ONE*111-hi)
	for i in slots.size(): slots[i]+=pivot
	return {"locked":locked,"slots":slots,"center":center,"pivot":pivot,"forward":forward,"gap":spacing*0.91}

# Match relative positions rather than selection order. Reserve legal cells
# once for the group so blocked slots don't all collapse onto one point.
static func assign(nav,units:Array,plan,append:bool,preview=null):
	var remaining=units.duplicate()
	# The preview only needs positions. Matching individuals affects the
	# set of slots only when mixing ground units and aircraft.
	var match_units=not plan.locked and (preview==null or units.any(func(e):return e.air)!=units.all(func(e):return e.air))
	var reserved={}
	var goals={}
	var blocked=[]
	for slot in plan.slots:
		var best=0
		var cost=INF
		for i in (remaining.size() if match_units else 0):
			var origin=start(remaining[i],append)
			var d=(origin-plan.center).distance_squared_to(slot-plan.pivot)
			if d<cost:
				best=i
				cost=d
		var e=remaining.pop_at(best)
		if e.air:
			goals[e.id]=slot
		elif nav.passable(slot) or (preview!=null and not preview.seen(0,slot) and not nav.terrain_blocked(slot.round())):
			goals[e.id]=slot
		else:
			blocked.append([e.id,slot])
	if not blocked.is_empty():
		for p in goals.values(): reserve(reserved,p,plan.gap)
	for pair in blocked:
		var goal=nav.nearest(pair[1],pair[1],reserved,preview)
		goals[pair[0]]=goal
		reserve(reserved,goal,plan.gap)
	return goals

static func reserve(reserved,p,gap):
	var c=Vector2i(p.round())
	for x in range(-2,3):
		for z in range(-2,3):
			var key=c+Vector2i(x,z)
			if Vector2(key).distance_squared_to(p)<gap*gap: reserved[key]=true
