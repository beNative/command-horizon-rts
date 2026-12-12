extends Node3D
const Models=preload("models.gd")
const Landscape=preload("landscape.gd")
const Desert=preload("../shaders/desert.gdshader")
class Visual:
	var body:MeshInstance3D
	var part:Node3D
	var tail:Node3D
	var flag:MeshInstance3D
	var owner_id=-2
	var scaffold:Node3D
	var crane:Node3D
	var door:Node3D
	var belt:Node3D
	var parcel:Node3D
	var upgrade:Node3D
	var powered=true
	var travel:=0.0
	var stride:=0.0
	var motion:=Vector4.ZERO

var collapsing={}
var models
var tracks=preload("tracks.gd").new()
var nodes={}
var deposits=[]
var sites={}
var decks={}
var marks=0
var fires=[]
var sim
var mat=ShaderMaterial.new()
var sand
var ghost
var sun=DirectionalLight3D.new()
var climate=preload("climate.gd").new()
var lamps=[]
var sight
var clock=0.0
var fog_tick=-1
var debris=[]
var particles=[]
const MAX_PARTICLES=450
var spark_mesh=SphereMesh.new()
var batches=[]
var preview=false
var detail=1
var distant=false
var dust:Color
var close=true
var accents=[]
var timer=0.0
var rng=RandomNumberGenerator.new()

func setup(s,menu,assets):
	models=assets.models
	var region=s.maps[s.theater]
	sim=s
	dust=Color(region.soil).lightened(0.23)
	preview=menu
	sight=ImageTexture.create_from_image(s.fog[0])
	mat.shader=Desert
	mat.set_shader_parameter("sediment",preload("../assets/sediment.png"))
	mat.set_shader_parameter("sight",sight)
	mat.set_shader_parameter("preview",menu)
	sand=mat.duplicate()
	sand.set_shader_parameter("terrain",true)
	sand.set_shader_parameter("sight",sight)
	var env=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("111b28")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("dee5f5")
	env.environment.ambient_light_energy=0.418
	add_child(env)
	add_child(sun)
	sun.rotation_degrees=Vector3(-51,-39,0)
	sun.light_energy=0.502
	sun.light_color=Color(region.sun)
	sun.rotation_degrees.y=-39+13*(s.theater%5)
	if region.theme=="snow": sun.light_energy=0.43
	add_child(climate)
	climate.setup(region,env.environment,sun)
	# Bound the cost of real lights even when the entire army is on screen.
	for i in 4:
		var lamp=SpotLight3D.new()
		lamp.visible=false
		lamp.light_color=Color("ffdfaa")
		lamp.spot_range=9
		lamp.spot_angle=28
		lamp.spot_attenuation=1.6
		add_child(lamp)
		lamps.append(lamp)
	var patch=Color(region.patch)
	sand.set_shader_parameter("patch_color",Vector3(patch.r,patch.g,patch.b))
	sand.set_shader_parameter("farmland",region.theme=="meadow")
	sand.set_shader_parameter("waterfall",region.theme in ["snow","tropic","autumn"])
	sand.set_shader_parameter("arid",region.theme in ["oasis","copper"])
	sand.set_shader_parameter("paved",region.theme=="port")
	var course=Image.create_from_data(113,1,false,Image.FORMAT_RF,s.nav.course.to_byte_array())
	sand.set_shader_parameter("river_profile",ImageTexture.create_from_image(course))
	sun.shadow_enabled=true
	sun.shadow_bias=0.10
	sun.shadow_normal_bias=1.8
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance=600
	# Only geometry and baked soil shading are shared. Visibility and all
	# animation state stay with the current skirmish.
	var cache_key=JSON.stringify(region)+str(s.starts)
	if not assets.maps.has(cache_key):
		var land=Landscape.new()
		var terrain=s.Navigation.new(s.maps[s.theater])
		for p in s.starts: terrain.occupy(p,s.db.hq.r,true)
		var meshes=land.build(terrain,s.theater,region)
		if assets.maps.size()>=2: assets.maps.erase(assets.maps.keys().front())
		assets.maps[cache_key]={"decks":land.decks,"meshes":meshes,"sites":land.sites,"fine":land.fine_meshes,"soil":ImageTexture.create_from_image(land.shade)}
	var cached=assets.maps[cache_key]
	for b in cached.decks:
		var deck=instance(cached.decks[b])
		deck.material_override=sand
		deck.visible=b in sim.nav.bridges
		decks[b]=deck
	for i in cached.sites:
		var lot=cached.sites[i]
		var house=instance(lot[2] if sim.ruins.has(i) else lot[1])
		house.position=lot[0]
		house.material_override=sand
		sites[i]=[house,lot[2]]
	for mesh in cached.meshes:
		instance(mesh).material_override=sand
	for mesh in cached.fine:
		var props=instance(mesh)
		props.material_override=sand
		accents.append(props)
	sand.set_shader_parameter("soil_shade",cached.soil)
	add_child(tracks)
	tracks.setup(sight)
	for seam in s.nav.seams:
		var node=instance(models.model("ore",s.faction(0)))
		node.position=xyz(seam.p)
		deposits.append(node)
	spark_mesh.radial_segments=7
	spark_mesh.rings=4
	for bright in [false,true]:
		var batch=MultiMeshInstance3D.new()
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m=StandardMaterial3D.new()
		m.vertex_color_use_as_albedo=true
		m.vertex_color_is_srgb=true
		if bright: m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		batch.material_override=m
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=spark_mesh
		mm.instance_count=MAX_PARTICLES
		mm.visible_instance_count=0
		mm.custom_aabb=AABB(Vector3(-8,-4,-8),Vector3(128,26,128))
		batch.multimesh=mm
		add_child(batch)
		batches.append(mm)
	ghost=instance(null)
	ghost.visible=false
	ghost.material_override=mat.duplicate()
	ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func xyz(p,h=0.0): return Vector3(p.x,h,p.y)

