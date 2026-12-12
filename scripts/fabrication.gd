extends RefCounted

# Small-scale surface fittings are baked into the same cached mesh as the hull.
const FRAME=Color("202b35")
const SLATE=Color("475761")
const SILVER=Color("95a7aa")
const AMBER=Color("f4ac37")
const RED=Color("eb4335")
const GLASS=Color("134262")
const LIT=Color("76deef")
const NIGHT=Color("121c28")
const CROSS=Vector3(0,0,PI/2)
const LONG=Vector3(PI/2,0,0)
var g
var paint:Color
var trim:Color
var shade:Color

func _init(builder,hull,livery):
	g=builder
	paint=hull
	trim=livery
	shade=paint.darkened(0.32)

func intake(x,y,z,w,d):
	g.box(x,y,z,w,0.045,d,SLATE,0.036)
	g.box(x,y+0.026,z,w*0.88,0.024,d*0.88,NIGHT,0.023)
	for j in 6:
		g.box(x,y+0.049,z+(j-2.5)*d*0.131,w*0.79,0.032,d*0.048,SILVER)

func crate(p:Vector3,w:float,c:Color):
	g.panel(p.x,p.y+w*0.36,p.z,w,w*0.72,w*0.73,c)
	for a in [-1,1]:
		g.box(p.x+a*w*0.29,p.y+w*0.39,p.z,w*0.075,w*0.72,w*0.8,FRAME)
		g.box(p.x+a*w*0.29,p.y+w*0.57,p.z+w*0.41,w*0.12,w*0.125,0.025,SILVER)
	g.box(p.x,p.y+w*0.45,p.z+w*0.371,w*0.24,w*0.13,0.02,AMBER)

func dish():
	g.cyl(0,0.055,0,0.38,0.11,FRAME,16)
	g.cyl(0,0.16,0,0.26,0.15,trim,12)
	for a in [-1,1]:
		g.box(a*0.21,0.3,0,0.095,0.34,0.35,SLATE,0.03,0.67)
		g.cyl(a*0.27,0.43,0,0.13,0.08,AMBER,8,1,CROSS)
	var basis=Basis(Vector3.RIGHT,-0.87)
	var root=Vector3(0,0.45,0)
	var feed=root+basis.y*0.77
	var rings=[0.06,0.27,0.53,0.82]
	for i in 20:
		var a=basis*Vector3(cos(i*PI/10),0,sin(i*PI/10))
		var b=basis*Vector3(cos((i+1)*PI/10),0,sin((i+1)*PI/10))
		for j in 3:
			var r0=rings[j]
			var r1=rings[j+1]
			var p0=root+basis.y*r0*r0*0.48
			var p1=root+basis.y*r1*r1*0.48
			var color=paint.darkened(0.045*(i%2)+0.035*j)
			g.quad(p0+a*r0,p1+a*r1,p1+b*r1,p0+b*r0,color)
			g.quad(p0+b*r0,p1+b*r1,p1+a*r1,p0+a*r0,shade)
		var rim=root+basis.y*0.32+a*0.82
		g.rod(rim,root+basis.y*0.32+b*0.82,0.022,trim,5)
		if i%2==0: g.rod(root-basis.y*0.08,rim,0.028,SLATE,4)
		if i%5==0: g.rod(rim,feed,0.014,FRAME,4)
	g.rod(feed,feed+basis.y*0.16,0.081,AMBER,8,0.7)
	g.rod(root,root+basis.y*0.075,0.105,SLATE)

