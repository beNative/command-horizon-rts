extends CanvasLayer

# One repeatable forecast per region. Its only time source is the match.
const FORECAST={
	"oasis":["Sandstorm","Mist"],"copper":["Sandstorm","Sandstorm"],
	"snow":["Snow","Mist"],"basalt":["Mist","Rain"],
	"autumn":["Mist","Rain"],"meadow":["Rain","Mist"],
	"tropic":["Rain","Rain"],"port":["Rain","Mist"]
}
const COLORS={"Mist":Color("becbd8"),"Sandstorm":Color("da9955"),"Snow":Color("bbcfe1"),"Rain":Color("637991")}
var caption=""
var weather=""
var night=0.0
var wet=0.0
var strength=0.0
var veil=ColorRect.new()
var streaks=MultiMeshInstance2D.new()
var material=ShaderMaterial.new()
var region
var environment:Environment
var sun:DirectionalLight3D
var heading=0.0

func setup(data,env,light):
	layer=0
	region=data
	environment=env
	sun=light
	heading=sun.rotation_degrees.y
	var mist=ShaderMaterial.new()
	mist.shader=preload("../shaders/mist.gdshader")
	mist.set_shader_parameter("sediment",preload("../assets/sediment.png"))
	veil.material=mist
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_2D
	mm.mesh=quad
	mm.instance_count=1250
	for i in mm.instance_count: mm.set_instance_transform_2d(i,Transform2D.IDENTITY)
	streaks.multimesh=mm
	material.shader=preload("../shaders/weather.gdshader")
	streaks.material=material
	add_child(streaks)

func update(seconds:float,detail:int):
	var hour=fmod(9.+seconds/15.,24.)
	var phase=(hour-6.)*PI/12.
	var elevation=sin(phase)
	night=1.-smoothstep(-.24,.24,elevation)
	var twilight=1.-smoothstep(.0,.48,absf(elevation))
	var interval=fmod(seconds,90.)
	weather=FORECAST[region.theme][floori(seconds/90.)%2]
	strength=smoothstep(18,34,interval)*(1.-smoothstep(62,83,interval))
	var forecast=region.get("forecast","Regional")
	if forecast=="Clear": strength=0.
	elif forecast!="Regional":
		weather=forecast
		strength=.8+.2*sin(seconds*.09)
	wet=strength if weather=="Rain" else 0.
	var minutes=floori(hour*60)
	caption="%02d:%02d   %s"%[minutes/60,minutes%60,weather if strength>.05 else "Clear"]
	var day_color=Color(region.sun).lerp(Color("ff8741"),twilight)
	sun.light_color=day_color.lerp(Color("99bfff"),night)
	sun.light_energy=(.43 if region.theme=="snow" else .51)*(1.-.52*night)*(1.-.44*strength)
	sun.rotation_degrees=Vector3(-21.-36.*absf(elevation),heading-51.*cos(phase),0)
	environment.ambient_light_color=Color("dee5f5").lerp(Color("99b5ee"),night).lerp(Color("ffbc93"),twilight*.72)
	environment.ambient_light_energy=.42-.1*night
	RenderingServer.global_shader_parameter_set("sky_state",Vector4(night,wet,strength,seconds))
	var size=get_viewport().get_visible_rect().size
	veil.size=size
	veil.color=Color(COLORS[weather],strength*(.24 if weather in ["Mist","Sandstorm"] else .08))
	veil.visible=strength>.001
	streaks.visible=veil.visible and weather!="Mist"
	if not streaks.visible: return
	streaks.multimesh.visible_instance_count=[380,840,1250][detail]
	material.set_shader_parameter("strength",strength)
	material.set_shader_parameter("seconds",seconds)
	material.set_shader_parameter("extent",size)
	material.set_shader_parameter("kind",1 if weather=="Rain" else (2 if weather=="Snow" else 3))
