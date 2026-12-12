extends RefCounted
const Geometry=preload("geometry.gd")
var g=Geometry.new()
var rng=RandomNumberGenerator.new()
const Scenery=preload("scenery.gd")
var scenery
var region
var stone:Color
var soil:Color
var theme:String
const IRON=Color("41464a")
const RUST=Color("a14b31")
const GOLD=Color("e7a036")
const ASH=Color("b9a98b")
var tiles={}
var accents={}
var fine_meshes=[]
var sites={}
var decks={}
var shade=Image.create(896,896,false,Image.FORMAT_RGBA8)
var stamps={}


# Batch static props spatially so a close camera only submits nearby detail.
func tile(x,z,batches=tiles):
	var key=Vector2i(floori(x/24.0),floori(z/24.0))
	if not batches.has(key): batches[key]=Geometry.new()
	g=batches[key]

func stain(x,z,r):
	var n=maxi(4,roundi(r*8))
	if not stamps.has(n):
		var img=Image.create(n*2,n*2,false,Image.FORMAT_RGBA8)
		for j in n*2:
			for i in n*2:
				var falloff=1-smoothstep(0.18,1,Vector2(i-n,j-n).length()/n)
				img.set_pixel(i,j,Color(0.43,0.26,0.21,falloff*minf(0.47,r*0.085)))
		stamps[n]=img
	shade.blend_rect(stamps[n],Rect2i(0,0,n*2,n*2),Vector2i(roundi(x*8)-n,roundi(z*8)-n))