func command():
	# Segment the glass wall and the overhanging control-gallery roof.
	g.cyl(0,2.52,0,2.25,0.09,FRAME,8)
	g.cyl(0,2.59,0,2.37,0.07,trim,8)
	g.cyl(0,2.82,0,2.22,0.09,shade,8,0.96)
	g.cyl(0,3.185,0,0.87,0.065,SLATE,16,0.91)
	g.hoop(Vector3(0,3.2,0),1.01,0.027,paint,16)
	for i in 8:
		var angle=(i+0.5)*PI/4
		var f=Vector3(cos(angle),0,sin(angle))
		var side=Vector3(-f.z,0,f.x)
		var rot=Vector3(0,-angle,0)
		for a in [-1,1]:
			var p=f*1.93+side*a*0.235
			g.box(p.x,2.21,p.z,0.075,0.47,0.38,GLASS,0,1,rot)
			g.box(p.x,2.38,p.z,0.086,0.045,0.35,LIT,0,1,rot)
			p=f*2.445+side*a*0.47
			g.box(p.x,1.16,p.z,0.14,0.31,0.085,AMBER,0,1,rot)
		var col=f*2.39
		g.box(col.x,1.34,col.z,0.18,0.12,0.8,SLATE,0,1,rot)
		g.box(col.x,1.27,col.z,0.16,0.045,0.62,LIT,0,1,rot)
		var axis=f.rotated(Vector3.UP,PI/8)
		var stripe=axis*2.49
		g.box(stripe.x,1.45,stripe.z,0.105,1.55,0.22,shade,0,0.84,Vector3(0,PI/8-angle,0))
		for h in [0.79,1.1,1.41]:
			g.box(stripe.x, h,stripe.z,0.14,0.14,0.16,trim,0,1,Vector3(0,PI/8-angle,0))
		var line_start=f*1.12+Vector3.UP*3.2
		g.rod(line_start,line_start+f*0.12,0.034,AMBER,5)
	for a in [-1,1]:
		var x=a*1.4
		g.cyl(x,3.07,0,0.21,0.32,SLATE,8,0.68)
		for h in [3.38,3.8,4.24,4.64]:
			g.cyl(x,h,0,0.086,0.064,AMBER,8)
		for z in [-0.36,0.36]:
			g.rod(Vector3(x,3.97,0),Vector3(x,2.93,z),0.032,SILVER,5)
		g.box(x,4.42,0,0.084,0.064,0.6,FRAME)
		g.box(x,4.48,a*0.28,0.06,0.3,0.075,paint)
	# Recessed entry and illuminated canopy face the concrete apron.
	g.panel(0,0.98,2.31,1.23,1.23,0.49,SLATE)
	g.box(0,0.9,2.571,0.86,1.03,0.062,NIGHT)
	for a in [-1,1]:
		g.box(a*0.194,0.87,2.615,0.35,0.95,0.034,shade)
		g.box(a*0.19,1.09,2.642,0.28,0.18,0.024,GLASS)
		g.box(a*0.055,0.78,2.65,0.034,0.13,0.032,AMBER)
		g.rod(Vector3(a*0.61,0.66,2.73),Vector3(a*0.61,0.83,2.4),0.036,AMBER)
	g.panel(0,1.5,2.5,1.68,0.16,0.68,trim)
	g.box(0,1.424,2.8,0.78,0.052,0.037,LIT)
	for j in 3: g.box(0,0.15+j*0.09,2.87-j*0.117,1.19,0.105,0.18,SLATE,0.03)
	for a in [-1,1]:
		intake(a*1.36,0.39,-2.16,0.71,0.46)
		for j in 3:
			g.box(a*1.23,0.38+j*0.09,2.16,0.59,0.075,0.42,FRAME if j!=2 else trim,0.04)

