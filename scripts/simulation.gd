extends RefCounted

const Formation = preload("formation.gd")
const Navigation = preload("navigation.gd")
const Commander = preload("commander.gd")
const Economy = preload("economy.gd")
const Combat = preload("combat.gd")
const Facilities=preload("facilities.gd")
const HQ = [Vector2(22,85),Vector2(90,27)]
const BUILD = ["plant","camp","supply","factory","turret","lab","radar","strip","core"]
const RATE = 10
var db = read("res://resources/catalog.json")
var rules = read("res://resources/balance.json")
var maps = read("res://maps/basins.json")
var nav
var economy=Economy.new()
var combat=Combat.new()
var bots = {}
var teams = []
var entities = {}
var shots = []
var ruins = {}
var events = []
var fog = []
var explored = []
var sight_stamps = {}
var sight_revision := 0
var bins = {}
var tick := 0
var next_id := 1
var winner := -1
var starts=HQ.duplicate()
var options={}
var mission=-1
var fallen={}
var scars=[]
var bridge_hits={}
var colors=[]
var powers={}
const MISSIONS=[
	["First light",3,"The port is cut off. Deliver 3000 credits of ore to fund a relief convoy. A scouting party will join you. Labs are offline."],
	["Whiteout",2,"The convoy is crossing the pass. Hold HQ for 180 seconds while it clears the ridge. Field labs are now available."],
	["Break the blockade",7,"The convoy reached the coast. Destroy the hostile HQ to reopen the port. The Tech nexus and airfield are available."]
]
var theater := 0
var difficulty := 1
var dirty := true
var rng=RandomNumberGenerator.new()

func read(file):
	return JSON.parse_string(FileAccess.get_file_as_string(file))

func _init(f=0,enemy=1,map=0,level=1,duel=false,seed_value=1729,settings={}):
	rng.seed=seed_value
	theater=map
	difficulty=level
	options=settings.duplicate(true)
	mission=options.get("mission",-1)
	var count=options.get("count",2)
	if options.has("region"):
		maps[map]=options.region
		starts=options.starts
	elif count>2:
		var arena=maps[map].duplicate(true)
		arena.name="Frontier "+str(count)
		arena.hills=[[39,28,4],[33,56,4],[40,84,4]]
		arena.sites=[[8,56,3]]
		arena.bridges=[15,42,70,97]
		arena.ore=[[28,13],[27,39],[27,73],[28,99],[46,56]]
		arena.bend=0
		arena.lane=23
		maps[map]=arena
		starts=[]
		for row in [[91,21],[94,18,56],[96,16,69,43]][int(count/2)-2]:
			starts.append(Vector2(15,row))
			starts.append(Vector2(97,112-row))
		rules.max_units=mini(125,360/count)
	nav=Navigation.new(maps[map])
	for side in count:
		teams.append({"f":([f,enemy][side] if side<2 else (f+side)%3),"cash":int(options.get("cash",rules.starting_credits)),"earned":0,"kills":0,"tech":{},"receipts":[]})
		fog.append(Image.create(113,113,false,Image.FORMAT_R8))
		explored.append(Image.create(113,113,false,Image.FORMAT_R8))
		var style=rules.factions[teams[side].f].duplicate()
		if side>=2: style.color=["30e2bc","d956c5","b1db56","f29b55","9b91ff","ff7084"][side-2]
		colors.append(style)
		var p=starts[side]
		var signum=1-2*(side%2)
		add("hq",side,p)
		add("rig",side,p+Vector2(-5,-2)*signum)
		add("scout",side,p+Vector2(4,-5)*signum)
		add("tank",side,p+Vector2(7,-2)*signum)
		for n in 3: add("troop",side,p+Vector2(n+3,-8)*signum)
		if options.has("region"):
			for u in entities.values():
				if u.side==side and not u.base:
					u.p=nav.nearest(u.p,p)
					u.prev=u.p
		if side!=0 or duel: bots[side]=Commander.new(side,level)
	Facilities.place(self)
	refresh()
	vision()

func faction(side): return Facilities.NEUTRAL if side<0 else colors[side]