func build(nav,index,data):
	rng.seed=341+index
	region=data
	theme=data.theme
	stone=Color(data.stone)
	soil=Color(data.soil)
	scenery=Scenery.new(rng,theme)
	shade.fill(Color.WHITE)
	var ground=g
	for seam in nav.seams: stain(seam.p.x,seam.p.y,3.8)
	for side in [-1,1]:
		for z in 114:
			var x=nav.river_x(z)+side*3.4
			var height=rng.randf_range(-0.2,0)
			var radius=rng.randf_range(0.46,0.91)
			if not nav.road(Vector2(x,z-1)) and not nav.road(Vector2(x,z+1)):
				tile(x,z)
				boulder(x,height,z,radius,rng.randf_range(0.27,0.69),stone)
				if z%3==0 and theme not in ["snow","basalt","port"]: shrub(x,z,0.84,true)
				if z%5==1:
					for n in 5: boulder(x-side*rng.randf_range(0.3,1.22),-0.18,z+rng.randf(),rng.randf_range(0.12,0.42),0.26,stone.lightened(0.09))
	g=ground
	for b in nav.bridges:
		for side in [-1,1]:
			scenery.approach(g,56+side*6.2,b+side*3.23,side)
		var approach=(nav.road_start+52.5)*0.5
		road(approach,b,52.5-nav.road_start,0.0)
		road(112-approach,b,52.5-nav.road_start,0.0)
		g=Geometry.new()
		if theme in ["meadow","autumn","tropic","snow","port"]:
			scenery.bridge(g,b)
			decks[b]=g.finish()
			g=ground
			continue
		g.box(56,0.008,b,9,0.1,7.65,Color("625e56"),0.1)
		for a in [-1,1]:
			g.box(56,0.26,b+a*3.63,9.3,0.49,0.26,Color("968674"))
			for x in range(52,61,2):
				g.box(x,0.54,b+a*3.63,0.56,0.36,0.35,Color("e5a331"))
		for i in 9: g.box(52+i,0.07,b,0.93,0.05,6.95,Color("847d6c"))
		for i in 5: g.box(52+i*2,0.106,b,0.92,0.02,0.12,Color("f6cb82"))
		crossing(b)
		decks[b]=g.finish()
		g=ground
	for x in [nav.lane,112-nav.lane]:
		road(x,56,112,PI/2)
		if theme=="port": scenery.railway(g,x)
	if theme in ["snow","tropic","autumn"]: falls(nav.river_x(0))
	for i in nav.hills.size():
		var h=nav.hills[i]
		tile(h.x,h.z)
		if i>=nav.rock_count:
			stain(h.x,h.z,h.y*1.52)
			lot(i,h,0)
			continue
		var wooded=theme in ["snow","meadow","autumn","tropic"]
		var top=wooded_hill(h.x,h.z,h.y) if wooded else mesa(h.x,h.z,h.y)
		if theme in ["oasis","copper"]:
			if i in [4,5]: works(h.x,top,h.z)
			elif nav.cliff_site(i): lot(i,h,top)
		elif wooded:
			grove(h.x,h.z,h.y,top)
		elif theme=="basalt":
			for j in 9:
				var p=Vector2.from_angle(j*2.4)*h.y*rng.randf_range(0.12,0.47)
				g.cyl(h.x+p.x,top,h.z+p.y,rng.randf_range(0.36,0.83),rng.randf_range(0.9,3.8),stone,6,0.86)
	for i in range(-5,120,6):
		for j in [-5,117]:
			tile(i,j)
			var mouth=absf(i-nav.river_x(clampf(j,0,112)))<6.5
			if not mouth: mesa(i,j,rng.randf_range(5.1,6.8),true)
			if theme in ["snow","meadow","autumn","tropic"]:
				for n in 4:
					var z=1 if j<0 else 111
					if not nav.near_river(Vector2(i+n*1.4,z),0.7):
						tree(i+n*1.4,0,z,rng.randf_range(3.2,5.3))
			tile(j,i)
			mesa(j,i,rng.randf_range(5.1,6.8),true)
			if theme in ["snow","meadow","autumn","tropic"]:
				for n in 4: tree(1 if j<0 else 111,0,i+n*1.4,rng.randf_range(3.2,5.3))
	for i in 770:
		var p=Vector2(rng.randf_range(0,112),rng.randf_range(0,112))
		if not nav.passable(p) or nav.road(p): continue
		tile(p.x,p.y,accents)
		var r=rng.randf_range(0.065,0.24)
		if theme!="port": stain(p.x,p.y,r*2.7)
		for a in 4:
			boulder(p.x+rng.randf_range(-0.49,0.49),0,p.y+rng.randf_range(-0.48,0.48),r*(1-a*0.2),r*0.62,stone.lightened(0.11))
		if theme not in ["basalt","port","snow"] and i%2==0: shrub(p.x,p.y,r*3.25)
		if theme in ["autumn","tropic","meadow"]:
			for j in 4:
				shrub(p.x+rng.randf_range(-1,1),p.y+rng.randf_range(-1,1),r*2.9)
	for i in 105:
		var z=rng.randf_range(3,109)
		var side=1 if i%2 else -1
		var x=nav.river_x(z)+side*rng.randf_range(3.9,5.25) if i<62 else 56+side*rng.randf_range(51,54)
		var p=Vector2(x,z)
		if nav.road(p) or not nav.passable(p): continue
		tile(x,z)
		if theme in ["snow","meadow","autumn","tropic","oasis"]:
			tree(x,0,z,rng.randf_range(1.7,3.8))
		else: boulder(x,0,z,0.73,0.58,stone)
	if theme in ["oasis","tropic"]:
		for p in [Vector2(12,80),Vector2(100,32),Vector2(31,95),Vector2(81,17)]:
			for i in 3: palm(p.x+i*1.36,p.y+sin(i*7.1)*2.1)
	g=ground
	# All bank strips use the same interpolated centerline as navigation.
	for z in range(-2,114):
		var x0=nav.river_x(z)
		var x1=nav.river_x(z+1)
		var strip=[[-2,-0.005],[x0-3.54,-0.005],[x0-3.1,-0.24],[x0+3.1,-0.24],[x0+3.54,-0.005],[114,-0.005]]
		for j in [0,1,3,4]:
			var a=strip[j]
			var b=strip[j+1]
			var shift=x1-x0
			g.quad(Vector3(a[0],a[1],z),Vector3(b[0],b[1],z),Vector3(b[0]+(shift if j<4 else 0),b[1],z+1),Vector3(a[0]+(shift if j>0 else 0),a[1],z+1),soil if j in [0,4] else stone)
		g.quad(Vector3(x0-3.48,-0.12,z),Vector3(x0+3.48,-0.12,z),Vector3(x1+3.48,-0.12,z+1),Vector3(x1-3.48,-0.12,z+1),Color(region.water))
	g.box(56,-0.36,56,260,0.12,260,stone.darkened(0.35))
	for entry in data.get("trees",[]):
		var pos=Vector2(entry[0],entry[1])
		for center in [pos,Vector2(112,112)-pos]:
			tile(center.x,center.y)
			for j in 5: tree(center.x+sin(j*2.4)*1.6,0,center.y+cos(j*2.4)*1.6,3+j*.31)
	var meshes=[ground.finish()]
	for batch in tiles.values():
		if not batch.vertices.is_empty(): meshes.append(batch.finish())
	for batch in accents.values(): fine_meshes.append(batch.finish())
	shade.generate_mipmaps()
	return meshes

