extends SceneTree
# Offline seamless material for the battlefield. R stores sand, G stores rock
# and road variation, B supplies the moving water and vehicle finish.
var grid := PackedFloat32Array()

func noise(p:Vector2,cells:int) -> float:
	var u := p*cells
	var x := floori(u.x)
	var y := floori(u.y)
	var x1 := (x+1)%cells
	var y1 := (y+1)%cells
	var a := smoothstep(0,1,u.x-x)
	var b := smoothstep(0,1,u.y-y)
	var north := lerpf(grid[x+y*512],grid[x1+y*512],a)
	var south := lerpf(grid[x+y1*512],grid[x1+y1*512],a)
	return lerpf(north,south,b)

func _init():
	var rng=RandomNumberGenerator.new()
	rng.seed=21073
	for i in 512*512: grid.append(rng.randf())
	var tex=Image.create(512,512,false,Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			var uv=Vector2(x,y)/512.0
			var coarse=noise(uv,5)+0.55*noise(uv,11)+0.32*noise(uv,29)
			var dune=sin(TAU*(10*uv.x+5*uv.y)+coarse*5)
			var rock=0.82+coarse*0.18+(noise(uv,158)-0.5)*0.12+dune*0.024
			var ripple=sin(TAU*(20*uv.x+55*uv.y)+coarse*7)
			var sand=rock*(1+0.035*ripple+0.068*(grid[x+y*512]-0.5))
			sand*=1.0-smoothstep(0.9,1.6,coarse)*0.063
			tex.set_pixel(x,y,Color(sand*0.8,rock*0.8,noise(uv,64)))
	quit(tex.save_png("res://assets/sediment.png"))
