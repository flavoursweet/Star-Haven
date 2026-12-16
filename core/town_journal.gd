extends RefCounted

## Town NPC registry, visitor companions, and dual-currency economy (金币 & 星币).
## Old commission quests and old reward drops have been cleanly removed ahead of
## the upcoming everyday-life story and Gold Coin progression system.

const NPCS = [
	{"id": 0, "name": "小莹", "spot": "星灵研究所", "line": "白天登记星灵，晚上帮人送货。等我中了头奖，先把闹钟给砸了！"},
	{"id": 1, "name": "小敏", "spot": "果香集市", "line": "买啥？经验果、药水都有。熟人也得付钱，咱俩可太熟了。"},
	{"id": 2, "name": "小翔", "spot": "晨光钟楼", "line": "这趟活我特意给你留的……咳，别人都嫌远。送到就给你三十五金币。"},
	{"id": 3, "name": "小奇", "spot": "南门边", "line": "听说王城招人，包吃包住。我连碗都买好了，才想起来没问人家招不招我。"},
	{"id": 4, "name": "药店老板", "spot": "爪印诊所", "line": "打完一场，大伙儿都会恢复。药水留在交手的时候用，一场最多三瓶。"},
	{"id": 5, "name": "彩票店老板", "spot": "明天就发财", "line": "五金币一张，先看奖表。饭钱揣好，别把明早的包子钱也搭进来。"},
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
