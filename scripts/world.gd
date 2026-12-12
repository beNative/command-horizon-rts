extends Node3D
const Models=preload("models.gd")
const Landscape=preload("landscape.gd")
const Desert=preload("../shaders/desert.gdshader")
var models
var tracks=preload("tracks.gd").new()
var nodes={}
var deposits=[]
var sim
var mat=ShaderMaterial.new()
var sand
var ghost
var sun=DirectionalLight3D.new()
var sight
var clock=0.0
var fog_tick=-1
var debris=[]
var particles=[]
const MAX_PARTICLES=450
var spark_mesh=SphereMesh.new()
var batches=[]
var preview=false
var distant=false
var close=true
var accents=[]
var timer=0.0
var rng=RandomNumberGenerator.new()

func setup(s,menu,assets):
	models=assets.models
	var region=s.maps[s.theater]
	sim=s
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
	var patch=Color(region.patch)
	sand.set_shader_parameter("patch_color",Vector3(patch.r,patch.g,patch.b))
	sand.set_shader_parameter("farmland",region.theme=="meadow")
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
	if not assets.maps.has(s.theater):
		var land=Landscape.new()
		var terrain=s.Navigation.new(s.maps[s.theater])
		for p in s.HQ: terrain.occupy(p,s.db.hq.r,true)
		var meshes=land.build(terrain,s.theater,region)
		if assets.maps.size()>=2: assets.maps.erase(assets.maps.keys().front())
		assets.maps[s.theater]={"meshes":meshes,"fine":land.fine_meshes,"soil":ImageTexture.create_from_image(land.shade)}
	var cached=assets.maps[s.theater]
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
	var rotor
	if e.k in ["hq","radar","heli"]:
		rotor=instance(models.model("rotor" if e.k=="heli" else "dish",t),n)
		rotor.position.y=0.89 if e.k=="heli" else 3.2
	elif e.k=="plant":
		rotor=Node3D.new()
		n.add_child(rotor)
		for a in [-0.88,0.88]: instance(models.model("fan",t),rotor).position=Vector3(a,3.24,0)
	elif e.k=="rig":
		rotor=instance(models.model("ore",t),n)
		rotor.scale=Vector3.ONE*0.32
		rotor.position=Vector3(0,1.29,0.52)
	nodes[e.id]=[n,rotor]
	n.rotation.y=angle(e)

func display_point(e) -> Vector2:
	if e.base or not nodes.has(e.id): return e.p
	var p:Vector3=nodes[e.id][0].position
	return Vector2(p.x,p.z)

func angle(e):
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

func update(delta,alpha):
	clock+=delta
	sand.set_shader_parameter("river_time",clock)
	tracks.shader_material.set_shader_parameter("clock",clock)
	timer+=delta
	var emit=timer>0.15
	if emit: timer=0
	if fog_tick!=sim.sight_revision:
		sight.update(sim.fog[0])
		fog_tick=sim.sight_revision
	for i in deposits.size():
		deposits[i].visible=sim.nav.seams[i].ore>0
	for id in nodes.keys():
		if not sim.entities.has(id):
			nodes[id][0].queue_free()
			nodes.erase(id)
			tracks.last.erase(id)
	var span=get_viewport().get_camera_3d().size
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
		var n=nodes[e.id][0]
		if was_distant!=distant or was_close!=close: n.mesh=mesh_for(e)
		n.visible=preview or sim.visible(0,e)
		if not n.visible:
			tracks.last.erase(e.id)
			continue
		var p=e.prev.lerp(e.p,alpha) if not e.base else e.p
		if not e.base and not e.air and e.r>0.5 and e.prev!=e.p: tracks.mark(e,p,clock,sim.nav.river_x(p.y))
		n.position=xyz(p,3.8+0.12*sin(clock*3+e.id) if e.air else 0.066)
		n.rotation.y=lerp_angle(n.rotation.y,angle(e),1-exp(-delta*(9.0 if e.r>0.8 else 15.0)))
		if e.base: n.scale.y=1.0-0.91*e.build/e.duration
		var part=nodes[e.id][1]
		if part:
			match e.k:
				"rig": part.visible=e.cargo>0
				"plant":
					for fan in part.get_children(): fan.rotation.y=clock*5
				_: part.rotation.y=clock*(29 if e.k=="heli" else 1.3)
		if emit:
			if e.hp<e.maxhp*0.48 and not e.build:
				burst(n.position+Vector3.UP,Color("484241"),0.76,1.5,Vector3(rng.randf_range(0,1),2,0.2))
			elif e.build or (e.p!=e.prev and e.r>0.5):
				burst(n.position+Vector3.UP*0.25,Color("dfbd8b") if not e.air else Color("ffd051"),0.58,0.48,Vector3.UP*0.82)
	if particles.size(): update_particles(delta)
	while debris.size() and debris.front()[1]<clock: debris.pop_front()[0].queue_free()
