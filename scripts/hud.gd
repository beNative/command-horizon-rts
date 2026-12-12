extends Control
const REG=preload("../assets/Ubuntu-R.ttf")
const BOLD=preload("../assets/Heading.tres")
const MONO=preload("../assets/UbuntuMono-B.ttf")
const MAP=Rect2(23,671,206,206)
const INK=Color("0b151fee")
const PANEL=Color("101e2bfc")
const TILE=Color("1b3041")
const EDGE=Color("365163")
const MUTED=Color("9fb5c3")
const PAPER=Color("f1f5f2")
const MINT=Color("66efd0")
const GOLD=Color("ffc15c")
const RED=Color("ff7765")
var game
var actions=[]
var hover=""
var double_click=false
var mini
var mini_tick=-1
var bridge_count=-1
var previews=[]
var mini_land := PackedColorArray()
var mini_fog := PackedByteArray()
var mini_image: Image
var s
var mouse
var cam
var team
var accent
var ui=Transform2D.IDENTITY
var vw=1600.0
var vh=900.0

# Panels and tactical indicators use the same local scale. Projected
# positions and raw input are converted from the current viewport.
func region(offset=Vector2.ZERO):
	ui=Transform2D(0.0,Vector2.ONE*game.ui_scale,0.0,offset*game.ui_scale)
	draw_set_transform_matrix(ui)
	mouse=ui.affine_inverse()*game.mouse

func hit(r,key):
	actions.append([ui*r,key])

func _ready():
	mouse_filter=MOUSE_FILTER_IGNORE
	size=get_viewport_rect().size

func reset_map():
	mini=null
	mini_land.clear()
	mini_fog.clear()
	mini_tick=-1
	actions=[]

# Use one transform for the whole command dock, including input and the
# minimap. At smaller scales the extra space remains playable.
func dock_origin() -> Vector2:
	return Vector2(maxf(0,(size.x/game.ui_scale-1600)*0.5),size.y/game.ui_scale-900)

func dock_point(p:Vector2) -> Vector2:
	return p/game.ui_scale-dock_origin()

func status_width() -> float:
	return clampf(size.x/game.ui_scale-988,246,340)

func dock_top() -> float:
	if size.x/game.ui_scale<1250: return 666
	if size.x/game.ui_scale<1599.9: return 696
	return 727

func map_rect():
	return Rect2((MAP.position+dock_origin())*game.ui_scale,MAP.size*game.ui_scale)

func map_world(p):
	return ((dock_point(p)-MAP.position)*112/MAP.size).clamp(Vector2.ONE,Vector2.ONE*111)

func map_point(p): return MAP.position+p*MAP.size/112
const MAP_PANEL=Rect2(10,550,239,350)
func over_map_panel(p): return MAP_PANEL.has_point(dock_point(p))

func playfield(p):
	if p.y<=61*game.ui_scale: return false
	var local=dock_point(p)
	if MAP_PANEL.has_point(local): return false
	if local.x<10 or local.x>minf(1600,size.x/game.ui_scale)-8: return true
	return local.y<(716 if local.x<260+status_width() else dock_top()-11)

func camera_area(p):
	if game.state=="menu": return p.x>570*game.ui_scale and p.y>(193 if game.software else 138)*game.ui_scale and p.y<size.y-116*game.ui_scale
	return game.state=="play" and playfield(p)

func action_at(p):
	for pair in actions:
		if pair[0].has_point(p): return pair[1]
	return ""

