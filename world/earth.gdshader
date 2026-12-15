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
	vec3 c=pow(COLOR.rgb,vec3(2.05))*(.82+.36*mottling);
	float y=wp.y;
	float blade=ink(p*vec2(42.,21.)+ink(p*2.)*2.);
	float sunlit=smoothstep(.50,.78,blade);
	float streak=ink(vec2(p.x*26.+p.y*6.,p.y*63.)+ink(p*4.)*3.);
	float wild=ink(p*1.44+ink(p*3.)*.42);
	c*=.885+.102*sunlit+.076*grain+.094*streak;
	float swath=ink(p*vec2(.47,.83)+vec2(wild*.51,0.));
	c*=mix(vec3(.79,.94,.94),vec3(1.13,1.045,.9),smoothstep(.17,.76,swath));
	c=mix(c,c*vec3(1.22,1.06,.72),smoothstep(.45,.85,wild));
	c=mix(c,c*vec3(.67,.91,.89),1.-smoothstep(.09,.52,wild));
	c+=vec3(.108,.079,.013)*smoothstep(.82,.91,streak)*smoothstep(.55,.67,wild);
	float ochre=smoothstep(.05,.15,COLOR.r-COLOR.g)*smoothstep(.73,.89,COLOR.r);
	float sand=.5+.5*sin(p.y*47.+p.x*14.+ink(p*1.7)*5.);
	c*=1.+ochre*.105*(sand-.46);
	vec2 uv=p*.35+vec2(ink(p*1.4),ink(p*1.7))*.035;
	vec3 grass=mix(paint_at(uv,vec2(0.)),paint_at(uv,vec2(0.,1.)),smoothstep(-.066,.091,COLOR.r-COLOR.g));
	float living=(1.-smoothstep(.61,.82,COLOR.b))*smoothstep(.13,.28,COLOR.g)*(1.-smoothstep(.39,.59,COLOR.b));
	vec3 dye=grass*vec3(.92,1.42,1.24)+c*.44;
	c=mix(c,dye,.41*living);
	float crag=ink(p*5.+y*2.)*.27+mottling*.32;
	float rock=smoothstep(.72,.95,y+crag*.56);
	vec3 stone=mix(vec3(.13,.115,.104),vec3(.435,.405,.35),mottling);
	float vein=sin(y*30.+p.x*2.2+ink(p*5.)*3.);
	float cleft=ink(p*vec2(12.,6.)+vec2(y*6.,.4*y)+crag*4.);
	float drifts=ink(p*vec2(5.,7.)+vec2(y*1.7,0.));
	float fold=fract(y*8.+p.x*1.4+drifts*2.);
	stone=mix(stone*vec3(.56,.64,.82),stone*vec3(1.08,1.02,1.),smoothstep(.23,.64,cleft));
	stone*=.78+.29*grain+.09*vein+.11*smoothstep(.01,.12,fold);
	stone*=1.-.28*(1.-smoothstep(.19,.34,cleft));
	vec3 slate=paint_at((p+vec2(.26,-.72)*y)*.73,vec2(1.,0.));
	stone=mix(stone,slate*vec3(.89,.98,1.21),.67);
	c=mix(c,stone,rock);
	vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	float frost=smoothstep(1.83,2.09,y+crag+max(0.,n.y)*.49-.22*abs(n.x)+grain*.085+.24*drifts-.23*cleft+.19*(slate.x-.2));
	c=mix(c,vec3(.78,.86,.96)*(.79+.09*grain+.12*n.y+.33*slate.x),frost);
	c=mix(vec3(.80,.63,.36)*(.8+.37*grain),c,smoothstep(.02,.118,y+.027*mottling));
	if (show_grid) c=mix(c,vec3(.97,.90,.68),.50*(1.-smoothstep(.002,.025,hex_line(p))));
	vec3 texture_normal=vec3(streak-grain,0.,blade-streak)*(.048+.27*rock);
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(texture_normal,0.)).xyz);
	ALBEDO=tint(c,f)*seen;
	EMISSION=chart(p)*(1.-seen)*.79;
	ROUGHNESS=1.;
}
