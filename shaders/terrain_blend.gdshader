shader_type spatial;
render_mode diffuse_burley, specular_disabled;

// Stylized open-world terrain shader (WebGL 2 / GL Compatibility calibrated).
// Rich fairytale biome paint + painted grass brush strokes + shoreline sand + steep cliff rock.
uniform vec4 cliff_color : source_color = vec4(0.36, 0.37, 0.44, 1.0);
uniform vec4 cliff_highlight : source_color = vec4(0.50, 0.49, 0.54, 1.0);
uniform vec4 shore_sand : source_color = vec4(0.84, 0.74, 0.50, 1.0);
uniform float sea_level = 0.0;
uniform float shore_band = 2.6;
uniform float cliff_slope_start : hint_range(0.3, 0.95) = 0.80;
uniform float cliff_slope_end : hint_range(0.1, 0.9) = 0.58;

varying vec3 world_pos;
varying vec3 world_nrm;

float hash21(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float vnoise(vec2 p) {
	vec2 f = fract(p);
	vec2 i = floor(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float n_macro = vnoise(world_pos.xz * 0.06);
	float n_med = vnoise(world_pos.xz * 0.35);
	float n_detail = vnoise(world_pos.xz * 1.8) * 0.65 + vnoise(world_pos.xz * 6.5) * 0.35;

	vec3 biome_col = COLOR.rgb * (0.64 + 0.18 * n_macro + 0.10 * n_med + 0.08 * (n_detail - 0.5));
	float shore_mix = 1.0 - smoothstep(sea_level - 0.5, sea_level + shore_band, world_pos.y);
	biome_col = mix(biome_col, shore_sand.rgb * (0.80 + 0.12 * n_detail), shore_mix * 0.82);

	float cliff_mix = smoothstep(cliff_slope_start, cliff_slope_end, world_nrm.y);
	vec3 rock = mix(cliff_color.rgb, cliff_highlight.rgb, smoothstep(0.25, 0.8, n_detail));
	ALBEDO = mix(biome_col, rock, cliff_mix);
	ROUGHNESS = 0.98;
}