func lot(index,h,y):
	var original=g
	g=Geometry.new()
	if y>0:
		scenery.cottage(g,0,0,Color("8d5435"))
	elif theme=="basalt":
		works(0,0,0)
	else:
		scenery.site(g,0,0,h.y,h.x>56)
	var rubble=Geometry.new()
	scenery.ruins(rubble,0,0,2.1 if y>0 else h.y)
	sites[index]=[Vector3(h.x,y,h.z),g.finish(),rubble.finish()]
	g=original

func tree(x,y,z,height):
	stain(x,z,height*0.63)
	if theme in ["oasis","tropic"]: palm(x,z,y)
	elif theme=="snow" or (theme=="meadow" and rng.randf()<0.45): scenery.pine(g,x,y,z,height)
	else: scenery.broadleaf(g,x,y,z,height)

func wooded_hill(x,z,r):
	var h=r*rng.randf_range(0.29,0.47)
	if theme=="snow": h*=1.6
	stain(x,z,r*1.52)
	var center=Vector3(x,h,z)
	var previous=[]
	var count=23
	for step in range(1,8):
		var f=step/7.0
		var ring=[]
		for j in count:
			var dir=Vector2.from_angle((j+rng.randf_range(-0.2,0.2))*TAU/count)
			var p=dir*r*f*rng.randf_range(0.94,1.08)
			var height=h*(1-f*f)+rng.randf_range(-0.12,0.1)
			ring.append(Vector3(x+p.x,-0.16 if step==7 else height,z+p.y))
		for j in count:
			var k=(j+1)%count
			var c=soil.lerp(stone,rng.randf_range(0.03,0.16)+f*0.19)
			if step==1: g.tri(center,ring[j],ring[k],c)
			else: g.quad(previous[j],ring[j],ring[k],previous[k],c)
			if step in [4,6] and rng.randf()<0.63:
				var p=ring[j]
				var size=rng.randf_range(0.39,1.36)
				boulder(p.x,p.y-0.26,p.z,size,size*rng.randf_range(0.67,1.5),stone)
		previous=ring
	return h

func grove(x,z,r,h):
	# Tall stands grow on inaccessible slopes, leaving build plots legible.
	for j in (6 if theme=="tropic" else 14):
		var distance=rng.randf_range(0.06,0.81)
		var p=Vector2.from_angle(j*2.4)*r*distance
		tree(x+p.x,h*(1.0-distance*distance)-0.43,z+p.y,rng.randf_range(2.55,4.72))
		if j%2==0:
			var foot=Vector2.from_angle(j*2.4)*r*0.99
			tree(x+foot.x,0,z+foot.y,rng.randf_range(1.8,3.48))

