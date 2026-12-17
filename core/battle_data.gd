extends RefCounted
class_name BattleData

const MAX_ENERGY := 3

const TYPES := {
	"grass": {"label": "草", "color": "56c978", "fx": "!7dffc3"},
	"flower": {"label": "花", "color": "ff8eb3", "fx": "!ffadd0"},
	"water": {"label": "水", "color": "58c5f8", "fx": "!7de8ff"},
	"fire": {"label": "火", "color": "ff7d47", "fx": "!ff9c54"},
	"light": {"label": "光", "color": "ffd863", "fx": "!fff19c"},
	"blade": {"label": "剑", "color": "72c8ff", "fx": "!b8f0ff"},
}

const STATUS_META={
	"strength":{"label":"力量","color":"ffc475","desc":"每层使每段攻击增加 1 点"},
	"tough":{"label":"坚韧","color":"9fdbff","desc":"每层使每次格挡增加 1 点"},
	"vulnerable":{"label":"易伤","color":"ffaf95","desc":"受到攻击增加 50%，按攻击方回合递减"},
	"weak":{"label":"虚弱","color":"dbb6ff","desc":"攻击伤害降低 25%，自己回合结束减一"},
	"poison":{"label":"中毒","color":"b5e278","desc":"回合末失去层数等量生命，随后减一"},
	"burn":{"label":"灼烧","color":"ff996e","desc":"回合末失去 3 点生命，持续回合减一"},
	"thorns":{"label":"荆棘","color":"f8b5df","desc":"每次被命中反击等量生命，持续全场"},
	"regen":{"label":"再生","color":"82efcc","desc":"回合末回复层数等量生命，随后减一"}
}
const ROSTER_IDS=[0,1,2,3,8,9,10,11,12,13,15]
const LEVELS={0:1,1:1,2:3,3:5,8:7,9:6,10:8,11:11,12:13,13:15,15:30}
const QUALITY=["垃圾","普通","金色"]
const RARITY=["普通","优秀","稀有","史诗","传说"]
const NODES=[2,5,8,11,14]
# Name, type, HP/attack/block factors, starting move, passive and description.
const SPEC={
	0:["王奇奇","light",1.,1.,1.,"bud","星辉护心","每次用完最后 1 点星能，获得 2 格挡（每轮一次）"],
	1:["桃桃兔","flower",.88,.93,.93,"fast","轻盈","闪避率增加 5%，闪避后反击 2 点"],
	2:["泡泡鲸","water",1.12,.93,1.18,"shell","浪花","开场获得 1 倍防御的格挡"],
	3:["铃羽雀","fire",.94,1.06,.9,"fire","火羽","攻击灼烧目标时每段额外造成 2 点伤害"],
	8:["咚咚象","grass",1.19,.97,1.15,"brace","厚甲","开场获得 2 层坚韧"],
	9:["澜尾鱼","water",.94,1.02,.96,"flurry","顺流","多段攻击每段额外造成 1 点伤害"],
	10:["星斑鹿","flower",1.08,.94,1.02,"spring","花影","每轮首次获得格挡时回复 2 点生命"],
	11:["炽岩龟","fire",1.12,.92,1.21,"spine","熔壳","开场获得 2 层荆棘"],
	12:["琉璃狐","flower",.92,1.07,.89,"gleam","星尾","暴击率额外增加 15%"],
	13:["铃伞水母","water",1.04,.94,1.04,"venom","潮汐","施加中毒时额外附加 2 层"],
	15:["剑羽狼","blade",1.02,1.09,.96,"sword_plume","剑心澄明","暴击率额外增加 10%"]
}
# Name, rarity, energy, attack scale per hit, effect, out-of-battle description, animation, hits.
const MOVES={
	"hit":["普攻",-1,1,1.,"","攻击一次","pom_hop",1],
	"guard":["防守",-1,1,0.,"guard","获得防御等量格挡","guard",0],
	"bud":["星喵光弹",2,2,2.15,"drain","吸取实际扣血的 30%","starlight_meow",1],
	"aim":["瞄准",0,1,1.,"sure","必中","spark_peck",1],
	"focus":["凝神",0,1,0.,"strength","本场力量 +2","charge",0],
	"rush":["冲锋",0,1,1.25,"","奋力撞击","starlight_kick",1],
	"crack":["碎甲",1,1,.83,"vulnerable","易伤 2 轮","bramble_crush",1],
	"shell":["水幕",1,2,0.,"shell","获得 2.6 倍防御格挡","guard",0],
	"roots":["汲取",1,1,1.,"drain","吸取实际扣血的 30%","sprout_lash",1],
	"fast":["抢先一步",1,1,.83,"parry","攻守兼备","pom_hop",1],
	"fire":["焦痕",2,1,.83,"burn","灼烧 2 轮","spark_peck",1],
	"bloom":["春回",2,2,0.,"heal","净化并回复 24% 生命","guard",0],
	"surge":["逆流",2,1,.83,"weak","虚弱 2 轮","aqua_pop",1],
	"cut":["追月",2,2,1.18,"sure","必中两段","starlight_kick",2],
	"wave":["深海回响",3,2,1.65,"wave","附加当前格挡的伤害","abyss_tide",1],
	"thorn":["荆棘突围",3,2,1.6,"thorns","获得 2 层荆棘","bramble_crush",1],
	"meteor":["星焰陨落",4,3,3.45,"burn","灼烧 2 轮","star_meteor",1],
	"moon":["月华瞬斩",4,3,1.15,"sure","必中三段","starlight_kick",3],
	"sword_plume":["苍羽剑舞",2,2,1.1,"vulnerable","二连击后易伤 2 轮","sword_feather_slash",2],
	"flurry":["碎浪连击",2,2,.77,"","三连击","aqua_pop",3],
	"brace":["磐石",1,1,0.,"tough","格挡并获得 2 层坚韧","guard",0],
	"spring":["新芽",1,1,0.,"regen","再生 +4，获得格挡","guard",0],
	"spine":["刺甲",1,1,0.,"spine","格挡并获得 2 层荆棘","guard",0],
	"gleam":["琉光",2,2,2.,"gleam","额外 30% 暴击率","starlight_kick",1],
	"venom":["毒雾",1,1,.55,"poison","中毒 +4","aqua_pop",1]
}
const ONCE=["focus","brace","spine","thorn"]
const SETS={
	0:["flurry","shell","roots","bloom","gleam","wave","meteor"],
	1:["fast","roots","crack","cut","bloom","thorn","moon"],
	2:["shell","fast","surge","bloom","brace","wave","moon"],
	3:["fire","crack","flurry","cut","surge","wave","meteor"],
	8:["brace","shell","fast","crack","bloom","thorn","meteor"],
	9:["flurry","cut","fast","surge","shell","wave","moon"],
	10:["spring","bloom","roots","shell","surge","thorn","moon"],
	11:["spine","shell","fire","brace","crack","thorn","meteor"],
	12:["gleam","crack","fire","cut","fast","wave","moon"],
	13:["venom","surge","roots","shell","spring","wave","meteor"],
	15:["sword_plume","fast","cut","crack","gleam","thorn","moon"]
}
static func pool(k):
	return ["aim","focus","rush"]+SETS[k]

