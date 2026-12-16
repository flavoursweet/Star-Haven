extends RefCounted
class_name WorldLayout

## Single source of truth for the Starling Isles (星灵群岛) 1200m x 1200m open-world map.
## Used by both the interactive 2D World Map UI (Phase 1A) and the chunked 3D terrain
## generator + region atmosphere system (Phase 1B onward).

const WORLD_SPAN := 1200.0
const HALF_SPAN := 600.0
const CONTINENT_SPAN := 1000.0

## All 12 ecological regions (X: West -> East, Y in Vector2 = Z in 3D: North -> South).
const REGIONS := [
	{
		"id": "starlight_castle",
		"name": "星辉城堡",
		"phase": "Phase 2 标杆区",
		"center": Vector2(0.0, -35.0),
		"radius": 115.0,
		"base_elevation": 56.0,
		"peak_elevation": 128.0,
		"danger": 1,
		"level_range": "安全核心",
		"color": Color("8e82e8"),
		"accent": Color("ffd86b"),
		"landmark": "白色石砖城堡、蓝紫尖顶、钟楼、护城河与吊桥、喷泉广场、魔法水晶",
		"future_dungeons": "独立箱庭预留：魔法学院、皇家图书馆、宠物研究所、空中花园、观星台、地下水道与封印遗迹",
		"atmosphere": "明朗童话金蓝光影，全域高地视觉锚点",
		"is_sky": false,
	},
	{
		"id": "stardew_town",
		"name": "星露小镇",
		"phase": "Phase 2 标杆区",
		"center": Vector2(0.0, 145.0),
		"radius": 105.0,
		"base_elevation": 22.0,
		"peak_elevation": 36.0,
		"danger": 1,
		"level_range": "安全起步区",
		"color": Color("f0b46a"),
		"accent": Color("fff2c6"),
		"landmark": "皇家大道入口、集市广场、宠物商店、温馨木屋街区、NPC与公告栏",
		"future_dungeons": "室内商店、星灵疗养屋、玩家家园入口预留",
		"atmosphere": "温暖治愈阳光与傍晚暖黄灯火，北望城堡剪影",
		"is_sky": false,
	},
	{
		"id": "windbell_plains",
		"name": "风铃小镇",
		"phase": "Phase 2 标杆区",
		"center": Vector2(-145.0, 255.0),
		"radius": 148.0,
		"base_elevation": 14.0,
		"peak_elevation": 28.0,
		"danger": 1,
		"level_range": "Lv.1–16",
		"color": Color("7cc95c"),
		"accent": Color("ffe27a"),
		"landmark": "金铃广场、星灵研究所、爪印诊所、晨光钟楼和风车坡",
		"future_dungeons": "风车谷地窖、隐秘风铃花径",
		"atmosphere": "微风吹拂的青翠草浪、蒲公英与金色风铃",
		"is_sky": false,
	},
	{
		"id": "glimmerwood_forest",
		"name": "幽光森林",
		"phase": "Phase 3 西线",
		"center": Vector2(-315.0, 60.0),
		"radius": 148.0,
		"base_elevation": 24.0,
		"peak_elevation": 52.0,
		"danger": 2,
		"level_range": "Lv.8–16",
		"color": Color("2f8f72"),
		"accent": Color("8cf7d0"),
		"landmark": "参天古树群、树屋栈道、荧光蘑菇径、林间迷雾与隐藏洞穴",
		"future_dungeons": "树心洞窟、迷雾幻境箱庭",
		"atmosphere": "翠绿丁达尔柔光、荧光孢子与柔和林雾",
		"is_sky": false,
	},
	{
		"id": "mirror_moon_lake",
		"name": "镜月湖泊",
		"phase": "Phase 3 西线",
		"center": Vector2(-270.0, -150.0),
		"radius": 145.0,
		"base_elevation": 10.0,
		"peak_elevation": 32.0,
		"danger": 2,
		"level_range": "Lv.12–20",
		"color": Color("46b7d9"),
		"accent": Color("c7f5ff"),
		"landmark": "湖心月岛、临水木屋、木质码头、芦苇湿地与水下遗迹入口",
		"future_dungeons": "沉没镜月神殿（水下遗迹副本）",
		"atmosphere": "澄澈湖面倒映天光，夜晚呈现星月水波",
		"is_sky": false,
	},
	{
		"id": "sakurafall_valley",
		"name": "樱落山谷",
		"phase": "Phase 3 东/南线",
		"center": Vector2(235.0, 85.0),
		"radius": 142.0,
		"base_elevation": 20.0,
		"peak_elevation": 48.0,
		"danger": 2,
		"level_range": "Lv.10–18",
		"color": Color("f39ab5"),
		"accent": Color("ffe3ed"),
		"landmark": "樱花坡道、幽静竹林、露天温泉、曲折石桥与多层樱溪瀑布",
		"future_dungeons": "温泉秘洞、竹海茶亭试炼",
		"atmosphere": "飘落樱瓣、柔和温泉雾气与暖粉晨昏光",
		"is_sky": false,
	},
	{
		"id": "coral_coast",
		"name": "珊瑚海岸",
		"phase": "Phase 3 东/南线",
		"center": Vector2(180.0, 335.0),
		"radius": 162.0,
		"base_elevation": 3.0,
		"peak_elevation": 26.0,
		"danger": 2,
		"level_range": "Lv.12–22",
		"color": Color("f4d482"),
		"accent": Color("54e2d3"),
		"landmark": "月牙白沙滩、悬崖灯塔、童话沉船湾、浅海珊瑚礁与三座离岸小岛",
		"future_dungeons": "潮汐海蚀洞、沉船宝库",
		"atmosphere": "碧海蓝天、海风浪花与温暖度假气息",
		"is_sky": false,
	},
	{
		"id": "starry_ruins",
		"name": "星空遗迹",
		"phase": "Phase 4 终局线",
		"center": Vector2(410.0, -50.0),
		"radius": 122.0,
		"base_elevation": 34.0,
		"peak_elevation": 74.0,
		"danger": 3,
		"level_range": "Lv.20–30",
		"color": Color("6578d4"),
		"accent": Color("a4e8ff"),
		"landmark": "古代星轨石环、浮空符文柱、魔法机关阵、古文明传送门",
		"future_dungeons": "星穹圣殿解谜箱庭、通往浮空神域的古代传送阵",
		"atmosphere": "神秘紫蓝星辉微粒与古老巨石建筑群",
		"is_sky": false,
	},
	{
		"id": "everfrost_peaks",
		"name": "永霜雪山",
		"phase": "Phase 4 北境高危",
		"center": Vector2(-250.0, -365.0),
		"radius": 160.0,
		"base_elevation": 92.0,
		"peak_elevation": 144.0,
		"danger": 4,
		"level_range": "Lv.28–38",
		"color": Color("b9e2f7"),
		"accent": Color("ffffff"),
		"landmark": "雪松林、蓝冰川、冻瀑隘口、暴风雪高地与幽蓝冰洞",
		"future_dungeons": "寒晶冰窟、冰冠祭坛",
		"atmosphere": "清冽雪雾与动态暴风雪天气（寒冷环境限制）",
		"is_sky": false,
	},
	{
		"id": "blazing_caldera",
		"name": "赤焰火山",
		"phase": "Phase 4 北境高危",
		"center": Vector2(290.0, -345.0),
		"radius": 152.0,
		"base_elevation": 84.0,
		"peak_elevation": 136.0,
		"danger": 4,
		"level_range": "Lv.30–42",
		"color": Color("d96543"),
		"accent": Color("ffb547"),
		"landmark": "火山口湖、熔岩瀑布、黑曜石矿洞、玄武岩裂谷桥",
		"future_dungeons": "炽心矿坑、熔核深渊",
		"atmosphere": "漂浮余烬与暖橙火山光晕（高温环境限制）",
		"is_sky": false,
	},
	{
		"id": "dragonspine_mountains",
		"name": "巨龙山脉",
		"phase": "Phase 4 北境高危",
		"center": Vector2(20.0, -415.0),
		"radius": 152.0,
		"base_elevation": 112.0,
		"peak_elevation": 168.0,
		"danger": 5,
		"level_range": "Lv.40–55",
		"color": Color("7d6e8f"),
		"accent": Color("f5c06b"),
		"landmark": "巨龙脊山壁、断崖索桥、古代龙巢、云端观龙台与强敌领地",
		"future_dungeons": "龙脊秘巢、古代龙王试炼场",
		"atmosphere": "雄伟云海山巅，隔绝南北气候且构成城堡北方天际线",
		"is_sky": false,
	},
	{
		"id": "aetherial_sky_sanctuary",
		"name": "浮空神域",
		"phase": "Phase 4 空域终局",
		"center": Vector2(0.0, -230.0),
		"radius": 136.0,
		"base_elevation": 215.0,
		"peak_elevation": 275.0,
		"danger": 5,
		"level_range": "Lv.50+ 终极试炼",
		"color": Color("e9d9ff"),
		"accent": Color("ffe78c"),
		"landmark": "高空浮岛群、云瀑、白金神殿、星环赛道与传说星灵圣坛",
		"future_dungeons": "终极试炼圣殿（后期自由飞行或星空遗迹传送门抵达）",
		"atmosphere": "海拔 +215m 云端圣域，前期地面仰望可见微光剪影",
		"is_sky": true,
	},
]