func instance(mesh,parent=self):
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	parent.add_child(node)
	return node

func mesh_for(e):
	return models.model(e.k,sim.faction(e.side),e.r,distant and not e.base and not e.air and e.k!="rig",close or e.base or e.air)

func spawn(e):
	var t=sim.faction(e.side)
	var n=instance(mesh_for(e))
	n.material_override=mat.duplicate()
	var state=Visual.new()
	state.body=n
	var rotor
	if e.has("facility"):
		state.flag=instance(models.model("banner",t),n)
		state.flag.position=Vector3(1.76,3.6,1.53)
		if e.k=="derrick":
			rotor=instance(models.model("beam",t),n)
			rotor.position=Vector3(0,2.48,.76)
		elif e.k=="relaypost":
			rotor=instance(models.model("dish",t),n)
			rotor.position.y=3.12
	elif e.k in ["hq","radar","heli"]:
		rotor=instance(models.model("rotor" if e.k=="heli" else "dish",t),n)
		rotor.position.y=0.89 if e.k=="heli" else 3.2
		if e.k=="heli":
			state.tail=instance(models.model("tail",t),n)
			state.tail.position=Vector3(0.16,0.61,2.35)
	elif e.k=="plant":
		rotor=Node3D.new()
		n.add_child(rotor)
		for a in [-0.88,0.88]: instance(models.model("fan",t),rotor).position=Vector3(a,3.24,0)
	elif e.k=="rig":
		rotor=instance(models.model("ore",t),n)
		rotor.scale=Vector3.ONE*0.32
		rotor.position=Vector3(0,1.29,0.52)
	if e.build:
		state.scaffold=instance(models.model("scaffold",t),n)
		state.scaffold.scale=Vector3(e.r,1,e.r)
		state.crane=instance(models.model("jib",t),n)
		state.crane.position=Vector3(-.92*e.r,4.92,-.92*e.r)
	if e.k=="factory":
		state.door=instance(models.model("shutter",t),n)
		state.door.position=Vector3(0,2.38,2.17)
	if e.k=="supply":
		state.belt=instance(models.model("belt",t),n)
		state.belt.position=Vector3(0,1.29,1.57)
		state.parcel=instance(models.model("parcel",t),state.belt)
		state.parcel.position.y=.24
	state.part=rotor
	nodes[e.id]=state
	n.rotation.y=angle(e)

