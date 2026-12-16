extends RefCounted
class_name QualityManager

## Three-tier graphics preset manager tuned for Godot 4.8 GL Compatibility (WebGL 2)
## and cross-platform PC / tablet / mobile web browsers.

enum Tier { LOW = 0, MEDIUM = 1, HIGH = 2 }

const TIER_NAMES := ["低", "中", "高"]
const PRESETS := {
	Tier.LOW: {
		"label": "低",
		"msaa": Viewport.MSAA_DISABLED,
		"render_scale": 0.75,
		"shadow_enabled": false,
		"shadow_distance": 24.0,
		"shadow_blur": 1.0,
		"glow_enabled": false,
		"fog_end_scale": 0.68,
		"chunk_radius": 1,
		"grass_density": 0.25,
		"lod_bias": 3.0,
	},
	Tier.MEDIUM: {
		"label": "中",
		"msaa": Viewport.MSAA_2X,
		"render_scale": 1.0,
		"shadow_enabled": true,
		"shadow_distance": 48.0,
		"shadow_blur": 1.4,
		"glow_enabled": true,
		"fog_end_scale": 1.0,
		"chunk_radius": 2,
		"grass_density": 0.75,
		"lod_bias": 1.0,
	},
	Tier.HIGH: {
		"label": "高",
		"msaa": Viewport.MSAA_4X,
		"render_scale": 1.0,
		"shadow_enabled": true,
		"shadow_distance": 92.0,
		"shadow_blur": 1.8,
		"glow_enabled": true,
		"fog_end_scale": 1.35,
		"chunk_radius": 3,
		"grass_density": 1.0,
		"lod_bias": 0.75,
	},
}

var current_tier: int = Tier.MEDIUM
var touch_device := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
var slow_frames := 0.
var fast_frames := 0.
var render_target := 1.0

# Adjust pixel cost only. Never overwrite a player's chosen tier or touch shadows mid-frame.
func adapt(viewport: Viewport, fps: int, elapsed: float) -> void:
	if not touch_device or fps<=0: return
	var target: int=[56,48,38][current_tier]
	slow_frames=slow_frames+elapsed if fps<target-4 else 0.
	fast_frames=fast_frames+elapsed if fps>=target+3 else 0.
	var delta:=0.
	if slow_frames>=3.0: delta=-.05
	elif fast_frames>=9.0: delta=.05
	else: return
	slow_frames=0.
	fast_frames=0.
	var scale:=clampf(viewport.scaling_3d_scale+delta,[.6,.67,.75][current_tier],render_target)
	if absf(scale-viewport.scaling_3d_scale)>.001: viewport.scaling_3d_scale=scale



func get_default_tier() -> int:
	if OS.has_feature("mobile") or (OS.has_feature("web") and DisplayServer.is_touchscreen_available()):
		return Tier.LOW
	if OS.has_feature("web"):
		return Tier.MEDIUM
	return Tier.HIGH


func get_preset(tier: int = -1) -> Dictionary:
	var t := current_tier if tier < 0 else clampi(tier, Tier.LOW, Tier.HIGH)
	return PRESETS[t]


func get_tier_label() -> String:
	return TIER_NAMES[clampi(current_tier, Tier.LOW, Tier.HIGH)]


func cycle_tier(viewport: Viewport, sun: DirectionalLight3D, env: Environment) -> int:
	current_tier = (current_tier + 1) % 3
	apply(viewport, sun, env, current_tier)
	return current_tier


func apply(viewport: Viewport, sun: DirectionalLight3D, env: Environment, tier: int = -1) -> void:
	if tier >= 0:
		current_tier = clampi(tier, Tier.LOW, Tier.HIGH)
	var cfg: Dictionary = PRESETS[current_tier]
	if viewport:
		slow_frames=0.
		fast_frames=0.
		render_target=[.75,.85,1.0][current_tier] if touch_device else cfg["render_scale"]
		viewport.msaa_3d = Viewport.MSAA_DISABLED if touch_device and current_tier<2 else cfg["msaa"]
		viewport.scaling_3d_scale = render_target
		viewport.mesh_lod_threshold = cfg["lod_bias"]
	if sun:
		sun.shadow_enabled = cfg["shadow_enabled"] and (not touch_device or current_tier==Tier.HIGH)
		sun.directional_shadow_max_distance = 22. if touch_device else cfg["shadow_distance"]
		sun.shadow_blur = cfg["shadow_blur"]
	if env:
		env.glow_enabled = cfg["glow_enabled"] and not touch_device
		env.fog_depth_end = 760.0 * cfg["fog_end_scale"]
