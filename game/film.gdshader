shader_type canvas_item;
render_mode unshaded;
uniform sampler2D source : hint_screen_texture, filter_nearest, repeat_disable;
float noise(vec2 p){
	return fract(52.982 * fract(dot(p,vec2(0.06711056,0.00583715))));
}
void fragment(){
	vec3 c=texture(source,SCREEN_UV).rgb;
	vec2 d=SCREEN_UV-0.5;
	float dust=noise(floor(FRAGCOORD.xy)+floor(TIME*9.0)*vec2(1.3,0.61))-0.5;
	c=(c-0.47)*1.065+0.47;
	c=vec3(0.026,0.021,0.04)+c*vec3(0.99,0.964,0.88);
	c*=1.025-dot(d,d)*0.35;
	c+=dust*0.047;
	COLOR=vec4(floor(c*63.0+0.5)/63.0,1.0);
}