func box(x,y,w,h,c): draw_rect(Rect2(x,y,w,h),c)
func line(a,b,c,width=1): draw_line(a,b,c,width,true)
func label(x,y,t,px=18,c=PAPER,f=BOLD,width=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(f,Vector2(x,y),str(t),align,width,px,c)
func mid(x,y,w,t,px=18,c=PAPER,f=BOLD): label(x,y,t,px,c,f,w,HORIZONTAL_ALIGNMENT_CENTER)
func panel(x,y,w,h):
	box(x,y,w,h,PANEL)
	draw_rect(Rect2(x,y,w,h),EDGE,false,1)
func button(key,x,y,w,h,title,tip="",primary=false,enabled=true):
	var r=Rect2(x,y,w,h)
	var over=r.has_point(mouse)
	var c=GOLD if primary else TILE
	if over and enabled: c=c.lightened(0.17)
	draw_rect(r,c if enabled else Color("152533"))
	draw_rect(r,GOLD if primary else (MINT if over and enabled else EDGE),false,1)
	mid(x,y+h/2+6,w,title,18,(PANEL if primary else PAPER) if enabled else MUTED)
	hit(r,key if enabled else "disabled")
	if over: hover=tip

func logo(p,scale_factor,c):
	draw_set_transform_matrix(ui*Transform2D(0.0,Vector2.ONE*scale_factor,0.0,p))
	for a in [-1,1]:
		draw_colored_polygon(PackedVector2Array([Vector2(0,-18),Vector2(a*24,9),Vector2(a*11,9),Vector2(0,-5)]),c)
		draw_colored_polygon(PackedVector2Array([Vector2(a*4,4),Vector2(a*14,16),Vector2(a*4,16)]),c)
	draw_set_transform_matrix(ui)

func _draw():
	if not game or not game.sim: return
	s=game.sim
	cam=game.cam
	team=s.teams[0]
	accent=Color(s.faction(0).color)
	mouse=game.mouse
	ui=Transform2D.IDENTITY
	vw=size.x/game.ui_scale
	vh=size.y/game.ui_scale
	actions.clear()
	hover=""
	match game.state:
		"menu":
			region()
			menu()
		"play":
			region()
			overlay()
			topbar()
			region(dock_origin())
			deck()
			if game.debug:
				region(Vector2(vw-1600,0))
				profiling()
		"atlas": battlefield_picker()
		"operations","campaign","custom","editor": operations()
		_: modal()
	region()
	for i in (game.notes.size() if game.state in ["menu","play"] else 0):
		var t=game.notes[i][0]
		var w=REG.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+32
		box(20,84+i*36,w,32,INK)
		box(20,84+i*36,3,32,GOLD)
		label(35,106+i*36,t,18,PAPER,REG)
	if hover: tooltip()

func menu():
	var compact=vh<890
	var top=18 if compact else maxf(62,(vh-780)*0.5)
	var origin=top+111+(vh-600)*0.34 if compact else top+286
	var row=clampf((vh-origin-225)/3.0,60,74) if compact else 74
	var start=origin+3*row+57 if compact else origin+315
	for i in 64: box(570+i*6,0,6,vh,Color(0.031,0.067,0.104,0.94*(1-i/64.0)))
	box(0,0,570,vh,Color("08111bf2"))
	if compact:
		var height=origin-15
		var title_size=mini(74,roundi(height*0.49))
		logo(Vector2(65,height*0.5),1.2,GOLD)
		label(110,height*0.46,"COMMAND",title_size)
		label(110,height*0.46+title_size*0.94,"HORIZON",roundi(title_size*1.1),GOLD)
	else:
		box(70,top,5,39,GOLD)
		logo(Vector2(116,top+20),1.04,GOLD)
		label(158,top+28,"OPERATIONS   /   SKIRMISH",21,MUTED,MONO)
		label(65,top+139,"COMMAND",82,PAPER)
		label(65,top+219,"HORIZON",92,GOLD)
	box(72,origin-15,463,1,EDGE)
	var choices=[["faction","COMMAND",s.faction(0).name],["theater","BATTLEFIELD",s.maps[game.theater].name],["level","OPPOSITION",["Easy","Normal","Hard"][game.difficulty]]]
	for i in 3:
		var y=origin+i*row
		var r=Rect2(72,y,464,minf(61,row-5))
		draw_rect(r,TILE if r.has_point(mouse) else PANEL)
		box(72,y,3,r.size.y,accent if not i else EDGE)
		label(92,y+22,choices[i][1],15,MUTED,MONO)
		label(92,y+46,choices[i][2],22)
		if i==1:
			label(432,y+37,"%02d / %02d"%[game.theater+1,s.maps.size()],15,MINT,MONO)
		label(497,y+38,"›",32,GOLD)
		hit(r,choices[i][0])
	wrap_text(73,origin+3*row+18,465,s.faction(0).trait,18,MUTED)
	var step=56 if compact else 61
	button("start",72,start,464,60,"DEPLOY     ›","Start a new skirmish    [Enter]",true)
	button("load",72,start+75,224,47,"Load game","Resume your last save",false,FileAccess.file_exists(game.Storage.PATH))
	button("settings",311,start+75,225,47,"Settings")
	button("help",72,start+75+step,224,47,"Field manual")
	button("exit",311,start+75+step,225,47,"Quit")
	region(Vector2(vw-1600,vh-900))
	box(1100,784,454,68,INK)
	box(1100,784,4,68,RED)
	label(1125,811,"HOSTILE COMMAND",16,MUTED,MONO)
	label(1125,838,s.faction(1).name,23)
	button("rival",1421,797,115,42,"Change","Cycle the opposing faction")
	region(Vector2(vw-1600,0))
	panel(1140,24,414,76)
	label(1156,53,"BASE VIEW",17,MINT,MONO)
	label(1156,80,"%.2f×"%(cam.DEFAULT_ZOOM/cam.size),18,PAPER,MONO)
	camera_buttons(1250,32)
	box(1140,106,414,32,INK)
	mid(1140,128,414,game.renderer,16,GOLD if game.software else MUTED,MONO)
	if game.software:
		box(1140,138,414,55,INK)
		mid(1140,159,414,"Hardware acceleration unavailable",17,GOLD)
		mid(1140,181,414,"Check the graphics driver and restart the game.",16,PAPER,REG)
	button("operations",1140,201,414,53,"Campaign   /   Skirmish   /   Editor","Open operations")
	button("view_reset",1471,51,70,34,"Reset","Reset camera   R")

func wrap_text(x,y,w,t,px,c):
	var buffer=""
	for word in t.split(" "):
		if REG.get_string_size(buffer+word,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
			label(x,y,buffer,px,c,REG)
			y+=px+5
			buffer=""
		buffer+=word+" "
	label(x,y,buffer,px,c,REG)
	return y

func battlefield_picker():
	box(0,0,size.x,size.y,Color("040c16d9"))
	region(Vector2(vw-1016,vh-572)*0.5)
	panel(0,0,1016,572)
	box(0,0,1016,4,GOLD)
	logo(Vector2(49,45),0.87,GOLD)
	label(88,56,"Select battlefield",32)
	button("back",850,22,138,43,"Back   Esc")
	for i in s.maps.size():
		var data=s.maps[i]
		if i>=previews.size(): previews.append(s.Navigation.new(data,true))
		var nav=previews[i]
		var x=24+(i%4)*244
		var y=82+floori(i/4.0)*223
		var r=Rect2(x,y,234,213)
		var hot=r.has_point(mouse)
		var active=i==game.theater
		draw_rect(r,EDGE if hot else TILE)
		draw_rect(r,GOLD if active else (MINT if hot else EDGE),false,2 if active else 1)
		var origin=Vector2(x+56,y+10)
		var k=122.0/112.0
		draw_rect(Rect2(origin,Vector2.ONE*122),Color(data.soil).darkened(0.14))
		var course=PackedVector2Array()
		for z in range(0,113,2): course.append(origin+Vector2(nav.river_x(z),z)*k)
		draw_polyline(course,Color(data.water),7.3,true)
		for lane in [nav.lane,112-nav.lane]:
			line(origin+Vector2(lane*k,0),origin+Vector2(lane*k,122),Color(data.road),3)
		for b in nav.bridges:
			line(origin+Vector2(nav.road_start,b)*k,origin+Vector2(112-nav.road_start,b)*k,Color(data.road),3)
			line(origin+Vector2(51,b)*k,origin+Vector2(61,b)*k,PAPER,4)
		for h in nav.hills:
			draw_circle(origin+Vector2(h.x,h.z)*k,h.y*k,Color(data.stone),true,-1,true)
		for seam in nav.seams:
			draw_circle(origin+seam.p*k,2.25,MINT)
		for side in 2:
			var p=origin+s.HQ[side]*k-Vector2.ONE*4
			draw_rect(Rect2(p,Vector2.ONE*8),INK)
			draw_rect(Rect2(p+Vector2.ONE,Vector2.ONE*6),RED if side else Color("20b1fb"))
		mid(x,y+157,234,data.name,20,GOLD if active else PAPER)
		mid(x,y+180,234,data.biome,16,PAPER,REG)
		mid(x,y+200,234,"%d CROSSINGS   /   %d SEAMS"%[nav.bridges.size(),nav.seams.size()],14,MINT,MONO)
		hit(r,"map-"+str(i))
	label(28,552,"BLUE   Your base             RED   Rival base             MINT   Ore seam",17,MUTED,MONO)
	label(807,552,"SKIRMISH   /   08",17,GOLD,MONO)

func modal():
	box(0,0,size.x,size.y,Color("040c16b2"))
	region(Vector2((vw-1600)*0.5,(vh-900)*0.5))
	var compact=vh<720
	var help=game.state=="help"
	var x=390 if help else 530
	var w=1600-2*x
	var inset=61 if compact else 0
	panel(x,104+inset,w,692-inset*2)
	box(x,104+inset,w,5,GOLD)
	var title={"pause":"Command paused","settings":"Settings","help":"Field manual","end":"Victory" if s.winner==0 else "Defeat"}[game.state]
	logo(Vector2(x+59,173+inset*0.68),1,GOLD)
	label(x+106,187+inset*0.68,title,40)
	box(x+35,217+inset*0.48,w-70,1,EDGE)
	match game.state:
		"pause":
			for i in 7: button(["resume","save","load","settings","help","menu","exit"][i],575,(260+i*64 if compact else 245+i*75),450,54,["Resume","Save skirmish","Load skirmish","Settings","Field manual","Return to workshop" if s.options.has("region") else "Return to menu","Quit"][i],"",i==0,i!=2 or FileAccess.file_exists(game.Storage.PATH))
		"end":
			mid(x,290,w,"Objective achieved" if s.winner==0 else "Operation lost",26,GOLD)
			var rows=[["Duration",duration()],["Credits earned",team.earned],["Enemy losses",team.kills],["Units remaining",team.pop]]
			for i in 4:
				label(590,363+i*48,rows[i][0],20,MUTED,REG)
				label(915,363+i*48,rows[i][1],23,PAPER,MONO)
			button("campaign" if s.mission>=0 else "start",575,595,450,64,"Campaign" if s.mission>=0 else "Play again","",true)
			button("menu",575,668,450,53,"Return to workshop" if s.options.has("region") else "Return to menu")
		"settings":
			var y=250 if compact else 230
			var step=34 if compact else 40
			label(575,y+24,"Interface scale",19,GOLD)
			button("smaller",787,y,43,33,"−","Ctrl + minus",false,game.ui_percent>game.UI_SCALES.front())
			button("scale_reset",836,y,110,33,"%d%%"%game.ui_percent,"Reset to 100%   •   Ctrl + Home")
			button("larger",952,y,74,33,"+","Ctrl + plus",false,game.ui_percent<game.UI_SCALES.back())
			y+=step
			label(575,y+24,"Game speed",19,GOLD)
			button("slower",787,y,43,33,"−","Slow down",false,game.game_speed>game.GAME_SPEEDS.front())
			button("normal_speed",836,y,110,33,str(game.game_speed)+"×","Reset to normal speed")
			button("faster",952,y,74,33,"+","Speed up",false,game.game_speed<game.GAME_SPEEDS.back())
			for i in 7:
				y+=step
				label(575,y+24,["Music","Effects","Interface sounds","Voices","Pan speed","Zoom sensitivity","Pan response"][i],19)
				button("option-"+str(i),787,y,43,33,"−")
				button("option+"+str(i),952,y,74,33,"+")
				mid(836,y+23,110,str(roundi((game.sound.levels[i] if i<4 else [cam.speed,cam.zoom_speed,cam.response][i-4])*100))+"%",20,MINT,MONO)
			y+=step+3
			button("edge",575,y,135,38,"Edges   "+("ON" if cam.edges else "OFF"))
			button("lens",716,y,154,38,"Perspective" if cam.cinematic else "Orthographic","Switch projection   V")
			button("fullscreen",876,y,149,38,"Fullscreen","Toggle fullscreen   F11")
			button("shadows",575,y+45,135,38,"Shadows "+("ON" if game.shadows else "OFF"))
			button("msaa",716,y+45,154,38,"MSAA   %d×"%game.samples,"Smooth 3D edges   •   2×, 4× or 8×")
			button("vsync",876,y+45,149,38,"VSync   "+("ON" if game.vsync else "OFF"),"Synchronize frames with the display")
			var pixels=game.get_window().size
			mid(570,y+102,460,"%d × %d  •  %s"%[pixels.x,pixels.y,game.renderer.trim_prefix("GPU  •  ")],14,GOLD if game.software else MUTED,MONO)
			button("scheme",575,y+111,235,40,"Mouse   •   "+["Right-click","Classic","Alternate"][game.mouse_scheme],"Right-click keeps drag scrolling. Classic uses left-click orders. Alternate uses WASD.")
			button("detail",817,y+111,122,40,"Detail "+["Low","Auto","High"][game.detail],"Adjust how far fine scenery and model details remain visible")
			button("back",946,y+111,79,40,"Done","",true)
		"help":
			label(432,278 if compact else 260,"Destroy the rival HQ. Keep yours standing.",25,GOLD)
			var y=286 if compact else wrap_text(432,301,738,"Start with a flux plant and barracks. Select HQ to train extra haulers. Build a motor works for armor. Place supply hubs close to ore to shorten the trip. Low power slows queues and disables towers.",19,PAPER)
			var rows=[["WASD / arrows","Pan   •   Shift boosts speed   •   Q / E rotate"],["Middle drag","Pan   •   Shift + middle drag rotates and tilts"],["Wheel / + / −","Zoom   •   Shift + wheel rotates   •   Page Up / Down tilts"],["Click or drag","Select   •   Shift adds   •   double-click for same type"],["Right-click","Move, attack, assign ore or set a production rally"],["Shift + click","Queue moves   •   L cycles formations   •   C follows"],["Ctrl + / −","Resize interface   •   Ctrl + Home resets to 100%"],["V / F6–F8","Switch lens   •   Ctrl + F6–F8 saves a view   •   F6–F8 recalls"],["F / M / G / T","Attack-move, move, guard or patrol, then click"],["X / Tab / B","Stop, select army or open construction"],["Ctrl + number","Set group   •   number recalls   •   press twice to focus"],["H / Space / Z","HQ, center (twice to fit) or queue first item"],["R / F5 / F9","Reset view, save or load   •   Esc pauses   •   F3 stats"]]
			if game.classic:
				rows[0]=["Arrows / edges","Pan   •   Alt + Q / E rotate   •   Shift boosts speed"]
				rows[1]=["Wheel button","Drag to rotate and tilt   •   click to reset view"]
				rows[5]=["Alt / Ctrl + click","Queue a waypoint / force fire, including friendly targets"]
				rows[3]=["Left click / drag","Select or order   •   Shift toggles   •   double-click matches"]
				rows[4]=["Right click / drag","Cancel or deselect   •   drag for rapid scrolling"]
				if not game.left_orders:
					rows[3]=["Left click / drag","Select   •   Shift toggles   •   click empty ground to deselect"]
					rows[4]=["Right click / drag","Move, attack, mine or rally   •   drag to scroll"]
					rows[5]=["Shift + right click","Queue a waypoint   •   Ctrl + left click forces fire"]
				rows[9]=["Q / W / E","Army / aircraft / same types   •   twice for whole map"]
			for i in rows.size():
				label(432,y+29+i*25,rows[i][0],19,MINT,MONO)
				label(621,y+29+i*25,rows[i][1],17,PAPER,REG)
			button("back",432,670 if compact else 712,736,48,"Back","",true)

func duration():
	var seconds=floori(s.tick/10.0)
	return "%02d:%02d"%[floori(seconds/60.0),seconds%60]

func topbar():
	box(0,0,vw,61,INK)
	box(0,60,vw,2,EDGE)
	logo(Vector2(44,30),0.84,accent)
	label(82,27,s.faction(0).name.to_upper(),18)
	var subtitle=s.maps[s.theater].name.to_upper() if vw>=1550 else game.world.climate.caption
	if vw<1550 and s.options: subtitle=s.objective()
	label(82,47,subtitle,14 if s.options else 16,MUTED,MONO)
	var income=0
	for entry in team.receipts: income+=entry[1]
	var items=[[306,"CREDITS",str(team.cash),GOLD],[472,"LAST 60 S","+"+str(income),MINT],[636,"POWER","%d / %d"%[team.demand,team.supply],RED if team.low else MINT],[807,"UNITS","%d / %d"%[team.pop,s.rules.max_units],PAPER]]
	for i in items.size():
		var a=items[i]
		a[0]=294+i*minf(168,(vw-592)/4.0)
		box(a[0]-19,14,1,34,EDGE)
		label(a[0],22,a[1],15,MUTED,MONO)
		label(a[0],48,a[2],20 if vw<1200 else 24,a[3],MONO)
	if vw>=1550:
		label(1004,23,game.world.climate.caption,16,GOLD,MONO)
		label(1004,47,s.objective(),17)
	region(Vector2(vw-1600,0))
	mid(1291,23,105,duration(),21,PAPER,MONO)
	button("slower",1291,29,25,25,"−","Slow down",false,game.game_speed>game.GAME_SPEEDS.front())
	button("faster",1371,29,25,25,"+","Speed up",false,game.game_speed<game.GAME_SPEEDS.back())
	mid(1316,47,55,str(game.game_speed)+"×",16,GOLD if game.game_speed!=1 else MINT,MONO)
	hit(Rect2(1316,29,55,25),"normal_speed")
	button("help",1404,11,52,39,"?","Field manual   F1")
	button("pause",1468,11,110,39,"Pause","Pause   Esc")

# Static terrain is independent of navigation occupancy. Recolor only changed
# fog cells so panning across the map never triggers a full terrain rebuild.
func refresh_map():
	if bridge_count!=s.nav.bridges.size():
		reset_map()
		bridge_count=s.nav.bridges.size()
	if mini_tick==s.sight_revision: return
	mini_tick=s.sight_revision
	if mini==null:
		mini_image=Image.create(113,113,false,Image.FORMAT_RGB8)
		var region=s.maps[s.theater]
		var land_color=Color(region.soil).darkened(0.23)
		var track_color=Color(region.road).lightened(0.16)
		var river_color=Color(region.water)
		var hill_color=Color(region.stone).darkened(0.19)
		for z in 113:
			for x in 113:
				var p=Vector2(x,z)
				var c=track_color if s.nav.road(p) else land_color
				if s.nav.terrain_blocked(p): c=river_color if absf(x-s.nav.river_x(z))<4 else hill_color
				mini_land.append(c)
	var fog=s.fog[0].get_data()
	if fog==mini_fog: return
	for i in fog.size():
		if mini!=null and fog[i]==mini_fog[i]: continue
		var c=mini_land[i].lerp(Color("101d2a"),0.84*(1-fog[i]/255.0))
		mini_image.set_pixel(i%113,floori(i/113.0),c)
	mini_fog=fog
	if mini: mini.update(mini_image)
	else: mini=ImageTexture.create_from_image(mini_image)

func camera_buttons(x,y):
	for i in 3:
		var col=x+i*72
		mid(col,y+15,68,["ZOOM","ROTATE","TILT"][i],15,MUTED,MONO)
		for j in 2:
			var idx=i*2+j
			var key=["zoom_out","zoom_in","turn_left","turn_right","tilt_down","tilt_up"][idx]
			var tip=["Zoom out   −","Zoom in   +","Turn left   Q","Turn right   E","Lower view   Page Down","Raise view   Page Up"][idx]
			var r=Rect2(col+j*35,y+21,33,33)
			var over=r.has_point(mouse)
			draw_rect(r,EDGE if over else TILE)
			hit(r,key)
			if over: hover=tip
			var c=MINT if over else PAPER
			var p=r.get_center()
			var signum=2*j-1
			if i==0:
				line(p-Vector2(7,0),p+Vector2(7,0),c,2)
				if j: line(p-Vector2(0,7),p+Vector2(0,7),c,2)
			elif i==1:
				draw_arc(p,7,-PI-0.4,0.4,22,c,2,true)
				var head=p+Vector2(signum*6.6,2.7)
				line(head,head+Vector2(-signum*6,-2),c,2)
				line(head,head+Vector2(signum*3,-6),c,2)
			else:
				var tip_pos=p-Vector2(0,signum*4)
				for a in [-1,1]: line(tip_pos,p+Vector2(a*7,signum*3),c,2)

func draw_map():
	panel(12,552,228,336)
	camera_buttons(20,560)
	box(23,622,206,1,EDGE)
	refresh_map()
	var dial=Vector2(35,643)
	draw_arc(dial,13,0,TAU,32,EDGE,1.4,true)
	var north=Vector2.UP.rotated(cam.yaw)
	draw_colored_polygon([dial+north*12,dial-north*5+north.orthogonal()*4,dial-north*5-north.orthogonal()*4],MINT)
	label(58,649,"%.2f×"%(cam.DEFAULT_ZOOM/cam.size),18,PAPER,MONO)
	button("view_reset",126,629,103,27,"Reset  R","Restore zoom, heading and tilt")
	draw_texture_rect(mini,MAP,false)
	for seam in s.nav.seams:
		if seam.ore: draw_circle(map_point(seam.p),3,MINT)
	for e in s.entities.values():
		if e.has("facility"):
			var at=map_point(e.p)
			var color=GOLD if e.side<0 or not s.visible(0,e) else (MINT if s.allied(0,e.side) else RED)
			draw_circle(at,7,INK)
			mid(at.x-7,at.y+4,14,s.Facilities.ICONS[s.Facilities.TYPES.find(e.k)],13,color,MONO)
			continue
		if not s.visible(0,e): continue
		var p=map_point(e.p)
		var w=7 if e.base else 4
		box(p.x-w/2,p.y-w/2,w,w,accent if not e.side else (MINT if s.allied(0,e.side) else RED))
	for i in s.teams.size():
		if s.fallen.has(i): continue
		var p=map_point(s.starts[i])
		draw_rect(Rect2(p-Vector2.ONE*6,Vector2.ONE*12),(MINT if s.allied(0,i) else RED) if i else PAPER,false,2)
	var corners=PackedVector2Array()
	for p in [Vector2(0,61*game.ui_scale),Vector2(size.x,61*game.ui_scale),Vector2(size.x,(dock_top()-11+dock_origin().y)*game.ui_scale),Vector2(0,(dock_top()-11+dock_origin().y)*game.ui_scale)]:
		corners.append(map_point(cam.ground(p)))
	var bounds=PackedVector2Array([MAP.position,Vector2(MAP.end.x,MAP.position.y),MAP.end,Vector2(MAP.position.x,MAP.end.y)])
	for poly in Geometry2D.intersect_polygons(corners,bounds):
		poly.append(poly[0])
		draw_polyline(poly,PAPER,1.4,true)

func bar(x,y,w,h,f,c):
	box(x,y,w,h,Color("081522"))
	box(x+1,y+1,(w-2)*clampf(f,0,1),h-2,c)

func deck():
	draw_map()
	var dock_width=minf(vw,1600)
	var status=status_width()
	var top=dock_top()
	var cols=4 if size.x/game.ui_scale<1250 else 5
	var left=264+status
	var space=dock_width-12-left
	var compact=size.x/game.ui_scale<1599.9
	var narrow=status<300
	panel(252,727,status,161)
	panel(left,top,space,888-top)
	var obj=game.selected()
	var build=game.selection_menu=="build" or obj.is_empty()
	if obj.is_empty():
		label(272,758,"Field command",23)
		label(272,792,"Select units by dragging." if narrow else "Click or drag to select units.",18,MUTED,REG)
		label(272,822,"Left-click for orders." if game.left_orders else "Right-click for orders.",18,MUTED,REG)
		label(272,859,"F1   FIELD MANUAL",17,MINT,MONO)
	else:
		var title=s.db[obj.k].name if game.chosen.size()==1 else str(game.chosen.size())+(" structures" if obj.base else " units selected")
		label(272,759,title,21 if narrow else 23)
		var hp=0.0
		var total=0
		var kills=0
		for id in game.chosen:
			var u=s.entities[id]
			hp+=maxf(0,u.hp)
			total+=u.maxhp
			kills+=u.kills
		bar(272,773,status-40,8,hp/total,MINT if hp/total>0.33 else RED)
		label(272,802,"%d / %d HP"%[ceil(hp),total],16,MUTED,MONO)
		if obj.build:
			label(272,841,"%s   %d%%"%[game.world.build_phase(obj),100-100.0*obj.build/obj.duration],18,GOLD)
			bar(272,858,status-40,8,1.0-float(obj.build)/obj.duration,GOLD)
		elif obj.queue.size():
			var k=obj.queue[0]
			var pitch=(status-40)/6.0
			for i in obj.queue.size():
				var entry=obj.queue[i]
				button("refund-"+str(i),272+i*pitch,810,pitch-2,33,s.db[entry].name.left(2),"Cancel "+s.db[entry].name+"   •   Refund $"+str(obj.paid[i] if obj.has("paid") else s.price(entry,0)),i==0)
			bar(272,856,status-40,8,float(obj.work)/s.duration(k,0),GOLD)
		elif obj.base:
			label(272,836,"Repairing" if obj.repair else ("Offline" if obj.k=="turret" and team.low else "Operational"),18,MINT)
			var status_line="GRID   %d"%s.grid_output(obj.k,0)
			if obj.has("facility"):
				status_line="CAPTURED"
				if obj.k in ["derrick","depot"]: status_line="PAYOUT IN %d s"%ceili((obj.due-s.tick)/float(s.RATE))
			elif obj.k in ["lab","core"]:
				status_line="RESEARCH   %d / 10"%team.tech.size()
			elif obj.k=="hq" and team.f==0 and s.tick<s.powers.get(0,-1)-90*s.RATE:
				status_line="GRID PULSE  +25"
			elif s.db[obj.k].has("make"):
				status_line="LEFT-CLICK  /  RALLY" if game.left_orders else "RIGHT-CLICK  /  RALLY"
			label(272,865,status_line,16,MUTED,MONO)
		else:
			var queued=" +%d"%obj.waypoints.size() if obj.waypoints.size() else ("" if narrow else "  /  %d KILLS"%kills)
			label(272,831,obj.mode.to_upper()+queued,16,MINT,MONO)
			button("follow",status+139,809,99,32,"Tracking" if cam.following else "Follow  C","Follow selected units   •   C",cam.following)
			label(272,862,"CARGO %d/%d"%[obj.cargo,s.capacity(0)] if obj.k=="rig" else ("VETERANCY   "+str(mini(3,kills)) if game.chosen.size()==1 else "SHIFT + CLICK  /  ADD"),17,GOLD,MONO)
	var grid_x=left+12
	var grid_y=740
	var height=63
	if compact:
		var tab=(space-29)/3.0
		button("build",grid_x,top+8,tab,34,"Build   B","Open construction",build)
		button("commands",grid_x+tab+3,top+8,tab,34,"Orders","Selection commands",not build,not obj.is_empty())
		button("army",grid_x+2*tab+6,top+8,tab,34,"Army   Tab","Select all combat units")
		grid_y=top+48
		height=53 if cols==4 else 64
	else:
		button("build",617,740,151,40,"Build   [B]","Open construction",build)
		button("commands",617,787,151,40,"Orders","Selection commands",not build,not obj.is_empty())
		button("army",617,834,151,40,"Army  [Tab]","Select all combat units")
		grid_x=786
	var pitch=(dock_width-grid_x-19)/cols
	var width=pitch-6
	var list=[]
	if build: list=s.BUILD
	elif not obj.base: list=["move","advance","guard","patrol","stop","hold"]+s.Formation.SHAPES
	else:
		if not obj.build:
			for k in s.db[obj.k].get("make",[]):
				if not s.db[k].has("only") or s.db[k].only==team.f: list.append(k)
			if s.db[obj.k].has("make") and obj.k not in ["lab","core"]: list.append("rally")
			list.append("repair")
			if obj.k=="hq": list.append("ability")
			if obj.k=="supply" and team.f==2: list.append("relocate")
		if obj.k!="hq" and not obj.has("facility"): list.append("sell")
	if list.size()==0: label(grid_x+10,818,"Construction in progress",20,MUTED)
	for i in list.size():
		var index=i
		# Keep all four formation choices together on the last row.
		if cols==4 and list[i] in s.Formation.SHAPES: index+=2
		var x=grid_x+(index%cols)*pitch
		var y=grid_y+floori(float(index)/cols)*(height+6)
		if list[i] in s.Formation.SHAPES: formation_card(list[i],x,y,width,height)
		else: card(list[i],x,y,obj,width,height)

func formation_card(shape,x,y,w,h):
	var r=Rect2(x,y,w,h)
	var hot=r.has_point(mouse)
	var active=not game.locked_offsets and shape==game.formation
	var c=GOLD if active else (MINT if hot else MUTED)
	draw_rect(r,Color("3d3829") if active else TILE)
	draw_rect(r,c if hot or active else EDGE,false,1.5)
	var origin=Vector2(x+(21 if w<132 else 29),y+h*0.5)
	var spacing=7 if shape in ["Column","Line"] else 10
	if shape=="Wedge": spacing=5 if w<132 else 7
	for offset in s.Formation.offsets(7 if shape=="Wedge" else 5,shape,spacing):
		draw_circle(origin+offset,2.7,c,true,-1,true)
	var left=x+(41 if w<132 else 55)
	label(left,y+h*0.43,shape,18,GOLD if active else PAPER)
	label(left,y+h*0.79,"ACTIVE" if active else "FORM",14,c,MONO)
	hit(r,shape)
	if hot: hover="Choose "+shape+" for the next order   •   L cycles   •   M previews"

func card(k,x,y,obj,w,h):
	var r=Rect2(x,y,w,h)
	var hot=r.has_point(mouse)
	var title=""
	var cost=""
	var tip=""
	var reason=""
	var color=MINT
	if s.db.has(k):
		var d=s.db[k]
		title=d.name
		cost="$"+str(s.price(k,0))
		reason=s.requirement(k,0)
		if not k in s.BUILD and obj.queue.size()>=6: reason="Queue full"
		color=GOLD
		tip=d.info+"    "+str(s.duration(k,0)/10.0)+" s"
		if k=="plant": tip="Generates %d power   •   %d s"%[s.grid_output(k,0),ceili(s.duration(k,0)/10.0)]
		if d.has("power") and d.power<0: tip+="    "+str(ceili(-d.power*s.faction(0).power))+" power"
		if reason: tip=reason+"  •  "+tip
	else:
		var left=maxi(0,ceili((s.powers.get(0,-1)-s.tick)/float(s.RATE)))
		if k=="ability" and left: reason="Recharging"
		var commands={"ability":[s.SKILLS[team.f],str(left)+" s" if left else "READY",s.SKILL_INFO[team.f]+"   •   120 s cooldown"],"rally":["Rally point","FLAG","Click a destination for new units"],"move":["Move","M","Move without engaging"],"advance":["Attack-move","F","Advance and engage contacts"],"guard":["Guard","G","Defend a chosen location"],"patrol":["Patrol","T","Walk between here and a chosen point"],"stop":["Stop","X","Cancel current order"],"hold":["Hold","•","Stay here and fire at nearby enemies"],"repair":["Repair","ON" if obj.get("repair") else "OFF","Restore 8 HP per 2 credits"],"sell":["Demolish","+80%" if obj.get("build") else ("+75%" if team.tech.has("salvage") else "+50%"),"Remove structure and salvage credits"],"relocate":["Relocate","FREE","Move this hub to another valid site"]}
		title=commands[k][0]
		cost=commands[k][1]
		tip=commands[k][2]
		if k=="sell": color=RED
	var active=game.blueprint==k or game.mode==k
	draw_rect(r,TILE.lightened(0.12) if hot or active else (Color("172633") if reason else TILE))
	draw_rect(r,color if active or hot else EDGE,false,1)
	box(x,y,3,h,EDGE if reason else color)
	var font_size=17
	while font_size>12 and BOLD.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>w-15: font_size-=1
	label(x+9,y+h*0.41,title,font_size,MUTED if reason else PAPER)
	label(x+9,y+h*0.8,cost,16,MUTED if reason else color,MONO)
	var hint=""
	if reason:
		hint="LOCK"
		if reason=="Researched": hint="DONE"
	elif s.db.has(k): hint=str(ceili(s.duration(k,0)/10.0))+" s"
	label(x+w-46,y+h*0.8,hint,15,MUTED,MONO)
	hit(r,"disabled" if reason else k)
	if hot: hover=tip

# The canvas scales strokes, type and badges together. Convert projected
# anchor points back to its local units so they stay attached to the world.
func project_ui(p:Vector2,height=0.0) -> Vector2:
	return cam.screen(p,height)/game.ui_scale

func ring(point,r,color):
	var pts=PackedVector2Array()
	for i in 33: pts.append(project_ui(point+Vector2.from_angle(i*TAU/32)*r,0.12))
	draw_polyline(pts,color,2,true)

# Clip projected ground segments before drawing. At low pitch a long
# waypoint queue can extend behind the camera and cross the horizon.
func route_segment(a:Vector2,b:Vector2,queued=false):
	var plane=Plane(cam.global_basis.z,cam.global_position-cam.global_basis.z*(cam.near+0.1))
	var u=Vector3(a.x,0,a.y)
	var v=Vector3(b.x,0,b.y)
	if plane.is_point_over(u) and plane.is_point_over(v): return
	var edge=plane.intersects_segment(u,v)
	if edge!=null:
		if plane.is_point_over(u): u=edge
		else: v=edge
	var start=cam.unproject_position(u)/game.ui_scale
	var end=cam.unproject_position(v)/game.ui_scale
	if not queued:
		line(start,end,Color(MINT,0.76),2)
		return
	var screen=PackedVector2Array([Vector2.ZERO,Vector2(vw,0),Vector2(vw,vh),Vector2(0,vh)])
	for part in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([start,end]),screen):
		if part.size()>1: draw_dashed_line(part[0],part[-1],Color(GOLD,0.93),2,8)

func routes():
	if game.chosen.is_empty() or game.selected().base: return
	var lead=game.selected()
	if lead.mode in ["move","advance","guard","patrol"]:
		var last=game.world.display_point(lead)
		if lead.rev==s.nav.revision:
			for i in range(lead.step,lead.path.size()):
				route_segment(last,lead.path[i])
				last=lead.path[i]
		if last!=lead.goal: route_segment(last,lead.goal)
		last=lead.goal
		for i in lead.waypoints.size():
			var goal=lead.waypoints[i].goal
			route_segment(last,goal,true)
			last=goal
			if cam.is_position_behind(Vector3(goal.x,0,goal.y)): continue
			var dest=project_ui(goal)
			draw_circle(dest,11,INK)
			mid(dest.x-15,dest.y+5,30,str(i+1),14,GOLD,MONO)
	for id in game.chosen:
		var u=s.entities[id]
		if u.mode in ["move","advance","guard","patrol"]:
			var dest=project_ui(u.goal)
			draw_circle(dest,4,INK)
			draw_circle(dest,2.5,MINT)
	if not game.mode or not playfield(game.mouse) or cam.grabbed: return
	var units=game.chosen.map(func(id):return s.entities[id])
	var append=(Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_ALT)) and game.mode in ["move","advance"]
	var plan=s.Formation.layout(units,cam.ground(game.mouse).clamp(Vector2.ONE,Vector2.ONE*111),game.locked_offsets if game.locked_offsets else game.formation,append)
	var goals=s.Formation.assign(s.nav,units,plan,append,s)
	for slot in goals.values():
		if cam.is_position_behind(Vector3(slot.x,0,slot.y)): continue
		var at=project_ui(slot,0.12)
		var f=at.direction_to(project_ui(slot+plan.forward,0.12))
		var side=Vector2(-f.y,f.x)
		draw_circle(at,10,Color(INK,0.87))
		draw_polyline(PackedVector2Array([at-f*3-side*5,at+f*4,at-f*3+side*5]),GOLD,2.4,true)

