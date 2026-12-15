extends RefCounted
class_name BattleData

## Data-driven 4-stat combat definitions, elemental type chart, status metadata,
## 4-skill + 1-passive pet kits, and 3-tier wild opponent AI blueprints.

const MAX_ENERGY := 5

const TYPES := {
	"grass": {"label": "草", "color": "56c978", "fx": "!7dffc3"},
	"flower": {"label": "花", "color": "ff8eb3", "fx": "!ffadd0"},
	"water": {"label": "水", "color": "58c5f8", "fx": "!7de8ff"},
	"fire": {"label": "火", "color": "ff7d47", "fx": "!ff9c54"},
}

const STATUS_META := {
	"burn": {"label": "灼烧", "color": "ff7d47", "debuff": true},
	"bind": {"label": "缠绕", "color": "56c978", "debuff": true},
	"atk_up": {"label": "攻升", "color": "ffd459", "debuff": false},
	"def_up": {"label": "防升", "color": "72d8ff", "debuff": false},
	"atk_down": {"label": "攻降", "color": "d49eff", "debuff": true},
	"def_down": {"label": "破防", "color": "ff9b85", "debuff": true},
}

const PETS := [
	{
		"id": 0,
		"name": "豆芽团",
		"type": "grass",
		"color": "66cd8b",
		"hp": 82, "atk": 16, "def": 14, "spd": 14,
		"passive_id": "photosynthesis",
		"passive_name": "光合生机",
		"passive_desc": "回合末若未灼烧，自动回复 4 点生命",
		"skills": [
			{
				"id": "leaf_tap", "name": "飞叶轻击", "type": "grass", "kind": "attack",
				"cost": 0, "gain": 1, "power": 20, "priority": 0,
				"desc": "威力20 · +1星能",
			},
			{
				"id": "vine_guard", "name": "藤蔓守护", "type": "grass", "kind": "guard",
				"cost": 0, "gain": 2, "shield": 20, "thorns": 8, "priority": 1,
				"desc": "护盾20 · 反伤8 · +2星能",
			},
			{
				"id": "sprout_lash", "name": "萌芽连击", "type": "grass", "kind": "attack",
				"cost": 2, "gain": 0, "power": 24, "heal": 14, "priority": 0,
				"desc": "威力24 · 回复14 · 耗2能",
			},
			{
				"id": "bramble_crush", "name": "缠绕重压", "type": "grass", "kind": "attack",
				"cost": 3, "gain": 0, "power": 26, "shield_mult": 1.65, "status": "bind", "status_turns": 2, "priority": 0,
				"desc": "破盾1.65× · 缠绕2回合 · 耗3能",
			},
		],
	},
	{
		"id": 1,
		"name": "桃桃兔",
		"type": "flower",
		"color": "ff9c9b",
		"hp": 78, "atk": 17, "def": 13, "spd": 16,
		"passive_id": "nimble_step",
		"passive_name": "甜心轻步",
		"passive_desc": "速度高于对手时，攻击附加 +4 灵巧伤害",
		"skills": [
			{
				"id": "pom_hop", "name": "绒球连跳", "type": "flower", "kind": "attack",
				"cost": 0, "gain": 1, "power": 19, "priority": 0,
				"desc": "威力19 · +1星能",
			},
			{
				"id": "petal_aegis", "name": "花瓣圆盾", "type": "flower", "kind": "guard",
				"cost": 0, "gain": 2, "shield": 19, "cleanse": 1, "priority": 1,
				"desc": "护盾19 · 净化1负面 · +2星能",
			},
			{
				"id": "blossom_waltz", "name": "缤纷花舞", "type": "flower", "kind": "attack",
				"cost": 2, "gain": 0, "power": 22, "heal": 15, "status": "def_down", "status_turns": 2, "priority": 0,
				"desc": "威力22 · 回15 · 破防2回合",
			},
			{
				"id": "starlight_kick", "name": "魅影星踢", "type": "flower", "kind": "attack",
				"cost": 3, "gain": 0, "power": 30, "debuff_bonus": 1.35, "priority": 0,
				"desc": "威力30 · 对异常增伤35% · 耗3能",
			},
		],
	},
	{
		"id": 2,
		"name": "泡泡鲸",
		"type": "water",
		"color": "78d6fc",
		"hp": 96, "atk": 18, "def": 16, "spd": 12,
		"passive_id": "deep_bubble",
		"passive_name": "深海浮泡",
		"passive_desc": "每次获得护盾时，额外回复 6 点生命",
		"skills": [
			{
				"id": "aqua_pop", "name": "水弹冲击", "type": "water", "kind": "attack",
				"cost": 0, "gain": 1, "power": 19, "priority": 0,
				"desc": "威力19 · +1星能",
			},
			{
				"id": "bubble_wall", "name": "泡沫壁垒", "type": "water", "kind": "guard",
				"cost": 0, "gain": 2, "shield": 24, "self_status": "def_up", "self_turns": 2, "priority": 1,
				"desc": "护盾24 · 防升2回合 · +2星能",
			},
			{
				"id": "azure_surge", "name": "碧波浪涌", "type": "water", "kind": "attack",
				"cost": 2, "gain": 0, "power": 26, "cleanse": 1, "priority": 0,
				"desc": "威力26 · 净化自身 · 耗2能",
			},
			{
				"id": "abyss_tide", "name": "深渊潮汐", "type": "water", "kind": "attack",
				"cost": 3, "gain": 0, "power": 32, "status": "atk_down", "status_turns": 2, "priority": 0,
				"desc": "威力32 · 降攻2回合 · 耗3能",
			},
		],
	},
	{
		"id": 3,
		"name": "铃羽雀",
		"type": "fire",
		"color": "ffbe4c",
		"hp": 86, "atk": 21, "def": 12, "spd": 20,
		"passive_id": "ember_heart",
		"passive_name": "炽羽燃心",
		"passive_desc": "攻击灼烧目标时，最终伤害提升 25%",
		"skills": [
			{
				"id": "spark_peck", "name": "火花啄击", "type": "fire", "kind": "attack",
				"cost": 0, "gain": 1, "power": 18, "status": "burn", "status_turns": 1, "priority": 0,
				"desc": "威力18 · 灼烧1回合 · +1星能",
			},
			{
				"id": "flame_veil", "name": "焰幕振翅", "type": "fire", "kind": "guard",
				"cost": 0, "gain": 2, "shield": 18, "self_status": "atk_up", "self_turns": 2, "priority": 1,
				"desc": "护盾18 · 攻升2回合 · +2星能",
			},
			{
				"id": "blaze_dive", "name": "炽羽强袭", "type": "fire", "kind": "attack",
				"cost": 2, "gain": 0, "power": 27, "status": "burn", "status_turns": 2, "priority": 0,
				"desc": "威力27 · 灼烧2回合 · 耗2能",
			},
			{
				"id": "star_meteor", "name": "星焰陨落", "type": "fire", "kind": "attack",
				"cost": 3, "gain": 0, "power": 32, "detonate_burn": 12, "priority": 0,
				"desc": "威力32 · 引爆灼烧+12 · 耗3能",
			},
		],
	},
]

