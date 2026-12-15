shader_type spatial;
render_mode blend_mix, cull_disabled, specular_disabled;

// Stylized fairytale water shader (WebGL 2 / GL Compatibility safe, no depth-texture dependency).
uniform vec4 shallow_color : source_color = vec4(0.16, 0.82, 0.78, 0.86);
uniform vec4 deep_color : source_color = vec4(0.06, 0.39, 0.64, 0.94);
uniform vec4 foam_color : source_color = vec4(0.92, 0.99, 1.0, 0.95);
uniform float wave_speed = 0.9;
uniform float wave_scale = 0.18;
uniform float wave_height = 0.08;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float w = sin(world_pos.x * wave_scale + TIME * wave_speed) * cos(world_pos.z * wave_scale * 0.85 + TIME * wave_speed * 0.75);
	VERTEX.y += w * wave_height;
}

void fragment() {
	vec2 uv = world_pos.xz * wave_scale;
	float w1 = sin(uv.x * 2.1 + TIME * wave_speed + sin(uv.y * 1.4 + TIME * 0.6) * 0.7);
	float w2 = cos(uv.y * 2.6 - TIME * wave_speed * 0.85 + sin(uv.x * 1.8) * 0.5);
	float crest = w1 * w2;
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);

	vec3 col = mix(shallow_color.rgb, deep_color.rgb, clamp(0.35 + fresnel * 0.65, 0.0, 1.0));
	float sparkle = smoothstep(0.68, 0.94, crest);
	col = mix(col, foam_color.rgb, sparkle * 0.55);

	ALBEDO = col;
	ALPHA = mix(shallow_color.a, deep_color.a, fresnel);
	EMISSION = col * 0.10 + foam_color.rgb * sparkle * 0.14;
	ROUGHNESS = 0.18;
}
