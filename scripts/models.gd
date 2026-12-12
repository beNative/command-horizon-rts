extends RefCounted
const Fabrication=preload("fabrication.gd")
const Geometry=preload("geometry.gd")
const DARK=Color("222c36")
const STEEL=Color("53616a")
const MINT_GLASS=Color("78dbdf")
const GLASS=Color("163c50")
const LAMP=Color("ffcc64")
const WHITE=Color("eff5eb")
const RUBBER=Color("25272a")
const AXLE=Vector3(0,0,PI/2)
const FORWARD=Vector3(PI/2,0,0)
var meshes={}
var g
var paint:Color
var trim:Color
var shade:Color

func model(k,team,r=1.0,distant=false,close=true):
	var key=k+team.color+team.hull+("_far" if distant else ("" if close else "_mid"))
	if meshes.has(key): return meshes[key]
	g=Geometry.new()
	paint=Color(team.hull)
	trim=Color(team.color)
	shade=paint.darkened(0.33)
	if distant:
		silhouette(k)
		meshes[key]=g.finish()
		return meshes[key]
	var detail=Fabrication.new(g,paint,trim)
	match k:
		"derrick","refinery","station","relaypost","depot","garage","hospital","beam","banner": preload("industry.gd").mesh(g,k,trim)
		"troop","lancer": soldier(k)
		"tank","rig","siege","scout","aa": car(k)
		"heli","jet","drone": aircraft(k)
		"scaffold":
			for a in [-1,1]:
				for b in [-1,1]:
					g.box(a,1.4,b,.045,2.8,.045,STEEL)
					for j in 3:
						var y=.42+j*.92
						g.box(a,y,0,.066,.094,2, LAMP if j==2 else STEEL)
						g.box(0,y,b,2,.094,.066,STEEL)
						g.rod(Vector3(-1,y,b),Vector3(1,y+.86,b),.021,STEEL)
			g.box(-.92,2.46,-.92,.17,4.92,.17,LAMP)
		"jib":
			g.box(.93,0,0,4.5,.16,.17,LAMP)
			g.box(-.81,-.14,0,.69,.43,.55,DARK)
			g.box(.12,.39,0,.25,.78,.26,STEEL)
			g.rod(Vector3(.12,.77,0),Vector3(3.12,.08,0),.026,STEEL)
			g.box(2.64,-.91,0,.037,1.82,.037,DARK)
			g.box(2.64,-1.85,0,.48,.29,.49,trim,.04)
		"shutter":
			g.box(0,-1,0,2.24,2,.092,STEEL)
			for j in 9: g.box(0,-.12-j*.21,.062,2.2,.048,.045,DARK)
			g.box(0,-1.92,.068,2.24,.15,.056,LAMP)
		"belt":
			g.box(0,0,0,1.9,.09,.55,DARK)
			for j in 12: g.box(-.88+j*.16,.061,0,.056,.055,.5,STEEL)
		"parcel":
			g.box(0,0,0,.41,.29,.42,trim,.04)
			for x in [-.12,.12]: g.box(x,0,0,.052,.31,.44,LAMP)
		"grid","automation","freight":
			for j in 3:
				g.box((j-1)*.34,0,0,.29,.47,.59,STEEL,.045)
				g.box((j-1)*.34,.26,0,.28,.09,.53,MINT_GLASS if k=="grid" else LAMP)
		"tail":
			for i in 3: g.box(0,0,0,0.06,0.88,0.088,STEEL,0,1,Vector3(i*PI/3,0,0))
		"rotor":
			for i in 3: g.box(0,0,0,3.8,0.038,0.095,DARK,0,1,Vector3(0,i*PI/3,0))
		"dish": detail.dish()
		"fan":
			for i in 3: g.box(0,0,0,1.3,0.06,0.18,STEEL,0,1,Vector3(0,i*PI/3,0))
		"ore":
			for i in 12:
				var p=Vector2.from_angle(i*2.4)*sqrt(i)*0.57
				var h=0.65+fmod(i*1.7,1.4)
				var col=[Color("19b598"),Color("60edd2"),Color("1e897c")][i%3]
				var base=Vector3(p.x,0.17,p.y)
				var axis=Vector3(p.x*0.24,1,p.y*0.24).normalized()
				g.rod(base,base+axis*h*0.72,0.46,col,6,0.75)
				g.rod(base+axis*h*0.72,base+axis*h,0.345,col.lightened(0.23),6,0.035)
				for a in [-1,1]:
					var chip=base+Vector3(a*0.51,0,0.31)
					g.rod(chip,chip+Vector3(0.14*a,0.44,0.16),0.185,col,5,0.08)
				g.cyl(p.x,0.14,p.y,0.8,0.4,Color("584c40"),6,0.8)
		"crater":
			for i in 4:
				g.cyl(0,.045+i*.009,0,1.42-i*.29,.012,Color("48322a").darkened(i*.18),13)
			for i in 12:
				g.box(cos(i*2.4)*1.24,.08,sin(i*2.4)*1.24,.36,.15,.23,Color("675349"),0,1,Vector3(.34,i,.28))
		"wreck":
			g.box(0,0.22,0,1.6,0.46,2.1,Color("403534"),0.25,0.77)
			g.box(0.35,0.47,0,0.85,0.45,1.2,DARK,0.1,0.89,Vector3(0.1,0.45,0.3))
			for a in [-1,1]:
				g.cyl(a*0.74,0.23,-0.61,0.29,0.34,RUBBER,10,1,AXLE)
				g.cyl(a*0.92,0.23,-0.61,0.14,0.04,STEEL,8,1,AXLE)
				g.box(a*0.67,0.54,0.42,0.15,0.22,1.13,Color("634837"),0,1,Vector3(0.3,a*0.41,a*0.64))
			for j in 9:
				g.box(sin(j*11.)*1.21,0.06,cos(j*5.)*1.4,0.31,0.13,0.21,STEEL.darkened(0.45),0,1,Vector3(0,j,0))
		_: structure(k,r)
	if k in ["hq","plant","camp","supply","factory","lab","strip","core"]:
		architecture(team,k,r)
		if k in ["hq","factory","lab"]:
			for a in [-1,1]:
				var x=a*r*.83
				if team.speed==1:
					g.rod(Vector3(x,.3,0),Vector3(x,3.8,0),.125,STEEL)
					g.box(x,3.69,0,.39,.09,1.53,MINT_GLASS,.06,1,Vector3(0,0,a*.33))
				elif team.speed<1:
					g.box(x,1.84,0,.92,3.36,1.54,shade,.21,.76)
					for i in 4: g.box(x,2.4+i*.22,0,.86,.09,1.53,trim,.08)
				else:
					g.cyl(x,1.61,0,.51,2.97,Color("94613e"),10)
					for h in [.6,2.7,3.12]: g.cyl(x,h,0,.55,.13,trim,10)
	if k in ["scout","tank","siege","aa","rig"]:
		vehicle_trim(team,k)
		if close:
			detail.vehicle(k)
			for a in [-1,1]:
				if team.speed<1:
					g.box(a*.89,.92,.17,.23,.47,1.23,shade,.08,.8)
				elif team.speed>1:
					g.cyl(a*.43,.89,.98,.17,.58,Color("ab6734"),8,1,AXLE)
				else:
					g.box(a*.53,.92,-.65,.21,.08,.68,MINT_GLASS,.04)
	elif k in ["hq","plant","camp","supply","factory","lab","strip","core","turret","radar"]:
		detail.building(k,r)
	elif close and k in ["lancer","troop"]:
		detail.suit()
	meshes[key]=g.finish()
	return meshes[key]

