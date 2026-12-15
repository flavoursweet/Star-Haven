shader_type spatial;
render_mode cull_disabled,specular_disabled;
void vertex(){
	if (UV.y>0.0){
		vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		VERTEX.x+=UV.y*(.043*sin(TIME*2.8+p.x*2.+p.z*.8)+.018);
	}
}
void fragment(){
	ALBEDO=COLOR.rgb;
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
	ROUGHNESS=1.;
}
