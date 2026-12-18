shader_type canvas_item;
render_mode unshaded;
uniform float ratio = 1.0;
void fragment() {
	vec2 uv = vec2((UV.x - 0.5) * ratio + 0.5, UV.y);
	float edge = abs(uv.x - 0.5) - 0.5;
	if (edge <= 0.0) {
		COLOR = texture(TEXTURE, uv);
	} else {
		float margin = 0.024 * (1.0 - exp(-edge * 38.0));
		uv.x = uv.x < 0.0 ? margin : 1.0 - margin;
		float blur = smoothstep(0.0, 0.05, edge);
		vec4 c = vec4(0.);
		for (int i=0; i<9; i++) {
			vec2 delta = vec2(cos(float(i)*2.4), sin(float(i)*2.4));
			c += texture(TEXTURE,uv+delta*vec2(0.010,0.025)*blur);
		}
		COLOR = mix(c/9.,vec4(0.65,0.88,1.,1.),blur*0.32);
	}
}
