shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_disabled;
#include "atlas.gdshaderinc"
varying float height_local;
uniform float sway=0.0;
uniform float lamps=0.;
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
		float tip=smoothstep(.50,.75,brush)*.18;
		float mass=ink(q*2.85+vec2(.18,.59));
		color*=mix(vec3(.61,.76,.87),vec3(1.13,1.12,.98),smoothstep(.07,.79,mass+.21*height_local));
		color=mix(color,color*vec3(1.36,1.24,1.03),tip);
		float leaf=ink(q*vec2(53.,74.)+n.xz*.81);
		float warmth=ink(wp.xz*1.43);
		color*=.66+.24*brush+.065*abs(n.y)+.24*smoothstep(.02,.5,height_local);
		color*=mix(vec3(.81,.98,1.06),vec3(1.19,1.023,.85),warmth);
		color+=vec3(.07,.063,.024)*smoothstep(.53,.81,leaf)*smoothstep(.12,.54,height_local);
		color*=.915+.16*smoothstep(.23,.57,leaf);
	} else {
		float stone=ink(q*98.);
		float joint=smoothstep(.42,.49,abs(fract(wp.y*26.+.095*stone)-.5));
		color*=.88+.18*stone-.078*joint;
		float mineral=1.-smoothstep(.078,.22,abs(color.r-color.g)+abs(color.g-color.b));
		vec3 granite=paint_at(q*1.4,vec2(1.,0.));
		color*=mix(vec3(1.),sqrt(granite)*1.79+.15,mineral*.72);
		float shingle=abs(fract(wp.x*43.+wp.y*32.+wp.z*16.)-.5);
		float fired=smoothstep(.16,.38,color.r-color.g);
		color*=1.-fired*.105*smoothstep(.38,.49,shingle);
	}
	ALBEDO=tint(pow(color,vec3(2.08))*(.9+.2*brush),f);
	float warm=smoothstep(.87,.98,COLOR.r)*smoothstep(.77,.87,COLOR.g)*(1.-smoothstep(.56,.76,COLOR.b));
	float aperture=1.-smoothstep(.023,.056,distance(COLOR.rgb,vec3(.314,.227,.192)));
	EMISSION=vec3(1.,.52,.16)*lamps*(aperture*1.25+warm*.73)*f.y;
	ROUGHNESS=.94;
}
