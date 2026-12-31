shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform float dusk;
uniform float alarm;
uniform float clock_time;
void fragment(){
	vec3 base=texture(scene,SCREEN_UV).rgb;
	vec3 light=texture(TEXTURE,UV).rgb;
	light=light/(0.68+0.82*light);
	vec3 moon=base*vec3(0.06,0.09,0.14)+vec3(0.002,0.004,0.009);
	vec3 color=mix(base,moon+light*(base*1.08+0.045),dusk);
	color+=vec3(0.27,0.086,0.015)*4.0*dusk*(1.0-dusk)*(1.0-UV.y*0.65);
	vec2 edge=abs(SCREEN_UV-0.5)*vec2(2.0,2.68);
	color+=vec3(0.37,0.028,0.004)*smoothstep(0.6,1.02,max(edge.x,edge.y))*alarm;
	COLOR=vec4(color,1.0);
}
