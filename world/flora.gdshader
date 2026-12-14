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
	ALBEDO=tint(pow(COLOR.rgb,vec3(2.1))*(.9+.2*ink(wp.xz*47.)),f);
	ROUGHNESS=.94;
}
