shader_type canvas_item;
render_mode unshaded;
uniform vec2 extent;
uniform float seconds;
uniform float strength;
uniform int kind;
float seed(float n){
	return fract(sin(n*71.37+3.1)*3571.19);
}
void vertex(){
	float id=float(INSTANCE_ID);
	float depth=.4+.6*seed(id+56.);
	vec2 uv=vec2(seed(id),seed(id+139.));
	vec2 v=VERTEX;
	if(kind==1){
		uv+=seconds*depth*vec2(-.18,1.3);
		v*=vec2(1.35,25.)*depth;
		v.x-=.24*v.y;
		COLOR=vec4(.74,.87,1.,.51);
	}else if(kind==2){
		uv+=seconds*depth*vec2(-.05,.21);
		uv.x+=.018*sin(seconds*1.8+id);
		v*=vec2(5.)*depth;
		COLOR=vec4(.96,.98,1.,.86);
	}else{
		uv+=seconds*depth*vec2(.42,.062);
		v*=vec2(13.,2.)*depth;
		v.y+=.08*v.x;
		COLOR=vec4(1.,.72,.35,.56);
	}
	VERTEX=fract(uv)*extent+v*extent.y/900.;
	COLOR.a*=strength*depth;
}
void fragment(){
	COLOR.a*=1.-smoothstep(.15,.5,length(UV-.5));
}
