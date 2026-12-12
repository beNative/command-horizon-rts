extends RefCounted

# Small static landmarks are merged into the same spatial tiles as the rock.
const STEEL=Color("40494d")
const LIGHT=Color("c4c6bf")
const BARK=Color("594435")
const GLASS=Color("273a42")
const PAINT=Color("ce862f")
var rng
var theme:String

func _init(random,region):
	rng=random
	theme=region

func pine(g,x,y,z,h):
	g.cyl(x,y+h*0.39,z,h*0.042,h*0.78,BARK,6,0.44)
	var needles=g.vertices.size()
	var tint=Color("24473e").lerp(Color("587146"),rng.randf()*0.72)
	for level in 5:
		var r=h*(0.255-0.032*level)
		var center=Vector3(x,y+h*(0.21+level*0.143),z)
		var tip=center+Vector3.UP*h*(0.36-0.021*level)
		var phase=rng.randf()*TAU
		var prev=Vector3.ZERO
		for i in 15:
			var a=phase+i*TAU/14
			var branch=Vector3(cos(a),0,sin(a))*r*(1.0 if i%2 else 0.59)
			var p=center+branch+Vector3.UP*r*(0.23 if i%2==0 else -0.12)
			if i:
				var c=tint.lightened(level*0.026+rng.randf()*0.06)
				g.tri(center,prev,p,c.darkened(0.35))
				if theme=="snow":
					var cut=0.15+0.07*sin(phase+i*3)
					var left=prev.lerp(tip,cut)
					var right=p.lerp(tip,cut)
					g.quad(prev,p,right,left,c)
					g.tri(left,right,tip,Color("d8e6e9").darkened(rng.randf()*0.11))
				else: g.tri(prev,p,tip,c)
			prev=p
	g.tag(needles,g.Joint.WIND,0.64)

func broadleaf(g,x,y,z,h):
	var autumn=theme=="autumn"
	var colors=["7c3920","b85b25","c18938","89291f","b29a48"] if autumn else ["435c29","638039","748d37","395533","879d49"]
	var color=Color(colors[rng.randi_range(0,4)]).darkened(rng.randf()*0.16)
	var center=Vector3(x,y,z)
	g.cyl(x,y+h*0.28,z,h*0.051,h*0.56,BARK,7,0.59)
	for branch in 6:
		var a=branch*2.4
		var tip=center+Vector3(cos(a)*(0.22 if branch else 0.0),rng.randf_range(0.51,0.71) if branch else 0.81,sin(a)*(0.22 if branch else 0.0))*h
		g.rod(center+Vector3.UP*h*0.3,tip,h*0.029,BARK,5,0.42)
		var canopy=g.vertices.size()
		var c=color.darkened(0.25*rng.randf())
		var r=h*rng.randf_range(0.19,0.28)
		for j in 5:
			var twig=Vector3(cos(j*2.4),rng.randf_range(-0.38,0.8),sin(j*2.4))*r*0.76
			var out=tip+twig
			var leaf_tint=c.lightened(0.08*rng.randf())
			g.cyl(out.x,out.y,out.z,r*0.39,r*0.6,leaf_tint,5,0.64)
		var ring=[]
		for j in 7:
			var f=Vector2.from_angle(j*TAU/7)*r*rng.randf_range(0.74,1.22)
			ring.append(tip+Vector3(f.x,r*rng.randf_range(-0.25,0.23),f.y))
		for j in 7:
			var k=(j+1)%7
			var u=ring[j].lerp(tip,0.37)+Vector3.UP*r*0.65
			var v=ring[k].lerp(tip,0.37)+Vector3.UP*r*0.65
			g.tri(tip-Vector3.UP*r*0.76,ring[k],ring[j],c.darkened(0.25))
			g.quad(ring[j],ring[k],v,u,c)
			g.tri(u,v,tip+Vector3.UP*r*0.91,c.lightened(0.1))
		g.tag(canopy,g.Joint.WIND,0.65)