func soldier(k):
	g.box(0,0.79,0,0.51,0.61,0.34,trim,0.07,0.86)
	g.box(0,0.82,-0.17,0.36,0.35,0.08,shade,0.03,0.85)
	g.box(0,0.61,0,0.54,0.08,0.39,DARK,0.04)
	g.cyl(0,1.31,0,0.25,0.08,trim,8,0.88)
	g.box(0,1.25,-0.18,0.41,0.055,0.17,shade,0.035)
	g.box(0,0.84,0.25,0.4,0.48,0.22,shade)
	g.cyl(0,1.2,0,0.24,0.31,paint,7,0.8)
	g.box(0,1.19,-0.17,0.34,0.12,0.12,GLASS)
	for a in [-1,1]:
		var leg=g.vertices.size()
		g.box(a*0.14,0.28,a*0.08,0.19,0.56,0.2,DARK)
		g.box(a*0.14,0.09,a*0.08-0.045,0.22,0.15,0.32,RUBBER,0.045)
		g.box(a*0.14,0.33,a*0.08-0.105,0.17,0.15,0.06,shade,0.02)
		g.tag(leg,Geometry.Joint.LEG,a)
		g.box(a*0.29,1.02,0,0.2,0.17,0.29,trim,0.04,0.85)
		g.box(a*0.29,0.94,-0.13,0.16,0.2,0.49,paint)
	g.box(0.24,1.05,-0.4,0.15 if k=="troop" else 0.32,0.2,0.91,DARK)
	if k=="lancer": g.cyl(0.25,1.1,0.08,0.17,0.51,LAMP,7,1,FORWARD)

