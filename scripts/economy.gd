extends RefCounted

func power(s):
	for team in s.teams:
		team.supply=0
		team.demand=0
		team.pop=0
		team.has={}
		team.pending={}
	for e in s.entities.values():
		if e.side<0: continue
		var team=s.teams[e.side]
		if not e.base:
			team.pop+=1
			continue
		for item in e.queue:
			team.pending[item]=true
		if e.build>0: continue
		team.has[e.k]=true
		var net=s.grid_output(e.k,e.side)
		if net>0: team.supply+=net
		else: team.demand+=ceili(-net*s.faction(e.side).power)
	for i in s.teams.size():
		var team=s.teams[i]
		if team.f==0 and s.tick<s.powers.get(i,-1)-90*s.RATE: team.supply+=25
		team.low=team.demand>team.supply

func collect(s,e):
	var team=s.teams[e.side]
	if e.wait>0:
		e.wait-=1
		return
	if e.cargo>0:
		var hub={}
		var dist=INF
		for b in s.entities.values():
			if b.side==e.side and b.k in ["hq","supply"] and b.build==0 and e.p.distance_to(b.p)<dist:
				hub=b
				dist=e.p.distance_to(b.p)
		if hub.is_empty(): return
		if dist<=hub.r+1.65:
			var income=roundi(e.cargo*(1.4 if team.tech.has("yield") else 1.0))
			team.cash+=income
			team.earned+=income
			team.receipts.append([s.tick,income])
			hub.delivery_tick=s.tick
			e.cargo=0
			e.wait=8
			s.event("income",e.p,e.side,income)
		else: s.walk(e,hub.p)
		return
	var seams=s.nav.seams
	if e.seam<0 or seams[e.seam].ore<=0:
		e.seam=-1
		var dist=INF
		for i in seams.size():
			var d=e.p.distance_to(seams[i].p)
			if seams[i].ore>0 and d<dist:
				e.seam=i
				dist=d
	if e.seam<0: return
	var seam=seams[e.seam]
	if e.p.distance_to(seam.p)<2.4:
		e.cargo=mini(seam.ore,s.capacity(e.side))
		seam.ore-=e.cargo
		e.wait=25
	else: s.walk(e,seam.p)

func progress(s,e):
	var t=s.teams[e.side]
	if e.build>0:
		e.build-=1
		e.hp=minf(e.maxhp,e.hp+0.8*e.maxhp/e.duration)
		if e.build==0:
			if e.k=="supply": s.deploy(e,"rig")
			s.event("ready",e.p,e.side,e.k)
			s.dirty=true
		return
	if e.repair and e.hp<e.maxhp and t.cash>=2:
		t.cash-=2
		e.hp=minf(e.hp+8,e.maxhp)
		if e.hp>=e.maxhp: e.repair=false
	if e.queue.is_empty() or (t.low and s.tick%4!=0): return
	var k=e.queue[0]
	if not s.db[k].has("tech") and t.pop>=s.rules.max_units: return
	e.work+=1
	if e.work>=s.duration(k,e.side):
		e.work=0
		e.queue.pop_front()
		if e.has("paid"): e.paid.pop_front()
		if s.db[k].has("tech"):
			t.tech[k]=true
			s.event("upgrade",e.p,e.side,k)
		else:
			s.deploy(e,k)
		s.dirty=true
