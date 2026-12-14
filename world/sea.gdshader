shader_type spatial;
render_mode unshaded,cull_disabled;
#include "atlas.gdshaderinc"
uniform bool show_grid=false;
void vertex(){
	wp=VERTEX;
	VERTEX.y+=.008*sin(TIME*1.4+VERTEX.x*6.+VERTEX.z*4.);
}
void fragment(){
	vec2 p=wp.xz;
	vec2 f=field(p);
	float depth=COLOR.r;
	float lake=COLOR.b;
	float t=TIME*.32;
	vec2 angle=COLOR.ga*2.-1.;
	float stream=atan(angle.y,angle.x);
	float band=ink(p*vec2(4.,15.)+vec2(t*1.5,t*3.));
	float wave=ink(p*vec2(2.6,8.)+vec2(-t,t*2.));
	float chop=wave*.57+band*.43;
	vec3 c=mix(vec3(.061,.51,.51),vec3(.013,.191,.295),smoothstep(.06,.59,depth+chop*.14-.09));
	c=mix(c,vec3(.012,.072,.145),smoothstep(.51,.94,depth));
	c=mix(c,vec3(.034,.225,.255),lake*.83);
	c*=.86+.27*chop+.08*ink(p*3.);
	float ribbons=pow(max(0.,cos(stream*16.+TIME*3.3+chop*3.)),5.);
	c+=lake*vec3(.16,.24,.19)*ribbons*wave;
	float glimmer=pow(max(0.,cos((p.x+.35*p.y)*26.+TIME*.88+wave*22.)),8.);
	c+=vec3(.18,.21,.20)*glimmer*smoothstep(.64,.90,chop)*(1.-lake);
	float foam=1.-smoothstep(.025,.11,depth+.05*wave-.023);
	float ripples=sin(depth*76.-TIME*2.3+chop*6.);
	c+=vec3(.29,.40,.36)*(1.-.68*lake)*max(foam*.95,(1.-smoothstep(.12,.28,depth))*smoothstep(.65,.98,ripples)*band);
	c+=vec3(.25,.34,.33)*smoothstep(.76,.96,chop)*(.45+.55*ink(p*.75+vec2(t*.3)));
	if (show_grid) c=mix(c,vec3(.82,.90,.75),.4*(1.-smoothstep(.003,.025,hex_line(p))));
	float edge=ink(p*3.8)*.44+ink(p*9.5)*.32+ink(p*39.)*.24;
	ALBEDO=mix(chart(p)*.79,tint(c,f),smoothstep(.23,.48,f.x+.24*(edge-.5)));
}
