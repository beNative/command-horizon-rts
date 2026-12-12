shader_type spatial;
uniform sampler2D sight : filter_linear,repeat_disable;
uniform sampler2D soil_shade : filter_linear_mipmap,repeat_disable;
uniform sampler2D sediment : filter_linear_mipmap,repeat_enable;
uniform sampler2D river_profile : filter_linear,repeat_disable;
uniform vec3 patch_color;
uniform bool farmland=false;
uniform bool paved=false;
uniform bool strategic = false;
uniform bool terrain = false;
uniform bool preview = false;
uniform vec3 tint : source_color = vec3(1.);
uniform float river_time = 0.;
varying vec3 world;
varying vec3 local_pos;
float noise(vec2 p){
	return texture(sediment,p/64.).b;
}
void vertex(){
	local_pos=VERTEX;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 base=COLOR.rgb;
	vec2 p=world.xz;
	float gloss=.89;
	if(terrain){
		float channel=texture(river_profile,vec2((p.y+.5)/113.,.5)).r;
		float cross_stream=p.x-channel;
		float edge=abs(cross_stream);
		if(abs(world.y+.12)<.001 && edge<3.48){
			vec2 flow=vec2(cross_stream,p.y-river_time*.76);
			float current=noise(flow*vec2(1.38,.54));
			float ripples=noise((flow+vec2(current*.26,river_time*.41))*vec2(6.7,2.1));
			float bank=smoothstep(1.12,3.54,edge+current*.34);
			float eddy=noise(flow*vec2(4.,2.)+ripples*.26);
			float foam=smoothstep(.72,.93,ripples+.21*eddy)*bank;
			base=mix(base*.63,base*1.25+vec3(.11,.12,.06),.25*current+.75*bank);
			base+=.16*smoothstep(.65,.94,ripples)*(.45+current)+vec3(.45,.44,.4)*foam;
			NORMAL=normalize(NORMAL+vec3(ripples-.5,eddy-.5,0.)*.28);
			gloss=.26;
		}else if(world.y<.04 && world.y>-.025){
			vec2 rotated=mat2(vec2(.8,.6),vec2(-.6,.8))*p;
			float patch=noise(rotated*.13+p*.031);
			float breakup=noise(p*.62+patch*.65);
			vec2 pattern=texture(sediment,rotated/23.48).rg;
			float grain=noise(rotated*12.7);
			float cover=smoothstep(.28,.78,patch*.5+breakup*.36+grain*.14);
			float trail=step(0.,world.y);
			vec3 natural=mix(base,patch_color,cover*.81);
			natural*=.87+.22*breakup+.09*grain;
			natural*=mix(1.,.72,1.-smoothstep(3.3,6.1+breakup*2.,edge));
			if(farmland){
				vec2 parcel=fract((p+vec2(1.,3.))/vec2(14.,18.));
				vec2 border=min(parcel,1.-parcel);
				float field=smoothstep(.015,.09,min(border.x,border.y))*step(.42,noise(floor(p/vec2(14.,18.))*1.412));
				float row=cos(p.x*11.)*(1.-smoothstep(.05,.46,fwidth(p.x)));
				natural=mix(natural,vec3(.63,.53,.24)*(.96+.085*row+.18*breakup),field*.85);
			}
			if(paved){
				vec2 grid=abs(fract(p/3.5)-.5);
				natural*=1.-.26*smoothstep(.483,.5,max(grid.x,grid.y));
			}
			if(trail>.5){
				base*=mix(.91,1.08,grain);
				base=mix(base,patch_color,smoothstep(.42,.86,breakup*.64+grain*.36)*.48);
			}else{base=natural;}
			base*=texture(soil_shade,p/112.).rgb;
			base*=mix(1.,mix(pattern.r,pattern.g,trail)*1.17,.48);
			if(!strategic){
				NORMAL=normalize(NORMAL+vec3(grain-.5,pattern.r-.78,0.)*.23);
			}
		}else{
			vec2 uv=p+world.y*vec2(.31,1.3);
			float strata=noise(vec2(p.x+p.y,world.y*8.)+noise(uv*.78)*.45);
			base*=.78+.22*texture(sediment,uv/17.2).g+.095*strata+.058*noise(uv*16.);
		}
	}else if(strategic){
		base*=.94;
	}else{
		vec2 uv=local_pos.xz+local_pos.y*vec2(.56,1.07);
		float grain=noise(uv*29.);
		base*=.867+.105*noise(uv*2.7)+.096*grain;
		// Darken dust on lower hulls and pick out light on glazing.
		base*=mix(vec3(.84,.80,.78),vec3(1.),smoothstep(.0,.56,local_pos.y));
		float glass=step(base.r+.12,base.b)*step(base.b,.43);
		float rim=1.-clamp(dot(NORMAL,VIEW),0.,1.);
		base+=glass*vec3(.18,.28,.32)*rim*rim;
		gloss=mix(.69,.28,glass);
	}
	// Broad, slow cloud shadows bind buildings and ground to the same light.
	float cloud=noise(p*.072+vec2(TIME*.012,TIME*.006));
	base*=1.-.145*smoothstep(.44,.8,cloud);
	if(!OUTPUT_IS_SRGB){base=pow(base,vec3(2.2));}
	float v=preview?1.:texture(sight,(p+.5)/113.).r;
	float f=smoothstep(.02,.90,v);
	if(p.x<0.||p.y<0.||p.x>112.||p.y>112.) f*=.23;
	ALBEDO=base*tint*mix(vec3(.048,.074,.11),vec3(1.),f);
	EMISSION=vec3(.032,.055,.091)*(1.-f);
	ROUGHNESS=gloss;
}