func allied(a,b):
	return a==b or (a>=0 and b>=0 and options.get("allies",false) and a%2==b%2)

func enemy_base(side):
	var best=-1
	var distance=INF
	for i in teams.size():
		if allied(i,side) or fallen.has(i): continue
		var d=starts[side].distance_squared_to(starts[i])
		if d<distance:
			distance=d
			best=i
	return best

func objective():
	if mission==1: return "Hold for %d s"%maxi(0,180-tick/RATE)
	if mission==0 or options.get("income",false): return "Deliver %d / %d"%[teams[0].earned,3000 if mission==0 else 10000]
	return "Destroy hostile HQs" if teams.size()>2 else "Destroy the hostile HQ"

const SKILLS=["Grid pulse","Maintenance","Trade convoy"]
const SKILL_INFO=["Boost grid output by 25 for 30 seconds","Restore 180 HP to each completed building","Receive 400 credits"]
func activate(side):
	if tick<powers.get(side,-1) or fallen.has(side): return false
	powers[side]=tick+120*RATE
	match teams[side].f:
		0: dirty=true
		1:
			for u in entities.values():
				if u.side==side and u.base and not u.build: u.hp=minf(u.maxhp,u.hp+180)
		2: teams[side].cash+=400
	return true

func scenario_tick():
	if winner>=0: return
	if mission==1 and tick>=180*RATE: winner=0
	if mission==0 or options.get("income",false):
		for i in teams.size():
			if mission==0 and i: continue
			if not fallen.has(i) and teams[i].earned>=(3000 if mission==0 else 10000):
				winner=0 if allied(i,0) else i
				return
	if mission>=0 and tick==[350,600,800][mission] and (mission==0 or not fallen.has(1)):
		var side=0 if mission==0 else 1
		for i in 4:
			var u=add("scout" if mission!=1 else "tank",side,nav.nearest(starts[side]+Vector2(i*2-3,6),starts[side]))
			if side: order([u.id],"advance",starts[0])
		event("reinforce",starts[0],0,side)

func price(k,side):
	var base=roundi(db[k].get("cost",0)*faction(side).price/5.0)*5
	return roundi(base*.9) if k in db.factory.make and teams[side].has.has("refinery") else base
func duration(k,side):
	var d=db[k]
	var ticks=d.get("time",0)*RATE*faction(side).time
	if d.has("power") and teams[side].tech.has("prefab"): ticks*=.8
	if k in db.factory.make and teams[side].tech.has("forge"): ticks*=.85
	if not d.has("power") and not d.has("tech") and teams[side].tech.has("automation"):
		ticks*=0.8
	return maxi(1,roundi(ticks))

func capacity(side):
	var t=teams[side]
	return int(rules.cargo)+(10 if t.f==2 else 0)+(35 if t.tech.has("reclaim") else 0)+(50 if t.tech.has("freight") else 0)

func grid_output(k,side):
	return db[k].power+(10 if k=="plant" and teams[side].tech.has("solar") else 0)+(8 if k=="plant" and teams[side].tech.has("grid") else 0)

func alt(e): return 3.8 if e.air else (1.85 if e.base else 0.8)

func add(k,side,p,building=false):
	var d=db[k]
	var base=d.has("power")
	var hp=roundi(d.hp*faction(side).health)
	var e={"id":next_id,"side":side,"k":k,"p":p,"prev":p,"r":d.r,"hp":hp*(0.2 if building else 1.0),"maxhp":hp,
	"base":base,"air":d.get("class","")=="air","build":duration(k,side) if building else 0,"duration":duration(k,side),
	"queue":[],"work":0,"repair":false,"rally":Vector2.ZERO,"cargo":0,"wait":0,"seam":-1,
	"mode":"mine" if k=="rig" else "idle","goal":p,"origin":p,"target":0,"lock":0,"kills":0,
	"cool":0,"fired":-500,"hurt":-500,"facing":Vector2(1,-1).normalized()*(1-2*(side%2)),
	"waypoints":[],"pace":0.0,"cruise":0.0,"arrival":Vector2.ZERO,
	"path":PackedVector2Array(),"rev":-1,"dest":Vector2.ZERO,"step":0}
	entities[next_id]=e
	next_id+=1
	if base: nav.occupy(p,e.r,true)
	dirty=true
	return e