func car(k):
	var heavy=k in ["tank","siege"]
	var w=1.86 if heavy else 1.53
	var d=2.56 if heavy else (2.38 if k=="rig" else 1.93)
	for a in [-1,1]:
		var x=a*w*0.418
		if heavy:
			g.box(x,0.36,0,0.46,0.63,d,RUBBER,0.13)
			for i in 7: g.box(x,0.67,i*0.36-1.08,0.49,0.13,0.3,shade)
		for j in (5 if heavy else 3):
			var z=lerpf(-d*0.36,d*0.36,j/(4.0 if heavy else 2.0))
			var wheel=g.vertices.size()
			g.cyl(x,0.34,z,0.28 if heavy else 0.35,0.49,RUBBER,9,1,AXLE)
			g.cyl(x+a*0.25,0.34,z,0.17,0.04,STEEL,8,1,AXLE)
			g.tag(wheel,Geometry.Joint.WHEEL,z)
		g.box(x*0.78,0.71,-d*0.48,0.26,0.14,0.16,LAMP)
		g.box(a*w*0.26,0.65,d*0.49,0.2,0.12,0.08,Color("d34832"),0.02)
		g.box(a*w*0.28,0.42,d*0.5,0.19,0.1,0.16,STEEL,0.03)
		for j in 3:
			g.box(a*w*0.18,0.56+j*0.08,-d*0.50,0.28,0.038,0.05,DARK)
	g.box(0,0.57,0,w*0.83,0.54,d,paint,0.22,0.84)
	g.box(0,0.85,0,w*0.55,0.13,d*0.9,trim,0.12)
	if k=="rig":
		g.box(0,1,-0.71,1.26,0.85,0.89,trim,0.13,0.86)
		g.box(0,1.17,-0.77,1.24,0.29,0.86,GLASS,0.12,0.9)
		g.box(0,1.45,-0.76,1.23,0.14,0.91,paint,0.1)
		g.box(0,1.18,-1.19,0.055,0.33,0.04,STEEL)
		g.box(0,1.55,-0.63,0.61,0.08,0.42,shade,0.05)
		for a in [-1,1]:
			g.box(a*0.46,1.58,-0.9,0.14,0.13,0.17,LAMP,0.035)
			g.box(a*0.67,1.16,-0.98,0.22,0.05,0.05,DARK)
			g.box(a*0.78,1.18,-0.98,0.09,0.2,0.13,STEEL,0.025)
			g.box(a*0.43,0.94,1.21,0.21,0.38,0.12,DARK)
		g.box(0,0.77,-1.19,1.27,0.12,0.19,STEEL,0.04)
		g.box(0,1,0.5,1.41,0.56,1.37,shade,0.08,1.14)
		g.box(0,1.29,0.5,1.32,0.04,1.32,DARK)
		for x in [-0.74,0.74]:
			for i in 3: g.box(x,1,0.05+0.45*i,0.12,0.59,0.16,LAMP)
	elif k=="scout":
		g.box(0,1,-0.12,1,0.48,1.12,GLASS,0.16,0.71)
		g.box(0,1.27,-0.08,0.94,0.12,0.9,trim,0.1)
		g.box(0,1.4,-0.46,0.14,0.15,1,DARK)
		g.cyl(0.38,1.43,0.51,0.034,1.2,STEEL,5)
		g.box(0,1.05,-0.61,0.055,0.48,0.11,paint,0.01,1,Vector3(0.29,0,0))
		for i in 4: g.box(0,0.94,0.51+0.1*i,0.65,0.07,0.065,DARK)
		for a in [-1,1]: g.box(a*0.52,0.85,-0.19,0.13,0.11,0.7,shade,0.035)
	else:
		g.cyl(0,0.95,0.14,0.63,0.25,DARK)
		g.box(0,1.17,0.18,w*0.82,0.55,1.48,paint,0.29,0.73)
		g.box(0,1.46,0.18,0.52,0.09,1.08,trim,0.06)
		g.cyl(-0.34,1.48,0.39,0.21,0.1,shade,8)
		g.cyl(-0.34,1.54,0.39,0.14,0.04,DARK,8)
		g.box(0.39,1.47,0.29,0.21,0.12,0.37,STEEL,0.045)
		for i in 4: g.box(0,0.93,0.96+i*0.073,0.91,0.054,0.042,DARK)
		for a in [-1,1]: g.box(a*0.4,1.46,-0.24,0.15,0.045,0.21,trim)
		if k=="aa":
			for a in [-1,1]: g.box(a*0.56,1.6,-0.22,0.44,0.53,1.67,trim,0.07,1,Vector3(0.45,0,0))
		else:
			var angle=0.41 if k=="siege" else 0.04
			g.cyl(0,1.29+angle,-1.23,0.135,2.25,STEEL,8,1,Vector3(PI/2+angle,0,0))
			g.box(0,1.35+angle*2,-2.25,0.35,0.29,0.55,DARK,0.04,1,Vector3(angle,0,0))
			if k=="siege":
				for a in [-1,1]: g.box(a*0.84,1.17,0.42,0.24,1.22,1.6,trim,0.1)

