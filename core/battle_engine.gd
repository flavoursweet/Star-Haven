extends RefCounted
class_name BattleEngine

## Pure deterministic 1v1 turn-based strategy combat engine:
## - 4-stat scaling (HP / ATK / DEF / SPD)
## - Elemental type effectiveness (Grass > Water > Fire > Grass, Flower neutral)
## - Shields, Shield-Breaker multiplier, Thorns reflection, Cleanse
## - Status effects (burn, bind, atk_up, def_up, atk_down, def_down)
## - Passives & Phase 2 Boss Awakening (<50% HP)

const Data = preload("res://core/battle_data.gd")

var player: Dictionary = {}
var enemy: Dictionary = {}
var energy: int = 0
var turn: int = 0
var finished: bool = false
var won: bool = false


func start(player_pet_id: int, enemy_pet_id: int) -> void:
	var p_cfg := Data.get_pet(player_pet_id)
	var e_pet := Data.get_pet(enemy_pet_id)
	var e_cfg := Data.get_enemy_cfg(enemy_pet_id)

	player = {
		"side": "player",
		"id": player_pet_id,
		"name": p_cfg["name"],
		"type": p_cfg["type"],
		"max_hp": int(p_cfg["hp"]),
		"hp": int(p_cfg["hp"]),
		"atk": int(p_cfg["atk"]),
		"def": int(p_cfg["def"]),
		"spd": int(p_cfg["spd"]),
		"shield": 0,
		"thorns": 0,
		"passive_id": p_cfg["passive_id"],
		"passive_name": p_cfg["passive_name"],
		"passive_desc": p_cfg["passive_desc"],
		"skills": p_cfg["skills"],
		"statuses": {},
	}
	enemy = {
		"side": "enemy",
		"id": enemy_pet_id,
		"name": e_pet["name"],
		"type": e_pet["type"],
		"tier": e_cfg["tier"],
		"max_hp": int(e_cfg["hp"]),
		"hp": int(e_cfg["hp"]),
		"atk": int(e_cfg["atk"]),
		"def": int(e_cfg["def"]),
		"spd": int(e_cfg["spd"]),
		"shield": 0,
		"thorns": 0,
		"passive_id": e_pet["passive_id"],
		"passive_name": e_pet["passive_name"],
		"passive_desc": e_pet["passive_desc"],
		"phase2_hp": float(e_cfg.get("phase2_hp", 0.0)),
		"phase2_name": str(e_cfg.get("phase2_name", "")),
		"phase2_done": false,
		"pattern": e_cfg["pattern"],
		"statuses": {},
	}
	energy = 0
	turn = 0
	finished = false
	won = false


func get_enemy_intent() -> Dictionary:
	var pat: Array = enemy["pattern"]
	var move: Dictionary = pat[turn % pat.size()].duplicate()
	if move.get("kind", "attack") == "attack":
		var est := estimate_damage(enemy, player, move)
		move["est_dmg"] = est["dmg"]
		move["mult"] = est["mult"]
	else:
		move["est_dmg"] = 0
		move["mult"] = 1.0
	return move


func can_cast(skill_idx: int) -> bool:
	if finished or skill_idx < 0 or skill_idx >= player["skills"].size():
		return false
	var sk: Dictionary = player["skills"][skill_idx]
	return energy >= int(sk.get("cost", 0))


func estimate_damage(attacker: Dictionary, defender: Dictionary, skill: Dictionary) -> Dictionary:
	var power := float(skill.get("power", 0))
	if power <= 0.0:
		return {"dmg": 0, "mult": 1.0}
	var atk_m := 1.0
	if attacker["statuses"].has("atk_up"): atk_m *= 1.25
	if attacker["statuses"].has("atk_down"): atk_m *= 0.78
	var def_m := 1.0
	if defender["statuses"].has("def_up"): def_m *= 1.25
	if defender["statuses"].has("def_down"): def_m *= 0.75

	var atk_eff := float(attacker["atk"]) * atk_m
	var def_eff := float(defender["def"]) * def_m
	var mult := Data.get_type_mult(str(skill.get("type", attacker["type"])), str(defender["type"]))

	var bonus := 1.0
	if skill.has("debuff_bonus") and _has_any_debuff(defender):
		bonus *= float(skill["debuff_bonus"])
	if attacker["passive_id"] == "ember_heart" and defender["statuses"].has("burn"):
		bonus *= 1.25

	var raw := power * (atk_eff / (def_eff + 14.0)) * 1.65 * mult * bonus
	var flat := 0.0
	if attacker["passive_id"] == "nimble_step" and int(attacker["spd"]) > int(defender["spd"]):
		flat += 4.0
	if enemy.get("phase2_done", false) and attacker["side"] == "enemy":
		raw *= 1.15
	return {"dmg": maxi(1, roundi(raw + flat)), "mult": mult}