## Main continent coastline polygon (clockwise, in world X/Z meters).
const CONTINENT_OUTLINE := [
	Vector2(-385.0, -430.0),
	Vector2(-150.0, -495.0),
	Vector2(140.0, -505.0),
	Vector2(385.0, -425.0),
	Vector2(475.0, -255.0),
	Vector2(515.0, -55.0),
	Vector2(455.0, 125.0),
	Vector2(375.0, 275.0),
	Vector2(245.0, 415.0),
	Vector2(80.0, 385.0),
	Vector2(-40.0, 425.0),
	Vector2(-245.0, 405.0),
	Vector2(-375.0, 275.0),
	Vector2(-465.0, 105.0),
	Vector2(-445.0, -145.0),
]

## Nearshore islands in Coral Coast & West Sea for exploration & later sailing/flight.
const OFFSHORE_ISLETS := [
	{"name": "灯塔礁岛", "center": Vector2(365.0, 395.0), "radius": 44.0, "color": Color("f1d58c")},
	{"name": "珊瑚双子岛", "center": Vector2(180.0, 478.0), "radius": 38.0, "color": Color("f1d58c")},
	{"name": "沉船浅滩", "center": Vector2(65.0, 458.0), "radius": 30.0, "color": Color("e6c87e")},
	{"name": "星雾小屿", "center": Vector2(-468.0, 290.0), "radius": 34.0, "color": Color("7cc95c")},
]

