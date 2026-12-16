extends RefCounted
class_name BattleData

const MAX_ENERGY := 5

const TYPES := {
	"grass": {"label": "草", "color": "56c978", "fx": "!7dffc3"},
	"flower": {"label": "花", "color": "ff8eb3", "fx": "!ffadd0"},
	"water": {"label": "水", "color": "58c5f8", "fx": "!7de8ff"},
	"fire": {"label": "火", "color": "ff7d47", "fx": "!ff9c54"},
	"light": {"label": "光", "color": "ffd863", "fx": "!fff19c"},
	"blade": {"label": "剑", "color": "72c8ff", "fx": "!b8f0ff"},
}

const STATUS_META := {
	"burn": {"label": "灼烧", "color": "ff7d47", "debuff": true},
	"bind": {"label": "缠绕", "color": "56c978", "debuff": true},
	"atk_up": {"label": "攻升", "color": "ffd459", "debuff": false},
	"def_up": {"label": "防升", "color": "72d8ff", "debuff": false},
	"atk_down": {"label": "攻降", "color": "d49eff", "debuff": true},
	"def_down": {"label": "破防", "color": "ff9b85", "debuff": true},
}

const ROSTER_IDS=[0,1,2,3,8,9,10,11,12,13,15]
const LEVELS={0:1,1:1,2:3,3:5,8:7,9:6,10:8,11:11,12:13,13:15,15:10}
const QUALITY=["垃圾","普通","金色"]
const RARITY=["普通","优秀","稀有","史诗","传说"]
const NODES=[2,5,8,11,14]
# Species, affinity (visual only), HP/ATK/DEF growth, speed, passive, description, school
const SPEC={
	0:["王奇奇","light",1.04,1.06,.96,11,"星辉护心","受伤后每轮回复 5% 生命",0],
	1:["桃桃兔","flower",.84,.96,.86,13,"轻盈","闪避率增加 5%",1],
	2:["泡泡鲸","water",1.14,.96,1.,7,"浪花","开场获得 12% 生命护盾",2],
	3:["铃羽雀","fire",.91,1.13,.88,12,"火羽","暴击率增加 8%",3],
	8:["咚咚象","grass",1.21,.96,1.16,5,"厚甲","生命不足一半时减伤 20%",0],
	9:["澜尾鱼","water",.94,1.05,.94,15,"顺流","开场额外获得 1 星能",2],
	10:["星斑鹿","flower",1.08,1.,1.,10,"花影","防守额外回复 8% 生命",1],
	11:["炽岩龟","fire",1.12,.97,1.23,4,"熔壳","受伤反弹 15% 伤害",3],
	12:["琉璃狐","flower",.91,1.15,.9,14,"星尾","暴击伤害提高至 190%",1],
	13:["铃伞水母","water",1.08,1.04,1.05,8,"潮汐","命中时回复伤害的 15%",2],
	15:["剑羽狼","blade",1.02,1.16,.96,15,"剑心澄明","暴击率增加 10%，剑羽凌厉",1]
}
# Display name, rarity, energy cost (negative = gain), power, effect, text, visual
const MOVES={
	"hit":["普攻",-1,-1,100,"","威力 100","pom_hop"],
	"guard":["防守",-1,-1,0,"guard","本轮减伤 40%","guard"],
	"bud":["星喵光弹",2,1,150,"drain","威力 150 · 吸血","starlight_meow"],
	"aim":["瞄准",0,0,95,"sure","威力 95 · 必中","spark_peck"],
	"focus":["凝神",0,-2,0,"focus","积攒星能","charge"],
	"rush":["冲锋",0,1,135,"","威力 135","starlight_kick"],
	"crack":["碎甲",1,1,105,"break","威力 105 · 破防","bramble_crush"],
	"shell":["水幕",1,1,0,"shield","护盾 28%","guard"],
	"roots":["汲取",1,1,110,"drain","威力 110 · 吸血","sprout_lash"],
	"fast":["抢先一步",1,1,120,"fast","威力 120 · 先手","pom_hop"],
	"fire":["焦痕",2,2,130,"burn","威力 130 · 灼烧","spark_peck"],
	"bloom":["春回",2,2,0,"heal","净化并回血 32%","guard"],
	"surge":["逆流",2,2,155,"steal","威力 155 · 削能","aqua_pop"],
	"cut":["追月",2,2,160,"sure","威力 160 · 必中","starlight_kick"],
	"wave":["深海回响",3,3,200,"drain","威力 200 · 吸血","abyss_tide"],
	"thorn":["荆棘突围",3,3,195,"break","威力 195 · 破防","bramble_crush"],
	"meteor":["星焰陨落",4,5,280,"burn","威力 280 · 灼烧","star_meteor"],
	"moon":["月华瞬斩",4,5,270,"fast","威力 270 · 先手","starlight_kick"],
	"sword_plume":["苍羽剑舞",2,2,165,"break","威力 165 · 破防","sword_feather_slash"]
}
const SCHOOLS=[
	["roots","crack","bloom","fire","thorn","meteor"],
	["fast","roots","cut","bloom","thorn","moon"],
	["shell","fast","surge","bloom","wave","moon"],
	["crack","shell","fire","cut","wave","meteor"]]
static func pool(k):
	var keys=["aim","focus","rush"]+SCHOOLS[SPEC[k][8]]
	# Each species can learn a cross-school technique, including via a book.
	keys.append({0:"shell",1:"surge",2:"roots",3:"fast",8:"fast",9:"cut",10:"shell",11:"roots",12:"fire",13:"crack",15:"sword_plume"}[k])
	return keys

static func skill(key,element):
	if key=="": return {"key":"","name":"待领悟","desc":"","cost":99,"gain":0,"power":0,"type":element}
	var m=MOVES[key]
	return {"key":key,"name":m[0],"type":element,"rarity":m[1],"cost":maxi(0,m[2]),"gain":maxi(0,-m[2]),"power":m[3],"effect":m[4],"desc":m[5],"id":m[6],"kind":"attack" if m[3]>0 else "guard","heavy":m[2]>=3}

static func get_type_info(id:String)->Dictionary:
	return TYPES.get(id,TYPES.flower)

static func get_pet(k:int,lv:int=1)->Dictionary:
	var s=SPEC[k]
	var h=roundi((23+5*lv)*s[2])
	return {"id":k,"level":lv,"name":s[0],"type":s[1],"color":TYPES[s[1]].color,"hp":h,"max_hp":h,
		"atk":roundi((4+lv)*s[3]),"def":roundi((4+lv)*s[4]),"spd":s[5],
		"crit":minf(30.,3.+.5*(lv-1)+(10 if k==15 else (8 if k==3 else 0))),"dodge":minf(15.,2.+.3*(lv-1)+(5 if k==1 else 0)),
		"passive_name":s[6],"passive_desc":s[7]}

static func need(lv):
	if lv==1: return 10
	return (8+2*lv)*(2 if lv<=10 else 3)

static func reward(lv,enemy_lv):
	var gap=lv-enemy_lv
	var ratio=1. if gap<=2 else (.8 if gap<=4 else (.6 if gap<=6 else (.35 if gap<=9 else .15)))
	return maxi(1,roundi((8+2*enemy_lv)*ratio*1.65))