func display_point(e) -> Vector2:
	if e.base or not nodes.has(e.id): return e.p
	var p:Vector3=nodes[e.id].body.position
	return Vector2(p.x,p.z)

func angle(e):
	if e.has("facility"): return 0.0
	if e.base and e.k!="turret": return PI*e.side
	return atan2(-e.facing.x,-e.facing.y)

func place(k,p,ok):
	ghost.visible=k!=""
	if not ghost.visible: return
	ghost.mesh=models.model(k,sim.faction(0),sim.db[k].r)
	ghost.position=xyz(p,0.11)
	ghost.material_override.set_shader_parameter("tint",Color("65ffa9") if ok else Color("ff423a"))

func burst(pos,c,size,length,velocity,bright=false):
	if particles.size()<MAX_PARTICLES:
		particles.append([pos,length,velocity,size/length,c,int(bright)])

func update_particles(delta):
	var counts=[0,0]
	var live=0
	for fx in particles:
		fx[1]-=delta
		if fx[1]<=0: continue
		fx[0]+=fx[2]*delta
		var kind=fx[5]
		var index=counts[kind]
		var batch=batches[kind]
		batch.set_instance_transform(index,Transform3D(Basis.from_scale(Vector3.ONE*fx[3]*fx[1]),fx[0]))
		batch.set_instance_color(index,fx[4])
		counts[kind]+=1
		particles[live]=fx
		live+=1
	particles.resize(live)
	for i in 2: batches[i].visible_instance_count=counts[i]

func effect(ev):
	var p=xyz(ev[1],0.7)
	match ev[0]:
		"death":
			if sim.db[ev[3]].has("power"):
				fires.append([p,clock+16.])
			for i in 16:
				var vel=Vector3(rng.randf_range(-3,3),rng.randf_range(0,5),rng.randf_range(-3,3))
				burst(p,Color("ff782e") if i%2 else Color("484241"),rng.randf_range(1,2.4),rng.randf_range(0.55,1.56),vel,i%2)
			if ev[3] not in ["lancer","troop"]:
				var n=instance(models.model("wreck",sim.faction(0)))
				n.position=xyz(ev[1])
				n.rotation.y=rng.randf()*TAU
				debris.append([n,clock+19])
		"impact","fire":
			burst(p,Color("ffe994"),0.9,0.21,Vector3.UP,true)
			if ev[0]=="impact": burst(p,Color("785749"),1.1,0.5,Vector3.UP*2)

func build_phase(e):
	var progress=1.-float(e.build)/e.duration
	return "Foundation" if progress<.25 else ("Frame" if progress<.66 else "Fitting out")

func light_unit(light,e,n,now):
	var tower=e.k in ["hq","turret"]
	light.visible=true
	light.light_energy=climate.night*(3.4 if tower else 2.4)
	if tower:
		light.position=n.position+Vector3.UP*(3.6 if e.k=="hq" else 2.8)
		light.rotation=Vector3(-.64,now*.67+e.id,0)
	else:
		light.position=n.position-n.basis.z*1.25+Vector3.UP*.78
		light.rotation=Vector3(-.24,n.rotation.y,0)

