extends RefCounted

const TYPES=["derrick","refinery","hospital","garage","station","relaypost","depot"]
const ICONS=["$","%","+","R","P","V","S"]
const INFANTRY=["troop","lancer"]
const NEUTRAL={"color":"cabf99","hull":"858782","speed":1.0}
const ANCHORS=[Vector2(39,77),Vector2(17,48),Vector2(40,27),Vector2(42,98),Vector2(9,24),Vector2(41,49),Vector2(26,12)]

static func clear_site(s,p):
	if s.nav.near_river(p,3) or s.nav.road(p): return false
	for h in s.nav.hills:
		if p.distance_to(Vector2(h.x,h.z))<h.y+4: return false
	for seam in s.nav.seams:
		if p.distance_to(seam.p)<6: return false
	for base in s.starts:
		if p.distance_to(base)<15: return false
	for e in s.entities.values():
		if e.p.distance_to(p)<7: return false
	return true

static func place(s):
	var region=s.maps[s.theater]
	var manual=region.get("facilities",[])
	if manual.size():
		for v in manual:
			pair(s,TYPES[int(v[2])],Vector2(v[0],v[1]))
		return
	for i in TYPES.size():
		for j in 450:
			var p=(ANCHORS[i]+Vector2.from_angle(j*2.4)*sqrt(j)*1.32).round()
			if p.x<6 or p.x>46 or p.y<6 or p.y>106: continue
			if clear_site(s,p) and clear_site(s,Vector2(112,112)-p):
				pair(s,TYPES[i],p)
				break

static func pair(s,k,p):
	for pos in [p,Vector2(112,112)-p]:
		var f=s.add(k,0,pos)
		f.side=-1
		f.hp=s.db[k].hp
		f.maxhp=f.hp
		f.merge({"facility":true,"claimed":false,"operator":0,"progress":0,"due":0})

static func assign(s,u,f):
	if not f.has("facility") or u.k not in INFANTRY or not s.teams[u.side].tech.has("capture") or s.allied(u.side,f.side): return false
	s.order([u.id],"capture",f.p,f.id)
	if not f.operator and u.p.distance_to(f.p)<=f.r+1.6: f.operator=u.id
	return true

static func approach(s,u):
	var f=s.entities.get(u.target,{})
	if not f or s.allied(f.side,u.side):
		u.mode="idle"
	elif u.p.distance_to(f.p)>f.r+1.6:
		s.walk(u,f.p)
	elif not f.operator:
		f.operator=u.id

static func update(s,f):
	if f.operator:
		var u=s.entities.get(f.operator,{})
		if not u or u.mode!="capture" or u.target!=f.id or u.p.distance_to(f.p)>f.r+1.6 or s.allied(u.side,f.side):
			f.progress=0
			f.operator=0
		else:
			f.progress+=1
			if f.progress>=10*s.RATE:
				var previous=f.side
				f.side=u.side
				f.repair=false
				f.operator=0
				f.progress=0
				u.mode="guard"
				u.goal=u.p
				u.target=0
				if f.k=="derrick" and not f.claimed: pay(s,f,1000)
				f.claimed=true
				f.due=s.tick+(12 if f.k=="derrick" else 45)*s.RATE
				s.event("captured",f.p,f.side,[f.k,previous])
				s.dirty=true
	if f.side<0: return
	if f.k in ["derrick","depot"] and s.tick>=f.due:
		pay(s,f,200 if f.k=="derrick" else 650)
		f.due+=(12 if f.k=="derrick" else 45)*s.RATE

static func pay(s,f,amount):
	var team=s.teams[f.side]
	team.cash+=amount
	team.earned+=amount
	team.receipts.append([s.tick,amount])
	s.event("income",f.p,f.side,amount)

static func dispatch(s,side,idle):
	var task={}
	var score=INF
	for f in s.entities.values():
		if f.side==side and f.mode=="capture": return
		if not f.has("facility"): continue
		if f.side==side:
			if f.hp<f.maxhp*.6: f.repair=true
			if f.operator or (f.hurt>0 and s.tick-f.hurt<35):
				s.order(idle.slice(0,3),"advance",f.p)
				return
		if s.allied(side,f.side): continue
		var distance=s.starts[side].distance_to(f.p)-(14 if f.k=="derrick" else 0)
		if distance<score:
			score=distance
			task=f
	if task:
		for id in idle:
			if assign(s,s.entities[id],task):
				idle.erase(id)
				return
