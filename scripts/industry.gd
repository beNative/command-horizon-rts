extends RefCounted

const DARK=Color("2d383d")
const STEEL=Color("727d80")
const RUST=Color("b5522c")
const IVORY=Color("e9debb")
const GOLD=Color("eda837")
const GLASS=Color("215165")

static func mesh(g,k,trim):
	if k=="banner":
		for j in 5: g.box(.12+j*.22,0,.065*sin(j*1.6),.24,.62,.072,trim)
		g.box(.15,0,0,.11,.62,.09,IVORY)
		return
	if k=="beam":
		g.box(0,0,0,2.95,.25,.24,RUST,.04)
		g.box(0,.15,0,2.94,.075,.34,GOLD)
		g.box(-1.39,-.21,0,.39,.94,.46,DARK,.08,.72,Vector3(0,0,-.17))
		g.box(1.31,-.27,0,.45,.74,.45,STEEL,.07)
		g.cyl(0,0,0,.22,.54,STEEL,10,1,Vector3(PI/2,0,0))
		return
	g.box(0,.09,0,4.32,.2,4.32,STEEL,.35)
	g.box(0,.22,0,4.08,.1,4.08,DARK,.24)
	for j in 9:
		g.box(-1.84+j*.46,.31,1.81,.18,.05,.22,GOLD,0,1,Vector3(0,.4,0))
	g.cyl(1.76,2.13,1.53,.048,3.8,IVORY,7)
	g.cyl(1.76,4.04,1.53,.097,.14,GOLD)
	for a in [-1,1]:
		for j in 6:
			g.box(1.92*a,.68,-1.84+j*.68,.066,.91,.068,STEEL)
		for y in [.65,1.07]: g.box(1.92*a,y,-.15,.06,.053,3.5,GOLD)
	match k:
		"derrick","refinery":
			for j in (2 if k=="derrick" else 4):
				var x=-.94+1.88*(j%2)
				var z=-1.05+1.64*floori(j/2.)
				var h=1.62 if k=="derrick" else 2.44
				g.cyl(x,.28+h*.5,z,.68,h,IVORY,14)
				for y in [.42,h-.2,h+.28]: g.cyl(x,y,z,.71,.12,RUST,14)
				g.cyl(x,h+.41,z,.69,.21,STEEL,14,.62)
				g.cyl(x,h+.57,z,.16,.13,DARK)
				g.rod(Vector3(x,1,z),Vector3(x,1,z+.8),.085,GOLD)
				g.rod(Vector3(x,1,z+.8),Vector3(x,.41,z+.8),.085,GOLD)
			g.box(0,.43,1.55,3.4,.15,.15,RUST)
			if k=="derrick":
				for a in [-1,1]:
					for b in [-1,1]:
						g.rod(Vector3(.76*a,.3,.76+b*.52),Vector3(0,2.48,.76+b*.16),.093,STEEL)
				g.cyl(-1.41,1.29,.76,.068,2.02,IVORY)
				g.box(1.28,.72,.76,.67,.87,.96,RUST,.12)
			else:
				for x in [-.24,.24]:
					g.cyl(x,1.96,0,.188,3.55,DARK)
					g.cyl(x,3.47,0,.2,.24,RUST)
		"station":
			for x in [-1.,1.]:
				g.cyl(x,1.44,0,.84,2.38,STEEL,12,.76)
				for j in 5: g.cyl(x,.64+j*.41,0,.86-j*.041,.12,GOLD,12)
				g.cyl(x,2.68,0,.52,.1,DARK)
		_:
			g.box(0,1.15,0,3.44,1.8,2.93,IVORY,.16)
			g.box(0,2.1,0,3.6,.18,3.05,STEEL,.1)
			for a in [-1,1]:
				g.box(0,1.28,a*1.48,3.25,.51,.06,GLASS)
				g.box(0,.86,a*1.55,1.2,1.22,.13,DARK)
			if k=="hospital":
				for j in 2: g.box(0,2.23,0,2.15,.08,.62,Color("d64234"),0,1,Vector3(0,j*PI/2,0))
			elif k=="relaypost": g.cyl(0,2.65,0,.16,.97,DARK)
			elif k=="garage":
				for x in [-.84,.84]:
					g.cyl(x,2.34,0,.67,.3,DARK)
					g.cyl(x,2.5,0,.36,.04,STEEL)
			else:
				for j in 3: g.panel(j-1,2.55,0,.89,.73,1.98,RUST if j else GOLD)
