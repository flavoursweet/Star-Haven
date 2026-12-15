shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform float dusk = 0.0;
uniform float hit_flash = 0.0;
uniform vec3 hit_color : source_color = vec3(1.0, 0.97, 0.92);
uniform float aura_glow = 0.0;
uniform vec3 aura_color : source_color = vec3(1.0, 0.84, 0.38);

varying vec3 v_dye;

void vertex() {
	v_dye = max(COLOR.rgb, vec3(0.01));
}

void fragment() {
	vec3 col = v_dye;
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.6);

	// Warm anime rim & soft bounce keep silhouettes lively in both day & night
	vec3 base_emit = col * (0.14 + 0.16 * rim) + vec3(0.03, 0.025, 0.04) * (1.0 - dusk);
	// Casting / Awakening elemental aura rim
	vec3 aura_emit = aura_color * aura_glow * (0.28 + 1.35 * rim);
	// Impact hit-flash overrides into crisp anime white/coral flash
	vec3 final_albedo = mix(col, hit_color, clamp(hit_flash, 0.0, 1.0));
	vec3 flash_emit = hit_color * hit_flash * 1.45;

	ALBEDO = final_albedo;
	ROUGHNESS = 0.72;
	SPECULAR = 0.32;
	EMISSION = base_emit + aura_emit + flash_emit;
}