## Opponent encounter configs:
## 1 (桃桃兔): Friendly starter tutorial
## 2 (泡泡鲸): Tactical shield + sustain encounter
## 3 (铃羽雀): Hardcore speed/burn + Phase 2 Awakening encounter
const ENEMIES := {
	1: {
		"tier": "入门切磋",
		"hp": 62, "atk": 15, "def": 12, "spd": 13,
		"phase2_hp": 0.0,
		"pattern": [
			{"name": "绒球轻跳", "type": "flower", "kind": "attack", "power": 12, "heavy": false, "tip": "轻击试探"},
			{"name": "旋风重踢", "type": "flower", "kind": "attack", "power": 19, "heavy": true, "tip": "重击预警 · 建议守护"},
			{"name": "绒球轻跳", "type": "flower", "kind": "attack", "power": 12, "heavy": false, "tip": "轻击试探"},
			{"name": "花瓣旋舞", "type": "flower", "kind": "attack", "power": 15, "heal": 6, "heavy": false, "tip": "攻击并小幅回血"},
		],
	},
	2: {
		"tier": "策略进阶",
		"hp": 94, "atk": 18, "def": 16, "spd": 12,
		"phase2_hp": 0.0,
		"pattern": [
			{"name": "水弹冲击", "type": "water", "kind": "attack", "power": 16, "heavy": false, "tip": "水系稳健攻击"},
			{"name": "泡沫壁垒", "type": "water", "kind": "guard", "shield": 24, "heavy": false, "tip": "将展开护盾并触发回血"},
			{"name": "高压激流", "type": "water", "kind": "attack", "power": 26, "heavy": true, "tip": "强力重击 · 建议开启护盾"},
			{"name": "潮汐浸润", "type": "water", "kind": "attack", "power": 17, "status": "def_down", "status_turns": 2, "heavy": false, "tip": "附带 2 回合破防"},
		],
	},
	3: {
		"tier": "高难试炼",
		"hp": 118, "atk": 22, "def": 13, "spd": 20,
		"phase2_hp": 0.5,
		"phase2_name": "炽羽觉醒",
		"pattern": [
			{"name": "火花啄击", "type": "fire", "kind": "attack", "power": 16, "status": "burn", "status_turns": 2, "heavy": false, "tip": "高速附带灼烧"},
			{"name": "蓄焰展翅", "type": "fire", "kind": "charge", "self_status": "atk_up", "self_turns": 2, "shield": 12, "heavy": false, "tip": "蓄力提攻 · 下回合必杀！"},
			{"name": "烈焰俯冲", "type": "fire", "kind": "attack", "power": 33, "heavy": true, "tip": "极高爆发 · 务必守护！"},
			{"name": "星羽乱舞", "type": "fire", "kind": "attack", "power": 20, "status": "burn", "status_turns": 2, "heavy": false, "tip": "连续火羽并附加灼烧"},
		],
	},
}


static func get_pet(pet_id: int) -> Dictionary:
	return PETS[clampi(pet_id, 0, PETS.size() - 1)]


static func get_enemy_cfg(pet_id: int) -> Dictionary:
	return ENEMIES.get(pet_id, ENEMIES[1])


static func get_type_info(type_id: String) -> Dictionary:
	return TYPES.get(type_id, TYPES["flower"])


static func get_type_mult(atk_type: String, def_type: String) -> float:
	if atk_type == "grass" and def_type == "water": return 1.35
	if atk_type == "water" and def_type == "fire": return 1.35
	if atk_type == "fire" and def_type == "grass": return 1.35
	if atk_type == "grass" and def_type == "fire": return 0.75
	if atk_type == "water" and def_type == "grass": return 0.75
	if atk_type == "fire" and def_type == "water": return 0.75
	return 1.0