func cottage(g,x,z,roof):
	var snow=theme=="snow"
	var wall=Color("925e40") if snow else Color("dbc598")
	g.box(x,0.16,z,2.52,0.36,1.94,Color("777164"),0.08)
	g.box(x,0.92,z,2.38,1.19,1.83,wall)
	g.box(x,1.45,z,2.49,0.14,1.93,BARK)
	for a in [-1,1]:
		var f=z+a*0.93
		g.tri(Vector3(x-1.19*a,1.45,f),Vector3(x+1.19*a,1.45,f),Vector3(x,2.25,f),wall)
		g.box(x,0.75,f,0.4,0.94,0.06,BARK)
		for b in [-1,1]:
			var wx=x+b*0.76
			g.box(wx,1.0,f,0.41,0.55,0.087,BARK)
			g.box(wx,1.01,f+a*0.053,0.32,0.42,0.033,GLASS)
			g.box(wx,1.0,f+0.08*a,0.037,0.44,0.03,LIGHT)
			g.box(wx,0.73,f+0.05*a,0.49,0.07,0.13,LIGHT)
		var rot=Vector3(0,0,-0.56*a)
		g.box(x+a*0.68,1.88,z,1.65,0.15,2.27,roof,0,1,rot)
		if snow: g.box(x+a*0.68,1.99,z,1.68,0.13,2.3,Color("f1f5f6"),0,1,rot)
		for i in 9: g.box(x+a*0.68,1.96,z-1+i*0.25,1.62,0.035,0.025,roof.darkened(0.26),0,1,rot)
	g.box(x+0.67,2.19,z-0.46,0.29,1.09,0.34,Color("844333"))
	g.box(x+0.67,2.74,z-0.46,0.38,0.13,0.41,STEEL)

func container_box(g,x,y,z,c):
	g.box(x,y+0.53,z,2.62,1.06,1.15,c,0.038)
	for a in [-1,1]:
		for j in 12: g.box(x-1.2+j*0.218,y+0.53,z+0.577*a,0.069,0.94,0.038,c.darkened(0.21))
		for j in [-1,1]: g.box(x+a*1.319,y+0.53,z+0.27*j,0.05,0.96,0.044,LIGHT)

func crane(g,x,z):
	for a in [-1,1]:
		for b in [-1,1]:
			g.box(x+a*1.3,0.21,z+b*0.85,0.78,0.44,0.57,STEEL)
			g.rod(Vector3(x+a*1.3,0.32,z+b*0.85),Vector3(x+a*0.96,3.8,z+b*0.69),0.21,PAINT,5)
		g.rod(Vector3(x+a*1.3,0.45,z-0.82),Vector3(x+a*0.96,3.72,z+0.71),0.11,PAINT,4)
	g.box(x,3.85,z,3.47,0.37,2.48,STEEL)
	g.cyl(x,4.27,z,1.04,0.54,PAINT,12)
	g.box(x-1.13,4.76,z,1.18,1.28,1.79,PAINT,0.08)
	g.box(x-1.13,4.99,z,1.21,0.59,1.81,GLASS,0.08)
	for a in [-1,1]:
		var top=Vector3(x-0.52,7.23,z+a*0.49)
		g.rod(Vector3(x-0.52,4.36,z+a*0.49),top,0.14,PAINT,4)
		g.rod(top,Vector3(x+4.57,5.4,z+a*0.49),0.04,STEEL,4)
		for h in [4.67,5.4]: g.box(x+1.3,h,z+a*0.49,6.65,0.13,0.13,PAINT)
		for i in 8:
			var p=Vector3(x-2+i*0.82,4.67,z+a*0.49)
			g.rod(p,p+Vector3(0.41,0.73,0),0.07,PAINT,4)
			g.rod(p+Vector3(0.41,0.73,0),p+Vector3(0.82,0,0),0.07,PAINT,4)
		g.cyl(x+3.46,3.74,z+a*0.36,0.029,1.94,STEEL,4)
	g.box(x+3.46,2.8,z,1.64,0.26,1.15,PAINT,0.04)

func site(g,x,z,r,east):
	if r>=4:
		utility_line(g,x,z-r*0.72,r*0.54)
		parked(g,x-r*0.74,z+0.25,Color("d3c7ac") if east else Color("476778"))
	if theme=="port":
		if r<5: shop(g,x,z-0.84,2 if east else 3)
		g.box(x,0.019,z,r*1.53,0.07,r*1.4,Color("747875"),0.32)
		if r>=5: crane(g,x-0.94,z-0.5)
		for i in (3 if r>=5 else 1):
			var col=Color(["904831","33576a","b18943"][i])
			container_box(g,x-1.51,0.05+i*1.06,z+1.94,col)
			container_box(g,x+1.46,0.05,z+1.98-i*1.2,col)
	else:
		var roof=Color(["8c4028","764337","4f5c5b","915238"][rng.randi_range(0,3)])
		cottage(g,x-0.85,z+0.52,roof if theme!="tropic" else Color("40696c"))
		if r>=5: shop(g,x+1.06,z-1.81,2)
		elif r>3.5: cottage(g,x+1.06,z-1.81,Color("4d5a5d"))
		if theme=="meadow" or (theme=="autumn" and east):
			g.cyl(x+1.64,1.42,z+0.74,0.73,2.83,Color("ada796"),12)
			g.cyl(x+1.64,3.15,z+0.74,0.82,0.74,Color("804130"),12,0.05)
			for i in 7: g.hoop(Vector3(x+1.64,0.35+i*0.39,z+0.74),0.73,0.026,STEEL,10)
		elif theme=="tropic":
			for j in 2:
				g.cyl(x+1.55,0.67,z+0.26+j,0.48,1.35,Color("477674"),12)
				for k in 3: g.hoop(Vector3(x+1.55,0.16+k*0.51,z+0.26+j),0.49,0.034,STEEL,10)
		else:
			for j in 3:
				for k in 4-j:
					g.cyl(x+1.05+0.29*k+0.14*j,0.23+0.25*j,z+1,0.143,1.83,BARK,7,1,Vector3(PI/2,0,0))
					g.cyl(x+1.05+0.29*k+0.14*j,0.23+0.25*j,z+1.925,0.113,0.021,Color("c99e6e"),7,1,Vector3(PI/2,0,0))
		for j in 7:
			g.box(x-2.25+j*0.74,0.42,z+2.32,0.087,0.84,0.092,BARK)
		for y in [0.29,0.63]: g.box(x,y,z+2.32,4.55,0.078,0.069,BARK)

