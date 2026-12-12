extends RefCounted

const Nav=preload("navigation.gd")
const PROGRESS="user://campaign.cfg"
const Facilities=preload("facilities.gd")
var kind=0
const TOOLS=["Hill","Village","Ore","Grove","Bridge","Road","HQ","Erase"]
const WEATHER=["Regional","Clear","Rain","Mist","Snow","Sandstorm"]
const STYLES=["Balanced","Rush","Patient","Mixed"]
const CREDIT=[3000,5000,10000,1500]
const BOARD=Rect2(24,78,448,448)
var unlocked=0
var count=2
var allies=false
var style=0
var money=0
var income=false
var slot=1
var brush=0
var draft={}
var message=""
var undo=[]
var preview
var test=false

func setup(test_mode):
	test=test_mode
	var cfg=ConfigFile.new()
	if not test and cfg.load(PROGRESS)==OK: unlocked=clampi(cfg.get_value("campaign","completed",0),0,3)

func complete(index):
	if index<0 or index<unlocked: return
	unlocked=index+1
	if not test:
		var cfg=ConfigFile.new()
		cfg.set_value("campaign","completed",unlocked)
		if cfg.save(PROGRESS)!=OK: push_warning("Could not save campaign progress")

func settings():
	return {"count":count,"allies":allies and count>2,"cash":CREDIT[money],"income":income,"style":style}

func reset(index):
	draft={"map":index,"weather":0,"bend":0,"lane":23,"bridges":[20,56,92],"ore":[[12,72],[33,100],[41,56],[17,21]],"hills":[],"sites":[],"trees":[],"facilities":[],"home":[22,85]}
	undo.clear()
	message="Edit either bank. Objects are mirrored."
	rebuild()

func rebuild():
	preview=Nav.new(draft,true)

func paint(p):
	p=p.round().clamp(Vector2(5,5),Vector2(107,107))
	var original=p
	if p.x>56: p=Vector2(112,112)-p
	if undo.size()>=48: undo.pop_front()
	undo.append(draft.duplicate(true))
	message=""
	var point=[int(p.x),int(p.y)]
	match brush:
		0,1,2,3:
			var group=["hills","sites","ore","trees"][brush]
			if p.x>45 or draft[group].size()>=32:
				message="Stay west or east of the river reserve. Limit 32 pairs."
				return
			if brush<2: point.append(4)
			draft[group].append(point)
		8:
			if p.x>44 or draft.facilities.size()>=16:
				message="Use the banks. Limit 16 pairs."
				return
			point.append(kind)
			draft.facilities.append(point)
		4:
			for z in draft.bridges:
				if abs(z-original.y)<10: return
			draft.bridges.append(int(original.y))
			draft.bridges.sort()
		5: draft.lane=clampi(int(p.x),10,40)
		6:
			if p.x>=11 and p.x<=41 and p.y>=11 and p.y<=101: draft.home=point
			else: message="Keep HQ at least 11 tiles from the edge and 15 from midstream."
		7:
			if p.x>45:
				for z in draft.bridges:
					if abs(z-original.y)<5 and draft.bridges.size()>1:
						draft.bridges.erase(z)
						break
			else:
				for group in ["hills","sites","ore","trees","facilities"]:
					draft[group]=draft[group].filter(func(v):return p.distance_to(Vector2(v[0],v[1]))>5)
	rebuild()

func region(maps):
	var data=maps[draft.map].duplicate(true)
	for key in ["bend","lane","bridges","ore","hills","sites","trees","facilities"]: data[key]=draft[key]
	data.name="Workshop "+str(slot)
	data.forecast=WEATHER[draft.weather]
	return data

func starts():
	var p=Vector2(draft.home[0],draft.home[1])
	return [p,Vector2(112,112)-p]

