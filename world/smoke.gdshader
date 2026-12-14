shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float density=0.;
	for(int i=0; i<6; i++){
		float t=fract(TIME*.31+float(i)/6.);
		float sway=sin(t*5.+float(i)*1.2)*.043;
		vec2 center=vec2(.28+.32*t+sway,.92-.75*t);
		float dist=length((UV-center)*vec2(.88,1.));
		density+=(1.-smoothstep(0.,.075+.105*t,dist))*(1.-t)*.38;
	}
	ALBEDO=vec3(.9,.88,.79);
	ALPHA=density;
}