func update(delta,alpha):
	clock+=delta
	var now=(sim.tick+alpha)/float(sim.RATE)
	climate.update(0. if preview else now,detail)
	var lit=0
	var camera=get_viewport().get_camera_3d()
	sand.set_shader_parameter("river_time",clock)
	tracks.shader_material.set_shader_parameter("clock",clock)
	timer+=delta
	var emit=timer>0.15
	if emit:
		timer=0
		while fires and fires[0][1]<=clock: fires.pop_front()
		for fire in fires:
			var pos=fire[0]
			if not sim.seen(0,Vector2(pos.x,pos.z)): continue
			var heat=(fire[1]-clock)/16.
			burst(pos,Color("3c3836"),1.85*heat,3.8,Vector3(.58,1.66,.25))
			if heat>.35:
				burst(pos+Vector3(rng.randf_range(-.5,.5),0,0),Color("ff7824"),1.48*heat,.65,Vector3.UP*2,true)
	if fog_tick!=sim.sight_revision:
		sight.update(sim.fog[0])
		fog_tick=sim.sight_revision
	for b in decks:
		var deck=decks[b]
		if b in sim.nav.bridges:
			var wear=sim.bridge_hits.get(b,0)
			deck.position.y=-.018*wear
		elif deck.visible:
			deck.position.y-=delta*3.1
			deck.visible=deck.position.y> -3
	while marks<sim.scars.size():
		var mark=instance(models.model("crater",sim.faction(0)))
		mark.position=xyz(sim.scars[marks])
		mark.rotation.y=marks*1.7
		mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		marks+=1
	for i in sim.ruins:
		var lot=sites[i]
		var house=lot[0]
		if house.mesh==lot[1]: continue
		var point=Vector2(house.position.x,house.position.z)
		if not collapsing.has(i):
			if not sim.seen(0,point): continue
			collapsing[i]=clock
		var progress=clampf((clock-collapsing[i])/0.65,0,1)
		if progress<1:
			house.scale.y=1.-progress*progress*0.93
			house.rotation.z=progress*0.16
			continue
		collapsing.erase(i)
		house.scale=Vector3.ONE
		house.rotation.z=0
		house.mesh=lot[1]
		for j in 17:
			var dir=Vector3(sin(j*2.4),1.2,cos(j*2.4))
			burst(house.position+dir,Color("958675"),2.4,1.65,dir*1.6)
	for i in deposits.size():
		deposits[i].visible=sim.nav.seams[i].ore>0
	for id in nodes.keys():
		if not sim.entities.has(id):
			nodes[id].body.queue_free()
			nodes.erase(id)
			tracks.last.erase(id)
	var span=get_viewport().get_camera_3d().size*[1.55,1.0,0.79][detail]
	var was_distant=distant
	var was_close=close
	if span>36: close=false
	elif span<34: close=true
	if span>42: distant=true
	elif span<39: distant=false
	if was_distant!=distant:
		for props in accents: props.visible=not distant
		sand.set_shader_parameter("strategic",distant)
		mat.set_shader_parameter("strategic",distant)
	for e in sim.entities.values():
		if not nodes.has(e.id): spawn(e)
		var state:Visual=nodes[e.id]
		var n=state.body
		if was_distant!=distant or was_close!=close:
			n.mesh=mesh_for(e)
			n.material_override.set_shader_parameter("strategic",distant)
		n.visible=preview or sim.visible(0,e)
		if not n.visible:
			tracks.last.erase(e.id)
			continue
		var p=e.prev.lerp(e.p,alpha) if not e.base else e.p
		if not e.base and not e.air and e.r>0.5 and e.prev!=e.p: tracks.mark(e,p,clock,sim.nav.river_x(p.y))
		if e.has("exit_tick") and sim.tick-e.exit_tick<7:
			var progress=clampf((sim.tick+alpha-e.exit_tick)/7.,0,1)
			p=e.exit_point.lerp(p,progress)
		var stride=not e.base and not e.air and e.prev!=e.p
		if stride:
			state.travel+=e.prev.distance_to(e.p)*delta*sim.RATE
		if not distant:
			state.stride=move_toward(state.stride,float(stride),delta*9)
			var bounce=0.0
			if state.stride>0 and e.r>0.5:
				var surface=0.013 if sim.nav.road(p) else 0.036
				bounce=surface*state.stride*sin(state.travel*4.3+e.id)
			var damage=0.0 if e.build else clampf((0.72-e.hp/e.maxhp)*1.6,0,1)
			var motion=Vector4(state.travel,state.stride,damage,bounce)
			if motion!=state.motion:
				n.material_override.set_shader_parameter("motion",motion)
				state.motion=motion
		n.position=xyz(p,3.8+0.12*sin(clock*3+e.id) if e.air else 0.066)
		n.rotation.y=lerp_angle(n.rotation.y,angle(e),1-exp(-delta*(9.0 if e.r>0.8 else 15.0)))
		if climate.night>.01 and not distant and lit<lamps.size() and not e.build:
			if ((e.k in ["hq","turret"] and not sim.teams[e.side].low) or (not e.base and not e.air and e.r>.5)) and camera.is_position_in_frustum(n.position):
				light_unit(lamps[lit],e,n,now)
				lit+=1
		if state.flag:
			if state.owner_id!=e.side:
				state.owner_id=e.side
				state.flag.mesh=models.model("banner",sim.faction(e.side))
			state.flag.rotation.y=.18*sin(now*3.+e.id)
		elif e.base: update_building(state,e,now)
		var part=state.part
		if part:
			match e.k:
				"derrick": part.rotation.z=.27*sin(now*2.7+e.id)
				"rig":
					part.visible=e.cargo>0
					if part.visible:
						var load_ratio=e.cargo/float(sim.capacity(e.side))
						var filling=1.-maxf(0.,e.wait-alpha)/25.
						part.scale=Vector3.ONE*.32*sqrt(load_ratio)*lerpf(.18,1.,filling)
				"plant":
					for fan in part.get_children(): fan.rotation.y=clock*5
				"heli":
					part.rotation.y=clock*29
					state.tail.rotation.x=clock*41
				_: part.rotation.y=clock*1.3
		if emit:
			if e.base and not e.build and e.hp<e.maxhp*.6:
				var base=n.position+Vector3(rng.randf_range(-1,1),2.6,rng.randf_range(-1,1))
				if e.hp<e.maxhp*.35:
					burst(base,Color("ff8326"),1.25,.78,Vector3.UP*2,true)
				burst(base,Color("413a39"),1.65,4.,Vector3(.62,1.55,.18))
			elif e.hp<e.maxhp*0.48 and not e.build:
				burst(n.position+Vector3.UP,Color("484241"),0.76,1.5,Vector3(rng.randf_range(0,1),2,0.2))
			elif e.build or (e.p!=e.prev and e.r>0.5):
				var wake=n.basis.z*0.76 if stride else Vector3.ZERO
				burst(n.position+Vector3.UP*0.25+wake,dust if not e.air else Color("ffd051"),0.58,0.48,Vector3.UP*0.82+wake)
				if close and stride and not sim.nav.road(p):
					burst(n.position+wake+n.basis.x*0.52,dust,0.48,0.65,wake+Vector3.UP*0.48)
	for i in range(lit,lamps.size()): lamps[i].visible=false
	if particles.size(): update_particles(delta)
	while debris.size() and debris.front()[1]<clock: debris.pop_front()[0].queue_free()

