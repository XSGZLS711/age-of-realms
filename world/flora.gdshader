shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_disabled;
#include "atlas.gdshaderinc"
uniform float sway=0.0;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.x+=sway*max(0.,VERTEX.y)*sin(TIME*1.6+wp.z*3.+wp.x*2.);
}
void fragment(){
	vec2 f=field(wp.xz);
	if(f.x<.44) discard;
	vec2 q=wp.xz+wp.y*vec2(.21,.77);
	float brush=ink(q*34.)*.6+ink(q*71.)*.4;
	vec3 color=COLOR.rgb;
	if(sway>0.0){
		vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
		float tip=smoothstep(.50,.75,brush)*.25;
		color=mix(color,color*vec3(1.36,1.24,1.03),tip);
		color*=.86+.24*brush+.06*abs(n.y);
	}
	ALBEDO=tint(pow(color,vec3(2.08))*(.9+.2*brush),f);
	ROUGHNESS=.94;
}