## Rivers & hydrological lines (polylines in world meters).
const RIVERS := [
	{
		"name": "风铃溪",
		"width": 10.0,
		"color": Color("47c8e0"),
		"points": [
			Vector2(-225.0, -55.0),
			Vector2(-180.0, 85.0),
			Vector2(-155.0, 210.0),
			Vector2(-220.0, 340.0),
			Vector2(-265.0, 430.0),
		],
	},
	{
		"name": "樱落川",
		"width": 11.0,
		"color": Color("54d4e6"),
		"points": [
			Vector2(95.0, -245.0),
			Vector2(175.0, -85.0),
			Vector2(235.0, 60.0),
			Vector2(205.0, 210.0),
			Vector2(185.0, 335.0),
		],
	},
	{
		"name": "镜月入海河",
		"width": 12.0,
		"color": Color("48bddb"),
		"points": [
			Vector2(-290.0, -210.0),
			Vector2(-385.0, -205.0),
			Vector2(-485.0, -175.0),
		],
	},
	{
		"name": "熔岩河",
		"width": 9.0,
		"color": Color("ff7833"),
		"points": [
			Vector2(290.0, -345.0),
			Vector2(360.0, -285.0),
			Vector2(445.0, -235.0),
		],
	},
]

## Main roads & scenic trails (width >= 6.0m on main roads to accommodate mounts & co-riding).
const ROADS := [
	{"name": "皇家大道", "width": 6.5, "main": true, "points": [Vector2(0.0, -10.0), Vector2(0.0, 75.0), Vector2(0.0, 145.0)]},
	{"name": "风铃牧场路", "width": 6.0, "main": true, "points": [Vector2(0.0, 145.0), Vector2(-78.0, 198.0), Vector2(-145.0, 255.0)]},
	{"name": "幽光林道", "width": 5.5, "main": true, "points": [Vector2(-145.0, 255.0), Vector2(-245.0, 168.0), Vector2(-315.0, 60.0)]},
	{"name": "林湖步道", "width": 5.0, "main": true, "points": [Vector2(-315.0, 60.0), Vector2(-298.0, -45.0), Vector2(-270.0, -150.0)]},
	{"name": "城堡西环道", "width": 5.5, "main": true, "points": [Vector2(-270.0, -150.0), Vector2(-145.0, -95.0), Vector2(-65.0, -35.0)]},
	{"name": "樱谷大道", "width": 6.0, "main": true, "points": [Vector2(0.0, 145.0), Vector2(125.0, 122.0), Vector2(235.0, 85.0)]},
	{"name": "海岸椰林道", "width": 6.0, "main": true, "points": [Vector2(0.0, 145.0), Vector2(88.0, 248.0), Vector2(180.0, 335.0)]},
	{"name": "樱海连道", "width": 5.0, "main": false, "points": [Vector2(235.0, 85.0), Vector2(252.0, 215.0), Vector2(180.0, 335.0)]},
	{"name": "星轨古道", "width": 5.0, "main": true, "points": [Vector2(235.0, 85.0), Vector2(330.0, 20.0), Vector2(410.0, -50.0)]},
	{"name": "冻瀑险道", "width": 4.2, "main": false, "points": [Vector2(-270.0, -150.0), Vector2(-262.0, -262.0), Vector2(-250.0, -365.0)]},
	{"name": "龙脊天险路", "width": 4.2, "main": false, "points": [Vector2(-250.0, -365.0), Vector2(-115.0, -405.0), Vector2(20.0, -415.0), Vector2(162.0, -388.0), Vector2(290.0, -345.0)]},
	{"name": "熔岩矿道", "width": 4.5, "main": false, "points": [Vector2(410.0, -50.0), Vector2(365.0, -198.0), Vector2(290.0, -345.0)]},
	{"name": "城堡北岭径", "width": 4.8, "main": false, "points": [Vector2(0.0, -110.0), Vector2(12.0, -255.0), Vector2(20.0, -415.0)]},
]

