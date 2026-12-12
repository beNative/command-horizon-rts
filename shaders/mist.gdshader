shader_type canvas_item;
render_mode unshaded;
uniform sampler2D sediment : filter_linear_mipmap,repeat_enable;
global uniform vec4 sky_state;
void fragment(){
	vec2 wind=vec2(.013,.005)*sky_state.w;
	float wisps=texture(sediment,UV*vec2(.38,.84)-wind).b;
	float body=texture(sediment,UV*vec2(.15,.23)-wind*.47).b;
	COLOR.a*=smoothstep(.19,.81,body*.62+wisps*.38)*1.48;
}
