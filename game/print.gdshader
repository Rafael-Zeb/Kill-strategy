shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform sampler2D crew : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D lot : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D shops : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D neko : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D signs : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D surfaces : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D sight_map : filter_linear, repeat_disable;
uniform sampler2D explored_map : filter_linear, repeat_disable;
uniform vec3 focus;
uniform vec3 west_light;
uniform vec3 centre_light;
uniform vec3 east_light;
uniform vec3 flash_point = vec3(0.);
uniform vec3 flash_color = vec3(0.);
uniform vec2 map_extent;
uniform float middle;
uniform bool city = false;
uniform bool ground = false;
uniform bool construction = false;
uniform bool wardrobe = false;
varying vec3 local_p;
varying vec3 world;
varying vec3 axis;

void vertex(){
	if(UV2.x< -0.5){
		float wave=UV2.y*6.8-TIME*4.8;
		VERTEX.z+=UV2.y*(.15*sin(wave)+.08*sin(wave*1.64+VERTEX.y));
		VERTEX.y+=UV2.y*(.068*cos(wave)-.12);
	}
	local_p=VERTEX;
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	axis = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	// Lower an entire foreground block as the camera passes it. Every part
	// uses one footprint pivot so its posters, railings and roof stay together.
	if(city && !ground && UV2.x>0.0){
		vec2 toward=normalize((CAMERA_POSITION_WORLD-focus).xz);
		vec2 delta=UV2-focus.xz;
		float forward=dot(delta,toward);
		float lateral=abs(dot(delta,vec2(toward.y,-toward.x)));
		float scale=length(CAMERA_POSITION_WORLD-focus);
		float sector=mix(2.24,6.6,smoothstep(8.0,41.0,scale));
		float front=smoothstep(1.05,3.8,forward);
		float field=1.0-smoothstep(sector,sector+3.0,lateral);
		float terrain=0.32*clamp(14.5-abs(UV2.y-middle),0.,9.);
		float zoomed_out=smoothstep(41.0,67.0,scale);
		float cut=front*field*(1.0-zoomed_out*0.68);
		VERTEX.y=mix(VERTEX.y,terrain+0.076*VERTEX.y,cut);
	}
}
void fragment(){
	vec2 grunge_uv = (abs(axis.y)>0.52 ? world.xz : vec2(world.x+world.z,world.y));
	vec2 stain=texture(surfaces,vec2(0.01)+fract(grunge_uv*0.16)*0.48).rg;
	float patina=clamp(0.46+stain.g*4.2,0.56,1.24);
	vec3 col=COLOR.rgb;
	float glow=0.0;
	if(!wardrobe && UV.x>=0.0){
		vec2 uv=vec2(fract(UV.x),UV.y);
		if(UV.x<1.0){
			col=texture(shops,uv).rgb*col;
			glow=0.14;
		}else if(UV.x<2.0){
			col=texture(signs,uv).rgb*col;
			glow=0.34;
		}else if(UV.x<3.0){
			col=texture(surfaces,uv).rgb*col;
		}else if(UV.x>=5.0){
			col=texture(neko,uv).rgb*col;
			glow=0.34;
		}else if(UV.x>=4.0){
			col=texture(lot,uv).rgb*col;
		}else{
			col*=smoothstep(0.048,0.14,stain.g)*0.89+0.15;
		}
	}
	if(wardrobe){
		if(UV.x>0.001){
			col=texture(crew,UV).rgb*1.1;
			glow=0.16;
		}
		col*=mix(0.85,1.07,patina);
	}else if(UV.x< -8.5){
		glow=0.72+0.24*sin(TIME*3.4+local_p.z*2.);
	}else if(UV.x< -5.0){
		float cycle=mod(TIME+step(middle,world.z)*5.5,11.0);
		float bulb=cycle<5.5?6.0:(cycle<9.6?8.0:7.0);
		bool on=abs(UV.x+bulb)<0.2;
		col*=on?1.0:0.115;
		glow=on?0.98:0.0;
	}else if(UV.x< -1.5){
		vec2 domain=abs(axis.y)>0.6 ? local_p.xz : vec2(local_p.x+local_p.z,-local_p.y);
		vec2 coord=fract(domain*0.39)*0.48+0.01;
		if(UV.x< -3.5) coord.y+=0.5;
		else if(UV.x< -2.5) coord.x+=0.5;
		col*=texture(lot,coord).rgb;
		glow=UV.x< -3.5?0.21:0.03;
	}else{
		col*=mix(1.0,patina,UV.x<0.0?0.86:0.38);
	}
	float fade=1.0;
	if(city){
		if(abs(world.z-middle)<9.){
			float x=world.x<24.5?19.:(world.x<35.5?30.:41.);
			vec3 tint=x<25.?west_light:(x>35.?east_light:centre_light);
			vec2 local=(world.xz-vec2(x,middle))*vec2(1.,.72);
			float spill=1.-smoothstep(2.,5.5,length(local));
			col+=tint*spill*(.08+col*.54)*(.94+.06*sin(TIME*4.+x));
		}
		if(flash_point.z>0.0){
			vec2 radius=world.xz-flash_point.xy;
			float falloff=max(0.,1.-.058*dot(radius,radius));
			col+=flash_color*flash_point.z*falloff*falloff*(col+.16);
		}
		vec2 uv=(world.xz+0.5)/map_extent;
		float lit=texture(sight_map,uv).r;
		float seen=texture(explored_map,uv).r;
		fade=mix(ground?0.19:0.49,1.0,0.37*seen+0.63*lit);
		col=mix(col*vec3(0.67,0.85,1.15),col,fade)*fade;
	}
	if(construction){
		col=mix(col,vec3(dot(col,vec3(0.3,0.59,0.11))),0.5)*0.23;
	}
	ALBEDO=col;
	ROUGHNESS=1.0;
	SPECULAR=0.0;
	EMISSION=col*glow+vec3(0.018,0.018,0.045)*(1.0-fade);
}