## Key bridges over moats, rivers, and canyons.
const BRIDGES := [
	{"name": "星辉吊桥", "pos": Vector2(0.0, 28.0), "angle": 0.0},
	{"name": "风铃石桥", "pos": Vector2(-162.0, 178.0), "angle": 0.42},
	{"name": "樱溪拱桥", "pos": Vector2(222.0, 108.0), "angle": -0.25},
	{"name": "镜月木桥", "pos": Vector2(-285.0, -88.0), "angle": 0.15},
	{"name": "珊瑚栈桥", "pos": Vector2(272.0, 365.0), "angle": 0.35},
	{"name": "龙脊索桥", "pos": Vector2(-115.0, -405.0), "angle": -0.18},
	{"name": "熔岩黑曜桥", "pos": Vector2(362.0, -245.0), "angle": 0.6},
]


static func get_region(region_id: String) -> Dictionary:
	for r in REGIONS:
		if r["id"] == region_id:
			return r
	return REGIONS[0]


static func get_region_at_xz(pos_xz: Vector2) -> Dictionary:
	var best: Dictionary = REGIONS[2]
	var best_score := INF
	for r in REGIONS:
		if r["is_sky"]:
			continue
		var d: float = pos_xz.distance_to(r["center"]) / float(r["radius"])
		if d < best_score:
			best_score = d
			best = r
	return best
