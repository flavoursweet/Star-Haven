extends RefCounted

## Town NPC registry, visitor companions, and dual-currency economy (金币 & 星币).
## Old commission quests and old reward drops have been cleanly removed ahead of
## the upcoming everyday-life story and Gold Coin progression system.

const NPCS = [
	{"id": 0, "name": "小莹", "spot": "星灵研究所", "line": "刚把研究所这周的账目整理完，外头太阳晒得慌，你有空多带星灵逛逛再回来和我算算账吧。"},
	{"id": 1, "name": "小敏", "spot": "果香集市", "line": "刚挑好一筐新橘子摆上摊！等集市货架备齐了，以后你采到好果子、好材料都可以直接拿来找我变现。"},
	{"id": 2, "name": "小翔", "spot": "晨光钟楼", "line": "风车和钟楼的齿轮刚上完油，正清闲着呢。过阵子镇上有修补和跑腿的零活，我喊你一起搭手挣工钱！"},
	{"id": 3, "name": "小奇", "spot": "爪印诊所", "line": "小家伙们在花房里午睡呢，我顺手煮了点热果茶。以后攒够材料和金币，我教你一起做便宜又管饱的零嘴。"},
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