func deploy(b,k):
	var goal=b.rally if b.rally!=Vector2.ZERO else b.p+Vector2(6,-6)*(1-2*(b.side%2))
	var exit_dir=Vector2(0,1-2*(b.side%2)) if b.k=="factory" else b.p.direction_to(goal)
	var p=nav.nearest(b.p+exit_dir*(b.r+1.6),goal)
	var e=add(k,b.side,p)
	if b.k=="factory":
		b.door_tick=tick
		e.exit_tick=tick
		e.exit_point=b.p+exit_dir*2.15
		e.facing=exit_dir
	teams[e.side].pop+=1
	if k!="rig": order([e.id],"advance",goal)
	event("unit",p,b.side,k)

func remove(e):
	entities.erase(e.id)
	if e.base: nav.occupy(e.p,e.r,false)
	if e.k=="hq":
		fallen[e.side]=true
		if e.side==0: winner=maxi(1,enemy_base(0))
		elif enemy_base(0)<0 and mission not in [0,1]: winner=0
		if teams.size()>2 or mission in [0,1]:
			for u in entities.values():
				if u.side==e.side:
					if u.has("facility"):
						u.side=-1
						u.repair=false
						continue
					entities.erase(u.id)
					if u.base: nav.occupy(u.p,u.r,false)
	event("death",e.p,e.side,e.k)
	dirty=true

func event(kind,p,side,data):
	# Collapsed scenery keeps the original impassable footprint.
	if kind=="impact" and data>0:
		if absf(p.x-nav.river_x(p.y))>4 and scars.size()<160 and not scars.any(func(q):return p.distance_squared_to(q)<2):
			scars.append(p)
		for b in nav.bridges:
			if abs(p.x-56)>4 or abs(p.y-b)>3 or nav.bridges.size()<2: continue
			bridge_hits[b]=bridge_hits.get(b,0)+1
			if bridge_hits[b]>=4:
				nav.collapse(b)
				for u in entities.values():
					if not u.air and abs(u.p.x-56)<4 and abs(u.p.y-b)<4:
						u.p=nav.nearest(u.p,u.p)
						u.prev=u.p
				events.append(["collapse",Vector2(56,b),side,b])
			break
		for i in nav.lots:
			if ruins.has(i): continue
			var h=nav.hills[i]
			if p.distance_to(Vector2(h.x,h.z))<=h.y+data:
				ruins[i]=true
	events.append([kind,p,side,data])

func refresh():
	economy.power(self)
	dirty=false

func requirement(k,side):
	var d=db[k]
	var t=teams[side]
	if side==0 and mission>=0 and ((mission==0 and k=="lab") or (mission<2 and k in ["core","strip"])): return "Campaign locked"
	if d.has("only") and t.f!=d.only: return "Faction exclusive"
	if d.has("need") and not t.has.has(d.need): return "Requires "+db[d.need].name
	if d.has("tech"):
		if t.tech.has(k): return "Researched"
		if d.has("requires_tech") and not t.tech.has(d.requires_tech):
			return "Requires "+db[d.requires_tech].name
		if t.pending.has(k): return "Research in progress"
	if price(k,side)>t.cash: return "Insufficient credits"
	return ""

func site(k,side,p,relocate=0):
	if not relocate:
		var reason=requirement(k,side)
		if reason!="": return reason
	var r=db[k].r
	if nav.near_river(p,r) or p.x<r+1 or p.y<r+1 or p.x>111-r or p.y>111-r: return "Outside buildable terrain"
	if not seen(side,p): return "Requires line of sight"
	for h in nav.hills:
		if p.distance_to(Vector2(h.x,h.z))<h.y+r+0.9: return "Terrain occupied"
	var linked=false
	for seam in nav.seams:
		var dist=p.distance_to(seam.p)
		if dist<r+2.6: return "Ore seam"
		if k=="supply" and dist<12: linked=true
	for b in entities.values():
		if b.id==relocate or b.air: continue
		var dist=p.distance_to(b.p)
		if dist<r+b.r+(1.45 if b.base else 0.2): return "Occupied"
		if b.base and not b.has("facility") and b.side==side and not b.build and dist<19: linked=true
	return "" if linked else "Build closer to a base"