func aircraft(k):
	g.box(0,0,0,1,0.8,2.9 if k!="drone" else 1.4,paint,0.38,0.74)
	g.box(0,0.36,-0.53,0.71,0.35,1.13,GLASS,0.19,0.62)
	g.box(0,0.535,-0.42,0.55,0.055,0.08,shade,0.02)
	for i in 4: g.box(0,0.41,0.19+i*0.1,0.55,0.045,0.055,STEEL)
	for a in [-1,1]:
		var span=2.09 if k=="jet" else 1.53
		var sweep=1.43 if k=="jet" else 0.79
		var profile=[Vector2(0.17,-0.89),Vector2(span,sweep-0.64),Vector2(span,sweep-0.24),Vector2(0.17,0.87)]
		if a<0:
			for i in profile.size(): profile[i].x*=-1
			profile.reverse()
		g.solid(Vector3.ZERO,profile,0.14,trim,0.94)
		g.box(a*(span-0.086),0.067,sweep-0.43,0.14,0.097,0.41,paint,0.04)
		g.box(a*span,0.09,sweep-0.52,0.075,0.076,0.18,LAMP)
		g.rod(Vector3(a*0.35,0.073,-0.684),Vector3(a*(span-0.14),0.073,sweep-0.51),0.035,shade,5)
		var x=a*0.86
		for ring in [[-0.37,0.245,0.14,STEEL],[-0.448,0.192,0.029,DARK],[-0.47,0.061,0.06,STEEL],[0.2,0.23,1.04,paint],[0.56,0.235,0.09,trim],[0.83,0.196,0.32,STEEL],[1,0.158,0.044,DARK],[1.026,0.114,0.02,LAMP]]:
			g.cyl(x,0,ring[0],ring[1],ring[2],ring[3],12,1,FORWARD)
		for j in 6: g.box(x,0,-0.473,0.018,0.36,0.022,STEEL,0,1,Vector3(0,0,j*PI/6))
		if k=="jet":
			g.box(a*0.4,0.46,1,0.13,0.96,0.9,trim,0,0.58,Vector3(0,0,-0.29*a))
			g.box(a*0.526,0.85,1,0.096,0.105,0.56,paint)
			g.box(a*0.72,0.18,1.23,1.01,0.077,0.42,shade,0.12,1,Vector3(0,-a*0.32,0))
		elif k=="heli":
			for z in [-0.71,0.61]: g.rod(Vector3(a*0.28,-0.26,z),Vector3(a*0.54,-0.63,z),0.052,STEEL)
			g.rod(Vector3(a*0.54,-0.63,-0.92),Vector3(a*0.54,-0.63,0.92),0.056,DARK)
			g.rod(Vector3(a*0.54,-0.63,-0.92),Vector3(a*0.54,-0.53,-1.13),0.056,DARK)
		else:
			g.cyl(a*0.61,0.12,0.56,0.105,0.18,shade)
			g.cyl(a*0.61,0.24,0.56,0.074,0.086,MINT_GLASS)
	if k=="heli":
		g.box(0,0.06,1.66,0.33,0.4,1.85,trim)
		g.box(0,0.4,2.32,0.16,0.93,0.47,shade)
		g.cyl(0,0.56,0,0.12,0.63,DARK)
		g.box(0,0.16,2.21,1.2,0.08,0.32,paint,0.056)
		g.cyl(0,0.61,2.35,0.12,0.44,LAMP,8,1,AXLE)
		for a in [-1,1]:
			g.box(a*0.492,0.074,0.36,0.035,0.43,0.69,shade,0.01)
			g.box(a*0.514,0.149,0.36,0.025,0.21,0.55,GLASS)
			g.box(a*0.54,-0.041,0.2,0.046,0.044,0.15,STEEL)
	if k=="jet":
		g.rod(Vector3(0,0,-1.22),Vector3(0,0,-2.14),0.397,paint,10,0.16)
	else:
		g.cyl(0,-0.28,-0.72,0.245,0.47,shade,10,0.75)
		g.cyl(0,-0.37,-0.95,0.124,0.09,MINT_GLASS,10,1,FORWARD)

