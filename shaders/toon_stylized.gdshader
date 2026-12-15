shader_type spatial;
render_mode diffuse_toon, specular_toon;

// Japanese fairytale stylized cel/toon shader (Godot 4.8 GL Compatibility / WebGL 2 calibrated).
uniform vec4 albedo_color : source_color = vec4(0.95, 0.92, 0.86, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.50, 0.56, 0.74, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.95, 0.82, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.18;
uniform float rim_power : hint_range(1.0, 8.0) = 3.8;
uniform float shade_threshold : hint_range(-0.5, 0.5) = 0.12;
uniform float shade_softness : hint_range(0.01, 0.4) = 0.12;
uniform float use_vertex_color : hint_range(0.0, 1.0) = 0.0;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy : hint_range(0.0, 6.0) = 0.0;

void fragment() {
	vec3 base = mix(albedo_color.rgb, COLOR.rgb * albedo_color.rgb, use_vertex_color);
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	ALBEDO = base * 0.78;
	ROUGHNESS = 0.92;
	EMISSION = emission_color.rgb * emission_energy + rim_color.rgb * fresnel * rim_strength * 0.18;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float band = smoothstep(shade_threshold - shade_softness, shade_threshold + shade_softness, ndl * ATTENUATION);
	vec3 lit = mix(ALBEDO * shadow_tint.rgb, ALBEDO * 0.92, band);
	DIFFUSE_LIGHT += lit * LIGHT_COLOR * 0.36;
}
