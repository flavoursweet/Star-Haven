extends RefCounted
class_name BgmManager

## Manages seamless looping Windbell Town BGM & Battle BGM with smooth
## distance-based town roll-off, combat crossfading, mute toggling, and Web autoplay recovery.

const VILLAGE_BGM_PATH := "res://assets/audio/windbell_village_bgm.wav"
const BATTLE_BGM_PATH := "res://assets/audio/windbell_battle_bgm.wav"

const VILLAGE_FULL_DIST := 56.0
const VILLAGE_FADE_DIST := 136.0
const VILLAGE_DB := -7.5
const BATTLE_DB := -6.8
const RESULT_DUCK_DB := -17.5
const SILENT_DB := -60.0

var village_player: AudioStreamPlayer
var battle_player: AudioStreamPlayer
var village_stream: AudioStream
var battle_stream: AudioStream

var village_db: float = SILENT_DB
var battle_db: float = SILENT_DB
var user_interacted: bool = false
var disabled_headless: bool = false


func setup(owner: Node) -> void:
	disabled_headless = (
		DisplayServer.get_name() == "headless"
		or AudioServer.get_driver_name() == "Dummy"
	)
	if disabled_headless:
		return

	if ResourceLoader.exists(VILLAGE_BGM_PATH):
		village_stream = _ensure_loop(load(VILLAGE_BGM_PATH))
	if ResourceLoader.exists(BATTLE_BGM_PATH):
		battle_stream = _ensure_loop(load(BATTLE_BGM_PATH))

	village_player = AudioStreamPlayer.new()
	village_player.name = "VillageBGMPlayer"
	village_player.stream = village_stream
	village_player.volume_db = SILENT_DB
	owner.add_child(village_player)

	battle_player = AudioStreamPlayer.new()
	battle_player.name = "BattleBGMPlayer"
	battle_player.stream = battle_stream
	battle_player.volume_db = SILENT_DB
	owner.add_child(battle_player)

	# Desktop can begin gently right away; Web browsers resume smoothly after first gesture.
	if not OS.has_feature("web"):
		user_interacted = true


func _ensure_loop(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		if wav.loop_end <= 0:
			var approx_samples := int(round(wav.get_length() * float(wav.mix_rate)))
			if approx_samples > 0:
				wav.loop_end = approx_samples
	return stream


func notify_user_gesture() -> void:
	user_interacted = true


func reset_battle_track() -> void:
	if disabled_headless or not is_instance_valid(battle_player) or not battle_stream:
		return
	battle_player.stop()
	battle_db = -24.0
	battle_player.volume_db = battle_db
	battle_player.play(0.0)


func tick(dt: float, sound_on: bool, mode: String, region_id: String, town_dist: float) -> void:
	if disabled_headless:
		return

	var target_village_db := SILENT_DB
	var target_battle_db := SILENT_DB

	if sound_on and user_interacted:
		if mode == "duel":
			target_battle_db = BATTLE_DB
		elif mode == "result":
			target_battle_db = RESULT_DUCK_DB
		elif region_id == "windbell_plains":
			if mode == "room":
				target_village_db = VILLAGE_DB - 2.0
			elif town_dist <= VILLAGE_FULL_DIST:
				target_village_db = VILLAGE_DB
			elif town_dist < VILLAGE_FADE_DIST:
				var u := (town_dist - VILLAGE_FULL_DIST) / (VILLAGE_FADE_DIST - VILLAGE_FULL_DIST)
				var smooth := u * u * (3.0 - 2.0 * u)
				target_village_db = lerpf(VILLAGE_DB, -38.0, smooth)

	var step := minf(1.0, maxf(0.01, dt) * 3.8)
	village_db = lerpf(village_db, target_village_db, step)
	battle_db = lerpf(battle_db, target_battle_db, step * 1.35)

	_drive_player(village_player, village_stream, village_db, target_village_db > SILENT_DB + 1.0)
	_drive_player(battle_player, battle_stream, battle_db, target_battle_db > SILENT_DB + 1.0)


func _drive_player(player: AudioStreamPlayer, stream: AudioStream, db: float, want_active: bool) -> void:
	if not is_instance_valid(player) or not stream:
		return
	player.volume_db = db
	if want_active:
		if player.stream_paused:
			player.stream_paused = false
		if not player.playing:
			player.play()
	elif db <= -52.0 and player.playing:
		player.stream_paused = true
