extends RefCounted

var side:int
var level:int
var state={"wave":0,"last":0,"expand":false,"air":0,"heavy":0,"scouted":false,"pressure":0}
var provider:Callable

func _init(team,difficulty):
	side=team
	level=difficulty

func think(s):
	var buildings={}
	var units=[]
	var home=s.starts[side]
	var threat={}
	var idle=[]
	var count={}
	var wing=0
	var armor=0
	var rival=s.enemy_base(side)
	if rival<0: return
	var target=s.starts[rival]
	var personality=s.options.get("style",0)
	if personality==3: personality=1+side%2
	var danger=0
	for e in s.entities.values():
		if e.side!=side:
			if e.side<0 or s.allied(side,e.side) or not s.visible(side,e): continue
			if e.air: wing+=1
			if e.k=="tank": armor+=1
			if e.p.distance_to(home)<26:
				threat=e
				danger+=1
			continue
		count[e.k]=count.get(e.k,0)+1
		if e.base:
			buildings[e.k]=e
			if not e.build and e.hp<e.maxhp*0.75 and s.teams[side].cash>300: e.repair=true
		elif e.k!="rig":
			units.append(e.id)
			if e.mode in ["idle","guard","hold"]: idle.append(e.id)
	state.air=maxi(wing,state.air-1)
	state.heavy=maxi(armor,state.heavy-1)
	state.pressure=danger
	var t=s.teams[side]
	if t.tech.has("capture") and idle: s.Facilities.dispatch(s,side,idle)
	var plan={"rally_size":[6,8,10][level]+[0,-3,4][personality],"objective":target}
	if provider.is_valid():
		var suggestion=provider.call(state.duplicate(),t.cash,units.size())
		if suggestion is Dictionary:
			plan.rally_size=clampi(suggestion.get("rally_size",plan.rally_size),3,24)
			if suggestion.get("objective") is Vector2: plan.objective=suggestion.objective.clamp(Vector2.ONE,Vector2.ONE*111)
	if not threat.is_empty():
		for id in units:
			var u=s.entities[id]
			if u.p.distance_to(home)<33 or danger>idle.size()+3: s.order([id],"advance",threat.p)
	elif not state.scouted and s.tick>200:
		for id in idle:
			if s.entities[id].k=="scout":
				s.order([id],"move",home.lerp(target,0.64))
				state.scouted=true
				break
	elif (idle.size()>=plan.rally_size or (idle.size()>=3 and s.tick-state.last>1100) or (idle.size()>0 and t.cash<90 and count.get("rig",0)==0)) and s.tick-state.last>[1030,655,430][level]*[1.,.55,1.35][personality]:
		s.order(idle.slice(0,8) if level==0 else idle,"advance",plan.objective)
		state.last=s.tick
		state.wave+=1
	var reserve=infrastructure(s,buildings,count,home)
	production(s,buildings,count,reserve if danger<3 else 0)

func infrastructure(s,b,count,home):
	var t=s.teams[side]
	var k=""
	if t.low or t.supply-t.demand<6:
		for e in s.entities.values():
			if e.side==side and e.k=="plant" and e.build: return 0
		k="plant"
	else:
		for item in ["plant","camp","factory","turret","lab","radar","strip","core"]:
			if b.has(item): continue
			if item=="lab" and s.tick<(1800 if level==0 else 640): break
			if item=="radar" and s.tick<1100: break
			if item=="core" and s.tick<1750: break
			k=item
			break
	var anchor=home
	var hubs=count.get("supply",0)
	if level==0 and k=="" and s.tick<1200: return 0
	if k=="" and ((s.tick>340 and hubs==0) or (s.tick>1170 and hubs<2)):
		var dist=INF
		for seam in s.nav.seams:
			if seam.ore<200 or not s.seen(side,seam.p): continue
			var d=seam.p.distance_to(home)
			if d<10 or d>42: continue
			var used=false
			for e in s.entities.values():
				if e.k=="supply" and e.p.distance_to(seam.p)<13: used=true
			if not used and d<dist:
				anchor=seam.p
				dist=d
		if dist<INF: k="supply"
	if k=="": return 0
	if s.requirement(k,side)!="":
		return s.price(k,side) if b.has("camp") and s.tick>310 else 0
	for i in 35:
		var angle=s.rng.randf_range(-PI,PI)
		if k=="turret": angle=-0.78+s.rng.randf_range(-0.45,0.45)
		var radius=s.rng.randf_range(6,15) if k!="supply" else 6
		var point=(anchor+Vector2.from_angle(angle)*radius*(1-2*(side%2))).round()
		if not s.build(k,side,point).is_empty():
			if k=="supply": state.expand=true
			return 0
	return 0

func production(s,b,count,reserve):
	var team=s.teams[side]
	if level==0 and team.pop>=18: return
	for k in ["hq","lab","factory","camp","strip","core"]:
		if not b.has(k): continue
		var e=b[k]
		if e.build or e.queue.size(): continue
		var u=""
		match k:
			"hq":
				if count.get("rig",0)<(2 if level==0 else 3): u="rig"
			"lab","core":
				if team.cash>500 or s.tick>950:
					for tech in s.db[k].make:
						if s.db[tech].get("only",team.f)!=team.f: continue
						var prerequisite=s.db[tech].get("requires_tech","")
						if not team.tech.has(tech) and (not prerequisite or team.tech.has(prerequisite)):
							u=tech
							break
			"camp":
				if s.tick>460 and not team.tech.has("capture") and team.cash>=reserve+s.price("capture",side):
					u="capture"
				elif team.cash>200 or not b.has("factory"):
					u="lancer" if state.heavy or s.rng.randf()<0.32 else "troop"
			"factory":
				if count.get("aa",0)<state.air: u="aa"
				elif team.has.has("lab") and count.get("siege",0)<count.get("tank",0)*0.55: u="siege"
				else: u="tank"
			"strip":
				if team.cash>750: u="jet" if team.has.has("core") else "heli"
		if u=="": continue
		if k=="hq" or team.cash>=reserve+s.price(u,side): s.enqueue(e,u)
		elif k=="lab" and not team.tech.has("armor"): reserve=maxi(reserve,s.price(u,side))