func build(k,side,p,relocate=0):
	p=p.round()
	if not k in BUILD or site(k,side,p,relocate)!="": return {}
	if relocate:
		var e=entities[relocate]
		if teams[side].f!=2 or e.side!=side or e.k!="supply" or k!=e.k or e.build: return {}
		nav.occupy(e.p,e.r,false)
		e.p=p
		e.prev=p
		nav.occupy(p,e.r,true)
		return e
	teams[side].cash-=price(k,side)
	return add(k,side,p,true)

func enqueue(b,k):
	if b.build or not k in db[b.k].get("make",[]) or b.queue.size()>=6 or requirement(k,b.side)!="": return false
	if not b.has("paid"): b.paid=b.queue.map(func(item):return price(item,b.side))
	b.paid.append(price(k,b.side))
	teams[b.side].cash-=b.paid.back()
	b.queue.append(k)
	teams[b.side].pending[k]=true
	return true

func cancel(b,index=-1):
	if index==-1: index=b.queue.size()-1
	if index<0 or index>=b.queue.size(): return
	var key=b.queue.pop_at(index)
	teams[b.side].cash+=b.paid.pop_at(index) if b.has("paid") else price(key,b.side)
	if index==0: b.work=0
	refresh()

func sell(b):
	if b.k=="hq" or b.has("facility") or not b.base: return
	while b.queue.size(): cancel(b)
	teams[b.side].cash+=int(price(b.k,b.side)*(.8 if b.build else (.75 if teams[b.side].tech.has("salvage") else .5)))
	remove(b)

func begin_leg(e,leg):
	e.mode=leg.mode
	e.goal=leg.goal
	e.origin=e.p
	e.target=leg.target
	e.lock=0
	e.rev=-1
	e.path=PackedVector2Array()
	e.step=0
	e.cruise=leg.cruise
	e.arrival=leg.arrival
	if e.k=="rig" and e.mode=="mine": e.seam=leg.target-1

func order(ids,mode,p,target=0,shape="",append=false):
	var units=[]
	for id in ids:
		var e=entities.get(id,{})
		if e.is_empty(): continue
		if e.base:
			if db[e.k].has("make"): e.rally=p
		else: units.append(e)
	if units.is_empty(): return
	append=append and mode in ["move","advance"]
	var goals={}
	var cruise=0.0
	var arrival=Vector2.ZERO
	if (shape is Dictionary or shape in Formation.SHAPES) and mode in ["move","advance","guard","patrol"]:
		var plan=Formation.layout(units,p,shape,append)
		goals=Formation.assign(nav,units,plan,append)
		if units.size()>1:
			arrival=plan.forward
			cruise=INF
			for member in units: cruise=minf(cruise,db[member.k].speed)
	var width=ceili(sqrt(units.size()))
	for i in units.size():
		var e=units[i]
		var goal=goals.get(e.id)
		if mode=="force": goal=p
		if goal==null:
			var offset=Vector2(i%width-(width-1)*0.5,floori(i/float(width))-(ceili(units.size()/float(width))-1)*0.5)*2.1
			goal=(p+offset).clamp(Vector2.ONE,Vector2.ONE*111)
			if not e.air: goal=nav.nearest(goal,e.p)
		var leg={"mode":mode,"goal":goal,"target":target,"cruise":cruise,"arrival":arrival}
		if append and e.mode in ["move","advance"]:
			e.waypoints.append(leg)
		else:
			e.waypoints.clear()
			begin_leg(e,leg)

func bucket(p): return Vector2i(p/8)
func partition():
	bins.clear()
	for e in entities.values():
		var key=bucket(e.p)
		if not bins.has(key): bins[key]=[]
		bins[key].append(e)

func near(p,r):
	var a=bucket(p-Vector2.ONE*r)
	var b=bucket(p+Vector2.ONE*r)
	var list=[]
	for x in range(a.x,b.x+1):
		for z in range(a.y,b.y+1):
			var cell=bins.get(Vector2i(x,z))
			if cell: list.append_array(cell)
	return list

