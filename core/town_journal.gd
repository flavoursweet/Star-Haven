extends RefCounted

## Town NPC registry, visitor companions, and dual-currency economy (金币 & 星币).
## Old commission quests and old reward drops have been cleanly removed ahead of
## the upcoming everyday-life story and Gold Coin progression system.

const NPCS = [
	{"id": 0, "name": "小莹", "spot": "星灵研究所", "line": "想补学技能，还是把养不下的星灵送来做研究？先说好，交给我就领不回去了。"},
	{"id": 1, "name": "小敏", "spot": "果香集市", "line": "刚进的货，球、药水、经验果都有。稀有技能书每打赢一场换一本。"},
	{"id": 2, "name": "小翔", "spot": "晨光钟楼", "line": "我这儿有趟跑腿的活，送到地方就结钱。去不去？"},
	{"id": 3, "name": "小奇", "spot": "爪印诊所", "line": "伤得不轻啊。每少五点生命收一枚金币，钱不够我先帮你救个急。"},
]

# Exploration companions (separate IDs from the 4 battle starlings).
const VISITORS = [
	["蜜柑狐","白天 · 果香集市","循着柑橘香找红棚，爱跟铃羽雀分果子。",Vector3(4.6,0,11.5),2,"ffb066"],
	["绒光蝶","白天 · 花房小径","落在温室花径，和晒太阳的豆芽团跳舞。",Vector3(-15.7,0,1.7),3,"d8baff"],
	["荷露螈","夜晚 · 睡莲池","点亮风灯后，循着泡泡鲸的水泡来听合唱。",Vector3(-17.6,0,14.65),4,"75dacc"],
	["星灯狸","夜晚 · 晨光钟楼","敲响钟楼的夜曲，它会来找守钟的小翔。",Vector3(-5.5,0,-16.5),6,"8eb1f4"]
]

var gold:int = 0
var star_coins:int = 0
var seen = []
var pals = []
var companion = -1
var melody = false

func restore(cfg):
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
	cfg.set_value("economy", "gold", gold)
	cfg.set_value("economy", "star_coins", star_coins)
	for key in ["seen","pals","companion","melody"]:
		cfg.set_value("town",key,get(key))

func available(i,night):
	return night==(i>=2) and (i!=3 or melody)

func befriend(i):
	if i not in seen: seen.append(i)
	if i not in pals: pals.append(i)
	companion=i
	return true