func update_building(state:Visual,e,now:float):
	var team=sim.teams[e.side]
	var body=state.body
	var live=e.side>=0 and not e.build and not team.low
	if state.powered!=live:
		state.powered=live
		body.material_override.set_shader_parameter("powered",live)
	if state.part: state.part.visible=not e.build
	if state.door: state.door.visible=not e.build
	if state.belt: state.belt.visible=not e.build
	if state.scaffold:
		var progress=1.-float(e.build)/e.duration
		state.crane.rotation.y=-.83+.58*sin(now*1.6)
		state.scaffold.visible=progress>.12 and progress<.9
		var height=.36+body.mesh.get_aabb().size.y*smoothstep(.22,.94,progress)
		body.material_override.set_shader_parameter("build_height",height if e.build else 100.)
		if e.build: return
		state.scaffold.queue_free()
		state.crane.queue_free()
		state.scaffold=null
		state.crane=null
	if state.door:
		var open=1.-smoothstep(.72,1.33,now-e.get("door_tick",-100)/float(sim.RATE))
		if e.queue:
			var remaining=sim.duration(e.queue[0],e.side)-e.work
			open=maxf(open,1.-smoothstep(0,9,remaining))
		state.door.scale.y=maxf(.01,1.-open)
	if state.belt:
		var age=now-e.get("delivery_tick",-100)/float(sim.RATE)
		state.parcel.visible=age<2.4
		if state.parcel.visible:
			state.parcel.position.x=lerpf(-.8,.8,clampf(age/2.4,0,1))
	if not state.upgrade:
		var tech=UPGRADES.get(e.k,"")
		if tech and team.tech.has(tech):
			state.upgrade=instance(models.model(tech,sim.faction(e.side)),body)
			state.upgrade.position=Vector3(0,{"plant":3.55,"factory":3.36,"supply":2.46}[e.k],.77)

const UPGRADES={"plant":"grid","factory":"automation","supply":"freight"}