func crossing(b):
	var steel=Color("4a5051")
	var ochre=Color("e1a340")
	for a in [-1,1]:
		g.box(56,0.114,b+a*3.1,8.9,0.025,0.08,Color("e3cb9c"))
		g.box(56,0.55,b+a*3.63,9.12,0.11,0.16,steel)
		var railing=b+a*3.68
		for i in 4:
			var start=Vector3(52+i*2,0.53,railing)
			var apex=start+Vector3(1,0.76,0)
			g.rod(start,apex,0.082,steel,4)
			g.rod(apex,start+Vector3(2,0,0),0.082,steel,4)
			g.rod(start+Vector3(1,0,0),apex,0.06,ochre,4)
			g.cyl(apex.x,apex.y,apex.z,0.124,0.25,steel,8,1,Vector3(PI/2,0,0))
		g.box(56,1.29,railing,6.17,0.093,0.115,steel)
		g.box(56,0.82,railing,8.35,0.06,0.073,ochre)
		for i in 8:
			g.box(52.5+i,0.116,b+a*2.83,0.12,0.02,0.13,steel)
			g.box(52.5+i,0.36,b+a*3.63,0.29,0.4,0.31,steel,0,1,Vector3(0,0,-0.43))
		for x in [51.5,60.5]:
			var z=b+a*3.65
			g.box(x,0.36,z,0.83,0.8,0.73,Color("756d61"),0.08,0.8)
			g.cyl(x,1.22,z,0.106,1.45,steel,8)
			g.cyl(x,1.72,z,0.129,0.19,ochre,8)
			g.box(x,2.02,z-a*0.22,0.57,0.29,0.79,steel,0.09)
			g.box(x,1.96,z-a*0.62,0.43,0.14,0.075,Color("fff1b8"))
			for j in 4:
				g.box(x,0.093,b+a*(0.6+j*0.67),0.59,0.03,0.32,ochre,0,1,Vector3(0,0.41*a,0))
	for x in [46,66]:
		for a in [-1,1]:
			var z=b+a*2.58
			g.box(x,0.34,z,0.17,0.68,0.18,steel)
			g.box(x,0.73,z,0.23,0.24,0.22,ochre)

func road(x,z,length,yaw):
	var rot=Vector3(0,yaw,0)
	var dir=Vector2.from_angle(PI/2-yaw)
	var lift=yaw*0.007
	g.box(x,lift,z,length,0.012,5.1,Color(region.road).lerp(soil,0.54),0,1,rot)
	g.box(x,lift+0.006,z,length,0.012,4.1,Color(region.road),0,1,rot)
	for off in [-1.6,-0.73,0.73,1.6]:
		g.box(x+dir.x*off,lift+0.014,z+dir.y*off,length,0.01,0.25,Color(region.road).darkened(0.13),0,1,rot)
	var along=Vector2.from_angle(-yaw)
	for i in floori(length/3.0):
		var spot=Vector2(x,z)+along*(i*3-length*0.5+1.65)
		if i%4==1:
			var scar=spot+dir*1.12
			g.cyl(scar.x,lift+0.023,scar.y,0.32,0.007,Color(region.road).darkened(0.35),7)
			g.cyl(scar.x+0.045,lift+0.028,scar.y,0.23,0.005,Color(region.road).darkened(0.19),6)
		if theme not in ["tropic","meadow","autumn"]:
			g.box(spot.x,lift+0.025,spot.y,1.38,0.012,0.11,Color("d9ca9e"),0,1,rot)
		for a in [-1,1]:
			var edge=spot+dir*a*2.06
			g.box(edge.x,lift+0.021,edge.y,2.94,0.012,0.066,Color(region.road).darkened(0.2),0,1,rot)

func boulder(x,y,z,r,h,c):
	var points=[]
	var phase=rng.randf()
	for i in 6:
		var v=Vector2.from_angle(phase+i*PI/3)*r*rng.randf_range(0.79,1.18)
		points.append(Vector2(v.x,v.y*0.84))
	g.solid(Vector3(x,y+h*0.32,z),points,h,c.darkened(rng.randf()*0.16),rng.randf_range(0.46,0.86),Vector3(rng.randf_range(-0.33,0.33),0,rng.randf_range(-0.31,0.31)))

