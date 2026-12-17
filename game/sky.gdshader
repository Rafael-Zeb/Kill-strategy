shader_type sky;
float hash(vec2 p){return fract(sin(dot(mod(p,113.0),vec2(41.07,73.43)))*11237.23);}
float mist(vec2 p){
	vec2 i=floor(p);
	vec2 u=smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),u.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),u.x),u.y);
}
void sky(){
	vec2 p=EYEDIR.xz*1.8/max(0.05,EYEDIR.y+0.18);
	float cloud=mist(p)+0.4*mist(p*3.1)+0.19*mist(p*9.1);
	vec3 blue=mix(vec3(0.54,0.79,0.62),vec3(0.008,0.53,0.45),smoothstep(-0.02,0.27,EYEDIR.y));
	COLOR=mix(blue,vec3(1.,0.91,0.61),smoothstep(0.81,0.84,cloud));
}
