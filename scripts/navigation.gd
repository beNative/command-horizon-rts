extends RefCounted

const SIZE = 112
var grid := AStarGrid2D.new()
var hills := []
var bridges := []
var seams := []
var revision := 0
var lane := 23.0
var road_start := 11.5
var bend := 0.0
var rock_count := 0
var lots=[]
var course := PackedFloat32Array()

func _init(data,preview=false):
	bridges = data.bridges.duplicate()
	lane=data.lane
	if not data.sites.is_empty(): road_start=lane
	bend=data.bend
	# Keep bridge decks straight and rotate the course 180° for the rival bank.
	for z in SIZE+1:
		var distance=112.0
		for b in bridges: distance=minf(distance,absf(z-b))
		var t=(z-56)*PI/47.0
		course.append(56+bend*(sin(t)+0.29*sin(3*t))*smoothstep(4,17,distance))
	for p in data.hills:
		hills.append(Vector3(p[0],p[2],p[1]))
		hills.append(Vector3(SIZE-p[0],p[2],SIZE-p[1]))
	rock_count=hills.size()
	for p in data.sites:
		hills.append(Vector3(p[0],p[2],p[1]))
		hills.append(Vector3(SIZE-p[0],p[2],SIZE-p[1]))
	for i in hills.size():
		if i>=rock_count or (data.get("theme","") in ["oasis","copper"] and cliff_site(i)): lots.append(i)
	for p in data.ore:
		for v in [Vector2(p[0],p[1]),Vector2(SIZE-p[0],SIZE-p[1])]:
			seams.append({"p":v,"ore":11500})
	if preview: return
	grid.region = Rect2i(1,1,111,111)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for x in range(1,SIZE):
		for z in range(1,SIZE):
			var p = Vector2(x,z)
			if terrain_blocked(p):
				grid.set_point_solid(Vector2i(p))
			elif road(p):
				grid.set_point_weight_scale(Vector2i(p),0.84)

func river_x(z:float) -> float:
	var row=clampf(z,0,SIZE)
	var i=floori(row)
	return lerpf(course[i],course[mini(i+1,SIZE)],row-i)

func near_river(p:Vector2,r:float) -> bool:
	if bend==0: return absf(p.x-56)<r+4
	for row in range(floori(p.y-r),ceili(p.y+r)+1):
		if absf(p.x-river_x(row))<r+4: return true
	return false

func cliff_site(i):
	return i in [8,9,14,15]

func collapse(b):
	if not b in bridges or bridges.size()<2: return
	bridges.erase(b)
	for z in range(int(b)-3,int(b)+4):
		for x in range(53,60): grid.set_point_solid(Vector2i(x,z),true)
	revision+=1

func road(p:Vector2):
	for b in bridges:
		if abs(p.y-b)<2.8 and p.x>road_start and p.x<SIZE-road_start: return true
	return abs(p.x-lane)<2.5 or abs(p.x-(SIZE-lane))<2.5

func terrain_blocked(p:Vector2):
	if absf(p.x-river_x(p.y))<=3.5:
		for b in bridges:
			if abs(b-p.y)<=3: return false
		return true
	for h in hills:
		if p.distance_squared_to(Vector2(h.x,h.z)) < (h.y+0.45)*(h.y+0.45): return true
	return false

func occupy(p:Vector2,r:float,on:bool):
	revision+=1
	var radius = ceili(r)
	for x in range(-radius,radius+1):
		for z in range(-radius,radius+1):
			var point = p+Vector2(x,z)
			if Vector2(x,z).length()<=r+0.45 and grid.is_in_boundsv(Vector2i(point)):
				grid.set_point_solid(Vector2i(point),on or terrain_blocked(point))

func passable(p:Vector2):
	var c=Vector2i(p.round())
	return grid.is_in_boundsv(c) and not grid.is_point_solid(c)

func available(p:Vector2,reserved,preview):
	if reserved!=null and reserved.has(Vector2i(p)): return false
	if not grid.is_in_boundsv(Vector2i(p)): return false
	if preview!=null and not preview.seen(0,p): return not terrain_blocked(p)
	return not grid.is_point_solid(Vector2i(p))

func nearest(p:Vector2,from:Vector2,reserved=null,preview=null):
	p=p.clamp(Vector2.ONE,Vector2.ONE*111).round()
	if available(p,reserved,preview): return p
	for r in range(1,40 if reserved!=null else 13):
		var best = Vector2.ZERO
		var distance = INF
		for i in range(-r,r+1):
			for offset in [Vector2(i,r),Vector2(i,-r),Vector2(r,i),Vector2(-r,i)]:
				var v=p+offset
				if v.distance_squared_to(from)<distance and available(v,reserved,preview):
					distance=v.distance_squared_to(from)
					best=v
		if best!=Vector2.ZERO: return best
	return Vector2(23,80)

func path(p:Vector2,dest:Vector2):
	var a=nearest(p,p)
	var b=nearest(dest,p)
	var nodes=grid.get_point_path(Vector2i(a),Vector2i(b),true)
	if nodes.size()>1 and passable(p): nodes.remove_at(0)
	return nodes

# Preserve bends around obstacles and the pathfinder's choice of road.
# Remove intermediate cell centers on straight segments.
func route(p:Vector2,dest:Vector2):
	var nodes=path(p,dest)
	var result=PackedVector2Array()
	for i in nodes.size():
		if i>0 and i+1<nodes.size() and nodes[i]-nodes[i-1]==nodes[i+1]-nodes[i]: continue
		result.append(nodes[i])
	if passable(dest) and not result.is_empty() and result[-1]==dest.round():
		result[-1]=dest
	return result
