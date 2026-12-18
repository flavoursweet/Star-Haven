extends RefCounted

## Town NPC registry, visitor companions, and dual-currency economy (金币 & 星币).
## Old commission quests and old reward drops have been cleanly removed ahead of
## the upcoming everyday-life story and Gold Coin progression system.

const NPCS = [
	{"id": 0, "name": "小莹", "spot": "星灵研究所", "line": "白天上班，晚上送货……彩票能不能给我中个大奖。"},
	{"id": 1, "name": "小敏", "spot": "果香集市", "line": "美女买点啥？有经验果有药水，今天特价哦。"},
	{"id": 2, "name": "小翔", "spot": "晨光钟楼", "line": "你去过果香集市没？小敏那儿最近进了不少新东西。"},
	{"id": 3, "name": "小奇", "spot": "南门边", "line": "有空多去抓几只星灵，小莹最近老跟我抱怨没货。"},
	{"id": 4, "name": "药店老板", "spot": "爪印诊所", "line": "星灵受伤了可以来这里治疗哦，5金币一次。"},
	{"id": 5, "name": "彩票店老板", "spot": "明天就发财", "line": "五金币一张。饭钱揣稳了，别把明早买早点的钱也掏空。"},
]

# Exploration companions (separate IDs from the 4 battle starlings).
const VISITORS = [
	["蜜柑狐","白天 · 果香集市","循着柑橘香找红棚，爱跟铃羽雀分果子。",Vector3(4.6,0,11.5),2,"ffb066"],
	["绒光蝶","白天 · 花房小径","落在温室花径，和晒太阳的豆芽团跳舞。",Vector3(-15.7,0,1.7),3,"d8baff"],
	["荷露螈","夜晚 · 睡莲池","点亮风灯后，循着泡泡鲸的水泡来听合唱。",Vector3(-17.6,0,14.65),4,"75dacc"],
	["星灯狸","夜晚 · 晨光钟楼","点亮风灯后，夜晚它会溜达到晨光钟楼附近。",Vector3(-5.5,0,-16.5),6,"8eb1f4"]
]

var winter=preload("res://core/winter.gd").new()
var gold:int = 0
const ALBUM_PRIZE={"star":3,"gold":600}
var album_paid=false
var collector_intro=false
var dice_won=false
var gate_pass=false
var star_coins:int = 0
var seen = []
var pals = []
var companion = -1
var melody = false

func restore(cfg):
	dice_won=cfg.get_value("town","dice_won",false)==true
	album_paid=cfg.get_value("town","album_paid",false)==true
	collector_intro=cfg.get_value("town","collector_intro",album_paid)==true
	gate_pass=cfg.get_value("town","gate_pass",false)==true
	winter.restore(cfg.get_value("town","winter",{}))
	gold = maxi(0, int(cfg.get_value("economy", "gold", 0)))
	star_coins = maxi(0, int(cfg.get_value("economy", "star_coins", 0)))
	for key in ["seen","pals"]:
		var ids=cfg.get_value("town",key,[])
		var result=[]
		if ids is Array:
			for i in ids:
				if i is int and i>=0 and i<VISITORS.size() and i not in result: result.append(i)
		set(key,result)
	var active=cfg.get_value("town","companion",-1)
	companion=active if active in pals else -1
	melody=cfg.get_value("town","melody",false)==true

func store_in(cfg):
	cfg.set_value("town","dice_won",dice_won)
	cfg.set_value("town","album_paid",album_paid)
	cfg.set_value("town","collector_intro",collector_intro)
	cfg.set_value("town","gate_pass",gate_pass)
	cfg.set_value("town","winter",winter.snapshot())
	cfg.set_value("economy", "gold", gold)
	cfg.set_value("economy", "star_coins", star_coins)
	for key in ["seen","pals","companion","melody"]:
		cfg.set_value("town",key,get(key))

func available(i,night):
	return night==(i>=2)

func befriend(i):
	if i not in seen: seen.append(i)
	if i not in pals: pals.append(i)
	companion=i
	return true