func pointer_badge(kind,color):
	var at=mouse+Vector2(21,23)
	draw_circle(at,10,INK,true,-1,true)
	match kind:
		"select":
			for x in [-1,1]:
				for y in [-1,1]:
					var corner=at+Vector2(x,y)*5
					line(corner,corner-Vector2(x*3,0),color,1.8)
					line(corner,corner-Vector2(0,y*3),color,1.8)
		"attack":
			draw_arc(at,5,0,TAU,20,color,1.6,true)
			for i in 4:
				var v=Vector2.from_angle(i*PI*0.5)
				line(at+v*3,at+v*8,color,1.5)
		"rally":
			line(at+Vector2(-3,6),at+Vector2(-3,-6),color,2)
			draw_colored_polygon([at+Vector2(-3,-6),at+Vector2(6,-3),at+Vector2(-3,0)],color)
		"ore":
			draw_colored_polygon([at+Vector2(0,-7),at+Vector2(5,0),at+Vector2(0,7),at+Vector2(-5,0)],color)
		"move":
			for y in [-2,3]:
				var p=at+Vector2(0,y)
				draw_polyline([p+Vector2(-5,-2),p+Vector2(0,2),p+Vector2(5,-2)],color,2,true)

func overlay():
	routes()
	var preview=[]
	if game.drag!=null and game.drag.distance_to(game.mouse)>=maxf(3.0,5.0*game.ui_scale):
		preview=game.box_members(game.mouse)
	for shot in s.shots:
		var t=clampf(1-(shot.left-game.elapsed*10)/shot.total,0,1)
		var p=shot.start.lerp(shot.end,t)
		if not s.seen(0,p): continue
		var h=lerpf(shot.alt,shot.high,t)+(sin(t*PI)*5 if shot.aoe else 0)
		var a=project_ui(p,h)
		var c=Color("ffcf64") if shot.side else Color("adf9ff")
		line(a,project_ui(p.lerp(shot.start,0.2),h),c,3)
		draw_circle(a,4,PAPER)
	for e in s.entities.values():
		if not s.visible(0,e): continue
		var chosen=game.chosen.has(e.id)
		var here=game.world.display_point(e)
		if cam.is_position_behind(Vector3(here.x,s.alt(e),here.y)): continue
		var p=project_ui(here,s.alt(e)+(1.86 if e.base else 0.94))
		if e.has("facility"):
			var color=GOLD if e.side<0 else (MINT if s.allied(0,e.side) else RED)
			box(p.x-70,p.y-34,140,21,INK)
			mid(p.x-70,p.y-18,140,s.db[e.k].name,15,color)
			if e.operator: bar(p.x-43,p.y+5,86,7,e.progress/100.,GOLD)
		if preview.has(e.id) and not chosen: ring(here,e.r+0.38,GOLD)
		if chosen:
			ring(here,e.r+0.38,MINT)
			if e.k=="turret": ring(e.p,s.db[e.k].range,Color(MINT,0.38))
			if e.base and e.rally!=Vector2.ZERO:
				line(project_ui(e.p),project_ui(e.rally),MINT,1.5)
				ring(e.rally,0.9,MINT)
		if chosen:
			for number in game.groups:
				if game.groups[number].has(e.id):
					label(p.x-10,p.y-12,str(number-KEY_0),17,GOLD,MONO)
					break
		if chosen or e.hp<e.maxhp*0.999 or (e.side and cam.size<39) or e.build:
			var w=82 if e.base else (24 if cam.size>=39 else 37)
			bar(p.x-w/2,p.y-7,w,6,float(e.hp)/e.maxhp,MINT if s.allied(0,e.side) else RED)
			if e.build: bar(p.x-w/2,p.y,w,5,1.0-float(e.build)/e.duration,GOLD)
			if e.kills and not e.base: label(p.x+w/2+4,p.y,str(mini(e.kills,3)),15,GOLD,MONO)
	if game.drag!=null:
		var origin=game.drag/game.ui_scale
		var rect=Rect2(origin,mouse-origin).abs()
		draw_rect(rect,Color("66efd025"))
		draw_rect(rect,MINT,false,1)
	for m in game.markers:
		var t=(game.display_time-m[1])/0.72
		ring(m[0],0.3+1.6*t,Color(RED if m[2]=="attack" else MINT,1-t))
	if game.scrolling:
		var origin=game.rapid_origin/game.ui_scale
		var d=origin.direction_to(mouse)
		draw_arc(origin,7,0,TAU,20,MINT,2,true)
		line(origin,mouse,MINT,2)
		for a in [-1,1]: line(mouse,mouse-d*10+d.orthogonal()*6*a,MINT,2)
		return
	if not playfield(game.mouse) or cam.grabbed or game.map_drag or game.drag!=null: return
	var pos=cam.ground(game.mouse)
	if game.blueprint:
		pos=pos.round()
		var reason=s.site(game.blueprint,0,pos,game.relocation)
		var c=RED if reason else MINT
		var r=ceili(s.db[game.blueprint].r)
		for a in range(-r,r+1):
			line(project_ui(pos+Vector2(-r,a)),project_ui(pos+Vector2(r,a)),Color(c,0.55))
			line(project_ui(pos+Vector2(a,-r)),project_ui(pos+Vector2(a,r)),Color(c,0.55))
		ring(pos,r+0.36,c)
		hover=reason if reason else "Place "+s.db[game.blueprint].name+"   •   Right-click cancels"
	elif game.mode:
		var y=dock_origin().y+dock_top()-51
		box((vw-384)*0.5,y,384,31,INK)
		mid((vw-384)*0.5,y+22,384,("ATTACK-MOVE" if game.mode=="advance" else game.mode.to_upper())+"   /   "+("Locked" if game.locked_offsets else game.formation)+"   •   Choose destination",17,GOLD)
	else:
		for seam in s.nav.seams:
			if seam.p.distance_to(pos)<2.7 and s.seen(0,seam.p): hover="Ore seam    "+str(seam.ore)+" remaining"
		var target=game.pick(game.mouse)
		var unit=game.selected()
		if game.classic and unit and not unit.base and Input.is_key_pressed(KEY_CTRL):
			pointer_badge("attack",RED)
		elif target and target.has("facility"):
			hover=s.db[target.k].name+"   •   "+s.db[target.k].info
			if not s.allied(0,target.side):
				if target.operator: hover+="   •   Capture %d%%"%target.progress
				else: hover+="   •   "+("Capture with infantry" if team.tech.has("capture") else "Research Capture Building at barracks")
				pointer_badge("rally",GOLD)
		elif target and s.allied(0,target.side):
			pointer_badge("select",MINT)
		elif target:
			hover=s.db[target.k].name+"    /    "+str(ceili(target.hp))+" HP"
			if unit and not unit.base: pointer_badge("attack",RED)
		elif unit:
			if unit.base:
				if s.db[unit.k].has("make"): pointer_badge("rally",GOLD)
			elif hover and unit.k=="rig": pointer_badge("ore",GOLD)
			else: pointer_badge("move",MINT)