func mesa(x,z,r,rim=false):
	var height=r*rng.randf_range(0.54,0.83)
	if theme in ["tropic","meadow","autumn","port"]: height*=0.52
	if theme=="snow" and rim: height*=1.8
	if not rim: stain(x,z,r*1.52)
	var angles=[]
	var count=12 if rim else 26
	for i in count:
		var angle=(i+rng.randf_range(-0.24,0.24))*TAU/count
		var distance=r*rng.randf_range(0.81,1.06)
		angles.append(Vector3(cos(angle)*distance,rng.randf_range(-0.059,0.052),sin(angle)*distance))
	var previous=[]
	# The same fractures run through several layers. Recessed seams have
	# independent offsets to break up parallel bands at close range.
	for layer in [[-0.09,1.08,"784734"],[0.17,0.965,"794b36"],[0.27,0.862,"9f5d40"],[0.32,0.889,"773e32"],[0.54,0.85,"a05d43"],[0.63,0.745,"ba7750"],[0.69,0.72,"8b4e39"],[0.758,0.786,"774131"],[0.955,0.724,"ab6746"],[1.0,0.652,"c48a59"]]:
		var ring=[]
		for v in angles:
			var extent=layer[1]+rng.randf_range(-0.049,0.04)
			ring.append(Vector3(x+v.x*extent,height*(layer[0]+v.y),z+v.z*extent))
		if not previous.is_empty():
			for j in count:
				var b=(j+1)%count
				var tint=stone.lightened((Color(layer[2]).r-0.42)*0.54).darkened(rng.randf()*0.14)
				if theme=="snow" and layer[0]>0.83: tint=soil.lerp(stone,rng.randf()*0.34)
				elif theme in ["meadow","tropic","autumn"] and layer[0]>0.69: tint=soil.darkened(rng.randf()*0.3)
				g.quad(previous[j],previous[b],ring[b],ring[j],tint)
		previous=ring
	for j in count:
		g.tri(Vector3(x,height,z),previous[j],previous[(j+1)%count],soil.darkened(0.07))
		if rim: continue
		var p=angles[j]
		var size=rng.randf_range(0.25,0.91)
		boulder(x+p.x,0,z+p.z,size,size*rng.randf_range(0.6,1.7),stone)
		if j%2==0:
			boulder(x+p.x*0.81,height*0.16,z+p.z*0.81,size*1.21,height*rng.randf_range(0.45,0.93),stone)
			boulder(x+p.x*0.52,height-0.15,z+p.z*0.52,size*0.66,size*0.47,soil.darkened(0.16))
		if j%4==0 and theme not in ["snow","port","basalt"]: shrub(x+p.x*1.09,z+p.z*1.09,0.9)
	return height

func blade(a,b,c,color):
	var start=g.vertices.size()
	g.tri(a,b,c,color)
	g.tri(c,b,a,color.darkened(0.12))
	g.tag(start,Geometry.Joint.WIND,1.0)

func shrub(x,z,size,reed=false):
	stain(x,z,size*0.93)
	for i in 14:
		var f=Vector3(cos(i*2.4),0,sin(i*2.4))
		var p=Vector3(x,0,z)+f*size*rng.randf_range(0,0.25)
		var edge=Vector3(-f.z,0,f.x)*size*0.055
		var color=[Color("897634"),Color("cda64a"),Color("677042")][i%3]
		if theme in ["meadow","tropic","autumn"]: color=soil.darkened(rng.randf_range(0.08,0.45))
		if reed: color=Color("5b7346").lightened(rng.randf()*0.19)
		var tip=p+size*(f*rng.randf_range(0.05,0.45)+Vector3.UP*rng.randf_range(0.19,0.87 if reed else 0.59))
		blade(p-edge,tip,p+edge,color)

func palm(x,z,y=0.0):
	tile(x,z)
	stain(x,z,2)
	if y==0: shrub(x,z,1.22,true)
	var height=rng.randf_range(2.15,3.64)
	var bend=Vector3(rng.randf_range(-0.74,0.74),0,rng.randf_range(-0.74,0.74))
	var crown=Vector3(x,y,z)
	for i in 11:
		var t=(i+1)/11.0
		var q=Vector3(x,y+height*t,z)+bend*sin(t*PI*0.65)
		g.rod(crown,q,0.18-t*0.063,Color("68422d") if i%2 else Color("8c5635"),7,0.77)
		crown=q
	for i in 13:
		var f=Vector3(cos(i*2.4),0,sin(i*2.4))
		var side=Vector3(-f.z,0,f.x)
		var reach=rng.randf_range(1.37,2.09)*(1-i*0.027)
		var lift=rng.randf_range(-0.91,-0.43)+i*0.126
		var c=[Color("425e32"),Color("607b3d"),Color("839541"),Color("385832")][i%4]
		var last=crown
		for j in 8:
			var t=(j+1)/8.0
			var q=crown+f*reach*t+Vector3.UP*(lift*t+sin(t*PI)*0.46)
			var width=0.28*sin(t*2.91)+0.085
			var tip=q+f*0.18-Vector3.UP*width*0.58
			g.quad(last-side*0.042,q-side*0.034,q+side*0.034,last+side*0.042,c.lightened(0.14))
			for a in [-1,1]:
				var end=tip+side*a*width
				blade(last-f*0.09,q+f*0.083,end,c.lightened(0.06 if a==1 else 0.0))
			last=q