func structure(k,r):
	var w=r*1.7
	g.box(0,0.105,0,w+0.56,0.22,w+0.56,STEEL,0.53)
	g.box(0,0.27,0,w+0.33,0.15,w+0.33,DARK,0.48)
	for a in [-1,1]:
		for b in [-1,1]:
			g.box(a*w*0.44,0.36,b*w*0.44,0.37,0.19,0.51,trim,0.07)
			g.box(a*w*0.44,0.47,b*w*0.44,0.22,0.05,0.16,LAMP)
	match k:
		"hq":
			g.cyl(0,1.07,0,2.56,1.48,shade,8,0.81)
			g.cyl(0,1.69,0,2.33,0.38,trim,8)
			g.cyl(0,2.22,0,2.15,0.71,GLASS,8,0.93)
			g.cyl(0,2.7,0,2.44,0.36,paint,8,0.85)
			g.cyl(0,2.95,0,1.64,0.18,shade,8)
			g.cyl(0,3.09,0,1.25,0.17,trim,8)
			g.cyl(0,3.18,0,0.61,0.1,DARK,12)
			for i in 8:
				var turn=(i+0.5)*PI/4
				var offset=Vector2.from_angle(turn)
				var rot=Vector3(0,-turn,0)
				g.box(offset.x*2.00,2.2,offset.y*2.00,0.14,0.66,0.09,shade,0,1,rot)
				g.box(offset.x*2.13,1.91,offset.y*2.13,0.09,0.055,0.79,MINT_GLASS,0,1,rot)
				g.box(offset.x*2.28,0.78,offset.y*2.28,0.33,0.67,0.89,DARK,0.04,0.88,rot)
				for j in 4: g.box(offset.x*2.45,0.54+j*0.13,offset.y*2.45,0.08,0.055,0.73,STEEL,0,1,rot)
				g.box(offset.x*1.75,2.92,offset.y*1.75,0.27,0.055,0.54,DARK,0.02,1,rot)
				for j in [-1,1]:
					var vent=offset*1.75+offset.orthogonal()*0.1*j
					g.box(vent.x,2.962,vent.y,0.29,0.04,0.06,STEEL,0,1,rot)
			for i in 8:
				var v=Vector2.from_angle(i*PI/4)*2.12
				g.box(v.x,1.5,v.y,0.83,2.34,0.83,paint,0.19,0.65,Vector3(0,-i*PI/4,0))
			for x in [-1.4,1.4]:
				g.cyl(x,3.83,0,0.065,2.1,DARK,6)
				g.cyl(x,4.93,0,0.09,0.2,LAMP,6)
		"plant":
			for x in [-0.88,0.88]:
				g.cyl(x,1.6,0,0.86,2.6,shade,10,0.67)
				for i in 4: g.cyl(x,1.2+0.42*i,0,0.84-0.045*i,0.16,trim)
				g.cyl(x,2.94,0,0.82,0.46,paint,10,1.1)
				g.cyl(x,3.18,0,0.7,0.06,DARK)
				g.cyl(x,3.27,0,0.155,0.14,LAMP,8)
				for a in [-1,1]:
					g.cyl(x,1.41,a*0.81,0.096,2.11,STEEL,6)
					g.cyl(x,1.28,a*0.81,0.125,0.16,LAMP,6)
					g.cyl(x,2.41,a*0.69,0.098,0.42,STEEL,6,1,FORWARD)
			for a in [-1,1]:
				g.cyl(0,0.59,a*1.17,0.14,2.49,shade,8,1,AXLE)
				for x in [-0.88,0.88]: g.cyl(x,0.59,a*1.17,0.19,0.11,trim,8,1,AXLE)
		"turret","radar":
			g.cyl(0,1,0,r*0.89,1.45,paint,8,0.58)
			g.cyl(0,1.8,0,0.93,0.36,trim,8)
			if k=="turret":
				g.box(0,2.23,0,1.87,0.75,1.67,shade,0.28,0.74)
				for x in [-0.47,0.47]: g.box(x,2.37,-1,0.29,0.29,2.24,DARK)
				g.box(0,2.63,0.1,1,0.12,0.7,trim)
			else: g.cyl(0,2.46,0,0.45,1.15,STEEL,6,0.57)
		"lab","core":
			g.box(0,0.94,0,w,1.33,w,paint,0.54,0.86)
			g.cyl(0,1.85,0,1.5,0.68,GLASS,12,0.85)
			g.cyl(0,2.25,0,1.36,0.21,trim,12)
			g.cyl(0,2.64,0,1.18,0.68,paint,12,0.51)
			if k=="core":
				for i in 3: g.cyl(0,3.3+i*0.5,0,0.77-i*0.16,0.48,trim,6,0.74)
		"strip":
			g.box(0,0.38,0,3.26,0.06,5,STEEL)
			for x in [-0.88,0.88]: g.box(x,0.44,0,0.36,0.06,3.4,WHITE)
			g.box(0,0.44,0,1.76,0.06,0.35,WHITE)
			g.box(-2,1.4,-1.19,1,2.16,1.4,paint,0.12)
			g.box(-2,2.63,-1.19,1.47,0.67,1.68,GLASS,0.15)
			g.box(-2,3.04,-1.19,1.56,0.17,1.76,trim)
			for a in [-1,1]:
				for i in 6: g.box(a*1.48,0.47,i*0.8-2,0.115,0.08,0.22,LAMP,0.02)
		_:
			var height=2.5 if k=="factory" else 1.62
			g.box(0,height/2+0.33,-0.29,w,height,w-0.5,paint,0.28,0.91)
			g.box(0,height+0.41,-0.29,w*0.95,0.21,w-0.58,shade,0.25)
			for x in [-1,1]:
				g.box(x*w*0.34,height+0.55,-0.29,0.39,0.1,w-0.77,trim)
				g.box(x*w*0.34,height/2+0.35,w*0.5-0.52,0.38,height,0.49,trim)
			g.box(0,height*0.47+0.34,w*0.5-0.54,w*0.55,height*0.91,0.16,DARK)
			if k!="factory":
				for i in 5: g.box(0,0.51+i*height*0.162,w*0.5-0.43,w*0.51,0.07,0.1,STEEL)
			for a in [-1,1]:
				g.box(a*w*0.245,height+0.17,w*0.5-0.37,0.34,0.12,0.12,LAMP,0.03)
				for j in 3:
					g.box(a*w*0.48,height*0.68,j*0.66-0.94,0.12,0.42,0.53,GLASS,0.035)
					g.box(a*w*0.49,height*0.68+0.21,j*0.66-0.94,0.19,0.055,0.55,shade)
			if k=="factory":
				for x in [-1.2,1.2]:
					g.cyl(x,3.47,-1.6,0.39,1.91,DARK)
					g.cyl(x,4,-1.6,0.41,0.32,trim)
			if k=="supply":
				for x in [-1,0,1]: g.box(x,0.77,1.46,0.86,0.87,0.81,LAMP if x==0 else trim,0.07)
			if k=="camp":
				g.box(0,2.08,-0.23,0.4,0.08,1.55,WHITE)
				g.box(0,2.08,-0.23,1.55,0.08,0.4,WHITE)

