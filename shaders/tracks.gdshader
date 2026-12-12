shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D sight : filter_linear,repeat_disable;
uniform float clock;
varying vec2 world;
varying float strength;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
	float age=clock-INSTANCE_CUSTOM.x;
	strength=(1.-smoothstep(1.0,6.0,age))*INSTANCE_CUSTOM.y;
}
void fragment(){
	float tread=abs(abs(UV.x-.5)-.365);
	float side=1.-smoothstep(.032,.077,tread);
	float ribs=smoothstep(.18,.37,abs(fract(UV.y*4.)-.5));
	float visible=smoothstep(.3,.85,texture(sight,(world+.5)/113.).r);
	ALBEDO=vec3(.29,.17,.10);
	ALPHA=strength*side*(.66+.34*ribs)*visible;
}
