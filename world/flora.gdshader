shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_disabled;
#include "atlas.gdshaderinc"
varying float height_local;
uniform float sway=0.0;
void vertex(){
	height_local=VERTEX.y;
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
		float leaf=ink(q*vec2(53.,74.)+n.xz*.81);
		float warmth=ink(wp.xz*1.43);
		color*=.66+.24*brush+.065*abs(n.y)+.24*smoothstep(.02,.5,height_local);
		color*=mix(vec3(.81,.98,1.06),vec3(1.29,1.09,.76),warmth);
		color+=vec3(.14,.116,.043)*smoothstep(.57,.81,leaf)*smoothstep(.12,.54,height_local);
		color*=.84+.26*smoothstep(.23,.57,leaf);
	} else {
		float stone=ink(q*98.);
		float joint=smoothstep(.42,.49,abs(fract(wp.y*26.+.095*stone)-.5));
		color*=.91+.15*stone-.048*joint;
	}
	ALBEDO=tint(pow(color,vec3(2.08))*(.9+.2*brush),f);
	ROUGHNESS=.94;
}