func _snapshot() -> Dictionary:
	return {
		"p_hp": int(player["hp"]),
		"p_max": int(player["max_hp"]),
		"p_shield": int(player["shield"]),
		"p_statuses": player["statuses"].duplicate(true),
		"e_hp": int(enemy["hp"]),
		"e_max": int(enemy["max_hp"]),
		"e_shield": int(enemy["shield"]),
		"e_statuses": enemy["statuses"].duplicate(true),
		"energy": energy,
		"phase2_done": bool(enemy.get("phase2_done", false)),
	}


func execute_turn(skill_idx: int) -> Dictionary:
	if not can_cast(skill_idx):
		return {"ok": false, "events": [], "beats": [], "summary": ""}

	var p_skill: Dictionary = player["skills"][skill_idx]
	var e_move: Dictionary = get_enemy_intent()
	var events: Array[Dictionary] = []
	var beats: Array[Dictionary] = []
	var pre_snap := _snapshot()

	# Reset per-turn thorns
	player["thorns"] = 0
	enemy["thorns"] = 0

	# Spend / gain energy for player's chosen skill
	energy = clampi(energy - int(p_skill.get("cost", 0)) + int(p_skill.get("gain", 0)), 0, Data.MAX_ENERGY)
	pre_snap["energy"] = energy

	# Decide turn order: higher priority acts first (Guard/Shield always priority +1), then higher SPD
	var p_prio := int(p_skill.get("priority", 0))
	var e_prio := 1 if e_move.get("kind", "attack") in ["guard", "charge"] else 0
	var player_first := (p_prio > e_prio) or (p_prio == e_prio and int(player["spd"]) >= int(enemy["spd"]))

	if player_first:
		_run_action_beat(player, enemy, p_skill, events, beats)
		_check_phase2(events, beats)
		if enemy["hp"] > 0 and player["hp"] > 0:
			_run_action_beat(enemy, player, e_move, events, beats)
	else:
		_run_action_beat(enemy, player, e_move, events, beats)
		if player["hp"] > 0 and enemy["hp"] > 0:
			_run_action_beat(player, enemy, p_skill, events, beats)
			_check_phase2(events, beats)

	# End-of-turn DoTs, passives & status duration decay (only if fight still ongoing)
	var eot_start := events.size()
	if player["hp"] > 0 and enemy["hp"] > 0:
		_end_of_turn(player, events)
	if player["hp"] > 0 and enemy["hp"] > 0:
		_end_of_turn(enemy, events)
	if events.size() > eot_start:
		var eot_evs: Array[Dictionary] = []
		for i in range(eot_start, events.size()):
			eot_evs.append(events[i])
		beats.append({
			"beat_type": "eot",
			"events": eot_evs,
			"snap": _snapshot(),
		})
	if player["hp"] > 0 and enemy["hp"] > 0:
		_check_phase2(events, beats)

	turn += 1
	if enemy["hp"] <= 0 or player["hp"] <= 0:
		finished = true
		won = enemy["hp"] <= 0

	var summary := _build_summary(p_skill, e_move, events)
	return {"ok": true, "events": events, "beats": beats, "pre_snap": pre_snap, "summary": summary}


func _run_action_beat(actor: Dictionary, target: Dictionary, skill: Dictionary, events: Array[Dictionary], beats: Array[Dictionary]) -> void:
	var start_idx := events.size()
	_apply_action(actor, target, skill, events)
	var step_evs: Array[Dictionary] = []
	var hit_ev: Dictionary = {}
	for i in range(start_idx, events.size()):
		var ev: Dictionary = events[i]
		step_evs.append(ev)
		if ev["type"] == "hit":
			hit_ev = ev
	beats.append({
		"beat_type": "action",
		"side": actor["side"],
		"actor_name": actor["name"],
		"skill_id": str(skill.get("id", "")),
		"skill_name": str(skill["name"]),
		"element": str(skill.get("type", actor["type"])),
		"kind": str(skill.get("kind", "attack")),
		"heavy": bool(skill.get("heavy", false) or int(skill.get("cost", 0)) >= 3),
		"hit": hit_ev,
		"events": step_evs,
		"snap": _snapshot(),
	})


