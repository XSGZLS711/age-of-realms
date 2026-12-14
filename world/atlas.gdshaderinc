uniform sampler2D vision : filter_linear,repeat_disable;
uniform vec2 dimensions;
uniform sampler2D pigments : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// A mirrored swatch avoids hard repetition at texture boundaries. Different biomes
// share world UVs so that a tile boundary never introduces an albedo seam.
vec3 paint_at(vec2 p,vec2 panel) {
	vec2 uv=abs(fract(p*.5)*2.-1.);
	return textureGrad(pigments,panel*.5+.008+uv*.484,dFdx(p)*.484,dFdy(p)*.484).rgb;
}
varying vec3 wp;
float hash21(vec2 p) {
	vec3 p3=fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float ink(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1)),f.x),f.y);
}
vec2 field(vec2 p) {
	vec2 cell=p/vec2(1.73205081,1.5);
	float row=floor(cell.y);
	vec2 at=(vec2(cell.x-mod(row,2.0)*0.5,row)+0.5)/dimensions;
	vec2 a=textureLod(vision,at,0.).rg;
	vec2 b=textureLod(vision,at+vec2(mod(row,2.)-0.5,1.)/dimensions,0.).rg;
	return mix(a,b,fract(cell.y));
}
float hex_line(vec2 p) {
	vec2 span=vec2(1.73205081,3.);
	vec2 h=span*0.5;
	vec2 a=mod(p+h,span)-h;
	vec2 b=mod(p,span)-h;
	vec2 g=abs(dot(a,a)<dot(b,b)?a:b);
	return 0.8660254-max(dot(g,vec2(0.5,0.8660254)),g.x);
}
float cloud(vec2 p) {
	return smoothstep(.42,.79,ink(p*.19+vec2(TIME*.018,0.0))*.72+ink(p*.48+vec2(TIME*.035,0.0))*.28);
}
vec3 chart(vec2 p) {
	float t=ink(p*.41)*.6+ink(p*1.1)*.22+ink(p*2.2)*.09+ink(p*6.)*.04;
	float grain=hash21(floor(p*85.));
	vec2 q=mod(p+vec2(4.,2.),vec2(11.,9.))-vec2(5.5,4.5);
	float r=length(q);
	float a=atan(q.y,q.x);
	float grid=1.-smoothstep(.001,.006,min(abs(fract(p.x*.36)-.5),abs(fract(p.y*.36)-.5)));
	float lines=(1.-smoothstep(.02,.085,abs(fract(t*11.)-.5)))*smoothstep(.32,.62,t);
	float rose=1.-smoothstep(.004,.019,abs(r-.88));
	rose+=1.-smoothstep(.004,.016,abs(r-.83));
	rose+=1.-smoothstep(.002,.012,abs(sin(a*8.)*r));
	rose+=1.-smoothstep(.0,.02,r-.16-pow(abs(cos(a*4.)),14.)*.68);
	vec3 paper=mix(vec3(.42,.294,.159),vec3(.84,.686,.418),t+.065*grain);
	vec3 print_color=paint_at(p*vec2(.071,.083),vec2(1.));
	return mix(paper,print_color*vec3(.97,1.23,1.58),.6)*(1.-.13*grid-.15*lines-.045*rose);
}
vec3 tint(vec3 raw,vec2 seen) {
	vec3 past=mix(vec3(dot(raw,vec3(.28,.57,.15))),raw,.46)*vec3(.56,.64,.77);
	return mix(past,raw,smoothstep(.16,.85,seen.y))*(1.-.17*cloud(wp.xz));
}