func building(k,r):
	var w=r*1.7
	match k:
		"hq": command()
		"camp","supply","factory":
			var roof=3.035 if k=="factory" else 2.155
			for a in [-1,1]:
				var x=a*w*0.35
				for j in 5: g.box(x,roof+0.081,(j-2)*w*0.12-0.16,0.33,0.033,0.055,shade)
				for j in 4:
					var z=(j-1.5)*w*0.17-0.21
					g.box(a*w*0.5,roof*0.46,z,0.16,roof*0.81,0.092,SLATE,0.025)
				g.rod(Vector3(x,0.37,w*0.5-0.201),Vector3(x,roof-0.34,w*0.5-0.201),0.049,AMBER,6)
				intake(a*w*0.24,roof+0.017,-w*0.316,0.5,0.55)
			if k=="factory":
				for a in [-1,1]:
					# Pair of grated ventilation housings and exposed coolant lines.
					g.panel(a*1.44,3.151,0.5,0.51,0.27,1.98,paint)
					for i in 2:
						intake(a*1.44,3.298,0.075+i*0.86,0.42,0.69)
						g.rod(Vector3(a*(1.38+0.15*i),3.238,-0.41),Vector3(a*(1.38+0.15*i),3.238,-1.62),0.06,AMBER if i else FRAME,7)
					g.hoop(Vector3(a*1.2,4.43,-1.6),0.368,0.048,SILVER,12)
					g.cyl(a*1.2,4.44,-1.6,0.296,0.021,NIGHT,12)
					g.rod(Vector3(a*1.2,3.31,-1.6),Vector3(a*1.2,3.31,-0.67),0.12,SLATE)
					g.box(a*1.13,1.34,2.2,0.11,1.7,0.13,shade)
				g.box(0,2.51,2.08,3.35,0.23,0.72,SLATE,0.08)
				for j in 12: g.box((j-5.5)*0.24,2.51,2.45,0.105,0.22,0.036,AMBER,0,1,Vector3(0,0,-0.47))
				for j in 6: g.box((j-2.5)*0.38,1.91,2.13,0.31,0.16,0.085,GLASS)
			else:
				for a in [-1,1]: crate(Vector3(a*1.38,0.34,1.24),0.48,shade)
				if k=="supply":
					for x in [-1,0,1]:
						for a in [-1,1]: g.box(x+a*0.27,0.79,1.46,0.076,0.94,0.84,FRAME)
					for i in 3: crate(Vector3((i-1)*0.82,roof,-0.2),0.71,trim if i==0 else shade)
				else:
					g.box(0,2.203,0,1.34,0.068,1.5,SLATE,0.147)
					for a in [-1,1]: intake(a*0.82,2.185,0.55,0.34,0.71)
					g.box(0,2.261,0,1.08,0.056,0.31,paint)
					g.box(0,2.265,0,0.31,0.057,1.12,paint)
					g.cyl(-1.16,2.22,-1.23,0.28,0.2,SLATE,8)
					g.cyl(-1.16,2.8,-1.23,0.041,1.17,FRAME,6)
					g.box(-0.88,3.16,-1.23,0.58,0.31,0.045,trim)
		"plant":
			for x in [-0.88,0.88]:
				g.hoop(Vector3(x,3.33,0),0.75,0.04,SLATE,14)
				for j in 8:
					var u=Vector3(cos(j*PI/4),0,sin(j*PI/4))
					g.rod(Vector3(x,3.33,0)+u*0.75,Vector3(x,3.18,0)+u*0.77,0.026,SILVER,4)
					g.rod(Vector3(x,0.55,0)+u*0.89,Vector3(x,2.77,0)+u*0.69,0.042,FRAME,5)
				g.hoop(Vector3(x,0.88,0),0.83,0.045,SLATE,12)
				for a in [-1,1]:
					g.cyl(x,1.24,a*0.816,0.152,0.072,paint,8)
			for i in 6: g.box(0,0.52+i*0.316,0.81,0.45,0.04,0.063,AMBER)
			for a in [-1,1]: g.box(a*0.23,1.32,0.81,0.043,1.87,0.074,FRAME)
		"core","lab","radar","turret":
			for i in 8:
				var f=Vector3(cos(i*PI/4),0,sin(i*PI/4))
				g.rod(f*r*0.85+Vector3.UP*0.37,f*r*0.61+Vector3.UP*1.47,0.113,SLATE,5)
				g.rod(f*r*0.79+Vector3.UP*0.74,f*r*0.74+Vector3.UP*0.92,0.131,trim,5)
				if k in ["core","lab"]:
					g.rod(f*1.47+Vector3.UP*1.55,f*1.25+Vector3.UP*2.42,0.054,paint,5)
					g.rod(f*1.19+Vector3.UP*2.42,f*0.62+Vector3.UP*2.98,0.043,SLATE,5)
			if k=="radar":
				g.hoop(Vector3(0,2.27,0),0.89,0.04,AMBER,12)
				for i in 8: g.cyl(0.89*cos(i*PI/4),2.08,0.89*sin(i*PI/4),0.026,0.41,SLATE,5)
		"strip":
			for a in [-1,1]:
				for i in 10: g.box(a*1.19,0.46,0.41*(i-4.5),0.17,0.04,0.11,AMBER)
			for i in 4: g.box(-2.51+i*0.34,2.65,-0.332,0.04,0.61,0.055,paint)
			g.cyl(-2,3.61,-1.2,0.052,1.04,FRAME,6)
			g.cyl(-2,4.14,-1.2,0.077,0.14,RED,6)
			for j in 3: crate(Vector3(2,0.35,0.71*j-1.27),0.64,shade)

func suit():
	g.box(0,1.18,-0.239,0.28,0.021,0.017,LIT)
	g.box(0,1.351,0.01,0.095,0.028,0.326,shade,0.025)
	g.box(0,1.12,-0.196,0.16,0.095,0.11,FRAME,0.04)
	g.box(0,0.79,0.369,0.24,0.18,0.048,FRAME,0.035)
	for a in [-1,1]:
		g.box(0.222*a,1.2,0,0.065,0.172,0.135,SLATE,0.022)
		g.box(0.168*a,0.83,0.324,0.064,0.42,0.12,FRAME)
		g.box(0.19*a,0.61,-0.18,0.124,0.176,0.115,shade,0.02)
		g.cyl(0.29*a,0.952,-0.332,0.117,0.17,FRAME,7,0.92,LONG)
		var cuff=g.vertices.size()
		g.box(0.14*a,0.178,0.08*a,0.23,0.062,0.23,trim,0.024)
		g.tag(cuff,g.Joint.LEG,a)
		g.box(a*0.134,0.87,-0.225,0.115,0.145,0.067,FRAME,0.016)
		g.box(a*0.134,0.91,-0.26,0.12,0.045,0.022,shade)
	g.rod(Vector3(-0.15,0.92,0.26),Vector3(-0.186,1.53,0.32),0.013,FRAME,4)

