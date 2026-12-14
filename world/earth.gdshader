shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "atlas.gdshaderinc"
uniform bool show_grid=false;
void vertex(){
	wp=VERTEX;
	VERTEX.y*=smoothstep(.14,.68,field(wp.xz).r);
}
void fragment(){
	vec2 p=wp.xz;
	vec2 f=field(p);
	float grain=ink(p*39.);
	float mottling=ink(p*3.8)*.44+ink(p*9.5)*.32+grain*.24;
	float seen=smoothstep(.23,.48,f.x+.24*(mottling-.5));
	vec3 c=pow(COLOR.rgb,vec3(2.05))*(.74+.52*mottling);
	float y=wp.y;
	float crag=ink(p*5.+y*2.)*.27+mottling*.32;
	float rock=smoothstep(.72,.95,y+crag*.56);
	vec3 stone=mix(vec3(.13,.115,.104),vec3(.435,.405,.35),mottling);
	c=mix(c,stone,rock);
	vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	float frost=smoothstep(1.48,1.65,y+crag+max(0.,n.y)*.20);
	c=mix(c,vec3(.89,.935,.98),frost);
	c=mix(vec3(.80,.63,.36)*(.8+.37*grain),c,smoothstep(.02,.118,y+.027*mottling));
	if (show_grid) c=mix(c,vec3(.97,.90,.68),.50*(1.-smoothstep(.002,.012,hex_line(p))));
	ALBEDO=tint(c,f)*seen;
	EMISSION=chart(p)*(1.-seen)*.79;
	ROUGHNESS=1.;
}