func works(x,y,z):
	# A disused pumping station on the inaccessible ridge.
	g.box(x,y,z,4.18,0.46,3.26,IRON,0.19)
	g.box(x,y+0.24,z,4.09,0.062,3.18,ASH,0.17)
	for a in [-1,1]:
		var cx=x+0.85*a
		g.cyl(cx,y+1.47,z,0.724,2.56,RUST,16)
		g.cyl(cx,y+2.27,z,0.73,0.42,ASH,16)
		g.cyl(cx,y+2.84,z,0.743,0.17,ASH,16,0.5)
		g.cyl(cx,y+2.99,z,0.29,0.156,IRON,12)
		for h in [0.39,1.27,2.04,2.731]: g.hoop(Vector3(cx,y+h,z),0.732,0.04,IRON,16)
		for i in 10: g.box(cx,y+0.46+i*0.25,z+0.792,0.4,0.043,0.086,GOLD)
		for d in [-1,1]: g.cyl(cx+d*0.195,y+1.72,z+0.793,0.036,2.91,IRON,5)
		g.cyl(cx,y+3.33,z,0.125,0.71,IRON,8)
		for j in 3:
			var p=Vector3(x+a*1.78,y+0.37+j*1.13,z-0.94)
			g.rod(p,p+Vector3(0,1.13,0),0.073,IRON,5)
			g.rod(p,p+Vector3(-1.78*a,1.13,0),0.056,IRON,5)
		g.cyl(x+a*1.84,y+1.74,z+0.114,0.117,3.07,RUST,8)
		g.cyl(x+a*1.84,y+3.29,z+0.114,0.151,0.24,IRON,8)
	g.box(x,y+2.88,z+1.03,3.92,0.112,0.74,IRON,0.074)
	for i in 7: g.cyl(x+(i-3)*0.631,y+3.17,z+1.39,0.031,0.58,IRON,5)
	for h in [3.19,3.47]: g.box(x,y+h,z+1.39,3.86,0.048,0.053,GOLD)
	g.rod(Vector3(x-0.86,y+3.69,z),Vector3(x+0.86,y+3.69,z),0.13,IRON,8)
	g.box(x,y+3.68,z-0.94,3.8,0.206,0.38,RUST)
	g.cyl(x,y+2.64,z-0.94,0.063,4.83,IRON,6)
	g.cyl(x,y+5.057,z-0.94,0.098,0.22,Color("f34024"),7)

func falls(x):
	# A stepped lip feeds the navigational river at the upstream map edge.
	g.box(x,1.66,-0.46,6.6,3.76,1.3,stone,0.21)
	# Join the flow across adjacent ribbons and bend it forward at the lip.
	var start=g.vertices.size()
	var previous=[]
	for j in 33:
		var px=x+(j-16)*0.17
		var z=0.43+0.14*sin(j*0.68)+0.044*cos(j*2.7)
		var h=3.63+0.05*cos(j*1.6)
		var path=[]
		for level in 10:
			var t=level/9.0
			path.append(Vector3(px,h-(h+0.16)*t*t,z-0.64+1.36*t))
		if j:
			for k in 9:
				g.quad(previous[k],path[k],path[k+1],previous[k+1],Color(region.water))
		previous=path
	g.tag(start,Geometry.Joint.CASCADE,1)
	for a in [-1,1]:
		for j in 5:
			var px=x+a*(3.25+j*0.42)
			var py=0.27+sin(j)
			g.cyl(px,1.2,py,0.94,4.1+cos(j),stone,7,0.74)
			boulder(px,0,py+1.12,1.31,1.72,stone)
			boulder(px,2.4,py,1.03,1.55,stone.lightened(0.13))
		for j in 6:
			boulder(x+a*(2.14+j*0.21),-0.19,1.22+j*0.44,0.55,0.53,stone)