func bridge(g,b):
	var wooden=theme in ["meadow","autumn","tropic"]
	var material=Color("805338") if wooden else STEEL
	g.box(56,0.008,b,9.3,0.124,7.53,material,0.1)
	if wooden:
		for i in 28:
			var x=51.55+i*0.33
			var plank=Color("a17954").darkened(rng.randf()*0.22)
			g.box(x,0.083,b,0.31,0.06,7.37,plank)
			for a in [-1,1]: g.cyl(x,0.117,b+a*3.13,0.057,0.022,STEEL,6)
		for a in [-1,1]: g.box(56,0.129,b+a*1.17,9.1,0.035,0.55,Color("805a40"))
	else:
		g.box(56,0.085,b,9.2,0.07,7.33,Color("656767"))
		for i in 5: g.box(52+i*2,0.133,b,0.92,0.02,0.13,LIGHT)
	for a in [-1,1]:
		var z=b+a*3.59
		var steel=Color("9e4935") if theme=="port" else Color("50616c")
		var rail=material if wooden else steel
		for i in 7:
			var x=51.5+i*1.5
			g.box(x,0.57,z,0.18,1.08,0.2,rail)
			g.box(x,1.09,z,0.21,0.13,0.23,LIGHT if theme=="snow" else PAINT)
		for h in [0.39,0.92]: g.box(56,h,z,9.18,0.1,0.1,rail)
		for x in [51.64,60.36]:
			g.box(x,0.25,z,0.79,0.82,0.71,Color("8c8275"),0.08)
			g.cyl(x,1.38,z,0.082,1.85,rail,7)
			g.box(x,2.38,z,0.29,0.44,0.29,Color("ffdc87"))
			g.box(x,2.65,z,0.48,0.12,0.48,rail,0.035,0.56)
		if wooden:
			for i in 6:
				var p=Vector3(51.5+i*1.5,0.39,z)
				g.rod(p,p+Vector3(1.5,0.54,0),0.065,BARK,4)
		else:
			var prev=Vector3(51.5,0.51,z)
			for i in range(1,17):
				var t=i/16.0
				var next=Vector3(51.5+9*t,0.51+sin(t*PI)*2.09,z)
				g.rod(prev,next,0.135,steel,6)
				if i%2==0 and i<16: g.rod(next,Vector3(next.x,0.25,z),0.056,steel,5)
				prev=next

# Streetside details stay within the existing non-walkable lots.
func parked(g,x,z,paint):
	g.box(x,0.36,z,1.08,0.39,2.14,paint,0.15,0.93)
	g.box(x,0.7,z+0.12,1,0.39,1.36,GLASS,0.12,0.76)
	g.box(x,0.92,z+0.12,0.85,0.07,1.11,paint,0.1)
	for a in [-1,1]:
		g.box(x+a*0.45,0.71,z+0.12,0.065,0.4,0.075,paint)
		for b in [-1,1]:
			g.cyl(x+a*0.49,0.21,z+b*0.67,0.217,0.18,Color("282626"),9,1,Vector3(0,0,PI/2))
			g.cyl(x+a*0.59,0.21,z+b*0.67,0.105,0.022,LIGHT,8,1,Vector3(0,0,PI/2))
			g.box(x+a*0.32,0.44,z+b*1.066,0.21,0.096,0.035,LIGHT if b<0 else Color("ad3e2f"))