static func skill(key,element):
	if key=="": return {"key":"","name":"待领悟","desc":"","cost":99,"scale":0.,"hits":0,"effect":"","heavy":false}
	var m=MOVES[key]
	return {"key":key,"name":m[0],"type":element,"rarity":m[1],"cost":m[2],"scale":m[3],"effect":m[4],"desc":m[5],"id":m[6],"hits":m[7],"kind":"attack" if m[7] else "guard","heavy":m[2]>=2}

static func get_type_info(id:String)->Dictionary:
	return TYPES.get(id,TYPES.flower)

static func get_pet(k:int,lv:int=1)->Dictionary:
	var s=SPEC[k]
	var h=roundi((26+4*lv)*s[2])
	return {"id":k,"level":lv,"name":s[0],"type":s[1],"color":TYPES[s[1]].color,"hp":h,"max_hp":h,
		"atk":roundi((4+.52*(lv-1))*s[3]),"def":roundi((4+.46*(lv-1))*s[4]),
		"crit":minf(35.,5.+.53*(lv-1)+{12:15,15:10}.get(k,0)),"dodge":minf(15.,3.+.4*(lv-1)+(5 if k==1 else 0)),
		"passive_name":s[6],"passive_desc":s[7]}

static func need(lv):
	if lv==1: return 10
	return (8+2*lv)*(2 if lv<=10 else 3)

static func reward(lv,enemy_lv):
	var gap=lv-enemy_lv
	var ratio=1. if gap<=2 else (.8 if gap<=4 else (.6 if gap<=6 else (.35 if gap<=9 else .15)))
	return maxi(1,roundi((8+2*enemy_lv)*ratio*1.65))