func _apply_action(actor: Dictionary, target: Dictionary, skill: Dictionary, events: Array[Dictionary]) -> void:
	var kind: String = skill.get("kind", "attack")
	var stype: String = skill.get("type", actor["type"])
	events.append({
		"type": "cast",
		"side": actor["side"],
		"name": skill["name"],
		"element": stype,
		"kind": kind,
	})

	# Cleanse debuffs
	var cl := int(skill.get("cleanse", 0))
	if cl > 0:
		var removed := _cleanse_debuffs(actor, cl)
		if removed > 0:
			events.append({"type": "popup", "side": actor["side"], "text": "净化", "color": "9effe8"})

	# Grant Shield
	var sh := int(skill.get("shield", 0))
	if sh > 0:
		actor["shield"] = mini(45, int(actor["shield"]) + sh)
		events.append({"type": "shield", "side": actor["side"], "amount": sh})
		# Bubble Whale passive: heal +6 whenever gaining shield
		if actor["passive_id"] == "deep_bubble":
			_heal(actor, 6, events, "浮泡 +6")

	if int(skill.get("thorns", 0)) > 0:
		actor["thorns"] = int(skill["thorns"])

	# Self buff status
	if skill.has("self_status"):
		var sname: String = skill["self_status"]
		actor["statuses"][sname] = maxi(int(actor["statuses"].get(sname, 0)), int(skill.get("self_turns", 2)))
		var meta: Dictionary = Data.STATUS_META[sname]
		events.append({"type": "popup", "side": actor["side"], "text": meta["label"], "color": meta["color"]})

	# Attack damage calculation
	if kind == "attack" and int(skill.get("power", 0)) > 0:
		var est := estimate_damage(actor, target, skill)
		var dmg: int = est["dmg"]
		var mult: float = est["mult"]

		# Burn detonation bonus
		if int(skill.get("detonate_burn", 0)) > 0 and target["statuses"].has("burn"):
			dmg += int(skill["detonate_burn"])
			target["statuses"].erase("burn")
			events.append({"type": "popup", "side": target["side"], "text": "引爆！", "color": "ff9a42"})

		var shield_mult := float(skill.get("shield_mult", 1.0))
		var broke_shield := false
		var remaining := dmg
		var absorbed := 0

		if int(target["shield"]) > 0:
			var vs_shield := roundi(float(remaining) * shield_mult)
			if vs_shield >= int(target["shield"]):
				absorbed = int(target["shield"])
				var leftover_ratio := float(vs_shield - absorbed) / maxf(1.0, float(vs_shield))
				remaining = roundi(float(remaining) * leftover_ratio)
				target["shield"] = 0
				broke_shield = true
			else:
				absorbed = vs_shield
				target["shield"] = int(target["shield"]) - vs_shield
				remaining = 0

		if remaining > 0:
			target["hp"] = maxi(0, int(target["hp"]) - remaining)

		events.append({
			"type": "hit",
			"side": target["side"],
			"element": stype,
			"hp_dmg": remaining,
			"shield_dmg": absorbed,
			"broke_shield": broke_shield,
			"mult": mult,
		})

		# Thorns reflection
		if int(target["thorns"]) > 0 and actor["hp"] > 0:
			var refl := int(target["thorns"])
			actor["hp"] = maxi(0, int(actor["hp"]) - refl)
			events.append({"type": "popup", "side": actor["side"], "text": "反伤 −%d" % refl, "color": "9effb8"})

	# Heal effect
	var heal_amt := int(skill.get("heal", 0))
	if heal_amt > 0 and actor["hp"] > 0:
		_heal(actor, heal_amt, events)

	# Target debuff status
	if skill.has("status") and target["hp"] > 0:
		var sname: String = skill["status"]
		target["statuses"][sname] = maxi(int(target["statuses"].get(sname, 0)), int(skill.get("status_turns", 2)))
		var meta: Dictionary = Data.STATUS_META[sname]
		events.append({"type": "popup", "side": target["side"], "text": meta["label"] + "!", "color": meta["color"]})


