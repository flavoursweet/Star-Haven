shader_type spatial;
render_mode specular_disabled;
varying vec2 local;
void vertex(){local=VERTEX.xz;}
void fragment(){
	vec2 p=local;
	float wave=sin(p.x*15.+sin(p.y*11.+TIME)*.5+TIME*1.3)*sin(p.y*31.+TIME+sin(p.x*17.+TIME*1.2));
	float f=length(p)+.017*wave;
	vec3 c=mix(vec3(.009,.302,.402),vec3(.105,.86,.62),smoothstep(.2,1.,f));
	float glint=smoothstep(.84,.97,wave)+.23*smoothstep(.68,.91,wave);
	c+=vec3(.51,.9,.88)*(glint+.49*smoothstep(.94,.978,f));
	ALBEDO=c;
	EMISSION=c*.12;
	ROUGHNESS=.25;
}
