extends MultiMeshInstance3D

# One pooled draw for the paired impressions, independent of army size.
const CAPACITY := 512
var cursor := 0
var last := {}
var shader_material := ShaderMaterial.new()

func setup(sight:Texture2D):
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shader_material.shader=preload("../shaders/tracks.gdshader")
	shader_material.set_shader_parameter("sight",sight)
	material_override=shader_material
	var quad=PlaneMesh.new()
	quad.size=Vector2.ONE
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data=true
	multimesh.mesh=quad
	multimesh.instance_count=CAPACITY
	multimesh.visible_instance_count=0
	multimesh.custom_aabb=AABB(Vector3(-2,-1,-2),Vector3(116,2,116))

func mark(e,p:Vector2,time:float,river_x:float):
	var old:Vector2=last.get(e.id,p)
	if not last.has(e.id) or absf(p.x-river_x)<5 or old.distance_to(p)>2.0:
		last[e.id]=p
		return
	var diff=p-old
	var length=diff.length()
	if length<0.52: return
	last[e.id]=p
	var mid=(old+p)*0.5
	var width=2.1 if e.k in ["tank","siege"] else 1.73
	var basis=Basis(Vector3.UP,atan2(diff.x,diff.y))*Basis.from_scale(Vector3(width,1,length+0.026))
	multimesh.set_instance_transform(cursor,Transform3D(basis,Vector3(mid.x,0.051,mid.y)))
	multimesh.set_instance_custom_data(cursor,Color(time,0.24,0,0))
	cursor=(cursor+1)%CAPACITY
	if multimesh.visible_instance_count<CAPACITY: multimesh.visible_instance_count+=1