func walk(e,p):
	var next=p
	if not e.air:
		if e.rev!=nav.revision or p.distance_squared_to(e.dest)>2.0:
			e.path=nav.route(e.p,p)
			e.rev=nav.revision
			e.step=0
			e.dest=p
		while e.step<e.path.size() and e.p.distance_to(e.path[e.step])<0.24: e.step+=1
		if e.step>=e.path.size(): return true
		next=e.path[e.step]
	var top=db[e.k].speed
	if e.cruise>0: top=minf(top,e.cruise)
	var speed=top*faction(e.side).speed/RATE
	if teams[e.side].tech.has("drive"): speed*=1.25
	if not e.air and nav.road(e.p): speed*=1.22
	# Heavy chassis take longer to accelerate and slow down on sharp turns.
	var heading=e.p.direction_to(next)
	var ramp=0.58 if e.r<0.5 else (0.25 if e.r>0.85 else 0.38)
	var turn=clampf(0.74+0.26*heading.dot(e.facing),0.48,1.0)
	var braking=1.0 if not e.waypoints.is_empty() else clampf(e.p.distance_to(p)/1.3,0.42,1.0)
	e.pace=move_toward(e.pace,speed*minf(turn,braking),speed*ramp)
	e.facing=heading
	var to=e.p.move_toward(next,e.pace)
	var push=Vector2.ZERO
	for v in near(e.p,2):
		if v.id==e.id or v.air!=e.air or v.base: continue
		var delta=to-v.p
		if delta.length_squared()<0.0001: delta=Vector2.RIGHT.rotated(e.id)
		var penetration=(v.r+e.r)*0.95-delta.length()
		if penetration>0: push+=delta.normalized()*penetration
	var adjusted=(to+push.limit_length(e.pace*0.56)).clamp(Vector2.ONE,Vector2.ONE*111)
	if e.air or nav.passable(adjusted): e.p=adjusted
	elif nav.passable(to) or not nav.passable(e.p): e.p=to
	else: e.rev=-1
	return e.p.distance_to(p)<0.3

# When a column stops to fight, allow adjacent hulls to ease apart.
func spread(e):
	var push=Vector2.ZERO
	for v in near(e.p,2):
		if v.id==e.id or v.base or v.air!=e.air: continue
		var gap=e.p-v.p
		var overlap=(e.r+v.r)*1.12-gap.length()
		if overlap<=0: continue
		var normal=gap.normalized() if gap.length_squared()>0.0001 else Vector2.from_angle(e.id)
		push+=normal*overlap
	if push.length_squared()<0.0009: return
	var p=(e.p+(push*0.39).limit_length(0.26)).clamp(Vector2.ONE,Vector2.ONE*111)
	# Keep parked formation members at their assigned slots as the rear
	# ranks pass them. Moving units handle the remaining separation.
	if e.mode=="idle" and not e.arrival.is_zero_approx() and p.distance_to(e.goal)>0.42: return
	if e.air or nav.passable(p): e.p=p

func act(e):
	e.prev=e.p
	if e.cool>0: e.cool-=1
	if e.has("facility"):
		Facilities.update(self,e)
		if e.side<0: return
	if e.base:
		economy.progress(self,e)
		if not e.build and e.k=="turret": combat.engage(self,e)
		return
	if tick%RATE==0 and not e.air and e.hp<e.maxhp:
		var foot=e.k in Facilities.INFANTRY
		if teams[e.side].has.has("hospital" if foot else "garage"): e.hp=minf(e.maxhp,e.hp+(2 if foot else 4))
	if e.mode=="capture":
		Facilities.approach(self,e)
		return
	if e.mode=="mine" and e.k=="rig":
		economy.collect(self,e)
		return
	if e.mode=="force":
		var v=entities.get(e.target,{})
		if e.target and (not v or not visible(e.side,v)):
			e.mode="idle"
			e.target=0
			return
		if v: e.goal=v.p
		if e.p.distance_to(e.goal)<=db[e.k].range+v.get("r",0.0):
			combat.fire(self,e,e.goal,e.target,alt(v) if v else 0.1)
		else: walk(e,e.goal)
		return
	if e.mode!="move" and e.k!="rig" and combat.engage(self,e): return
	if e.mode in ["idle","hold"]: return
	if e.mode=="attack":
		var target=entities.get(e.target,{})
		if not target.is_empty() and visible(e.side,target):
			e.goal=target.p
		else:
			e.mode="advance"
			e.target=0
	if walk(e,e.goal):
		if not e.waypoints.is_empty():
			begin_leg(e,e.waypoints.pop_front())
			return
		if not e.arrival.is_zero_approx(): e.facing=e.arrival
		match e.mode:
			"patrol":
				var start=e.origin
				e.origin=e.goal
				e.goal=start
				e.rev=-1
			"guard":
				if e.p.distance_to(e.goal)>2: e.rev=-1
			_: e.mode="mine" if e.k=="rig" else "idle"

