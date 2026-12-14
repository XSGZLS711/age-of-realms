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
	float blade=ink(p*vec2(42.,21.)+ink(p*2.)*2.);
	float sunlit=smoothstep(.50,.78,blade);
	c*=.93+.16*sunlit+.05*grain;
	float ochre=smoothstep(.05,.15,COLOR.r-COLOR.g)*smoothstep(.73,.89,COLOR.r);
	float sand=.5+.5*sin(p.y*47.+p.x*14.+ink(p*1.7)*5.);
	c*=1.+ochre*.105*(sand-.46);
	float crag=ink(p*5.+y*2.)*.27+mottling*.32;
	float rock=smoothstep(.72,.95,y+crag*.56);
	vec3 stone=mix(vec3(.13,.115,.104),vec3(.435,.405,.35),mottling);
	float vein=sin(y*30.+p.x*2.2+ink(p*5.)*3.);
	stone*=.89+.24*grain+.10*vein;
	c=mix(c,stone,rock);
	vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	float frost=smoothstep(1.63,1.81,y+crag+max(0.,n.y)*.36-.21*abs(n.x)+grain*.14);
	c=mix(c,vec3(.89,.935,.98),frost);
	c=mix(vec3(.80,.63,.36)*(.8+.37*grain),c,smoothstep(.02,.118,y+.027*mottling));
	if (show_grid) c=mix(c,vec3(.97,.90,.68),.50*(1.-smoothstep(.002,.025,hex_line(p))));
	ALBEDO=tint(c,f)*seen;
	EMISSION=chart(p)*(1.-seen)*.79;
	ROUGHNESS=1.;
}