func tooltip():
	var w=minf(REG.get_string_size(hover,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+35,444)
	var x=clampf(mouse.x+21,8,vw-8-w)
	var y=clampf(mouse.y-88,65,vh-96)
	var h=39 if w<444 else 83
	if game.state=="play" and mouse.y>=dock_origin().y+dock_top()-10: y=dock_origin().y+dock_top()-h-15
	box(x,y,w,h,INK)
	box(x,y,3,h,GOLD)
	wrap_text(x+14,y+26,w-23,hover,17,PAPER)

func profiling():
	var items=["%d FPS   %.2f ms/tick"%[Engine.get_frames_per_second(),game.tick_ms],"Entities %d   FX %d"%[s.entities.size(),game.world.particles.size()],"Shots %d    Draws %d"%[s.shots.size(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]]
	items.append(game.renderer)
	box(1160,85,420,146,INK)
	for i in items.size():
		var px=17
		while px>11 and MONO.get_string_size(items[i],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>384: px-=1
		label(1177,113+i*31,items[i],px,GOLD if game.software and i==3 else MINT,MONO,388)

func operations():
	var op=game.ops
	var scale_factor=minf(1.,minf(vw/980.,vh/600.))*game.ui_scale
	ui=Transform2D(0.,Vector2.ONE*scale_factor,0.,(size-Vector2(940,566)*scale_factor)*.5)
	draw_set_transform_matrix(ui)
	mouse=ui.affine_inverse()*game.mouse
	box(-2000,-2000,5000,5000,Color("06111bdc"))
	panel(0,0,940,566)
	box(0,0,940,4,GOLD)
	var titles={"operations":"Operations","campaign":"Campaign   /   The northern corridor","custom":"Skirmish setup","editor":"Map workshop"}
	label(26,48,titles[game.state],30)
	button("op-back" if game.state=="operations" else "operations",784,16,130,41,"Back   Esc")
	match game.state:
		"operations":
			var rows=[["campaign","Campaign","Three linked operations. Complete each mission to open the next."],["custom","Custom skirmish","Choose players, alliances, opponent style, starting funds and objectives."],["editor","Map workshop","Design a two-player battlefield, test it and share your map."]]
			for i in rows.size():
				var y=92+i*145
				button(rows[i][0],28,y,273,104,rows[i][1],"",i==0)
				wrap_text(338,y+44,531,rows[i][2],21,PAPER)
		"campaign":
			for i in s.MISSIONS.size():
				var data=s.MISSIONS[i]
				var y=84+i*151
				box(24,y,892,137,TILE)
				label(42,y+32,"%02d    %s"%[i+1,data[0]],22,GOLD)
				wrap_text(43,y+64,580,data[2],18,PAPER)
				button("mission-"+str(i),655,y+36,235,62,"Replay" if i<op.unlocked else ("Deploy" if i==op.unlocked else "Locked"),"",i==op.unlocked,i<=op.unlocked)
		"custom":
			var rows=[["players","Players",str(op.count)+"   /   "+("Frontier" if op.count>2 else s.maps[game.theater].name)],["alliance","Teams","Two alliances" if op.count>2 and op.allies else "Free for all"],["cash","Starting credits",str(op.CREDIT[op.money])],["style","AI personality",op.STYLES[op.style]],["income","Victory","Earn 10,000 or eliminate" if op.income else "Eliminate rival HQs"]]
			for i in rows.size():
				var y=85+i*68
				label(58,y+34,rows[i][1],20,MUTED)
				button(rows[i][0],325,y,551,51,rows[i][2],"",false,i!=1 or op.count>2)
			label(58,451,"One human commander. Other slots use AI. Larger maps retain the selected biome.",18,PAPER)
			button("launch",58,475,818,61,"Deploy", "",true)
		"editor":
			var d=op.draft
			var origin=op.BOARD.position
			var nav=op.preview
			draw_rect(op.BOARD,Color(s.maps[d.map].soil).darkened(.29))
			for x in [d.lane,112-d.lane]: box(origin.x+x*4-7,origin.y,14,448,Color("84735f"))
			for z in 112: box(origin.x+nav.river_x(z)*4-14,origin.y+z*4,28,4,Color("236d91"))
			for z in d.bridges:
				box(origin.x+d.lane*4,origin.y+z*4-7,(112-2*d.lane)*4,14,Color("897964"))
				box(origin.x+206,origin.y+z*4-10,36,20,LIGHT_EDITOR)
			for key in ["hills","sites","trees","ore"]:
				for v in d[key]:
					var p=Vector2(v[0],v[1])
					for at in [p,Vector2(112,112)-p]:
						var pos=origin+at*4
						match key:
							"hills": draw_circle(pos,16,Color("594b45"))
							"sites": draw_rect(Rect2(pos-Vector2(13,13),Vector2(26,26)),GOLD)
							"trees": draw_circle(pos,10,Color("245338"))
							"ore": draw_circle(pos,8,MINT)
			for i in 2:
				var pos=origin+op.starts()[i]*4
				draw_rect(Rect2(pos-Vector2(13,13),Vector2(26,26)),RED if i else Color("239aff"))
				mid(pos.x-16,pos.y+6,32,"HQ",14)
			for item in d.facilities:
				var p=Vector2(item[0],item[1])
				for at in [p,Vector2(112,112)-p]:
					var pos=origin+at*4
					draw_circle(pos,10,INK)
					mid(pos.x-10,pos.y+6,20,op.Facilities.ICONS[int(item[2])],16,GOLD)
			hit(op.BOARD,"paint")
			for i in 8:
				button("brush-"+str(i),496+105*(i%4),78+floori(i/4.)*49,100,43,op.TOOLS[i],"",op.brush==i)
			button("biome",496,187,202,42,s.maps[d.map].name)
			button("facility-kind",704,187,207,42,s.db[op.Facilities.TYPES[op.kind]].name+"  ›","Click again to cycle facilities",op.brush==8)
			button("weather",496,236,202,42,op.WEATHER[d.weather])
			button("bend",704,236,207,42,"River bend   "+str(d.bend))
			button("slot",496,301,132,42,"Slot "+str(op.slot))
			button("load-map",636,301,132,42,"Load")
			button("save-map",776,301,135,42,"Save")
			button("undo",496,350,202,42,"Undo","",false,not op.undo.is_empty())
			button("folder",704,350,207,42,"Open map folder")
			wrap_text(497,423,412,op.message if op.message else "Click to place. Erase near the river to remove a bridge.",17,MUTED)
			button("test-map",496,473,415,53,"Test battlefield","",true)

const LIGHT_EDITOR=Color("dfd2ad")

func board_point(point):
	for item in actions:
		if item[1]=="paint": return (point-item[0].position)*112./item[0].size
	return Vector2.ZERO