func shop(g,x,z,floors):
	var wall=Color("c4aa82") if theme!="port" else Color("89928d")
	var h=floors*1.35
	g.box(x,h/2,z,2.64,h,2.22,wall,0.04)
	for level in floors:
		var y=level*1.35
		g.box(x,y+1.32,z,2.8,0.14,2.38,LIGHT)
		for a in [-1,1]:
			for b in [-1,1]:
				g.box(x+a*0.65,y+0.71,z+b*1.12,0.87,0.71,0.05,GLASS)
				g.box(x+a*0.65,y+0.71,z+b*1.16,0.052,0.73,0.046,LIGHT)
				g.box(x+a*1.32,y+0.71,z+b*0.52,0.071,0.69,0.63,GLASS)
			g.box(x,y+0.33,z+a*1.17,2.51,0.085,0.18,LIGHT)
	for j in 9:
		g.box(x+(j-4)*0.3,1.18,z+1.37,0.3,0.08,0.66,Color("954b32") if j%2 else LIGHT,0,1,Vector3(0.26,0,0))
	g.box(x,h+0.1,z,2.56,0.09,2.14,STEEL)
	g.box(x-0.58,h+0.34,z,0.73,0.44,0.95,LIGHT)
	g.cyl(x-0.58,h+0.58,z,0.28,0.04,GLASS)
	g.rod(Vector3(x+1,h,z),Vector3(x+1,h+1.23,z),0.032,STEEL)
	for j in 3: g.box(x+1,h+1+j*0.1,z,0.77-j*0.12,0.03,0.033,STEEL)

func utility_line(g,x,z,r):
	for a in [-1,1]:
		var px=x+a*r
		g.cyl(px,1.65,z,0.082,3.3,BARK,6)
		g.box(px,3.06,z,0.117,0.13,0.96,STEEL)
		for b in [-1,1]: g.cyl(px,3.19,z+b*0.34,0.075,0.19,LIGHT,6)
	for b in [-1,1]:
		var p=Vector3(x-r,3.28,z+b*0.34)
		for j in range(1,7):
			var t=j/6.0
			var q=Vector3(x-r+2*r*t,3.28-1.42*t*(1-t),p.z)
			g.rod(p,q,0.018,STEEL,4)
			p=q

func approach(g,x,z,a):
	g.cyl(x,1.58,z,0.068,3.16,STEEL,7)
	g.cyl(x,0.24,z,0.147,0.48,LIGHT,7)
	var head=Vector3(x,3.52,z-a*0.82)
	g.rod(Vector3(x,3.1,z),head,0.052,STEEL)
	g.box(head.x,head.y,head.z,0.28,0.14,0.59,STEEL,0.06)
	g.box(head.x,head.y-0.08,head.z,0.21,0.047,0.44,Color("ffe7ad"))
	g.box(x,1.47,z,0.13,0.71,0.71,PAINT,0,1,Vector3(PI/4,0,0))
	for b in [-1,1]:
		g.box(x+b*0.07,1.47,z,0.035,0.42,0.085,STEEL)

func ruins(g,x,z,r):
	g.box(x,0.045,z,r*1.45,0.13,r*1.3,Color("4a423d"),0.36)
	for a in [-1,1]:
		g.box(x+a*r*0.53,0.48,z,0.16,0.96,2.54,Color("77695c"))
		g.box(x+a*r*0.43,0.76,z-1.2,r*0.24,1.52,0.17,Color("83766a"))
	for j in 58:
		var p=Vector2.from_angle(j*2.4)*r*sqrt(j/58.)*0.81
		g.box(x+p.x,0.19+0.49*(1-j/58.),z+p.y,0.43+0.36*sin(j),0.46,0.87,Color(["655650","824f36","968373","424548"][j%4]),0,1,Vector3(j*0.67,j*1.7,j*0.35))

# Embedded tram rails end at the quarry portals outside the playable grid.
func railway(g,x):
	for a in [-1,1]:
		g.box(x+a*0.75,0.038,56,0.16,0.014,112,STEEL)
		g.box(x+a*0.75,0.047,56,0.072,0.008,112,LIGHT)
		var z=56+a*55.85
		g.box(x,1.71,z,4.55,3.54,1.82,Color("696863"),0.22)
		g.box(x,1.39,z-a*0.925,3.46,2.88,0.073,Color("181e22"))
		for j in 9:
			g.box(x+(j-4)*0.43,3.08,z-a*0.94,0.43,0.25,0.11,PAINT if j%2 else STEEL)
		for b in [-1,1]:
			g.box(x+b*1.94,1.5,z-a,0.38,3,0.4,LIGHT)
			g.box(x+b*1.94,2.67,z-a*1.23,0.15,0.17,0.08,Color("ff6432"))
