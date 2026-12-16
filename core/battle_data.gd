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
const ROSTER_IDS := [0, 1, 2, 3, 8, 9, 10, 11, 12, 13]

const EXTRA_PETS := {
	8: {
		"id": 8,
		"name": "咚咚象",
		"type": "grass",
		"color": "78c492",
		"hp": 112, "atk": 18, "def": 20, "spd": 9,
		"passive_id": "deep_bubble",
		"passive_name": "森岩厚甲",
		"passive_desc": "每次展开护盾时，回复 6 点生命（占位特性）",
		"skills": [
			{"id": "leaf_tap", "name": "象鼻轻拍", "type": "grass", "kind": "attack", "cost": 0, "gain": 1, "power": 20, "priority": 0, "desc": "威力20 · +1星能"},
			{"id": "vine_guard", "name": "森岩壁垒", "type": "grass", "kind": "guard", "cost": 0, "gain": 2, "shield": 24, "thorns": 8, "priority": 1, "desc": "护盾24 · 反伤8 · +2星能"},
			{"id": "sprout_lash", "name": "踩踏震击", "type": "grass", "kind": "attack", "cost": 2, "gain": 0, "power": 26, "heal": 10, "priority": 0, "desc": "威力26 · 回复10 · 耗2能"},
			{"id": "bramble_crush", "name": "巨木冲撞", "type": "grass", "kind": "attack", "cost": 3, "gain": 0, "power": 32, "shield_mult": 1.65, "status": "bind", "status_turns": 2, "priority": 0, "desc": "破盾1.65× · 缠绕 · 耗3能"},
		],
	},
	9: {
		"id": 9,
		"name": "澜尾鱼",
		"type": "water",
		"color": "4ec4ef",
		"hp": 84, "atk": 19, "def": 13, "spd": 21,
		"passive_id": "nimble_step",
		"passive_name": "顺流游姿",
		"passive_desc": "速度高于对手时，攻击附加 +4 灵巧伤害",
		"skills": [
			{"id": "aqua_pop", "name": "水花甩尾", "type": "water", "kind": "attack", "cost": 0, "gain": 1, "power": 19, "priority": 0, "desc": "威力19 · +1星能"},
			{"id": "bubble_wall", "name": "碧波水幕", "type": "water", "kind": "guard", "cost": 0, "gain": 2, "shield": 19, "self_status": "def_up", "self_turns": 2, "priority": 1, "desc": "护盾19 · 防升2回合 · +2星能"},
			{"id": "azure_surge", "name": "双鳍旋流", "type": "water", "kind": "attack", "cost": 2, "gain": 0, "power": 25, "cleanse": 1, "priority": 0, "desc": "威力25 · 净化自身 · 耗2能"},
			{"id": "abyss_tide", "name": "千鲤跃龙", "type": "water", "kind": "attack", "cost": 3, "gain": 0, "power": 32, "status": "atk_down", "status_turns": 2, "priority": 0, "desc": "威力32 · 降攻2回合 · 耗3能"},
		],
	},
	10: {
		"id": 10,
		"name": "星斑鹿",
		"type": "flower",
		"color": "ffd26e",
		"hp": 92, "atk": 20, "def": 14, "spd": 17,
		"passive_id": "photosynthesis",
		"passive_name": "高瞻花影",
		"passive_desc": "回合末若未灼烧，自动回复 4 点生命",
		"skills": [
			{"id": "pom_hop", "name": "花冠轻顶", "type": "flower", "kind": "attack", "cost": 0, "gain": 1, "power": 20, "priority": 0, "desc": "威力20 · +1星能"},
			{"id": "petal_aegis", "name": "星斑芳障", "type": "flower", "kind": "guard", "cost": 0, "gain": 2, "shield": 20, "cleanse": 1, "priority": 1, "desc": "护盾20 · 净化 · +2星能"},
			{"id": "blossom_waltz", "name": "漫天落英", "type": "flower", "kind": "attack", "cost": 2, "gain": 0, "power": 24, "heal": 12, "status": "def_down", "status_turns": 2, "priority": 0, "desc": "威力24 · 回12 · 破防"},
			{"id": "starlight_kick", "name": "天际流星踏", "type": "flower", "kind": "attack", "cost": 3, "gain": 0, "power": 31, "debuff_bonus": 1.35, "priority": 0, "desc": "威力31 · 对异常增伤35%"},
		],
	},
	11: {
		"id": 11,
		"name": "炽岩龟",
		"type": "fire",
		"color": "ff7e33",
		"hp": 108, "atk": 17, "def": 22, "spd": 8,
		"passive_id": "ember_heart",
		"passive_name": "熔核甲壳",
		"passive_desc": "攻击灼烧目标时，最终伤害提升 25%",
		"skills": [
			{"id": "spark_peck", "name": "炙热头槌", "type": "fire", "kind": "attack", "cost": 0, "gain": 1, "power": 18, "status": "burn", "status_turns": 1, "priority": 0, "desc": "威力18 · 灼烧1回合 · +1能"},
			{"id": "flame_veil", "name": "熔岩壁甲", "type": "fire", "kind": "guard", "cost": 0, "gain": 2, "shield": 24, "thorns": 7, "priority": 1, "desc": "护盾24 · 反伤7 · +2星能"},
			{"id": "blaze_dive", "name": "火山喷发", "type": "fire", "kind": "attack", "cost": 2, "gain": 0, "power": 25, "status": "burn", "status_turns": 2, "priority": 0, "desc": "威力25 · 灼烧2回合 · 耗2能"},
			{"id": "star_meteor", "name": "地心炎爆", "type": "fire", "kind": "attack", "cost": 3, "gain": 0, "power": 30, "detonate_burn": 12, "priority": 0, "desc": "威力30 · 引爆灼烧+12 · 耗3能"},
		],
	},
	12: {
		"id": 12,
		"name": "琉璃狐",
		"type": "flower",
		"color": "d8c2ff",
		"hp": 80, "atk": 22, "def": 12, "spd": 21,
		"passive_id": "nimble_step",
		"passive_name": "星尾幻影",
		"passive_desc": "速度高于对手时，攻击附加 +4 灵巧伤害",
		"skills": [
			{"id": "pom_hop", "name": "狐火戏法", "type": "flower", "kind": "attack", "cost": 0, "gain": 1, "power": 19, "priority": 0, "desc": "威力19 · +1星能"},
			{"id": "petal_aegis", "name": "花月轻纱", "type": "flower", "kind": "guard", "cost": 0, "gain": 2, "shield": 18, "self_status": "atk_up", "self_turns": 2, "priority": 1, "desc": "护盾18 · 攻升2回合 · +2能"},
			{"id": "blossom_waltz", "name": "双尾连斩", "type": "flower", "kind": "attack", "cost": 2, "gain": 0, "power": 25, "status": "def_down", "status_turns": 2, "priority": 0, "desc": "威力25 · 破防2回合 · 耗2能"},
			{"id": "starlight_kick", "name": "琉璃幻星闪", "type": "flower", "kind": "attack", "cost": 3, "gain": 0, "power": 32, "debuff_bonus": 1.35, "priority": 0, "desc": "威力32 · 对异常增伤35%"},
		],
	},
	13: {
		"id": 13,
		"name": "铃伞水母",
		"type": "water",
		"color": "74dcff",
		"hp": 98, "atk": 17, "def": 16, "spd": 15,
		"passive_id": "photosynthesis",
		"passive_name": "潮汐微光",
		"passive_desc": "回合末若未灼烧，自动回复 4 点生命",
		"skills": [
			{"id": "aqua_pop", "name": "水母轻触", "type": "water", "kind": "attack", "cost": 0, "gain": 1, "power": 19, "priority": 0, "desc": "威力19 · +1星能"},
			{"id": "bubble_wall", "name": "星伞光罩", "type": "water", "kind": "guard", "cost": 0, "gain": 2, "shield": 22, "cleanse": 1, "priority": 1, "desc": "护盾22 · 净化自身 · +2星能"},
			{"id": "azure_surge", "name": "海流缠绕", "type": "water", "kind": "attack", "cost": 2, "gain": 0, "power": 24, "status": "bind", "status_turns": 2, "priority": 0, "desc": "威力24 · 缠绕2回合 · 耗2能"},
			{"id": "abyss_tide", "name": "深海极光幕", "type": "water", "kind": "attack", "cost": 3, "gain": 0, "power": 30, "heal": 12, "status": "atk_down", "status_turns": 2, "priority": 0, "desc": "威力30 · 回12 · 降攻2回合"},
		],
	},
}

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
	8: {
		"tier": "群岛预览 · 重装",
		"hp": 106, "atk": 18, "def": 18, "spd": 9,
		"phase2_hp": 0.0,
		"pattern": [
			{"name": "象鼻轻拍", "type": "grass", "kind": "attack", "power": 16, "heavy": false, "tip": "草系试探"},
			{"name": "森岩壁垒", "type": "grass", "kind": "guard", "shield": 22, "heavy": false, "tip": "厚甲防御并触发护盾回血"},
			{"name": "巨木冲撞", "type": "grass", "kind": "attack", "power": 26, "heavy": true, "tip": "重量级冲撞预警"},
		],
	},
	9: {
		"tier": "群岛预览 · 水灵",
		"hp": 84, "atk": 18, "def": 13, "spd": 20,
		"phase2_hp": 0.0,
		"pattern": [
			{"name": "水花甩尾", "type": "water", "kind": "attack", "power": 15, "heavy": false, "tip": "高速甩尾"},
			{"name": "碧波水幕", "type": "water", "kind": "guard", "shield": 18, "heavy": false, "tip": "展开水幕护盾"},
			{"name": "千鲤跃龙", "type": "water", "kind": "attack", "power": 25, "heavy": true, "tip": "激流强袭预警"},
		],
	},
	10: {
		"tier": "群岛预览 · 长颈",
		"hp": 90, "atk": 19, "def": 14, "spd": 17,
		"phase2_hp": 0.0,
		"pattern": [
			{"name": "花冠轻顶", "type": "flower", "kind": "attack", "power": 16, "heavy": false, "tip": "轻快花系攻击"},
			{"name": "漫天落英", "type": "flower", "kind": "attack", "power": 19, "heal": 8, "heavy": false, "tip": "攻击并回复生命"},
			{"name": "天际流星踏", "type": "flower", "kind": "attack", "power": 26, "heavy": true, "tip": "高跃重踏预警"},
		],
	},
	11: {
		"tier": "群岛预览 · 熔甲",
		"hp": 102, "atk": 17, "def": 20, "spd": 8,
		"phase2_hp": 0.0,
		"pattern": [
			{"name": "炙热头槌", "type": "fire", "kind": "attack", "power": 16, "status": "burn", "status_turns": 1, "heavy": false, "tip": "附带短时灼烧"},
			{"name": "熔岩壁甲", "type": "fire", "kind": "guard", "shield": 22, "heavy": false, "tip": "展开硬甲护盾"},
			{"name": "地心炎爆", "type": "fire", "kind": "attack", "power": 27, "heavy": true, "tip": "重击爆发预警"},
		],
	},
	12: {
		"tier": "群岛预览 · 双尾",
		"hp": 80, "atk": 20, "def": 12, "spd": 21,
		"phase2_hp": 0.0,
		"pattern": [
			{"name": "狐火戏法", "type": "flower", "kind": "attack", "power": 15, "heavy": false, "tip": "灵巧试探"},
			{"name": "双尾连斩", "type": "flower", "kind": "attack", "power": 21, "status": "def_down", "status_turns": 2, "heavy": false, "tip": "破防 2 回合"},
			{"name": "琉璃幻星闪", "type": "flower", "kind": "attack", "power": 27, "heavy": true, "tip": "星光爆发预警"},
		],
	},
	13: {
		"tier": "群岛预览 · 浮游",
		"hp": 94, "atk": 17, "def": 16, "spd": 15,
		"phase2_hp": 0.0,
		"pattern": [
			{"name": "水母轻触", "type": "water", "kind": "attack", "power": 15, "heavy": false, "tip": "水系试探"},
			{"name": "星伞光罩", "type": "water", "kind": "guard", "shield": 20, "heavy": false, "tip": "水伞护盾守护"},
			{"name": "深海极光幕", "type": "water", "kind": "attack", "power": 25, "heavy": true, "tip": "高能极光冲击"},
		],
	},
}


static func get_pet(pet_id: int) -> Dictionary:
	if EXTRA_PETS.has(pet_id):
		return EXTRA_PETS[pet_id]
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
