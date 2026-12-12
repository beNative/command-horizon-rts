shader_type spatial;
global uniform vec4 sky_state;
uniform float build_height=100.;
uniform bool powered=true;
uniform sampler2D sight : filter_linear,repeat_disable;
uniform sampler2D soil_shade : filter_linear_mipmap,repeat_disable;
uniform sampler2D sediment : filter_linear_mipmap,repeat_enable;
uniform sampler2D river_profile : filter_linear,repeat_disable;
uniform vec3 patch_color;
uniform bool farmland=false;
uniform bool waterfall=false;
uniform bool arid=false;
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
// travel, stride amplitude, damage, suspension displacement
uniform vec4 motion = vec4(0.);
mat2 spin(float a){
	float c=cos(a), s=sin(a);
	return mat2(vec2(c,s),vec2(-s,c));
}
void vertex(){
	if(terrain){
		if(UV.x>3.5 && UV.x<4.5 && !strategic){
			float gust=sin(dot(VERTEX.xz,vec2(.57,.31))+river_time*2.35);
			VERTEX.xz+=vec2(.105,.041)*gust*UV.y*clamp(VERTEX.y,0.,1.);
		}
	}else if(!strategic){
		if(UV.x>.5 && UV.x<3.5){
			vec2 pivot=vec2(.34,UV.y);
			vec2 offset=vec2(0.);
			float angle=-motion.x/.35;
			if(UV.x>2.5){
				// Two straight runs and two semicircles, measured in world units.
				float r=.317, run=1.84, half_loop=run+PI*r;
				float u=mod(UV.y*2.*half_loop+motion.x,2.*half_loop);
				float side=u<half_loop?1.:-1.;
				u=mod(u,half_loop);
				angle=-clamp((u-run)/r,0.,PI)+(side<0.?PI:0.);
				pivot.y=0.;
				offset=vec2(0.,side*(.92-min(run,u)))+spin(angle)*vec2(r,0.);
			}else if(UV.x>1.5){
				pivot=vec2(.55,0.);
				angle=sin(motion.x*5.4)*UV.y*.61*motion.y;
				offset.y=-UV.y*.08*motion.y;
				offset.x=.09*max(0.,cos(motion.x*5.4)*UV.y)*motion.y;
			}
			VERTEX.yz=pivot+offset+spin(angle)*(VERTEX.yz-pivot);
			NORMAL.yz=spin(angle)*NORMAL.yz;
		}else{
			VERTEX.y+=motion.w;
		}
	}

	VERTEX.y-=.975*max(0.,VERTEX.y-build_height);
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
		if(UV.x>4.5){
			float spray=noise(vec2(p.x*7.,(world.y+river_time*3.)*1.65));
			float froth=1.-smoothstep(.2,1.07,world.y);
			base=mix(base,vec3(.86,.95,1.),clamp(spray*.9+froth*.52,0.,1.));
			gloss=.19;
		}else if(abs(world.y+.12)<.001 && edge<3.48){
			vec2 flow=vec2(cross_stream,p.y-river_time*.76);
			float current=noise(flow*vec2(1.38,.54));
			float ripples=noise((flow+vec2(current*.26,river_time*.41))*vec2(6.7,2.1));
			float bank=smoothstep(1.12,3.54,edge+current*.34);
			float eddy=noise(flow*vec2(4.,2.)+ripples*.26);
			float foam=smoothstep(.72,.93,ripples+.21*eddy)*bank;
			base=mix(base*.63,base*1.25+vec3(.11,.12,.06),.25*current+.75*bank);
			base+=.16*smoothstep(.65,.94,ripples)*(.45+current)+vec3(.45,.44,.4)*foam;
			NORMAL=normalize(NORMAL+vec3(ripples-.5,eddy-.5,0.)*.28);
			if(waterfall && p.y<4.){
				float pool=1.-smoothstep(1.17,3.54,p.y+.13*edge+.8*(eddy-.5));
				base=mix(base,vec3(.8,.94,.97),pool*smoothstep(.15,.83,eddy+.41*ripples));
			}
			gloss=.26;
		}else if(world.y<.04 && world.y>-.025){
			vec2 rotated=mat2(vec2(.8,.6),vec2(-.6,.8))*p;
			float patch=noise(rotated*.13+p*.031);
			float breakup=noise(p*.62+patch*.65);
			vec2 pattern=texture(sediment,rotated/23.48).rg;
			float grain=noise(rotated*12.7);
			float cover=smoothstep(.28,.78,patch*.5+breakup*.36+grain*.14);
			float trail=step(0.,world.y);
			float grit=noise(rotated*3.1+breakup*.36);
			vec3 natural=mix(base,patch_color,cover*.81);
			natural*=.76+.22*breakup+.09*grain+.21*grit;
			float gravel=smoothstep(.57,.86,grit*.6+grain*.4);
			natural=mix(natural,patch_color*.81,gravel*.51);
			float wet=1.-smoothstep(3.35,4.4,edge+grit*.57);
			natural*=1.-wet*.36;
			gloss=mix(gloss,.39,wet);
			natural*=mix(1.,.72,1.-smoothstep(3.3,6.1+breakup*2.,edge));
			if(arid && !strategic){
				vec2 drift=vec2(p.x-river_time*1.36,p.y-.18*p.x);
				float veil=smoothstep(.57,.84,noise(drift*vec2(.18,1.3)));
				natural=mix(natural,vec3(.99,.82,.59),veil*.23);
			}
			if(farmland){
				vec2 plot=(p+vec2(1.,3.)+(breakup-.5)*.8)/vec2(14.,18.);
				vec2 parcel=fract(plot);
				vec2 border=min(parcel,1.-parcel);
				float field=smoothstep(.015,.09,min(border.x,border.y))*step(.42,noise(floor(plot)*1.412));
				float row=cos(p.x*11.)*(1.-smoothstep(.05,.46,fwidth(p.x)));
				natural=mix(natural,vec3(.63,.53,.24)*(.96+.085*row+.18*breakup),field*.85);
			}
			if(paved){
				vec2 grid=abs(fract(p/3.5)-.5);
				natural*=1.-.26*smoothstep(.483,.5,max(grid.x,grid.y));
			}
			if(trail>.5){
				base*=mix(.86,1.07,grain)+.09*grit;
				float cracks=1.-smoothstep(.007,.036,abs(grit-.48));
				base*=1.-.33*cracks*smoothstep(.5,.71,breakup);
				if(world.y<.012) base=mix(base,natural,smoothstep(.24,.74,grit));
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
		if(motion.z>.0){
			float charred=smoothstep(.72,.89,noise(uv*4.)+.24*grain+.39*motion.z);
			base=mix(base,vec3(.11,.087,.073),charred*.92);
		}
	}
	// Broad, slow cloud shadows bind buildings and ground to the same light.
	float cloud=noise(p*.072+sky_state.w*vec2(.012,.006));
	if(terrain && sky_state.y>.001 && abs(world.y)<.06){
		float pool=smoothstep(.35,.68,noise(p*.74)+noise(p*4.)*.18)*sky_state.y;
		gloss=mix(gloss,.12,pool);
		vec3 reflected=reflect(-VIEW,NORMAL);
		float sky=noise(p*.2+reflected.xy*.84);
		base=mix(base,base*.69+vec3(.18,.23,.29)*sky,pool);
	}
	base*=1.-.145*smoothstep(.44,.8,cloud);
	if(!OUTPUT_IS_SRGB){base=pow(base,vec3(2.2));}
	float v=preview?1.:texture(sight,(p+.5)/113.).r;
	float f=smoothstep(.02,.90,v);
	if(p.x<0.||p.y<0.||p.x>112.||p.y>112.) f*=.23;
	ALBEDO=base*tint*mix(vec3(.048,.074,.11),vec3(1.),f);
	EMISSION=vec3(.032,.055,.091)*(1.-f);
	if(powered && sky_state.x>.001){
		float lamp=step(.81,COLOR.r)*step(.57,COLOR.g)*(1.-step(.48,COLOR.b));
		float glass=step(COLOR.r+.065,COLOR.b)*step(COLOR.b,.35)*step(.13,COLOR.g);
		float light=lamp+.52*glass*step(.38,world.y);
		EMISSION+=vec3(1.,.73,.34)*light*f*sky_state.x;
	}
	ROUGHNESS=gloss;
}
