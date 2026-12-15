shader_type spatial;
render_mode unshaded,cull_disabled;
#include "atlas.gdshaderinc"
uniform bool show_grid=false;
uniform float dusk : hint_range(0.,1.) = 0.;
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
	vec3 c=mix(vec3(.102,.56,.44),vec3(.009,.197,.30),smoothstep(.06,.59,depth+chop*.14-.09));
	c=mix(c,vec3(.012,.072,.145),smoothstep(.51,.94,depth));
	c=mix(c,vec3(.027,.229,.224),lake*.79);
	float drift=ink(p*vec2(1.5,3.2)+vec2(t*.35,t*.29));
	float crest=ink(p*vec2(7.,24.)+vec2(drift*2.-t,t*.69+chop*3.));
	float reflection=ink(vec2(p.x*5.,p.y*47.)+vec2(t*.36,chop*4.));
	c*=.65+.38*chop+.16*ink(p*3.)+.14*crest+.17*drift;
	c+=vec3(.035,.075,.062)*smoothstep(.72,.91,reflection)*(.3+.7*drift);
	c+=vec3(.48,.51,.39)*smoothstep(.87,.967,crest)*smoothstep(.52,.76,drift);
	float caustic=ink(p*vec2(15.,22.)+vec2(drift*5.+t*.7,chop*5.));
	c+=vec3(.055,.115,.05)*(1.-smoothstep(.14,.42,depth))*(1.-smoothstep(.01,.08,abs(caustic-.55)));
	float ribbons=pow(max(0.,cos(stream*16.+TIME*3.3+chop*3.)),5.);
	c+=lake*vec3(.16,.24,.19)*ribbons*wave;
	float glimmer=pow(max(0.,cos((p.x+.35*p.y)*26.+TIME*.88+wave*22.)),8.);
	c+=vec3(.18,.21,.20)*glimmer*smoothstep(.64,.90,chop)*(1.-lake);
	float foam=1.-smoothstep(.037,.119,depth+.05*wave-.04+.04*crest);
	float ripples=sin(depth*76.-TIME*2.3+chop*6.);
	c+=vec3(.29,.40,.36)*(1.-.68*lake)*max(foam*(.48+.68*reflection),(1.-smoothstep(.12,.28,depth))*smoothstep(.65,.98,ripples)*band);
	c+=vec3(.25,.34,.33)*smoothstep(.76,.96,chop)*(.45+.55*ink(p*.75+vec2(t*.3)));
	// This material is unlit, so daylight alone cannot dim the shore.
	// Use linear light for the falloff, retaining a narrow band of glints.
	// Successive low surf breaks fade before the tide returns. Rivers
	// keep their own narrower current glints.
	float shoal=(1.-smoothstep(.115,.285,depth))*(1.-lake);
	float break_line=fract(depth*9.2+TIME*.27+.28*drift+.14*chop);
	float lace=1.-smoothstep(.016,.121,abs(break_line-.5));
	c+=vec3(.21,.32,.291)*shoal*lace*smoothstep(.33,.86,band+.2*crest);
	float moon=smoothstep(.73,.96,reflection)*smoothstep(.4,.82,drift);
	vec3 evening=c*vec3(.078,.127,.235)+vec3(.043,.083,.125)*moon;
	c=mix(c,evening,dusk);
	if (show_grid) c=mix(c,vec3(.82,.90,.75),.4*(1.-smoothstep(.003,.025,hex_line(p))));
	float edge=ink(p*3.8)*.44+ink(p*9.5)*.32+ink(p*39.)*.24;
	ALBEDO=mix(chart(p)*.79,tint(c,f),smoothstep(.23,.48,f.x+.24*(edge-.5)));
}