func valid(d):
	if not d is Dictionary: return false
	if not d.has("facilities"): d.facilities=[]
	if d.size()!=11 or not d.facilities is Array or d.facilities.size()>16: return false
	for item in d.facilities:
		if not item is Array or item.size()!=3: return false
		for n in item:
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or n!=int(n): return false
		if item[0]<5 or item[0]>44 or item[1]<5 or item[1]>107 or item[2]<0 or item[2]>=Facilities.TYPES.size(): return false
	for key in ["map","weather","bend","lane"]:
		if typeof(d.get(key)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(d[key]): return false
		d[key]=int(d[key])
	if d.map<0 or d.map>=8 or d.weather<0 or d.weather>=WEATHER.size() or abs(d.bend)>6 or d.lane<10 or d.lane>40: return false
	for key in ["bridges","ore","trees","hills","sites","home"]:
		if not d.get(key) is Array or d[key].size()>32: return false
		for v in d[key]:
			if key in ["bridges","home"]:
				if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or v<5 or v>107 or v!=int(v): return false
			else:
				if not v is Array or v.size()!=(3 if key in ["hills","sites"] else 2): return false
				for n in v:
					if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or n<4 or n>107: return false
				if v[0]>45 or (v.size()==3 and v[2]!=4): return false
	if d.home.size()!=2 or d.home[0]<11 or d.home[0]>41 or d.home[1]<11 or d.home[1]>101: return false
	for i in d.bridges.size(): d.bridges[i]=int(d.bridges[i])
	d.bridges.sort()
	for i in range(1,d.bridges.size()):
		if d.bridges[i]-d.bridges[i-1]<10: return false
	return not d.bridges.is_empty() and not d.ore.is_empty()

func validate():
	if not valid(draft): return "Check ore, bridges and map limits."
	var nav=Nav.new(draft)
	var bases=starts()
	for h in nav.hills:
		for p in bases:
			if p.distance_to(Vector2(h.x,h.z))<h.y+5: return "Move obstacles farther from HQ."
	for p in bases: nav.occupy(p,3,true)
	var placed=[]
	for item in draft.facilities:
		var pos=Vector2(item[0],item[1])
		for p in [pos,Vector2(112,112)-pos]:
			if nav.near_river(p,3) or nav.road(p) or bases.any(func(b):return p.distance_to(b)<11): return "Move facility away from HQ, road or river."
			if placed.any(func(q):return p.distance_to(q)<6): return "Separate the facilities."
			for h in nav.hills:
				if p.distance_to(Vector2(h.x,h.z))<h.y+3: return "Facility overlaps terrain."
			for seam in nav.seams:
				if p.distance_to(seam.p)<5: return "Facility overlaps ore."
			placed.append(p)
			nav.occupy(p,2,true)
	var origin=nav.nearest(bases[0],bases[0])
	var targets=[nav.nearest(bases[1],bases[1])]
	for seam in nav.seams: targets.append(seam.p)
	for p in placed: targets.append(nav.nearest(p,p))
	for goal in targets:
		var path=nav.path(origin,goal)
		if not nav.passable(goal) or (origin!=goal and (path.is_empty() or path[-1]!=goal)): return "HQ or ore blocked. Erase nearby obstacles."
	return ""

func filename(): return "user://"+("test-" if test else "")+"workshop-"+str(slot)+".json"

func save_map():
	message=validate()
	if message: return
	var file=FileAccess.open(filename(),FileAccess.WRITE)
	if not file:
		message="Cannot write map."
		return
	file.store_string(JSON.stringify(draft,"  "))
	file.close()
	message="Saved "+filename().get_file()+" • share this JSON file."

func load_map():
	if not FileAccess.file_exists(filename()):
		message="Empty slot."
		return
	var file=FileAccess.open(filename(),FileAccess.READ)
	if file and file.get_length()<65536:
		var data=JSON.parse_string(file.get_as_text())
		if valid(data):
			undo.append(draft)
			draft=data
			rebuild()
			message="Loaded "+filename().get_file()
			return
	message="Slot empty or invalid map."
