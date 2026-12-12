extends RefCounted

func valid(s,e,v):
	if v.is_empty() or v.side<0 or s.allied(v.side,e.side) or v.hp<=0: return false
	if v.air and s.db[e.k].type not in ["bolt","sky"]: return false
	return s.visible(e.side,v)

func find_target(s,e):
	var d=s.db[e.k]
	var reach=d.range
	var best={}
	var score=INF
	var locked=s.entities.get(e.target,{})
	if valid(s,e,locked) and e.p.distance_to(locked.p)<=reach+locked.r: return locked
	for v in s.near(e.p,reach+3):
		if s.allied(v.side,e.side): continue
		var dist=e.p.distance_to(v.p)-v.r
		if dist>reach or not valid(s,e,v): continue
		var rank=dist+(6 if v.base and v.k!="turret" else 0)
		if d.type=="sky" and v.air: rank-=15
		if rank<score:
			score=rank
			best=v
	return best

func engage(s,e):
	var d=s.db[e.k]
	var t=s.teams[e.side]
	if e.base and t.low: return false
	var v=s.entities.get(e.lock,{})
	if not valid(s,e,v) or e.p.distance_to(v.p)>d.range+v.r or (s.tick+e.id)%6==0:
		v=find_target(s,e)
		e.lock=v.get("id",0)
	if v.is_empty(): return false
	return fire(s,e,v.p,v.id,s.alt(v))

func fire(s,e,point,target,height):
	var d=s.db[e.k]
	var t=s.teams[e.side]
	e.facing=e.p.direction_to(point)
	if e.cool>0: return true
	var flight=maxi(1,ceili(e.p.distance_to(point)/(1.1 if d.type=="arc" else 3.5)))
	var damage=d.damage*(1.2 if t.tech.has("focus") else 1.0)*(1+0.1*mini(3,e.kills))
	damage*=s.faction(e.side).damage
	if (t.f==0 and e.air) or (t.f==1 and e.k=="siege"): damage*=1.21
	s.shots.append({"source":e.id,"side":e.side,"target":target,"start":e.p,"end":point,"kind":d.type,"power":damage,"left":flight,"total":flight,"aoe":d.get("splash",0),"alt":s.alt(e),"high":height,"forced":e.mode=="force"})
	e.cool=d.rate
	e.fired=s.tick
	s.event("fire",e.p,e.side,d.type)
	return true

func resolve(s):
	for i in range(s.shots.size()-1,-1,-1):
		var shot=s.shots[i]
		var v=s.entities.get(shot.target,{})
		if not v.is_empty() and not shot.aoe: shot.end=v.p
		shot.left-=1
		if shot.left>0: continue
		s.shots.remove_at(i)
		s.event("impact",shot.end,shot.side,shot.aoe)
		if shot.aoe:
			for u in s.near(shot.end,shot.aoe+3):
				if (shot.get("forced",false) or not s.allied(u.side,shot.side)) and not u.air and u.p.distance_to(shot.end)<shot.aoe+u.r:
					hit(s,u,shot)
		elif not v.is_empty() and (shot.get("forced",false) or not s.allied(v.side,shot.side)): hit(s,v,shot)
		elif shot.target==0:
			for u in s.near(shot.end,4):
				if not u.air and u.p.distance_to(shot.end)<=u.r:
					hit(s,u,shot)
					break

func hit(s,v,shot):
	if v.hp<=0 or not s.entities.has(v.id): return
	var cls=s.db[v.k].get("class","base")
	var amount=shot.power*s.rules.multipliers[shot.kind].get(cls,1)
	if not v.base and s.teams[v.side].tech.has("armor"): amount*=0.8
	v.hp-=amount
	v.hurt=s.tick
	if v.hp<=0:
		var shooter=s.entities.get(shot.source,{})
		if not shooter.is_empty(): shooter.kills+=1
		s.teams[shot.side].kills+=1
		s.remove(v)
