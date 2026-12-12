extends RefCounted

# Accumulate flat-shaded facets into one surface per model, in world units.
var vertices:=PackedVector3Array()
var normals:=PackedVector3Array()
var colors:=PackedColorArray()

# Optional animation channel. Mark complete facets so shared meshes stay immutable.
var motion:=PackedVector2Array()
enum Joint { STATIC, WHEEL, LEG, TREAD, WIND, CASCADE }

func tag(start:int,joint:Joint,value:float):
	motion.resize(vertices.size())
	for i in range(start,vertices.size()): motion[i]=Vector2(joint,value)

func tri(a:Vector3,b:Vector3,c:Vector3,tint:Color):
	var n=(c-a).cross(b-a).normalized()
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	for i in 3:
		normals.append(n)
		colors.append(tint)

func solid(center:Vector3,points:Array,height:float,tint:Color,taper=1.0,rot=Vector3.ZERO):
	var basis=Basis.from_euler(rot)
	var up=basis.y*(height/2)
	var lo=[]
	var hi=[]
	for p in points:
		var offset=basis*Vector3(p.x,0,p.y)
		lo.append(center-up+offset)
		hi.append(center+up+offset*taper)
	for i in points.size():
		var j=(i+1)%points.size()
		tri(lo[i],lo[j],hi[j],tint)
		tri(lo[i],hi[j],hi[i],tint)
		if i>=2:
			tri(hi[0],hi[i-1],hi[i],tint)
			tri(lo[0],lo[i],lo[i-1],tint)

func box(x,y,z,w,h,d,c,cut=0.0,taper=1.0,rot=Vector3.ZERO):
	var a=w/2.0
	var b=d/2.0
	var q=minf(cut,minf(a,b)*0.9)
	var corners=[Vector2(-a,-b),Vector2(a,-b),Vector2(a,b),Vector2(-a,b)]
	if q>0:
		corners=[Vector2(-a+q,-b),Vector2(a-q,-b),Vector2(a,-b+q),Vector2(a,b-q),Vector2(a-q,b),Vector2(-a+q,b),Vector2(-a,b-q),Vector2(-a,-b+q)]
	solid(Vector3(x,y,z),corners,h,c,taper,rot)

func cyl(x,y,z,r,h,c,n=10,taper=1.0,rot=Vector3.ZERO):
	var ring=[]
	for i in n: ring.append(Vector2.from_angle(i*TAU/n)*r)
	solid(Vector3(x,y,z),ring,h,c,taper,rot)

func finish():
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=vertices
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	if not motion.is_empty():
		motion.resize(vertices.size())
		a[Mesh.ARRAY_TEX_UV]=motion
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return mesh

# Sweep a round section between arbitrary points. Used by handrails, braces,
# pipework and trees, which have different local axes on the same model.
func rod(a:Vector3,b:Vector3,radius:float,color:Color,n:=6,end_scale:=1.0):
	var axis=b-a
	var y=axis.normalized()
	var x=y.cross(Vector3.FORWARD if absf(y.z)<0.95 else Vector3.RIGHT).normalized()
	var z=x.cross(y)
	var lo=[]
	var hi=[]
	for i in n:
		var theta=i*TAU/n
		var d=(x*cos(theta)+z*sin(theta))*radius
		lo.append(a+d)
		hi.append(b+d*end_scale)
	for i in n:
		var j=(i+1)%n
		tri(lo[i],lo[j],hi[j],color)
		tri(lo[i],hi[j],hi[i],color)
		if i>=2:
			tri(hi[0],hi[i-1],hi[i],color)
			tri(lo[0],lo[i],lo[i-1],color)

func quad(a,b,c,d,color):
	tri(a,b,c,color)
	tri(a,c,d,color)

func hoop(center:Vector3,radius:float,thickness:float,color:Color,n:=16):
	for i in n:
		var angle=i*TAU/n
		var a=center+Vector3(cos(angle),0,sin(angle))*radius
		var b=center+Vector3(cos(angle+TAU/n),0,sin(angle+TAU/n))*radius
		rod(a,b,thickness,color,5)

# Angular panel with rolled edges and a bright upper lip.
func panel(x,y,z,w,h,d,c,rot=Vector3.ZERO):
	var lip=minf(minf(w,d)*0.12,h*0.24)
	var cut=minf(w,d)*0.15
	box(x,y-h*0.38,z,w,lip,d,c.darkened(0.38),cut,1.0,rot)
	box(x,y,z,w,h*0.71,d,c,cut,0.98,rot)
	box(x,y+h*0.4,z,w*0.98,h*0.2,d*0.98,c.lightened(0.12),cut,0.89,rot)