func vehicle(k):
	var heavy=k in ["tank","siege"]
	var w=1.86 if heavy else 1.53
	var d=2.56 if heavy else (2.38 if k=="rig" else 1.93)
	g.box(0,0.42,-d*0.5,w*0.85,0.16,0.14,FRAME,0.055)
	g.box(0,0.39,d*0.5,w*0.81,0.11,0.12,SLATE)
	for a in [-1,1]:
		var x=a*w*0.418
		var n=5 if heavy else 3
		for i in n:
			var z=lerpf(-d*0.36,d*0.36,float(i)/(n-1))
			var wheel=g.vertices.size()
			var hub=x+a*0.275
			g.cyl(hub,0.34,z,0.126,0.034,FRAME,9,1,CROSS)
			g.cyl(hub+0.021*a,0.34,z,0.079,0.047,shade if heavy else trim,6,1,CROSS)
			for j in 4:
				var t=j*PI/2
				g.box(hub+a*0.024,0.34+0.101*cos(t),z+0.101*sin(t),0.024,0.027,0.027,SILVER)
			if not heavy:
				for j in 12:
					var t=j*PI/6
					g.box(x,0.34+0.34*cos(t),z+0.34*sin(t),0.524,0.045,0.092,FRAME,0,1,Vector3(t,0,0))
			g.tag(wheel,g.Joint.WHEEL,z)
		if heavy:
			# The shader wraps each shoe around both end wheels.
			for j in 28:
				var shoe=g.vertices.size()
				g.box(x,0.34,0,0.51,0.057,0.175,SLATE)
				g.box(x,0.375,0,0.49,0.03,0.053,FRAME)
				g.tag(shoe,g.Joint.TREAD,j/28.0)
		for j in 4:
			var z=(j-1.5)*d*0.234
			g.box(x,0.78,z,0.45,0.136,d*0.219,shade,0.053,0.81)
			g.box(x+a*0.204,0.707,z,0.079,0.205,d*0.214,trim if j==1 else paint,0.023,0.87)
			g.box(x+a*0.249,0.74,z-0.104,0.017,0.045,0.085,SLATE)
		g.box(x*0.79,0.694,-d*0.48-0.087,0.216,0.086,0.032,LIT)
		g.box(x*0.88,0.449,-d*0.5-0.072,0.126,0.068,0.032,AMBER)
		g.box(x*0.79,0.655,d*0.49+0.048,0.097,0.077,0.047,RED)
		if k=="rig":
			g.cyl(a*0.57,1.21,-0.155,0.079,0.85,SLATE,8)
			g.cyl(a*0.57,1.58,-0.155,0.088,0.072,SILVER,8)
			g.cyl(a*0.57,1.642,-0.155,0.057,0.022,NIGHT,8)
			g.box(a*0.61,1.16,-0.727,0.055,0.306,0.051,paint)
			g.box(a*0.767,1.304,0.5,0.065,0.105,1.37,paint)
			g.box(a*0.376,1.316,0.531,0.042,0.042,1.21,SLATE)
		elif k=="scout":
			g.rod(Vector3(0.49*a,0.88,-0.443),Vector3(0.397*a,1.26,-0.331),0.045,paint,5)
			g.rod(Vector3(0.504*a,0.88,0.24),Vector3(0.391*a,1.26,0.225),0.047,shade,5)
			g.box(0.22*a,1.345,-0.32,0.21,0.07,0.14,SLATE,0.03)
			g.box(0.22*a,1.345,-0.396,0.174,0.054,0.025,LIT)
			crate(Vector3(a*0.576,0.854,0.557),0.39,shade)
		else:
			g.box(0.471*a,1.221,0.875,0.294,0.213,0.182,shade,0.035)
			g.box(0.471*a,1.221,0.971,0.193,0.063,0.021,AMBER)
			for j in 3: g.box(w*0.348*a,1.22,0.16*j-0.115,0.093,0.19,0.084,shade,0,1,Vector3(-0.34,0,0))
			intake(a*0.284,0.916,-d*0.375,0.322,0.367)
	if heavy:
		g.rod(Vector3(-0.53,1.36,0.599),Vector3(-0.596,2.2,0.76),0.025,FRAME,5,0.42)
		g.cyl(-0.53,1.424,0.599,0.069,0.18,SLATE,7)
		for a in [-1,1]:
			g.box(0.365*a,1.224,-0.514,0.197,0.197,0.069,shade,0.025,0.81,Vector3(0.31,0,0))
			g.box(0.365*a,1.249,-0.554,0.145,0.042,0.035,LIT,0,1,Vector3(0.31,0,0))
			g.box(a*0.086,1.515,0.024,0.207,0.02,0.072,paint,0,1,Vector3(0,-a*0.59,0))
		g.panel(0.055,1.538,0.573,0.349,0.108,0.247,shade)