func architecture(team,k,r):
	# Aegis has luminous guide rails, Iron uses buttresses and Dust has fabric awnings.
	for a in [-1,1]:
		var edge=r*0.86
		if team.speed<1.0:
			for z in [-0.46,0.46]:
				g.box(a*edge,1.16,r*z,0.86,1.98,0.77,DARK,0.16,0.67,Vector3(0,0,a*0.18))
				g.box(a*edge,1.64,r*z,0.65,0.28,0.85,trim,0.07)
			if k in ["factory","hq"]:
				g.cyl(a*r*0.49,2.4,-edge,0.36,4.14,STEEL,8,0.81)
				g.cyl(a*r*0.49,4.2,-edge,0.35,0.43,trim,8)
		elif team.speed>1.0:
			for z in [-0.69,0.69]:
				g.box(a*edge,1.24,r*z,0.1,2.05,0.1,DARK)
			g.box(a*edge,2.23,0,1.06,0.11,r*1.54,trim,0.0,1,Vector3(0,0,-0.23*a))
			for j in 3:
				g.box(a*edge,2.31,(j-1)*r*0.48,1.09,0.05,0.12,shade,0,1,Vector3(0,0,-0.23*a))
		else:
			g.box(a*edge,0.43,0,0.14,0.09,r*0.93,trim)
			for z in [-0.52,0.52]:
				g.box(a*edge,0.45,z*r,0.14,0.12,0.14,WHITE)
	# Recessed service panels and warning chevrons around the foundation.
	for a in [-1,1]:
		for i in 5:
			g.box((i-2)*0.19,0.357,a*(r*0.85+0.11),0.103,0.022,0.21,LAMP,0,1,Vector3(0,0.53,0))
		g.box(a*r*0.72,0.43,r*0.61,0.44,0.18,0.48,shade,0.065)
		g.box(a*r*0.72,0.54,r*0.61,0.28,0.05,0.3,DARK,0.03)
	if k=="factory":
		for j in 7: g.box(0,3,-0.8+j*0.33,1.9,0.13,0.18,DARK)
	if k=="hq":
		for j in 12:
			var v=Vector2.from_angle(j*PI/6)*1.94
			g.box(v.x,2.9,v.y,0.23,0.09,0.33,shade,0,1,Vector3(0,-j*PI/6,0))