func _heal(unit: Dictionary, amount: int, events: Array[Dictionary], custom_label: String = "") -> void:
	var old_hp := int(unit["hp"])
	unit["hp"] = mini(int(unit["max_hp"]), old_hp + amount)
	var actual := int(unit["hp"]) - old_hp
	if actual > 0:
		events.append({
			"type": "popup",
			"side": unit["side"],
			"text": custom_label if custom_label != "" else ("+%d" % actual),
			"color": "8cffbf",
		})


func _check_phase2(events: Array[Dictionary], beats: Array[Dictionary] = []) -> void:
	var thresh := float(enemy.get("phase2_hp", 0.0))
	if thresh <= 0.0 or enemy.get("phase2_done", false) or int(enemy["hp"]) <= 0:
		return
	if float(enemy["hp"]) <= float(enemy["max_hp"]) * thresh:
		enemy["phase2_done"] = true
		_cleanse_debuffs(enemy, 4)
		enemy["shield"] = mini(45, int(enemy["shield"]) + 18)
		enemy["statuses"]["atk_up"] = 3
		var ev := {
			"type": "phase2",
			"side": "enemy",
			"name": enemy.get("phase2_name", "觉醒"),
		}
		events.append(ev)
		beats.append({
			"beat_type": "phase2",
			"side": "enemy",
			"name": ev["name"],
			"events": [ev],
			"snap": _snapshot(),
		})


func _end_of_turn(unit: Dictionary, events: Array[Dictionary]) -> void:
	# DoT ticks
	if unit["statuses"].has("burn"):
		unit["hp"] = maxi(0, int(unit["hp"]) - 7)
		events.append({"type": "popup", "side": unit["side"], "text": "灼烧 −7", "color": "ff8a54"})
	if unit["statuses"].has("bind") and int(unit["hp"]) > 0:
		unit["hp"] = maxi(0, int(unit["hp"]) - 7)
		events.append({"type": "popup", "side": unit["side"], "text": "缠绕 −7", "color": "75e898"})

	# Sprout passive: heal +4 when not burning
	if unit["passive_id"] == "photosynthesis" and int(unit["hp"]) > 0 and not unit["statuses"].has("burn"):
		_heal(unit, 4, events, "光合 +4")

	# Decrement status durations
	var expired: Array[String] = []
	for k in unit["statuses"].keys():
		unit["statuses"][k] = int(unit["statuses"][k]) - 1
		if int(unit["statuses"][k]) <= 0:
			expired.append(k)
	for k in expired:
		unit["statuses"].erase(k)


func _has_any_debuff(unit: Dictionary) -> bool:
	for k in unit["statuses"].keys():
		if Data.STATUS_META.has(k) and Data.STATUS_META[k]["debuff"]:
			return true
	return false


func _cleanse_debuffs(unit: Dictionary, max_count: int) -> int:
	var removed := 0
	var keys: Array = unit["statuses"].keys()
	for k in keys:
		if removed >= max_count:
			break
		if Data.STATUS_META.has(k) and Data.STATUS_META[k]["debuff"]:
			unit["statuses"].erase(k)
			removed += 1
	return removed


func _build_summary(p_skill: Dictionary, e_move: Dictionary, events: Array[Dictionary]) -> String:
	var p_hit := 0
	var e_hit := 0
	var eff := ""
	var phase2_txt := ""
	for ev in events:
		if ev["type"] == "hit":
			if ev["side"] == "enemy":
				p_hit += int(ev["hp_dmg"]) + int(ev["shield_dmg"])
				if float(ev["mult"]) > 1.05: eff = "（属性克制！）"
				elif float(ev["mult"]) < 0.95: eff = "（属性抵抗）"
			else:
				e_hit += int(ev["hp_dmg"])
		elif ev["type"] == "phase2":
			phase2_txt = " · 对手进入【%s】！" % ev["name"]
	if p_skill.get("kind") == "guard":
		return "%s展开护盾，受到 %d 点生命伤害%s" % [p_skill["name"], e_hit, phase2_txt]
	return "%s命中造成 %d 点%s，对手「%s」造成 %d 生命伤害%s" % [p_skill["name"], p_hit, eff, e_move["name"], e_hit, phase2_txt]
