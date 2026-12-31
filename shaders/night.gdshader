shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D yard_normal : hint_normal, filter_linear, repeat_disable;
uniform sampler2D yard_albedo : source_color, filter_linear, repeat_disable;
uniform float dusk = 1.0;
uniform float alarm = 0.0;
uniform float clock_time = 0.0;
float hash21(vec2 p){
	vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float mist(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),
		mix(hash21(i+vec2(0,1)),hash21(i+1.),f.x),f.y);
}
float redmask(vec3 c){
	return smoothstep(.08,.28,c.r-max(c.b,c.g)*1.45)*(1.-smoothstep(.66,.88,c.r));
}
void fragment(){
	vec2 uv=SCREEN_UV;
	vec3 base=textureLod(scene,uv,0.).rgb;
	vec3 blur=textureLod(scene,uv,2.).rgb;
	vec3 wide=textureLod(scene,uv,4.).rgb;
	vec3 glow=texture(TEXTURE,UV).rgb;
	vec2 q=abs(uv-.5)*vec2(2.,2.68);
	float edge=smoothstep(.60,1.02,max(q.x,q.y));
	float warmth=4.*dusk*(1.-dusk);
	float wet=redmask(base);
	// Derive a shallow normal and cavity map from the yard and decal edges.
	vec2 px=SCREEN_PIXEL_SIZE*1.7;
	vec3 east=textureLod(scene,uv+vec2(px.x,0.),0.).rgb;
	vec3 south=textureLod(scene,uv+vec2(0.,px.y),0.).rgb;
	vec2 slope=vec2(east.g-base.g,south.g-base.g);
	slope+=wet*vec2(redmask(east)-wet,redmask(south)-wet);
	vec3 concrete=texture(yard_albedo,UV).rgb;
	float yard=1.-smoothstep(.025,.15,length(concrete-base));
	vec2 detail=texture(yard_normal,UV).rg*2.-1.;
	vec3 n=normalize(vec3(-slope*1.8+detail*yard,1.));
	float ao=1.-.26*clamp(dot(blur-base,vec3(.8)),0.,1.);
	vec3 moon=base*vec3(.036,.052,.084)+vec3(.002,.004,.009);
	float moonlight=1.-smoothstep(.04,.52,length((UV-vec2(.76,.16))*vec2(1.65,1.)));
	moon+=moonlight*base*vec3(.052,.077,.12)*(.9+.1*sin(clock_time*.41));
	moon.r+=.065*wet*base.r;
	// Raise visibility at the pool edge and compress overlapping hotspots.
	glow=glow/(.68+.82*glow);
	vec3 exposed=moon+glow*(base*1.08+.045);
	vec3 hdr=mix(base,exposed,dusk)*ao+vec3(.27,.086,.015)*warmth*(1.-UV.y*.65);
	// Wet dielectric highlight and diffuse transmission along thin red rims.
	vec3 h=normalize(vec3(.12*sin(clock_time*.9+UV.y*15.),-.13,1.));
	float nh=max(0.,dot(n,h));
	float roughness=mix(clamp(.92-.24*concrete.g,.63,.95),.39,wet);
	float a2=pow(roughness,4.);
	float denom=nh*nh*(a2-1.)+1.;
	float spec=.04*a2/(3.14159*denom*denom);
	hdr+=yard*(n.z-1.)*base*.3+yard*.07*spec*(1.-dusk+glow);
	hdr+=wet*(vec3(.34,.27,.25)*spec+vec3(.095,.006,.009)*redmask(blur))*(1.-.89*dusk+glow.r);
	vec3 bloom=max(blur-.64,vec3(0.))*.25+max(wide-.55,vec3(0.))*.2;
	// Reconstruct emissive light in floating point before the display shoulder.
	vec3 radiance=2.35*glow*glow;
	vec3 halo=vec3(0.);
	for(int j=0;j<4;j++){
		vec2 axis=(j<2 ? vec2(.009,0.) : vec2(0.,.016))*(j%2==0 ? 1. : -1.);
		vec3 tap=texture(TEXTURE,UV+axis).rgb;
		halo+=max(2.35*tap*tap-1.,vec3(0.));
	}
	hdr+=dusk*(.009*halo+.015*max(radiance-1.,vec3(0.)));
	hdr+=bloom*(1.-dusk+glow)+max(hdr-.88,vec3(0.))*.12;
	hdr+=vec3(.37,.028,.004)*edge*alarm;
	vec2 flow=uv*vec2(7.,4.);
	float t=clock_time*.095;
	float fog=mist(flow+vec2(t,-t*.43));
	fog=.60*fog+.27*mist(flow*2.7+fog-vec2(t*1.5,t))+.13*mist(flow*6.+t);
	hdr=mix(hdr,mix(vec3(.76,.74,.66),vec3(.105,.14,.185),dusk),edge*smoothstep(.12,.86,fog)*(.24+.26*dusk));
	vec3 bright=max(hdr-.82,vec3(0.));
	COLOR=vec4(min(hdr,vec3(.82))+.18*(1.-exp(-bright/.18)),1.);
}