func seen(side,p):
	return fog[side].get_pixelv(Vector2i(p.round())).r>0.8

func visible(side,e):
	if allied(e.side,side): return true
	if not seen(side,e.p): return false
	if e.k=="scout" and teams[e.side].f==2 and tick-e.fired>22:
		for u in entities.values():
			if u.side==side and not u.build and u.p.distance_to(e.p)<(23 if u.k=="drone" or (u.k=="radar" and not teams[side].low) else 6): return true
		return false
	return true

# Cache the exact integer scanlines used by the simulation. Native masked
# blits clip at the map edges and avoid per-row calls for every unit.
func sight_stamp(radius:int):
	var width=2*radius+1
	var mask=Image.create(width,width,false,Image.FORMAT_LA8)
	var visible_area=Image.create(width,width,false,Image.FORMAT_R8)
	var memory=Image.create(width,width,false,Image.FORMAT_R8)
	visible_area.fill(Color.WHITE)
	memory.fill(Color8(100,0,0))
	for row in range(-radius,radius+1):
		var w=floori(sqrt(radius*radius-row*row))
		mask.fill_rect(Rect2i(radius-w,radius+row,w*2+1,1),Color.WHITE)
	return [mask,visible_area,memory,Rect2i(0,0,width,width)]

func restore_sight(side:int,bytes:PackedByteArray):
	fog[side].set_data(113,113,false,Image.FORMAT_R8,bytes)
	var history=bytes.duplicate()
	for i in history.size():
		if history[i]>0: history[i]=100
	explored[side].set_data(113,113,false,Image.FORMAT_R8,history)

func vision():
	sight_revision+=1
	for side in teams.size(): fog[side].copy_from(explored[side])
	for e in entities.values():
		if e.side<0: continue
		var radius=roundi(db[e.k].get("see",13)*faction(e.side).sight)
		if e.k=="radar" and teams[e.side].tech.has("relay"): radius=roundi(radius*1.25)
		if e.build or (e.k=="radar" and teams[e.side].low): radius=5
		if not sight_stamps.has(radius): sight_stamps[radius]=sight_stamp(radius)
		var stamp=sight_stamps[radius]
		var corner=Vector2i(e.p.round())-Vector2i.ONE*radius
		for side in teams.size():
			if allied(side,e.side):
				fog[side].blit_rect_mask(stamp[1],stamp[0],stamp[3],corner)
				explored[side].blit_rect_mask(stamp[2],stamp[0],stamp[3],corner)

func step():
	if winner>=0: return
	events.clear()
	tick+=1
	for side in powers:
		if tick==powers[side]-90*RATE: dirty=true
	if dirty: refresh()
	if tick%3==0: vision()
	for team in teams:
		while team.receipts.size() and tick-team.receipts[0][0]>600: team.receipts.pop_front()
	for side in bots:
		if not fallen.has(side) and tick%[29,18,11][difficulty]==side:
			if options and tick>400 and (teams[side].f!=0 or teams[side].low): activate(side)
			bots[side].think(self)
	partition()
	for e in entities.values():
		act(e)
		if not e.base and e.p==e.prev:
			e.pace=0.0
			if e.k!="rig": spread(e)
	combat.resolve(self)
	if options: scenario_tick()