func vehicle_trim(team,k):
	for a in [-1,1]:
		if team.speed<1:
			for i in 3: g.box(a*0.87,0.68,0.59*(i-1),0.29,0.56,0.52,shade if i!=1 else trim,0.07,0.74)
		elif team.speed>1:
			g.cyl(a*0.63,0.98,0.74,0.18,0.54,Color("946135"),7,1,FORWARD)
			g.box(a*0.55,0.78,-0.69,0.22,0.18,0.37,shade)
		elif k in ["tank","siege"]:
			g.box(a*0.87,0.78,-0.12,0.27,0.12,1.74,trim,0.045)

# At strategic zoom keep the silhouette and team markings, omit tiny fittings.
func silhouette(k):
	if k in ["troop","lancer"]:
		g.box(0,0.29,0,0.44,0.58,0.26,DARK)
		g.box(0,0.81,0,0.59,0.54,0.42,trim,0,0.87)
		g.cyl(0,1.21,0,0.25,0.32,paint,5,0.8)
		g.box(0.24,1.04,-0.36,0.15 if k=="troop" else 0.32,0.2,0.91,DARK)
		return
	var heavy=k in ["tank","siege"]
	var d=2.56 if heavy else 1.93
	for a in [-1,1]:
		if heavy:
			g.box(a*0.78,0.37,0,0.47,0.68,d,RUBBER)
			g.box(a*0.8,0.73,0,0.42,0.14,d*0.9,shade)
		else:
			for z in [-0.69,0,0.69]:
				g.cyl(a*0.64,0.34,z,0.35,0.49,RUBBER,6,1,AXLE)
	g.box(0,0.57,0,1.54 if heavy else 1.27,0.54,d,paint,0.2,0.84)
	g.box(0,0.85,0,0.82,0.13,d*0.9,trim)
	if k=="scout":
		g.box(0,1,-0.12,1,0.48,1.12,GLASS,0.14,0.71)
		g.box(0,1.27,-0.08,0.94,0.12,0.90,trim)
		g.box(0,1.4,-0.46,0.14,0.15,1,DARK)
		return
	g.box(0,1.17,0.18,1.48,0.55,1.48,paint,0.29,0.73)
	g.box(0,1.46,0.18,0.52,0.09,1.08,trim)
	if k=="aa":
		for a in [-1,1]: g.box(a*0.56,1.6,-0.22,0.44,0.53,1.67,trim,0,1,Vector3(0.45,0,0))
	else:
		var angle=0.41 if k=="siege" else 0.04
		g.box(0,1.29+angle,-1.23,0.24,0.24,2.25,STEEL,0,1,Vector3(angle,0,0))
		g.box(0,1.35+angle*2,-2.25,0.35,0.29,0.55,DARK,0,1,Vector3(angle,0,0))
		if k=="siege":
			for a in [-1,1]: g.box(a*0.84,1.17,0.42,0.24,1.22,1.6,trim)
