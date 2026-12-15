shader_type spatial;
render_mode diffuse_burley,specular_disabled;
varying vec2 pos;
float rand(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise(vec2 p){
	vec2 f=fract(p), i=floor(p);
	f=f*f*(3.-2.*f);
	return mix(mix(rand(i),rand(i+vec2(1,0)),f.x),mix(rand(i+vec2(0,1)),rand(i+vec2(1)),f.x),f.y);
}
float line(vec2 p, vec2 a, vec2 b){
	vec2 d=b-a;
	return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.,1.));
}
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	float n=noise(pos*1.6)*.5+noise(pos*4.)*.25+noise(pos*15.)*.18+noise(pos*44.)*.07;
	vec3 turf=mix(vec3(.041,.255,.124),vec3(.37,.65,.107),smoothstep(.13,.87,n*.61+.39*noise(pos*.36)));
	float d=min(line(pos+vec2(sin(pos.y*1.1)*.32,0),vec2(-.16,0),vec2(.42,10)),min(line(pos,vec2(0),vec2(-4.85,-5.4)),line(pos,vec2(0),vec2(4.62,-6.1))));
	d=min(d,line(pos,vec2(0),vec2(8.,1.5))+.34);
	d+=n*.47-.255;
	d=min(d,length(pos)*.65);
	vec3 path=mix(vec3(.58,.32,.146),vec3(.95,.724,.416),n+.20-.43*smoothstep(.62,1.2,d));
	ALBEDO=mix(turf,path,1.-smoothstep(.82,1.01,d))*(.94+.13*noise(pos*73.));
	ROUGHNESS=1.;
}
