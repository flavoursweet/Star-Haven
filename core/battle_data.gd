extends RefCounted
class_name BattleData

const MAX_ENERGY := 3
const TURN_ENERGY_CAP := 5

const TYPES := {
	"grass": {"label": "草", "color": "56c978", "fx": "!7dffc3"},
	"flower": {"label": "花", "color": "ff8eb3", "fx": "!ffadd0"},
	"water": {"label": "水", "color": "58c5f8", "fx": "!7de8ff"},
	"fire": {"label": "火", "color": "ff7d47", "fx": "!ff9c54"},
	"light": {"label": "光", "color": "ffd863", "fx": "!fff19c"},
	"blade": {"label": "剑", "color": "72c8ff", "fx": "!b8f0ff"},
}

const STATUS_META={
	"strength":{"label":"力量","color":"ffc475","desc":"每层使每次攻击伤害 +12%"},
	"tough":{"label":"坚韧","color":"9fdbff","desc":"每层使每次格挡 +10%"},
	"vulnerable":{"label":"易伤","color":"ffaf95","desc":"受到攻击伤害增加 50%，按攻击方回合递减"},
	"weak":{"label":"虚弱","color":"dbb6ff","desc":"攻击伤害降低 25%，自己回合结束减一"},
	"poison":{"label":"中毒","color":"b5e278","desc":"回合末失去层数等量生命，随后减一"},
	"burn":{"label":"灼烧","color":"ff996e","desc":"回合末失去层数 × 2 生命，随后减一"},
	"thorns":{"label":"荆棘","color":"f8b5df","desc":"受击时按防御与层数反击伤害，持续全场"},
	"regen":{"label":"再生","color":"82efcc","desc":"回合末回复层数等量生命，随后减一"}
}
const ROSTER_IDS=[0,1,2,3,8,9,10,11,12,13,15]
const LEVELS={0:1,1:1,2:3,3:5,8:7,9:6,10:8,11:11,12:13,13:15,15:30}
const QUALITY=["垃圾","普通","金色"]
const RARITY=["普通","优秀","稀有","史诗","传说"]
const NODES=[2,5,8,11,14]

# Name, type, HP/ATK/DEF factors, starting move, passive name, base passive, Lv.10 awakened bonus
const SPEC={
	0:["王奇奇","light",1.02,1.04,1.00,"bud","星辉护心","每轮耗尽星能获 0.5×防御格挡","10级觉醒：同时使下轮首个攻击+20%伤"],
	1:["桃桃兔","flower",0.84,1.02,0.85,"fast","轻盈步法","闪避率 +8%，闪避时反击并挂易伤","10级觉醒：闪避或暴击下轮 +1 星能"],
	2:["泡泡鲸","water",1.22,0.84,1.28,"shell","潮涌蓄盾","开场获 1.2×防格挡，回合末留 25% 残盾","10级觉醒：残盾保留提升至 40%"],
	3:["铃羽雀","fire",0.92,1.20,0.88,"fire","薪火之羽","击中灼烧目标额外 +1 灼烧（每轮1次）","10级觉醒：星焰引爆灼烧后返还 1 星能"],
	8:["咚咚象","grass",1.22,0.90,1.22,"brace","森岩厚甲","每次主动获格挡叠 1 层坚韧（上限3）","10级觉醒：完全格挡反震 0.9×防御伤害"],
	9:["澜尾鱼","water",0.90,1.12,0.90,"flurry","顺流连击","打出多段技后下个攻击追加 +1 段","10级觉醒：每轮打出的第 3 招伤害 +25%"],
	10:["星斑鹿","flower",1.12,0.88,1.10,"spring","林间花影","每轮首次回血或净化时获得等量格挡","10级觉醒：溢出治疗使下轮力量 +2"],
	11:["炽岩龟","fire",1.18,0.88,1.20,"spine","熔核甲壳","开场 1 荆棘，受击挂灼烧（每轮1次）","10级觉醒：受击反击额外附加 0.45×防伤"],
	12:["琉璃狐","flower",0.88,1.22,0.86,"gleam","星尾幻影","暴击 +15%；打异常目标暴伤升至 185%","10级觉醒：每轮首次暴击返还 1 星能"],
	13:["铃伞水母","water",1.06,0.96,1.04,"venom","深海毒潮","中毒叠层提高；敌毒跳伤回 30% 血","10级觉醒：敌毒达标时对其伤害 +25%"],
	15:["剑羽狼","blade",1.04,1.22,0.96,"sword_plume","剑心澄明","暴击 +10%；打易伤无视 50% 格挡","10级觉醒：每次破盾永久力量 +1"]
}

# Name, rarity, energy cost, attack scale per hit, effect, description, visual, hits
const MOVES={
	"hit":["普攻",-1,1,1.0,"","基础攻击","pom_hop",1],
	"guard":["防守",-1,1,0.0,"guard","获得 1.0× 防御格挡","guard",0],
	"wellspring":["星泉涌动",3,2,0.0,"wellspring","本场每轮开始 +1 星能","charge",0],
	"blood_mana":["燃血借能",2,0,0.0,"blood_mana","耗22%血，立刻 +2 星能（每场1次）","charge",0],
	"gather":["聚星吐息",1,0,0.0,"gather","+1能（敌≥2异常或高盾改 +2）","charge",0],
	"bank_energy":["蓄势待发",0,1,0.0,"bank_energy","1.0×防格挡，下轮 +2 星能","guard",0],
	"brace":["磐石",1,1,0.0,"brace","1.0×格挡+坚韧2，每轮留40%盾","guard",0],
	"shell":["水幕",1,2,0.0,"shell","现盾×1.5 再加 1.8×防御格挡","guard",0],
	"wave":["深海回响",3,2,0.0,"wave","耗半数当前格挡，打2倍所耗伤害","abyss_tide",1],
	"spine":["刺甲",1,1,0.0,"spine","1.0×防御格挡 + 荆棘 2","guard",0],
	"thorn":["荆棘突围",2,2,0.7,"thorn","0.7×+荆棘伤；敌意图攻再+1×盾","bramble_crush",1],
	"venom":["毒雾",1,1,0.35,"venom","0.35×轻伤，叠 0.65×攻 中毒","aqua_pop",1],
	"surge":["逆流",1,1,0.5,"surge","挂虚弱2；若目标火/毒则异常+层","aqua_pop",1],
	"spring":["新芽",1,1,0.0,"spring","0.7×盾+再生，毒中敌立即结算85%毒","guard",0],
	"bloom":["春回",2,2,0.0,"bloom","净化并回血24%（未攻再获再生）","guard",0],
	"roots":["汲取",1,1,0.85,"roots","每多1种异常+35%伤，吸血40%","sprout_lash",1],
	"fire":["焦痕",1,1,0.65,"fire","0.65×挂灼烧（若已燃则叠火+格挡）","spark_peck",1],
	"gleam":["琉光",2,2,1.25,"gleam","1.25× 暴+35%；暴击使火/易伤延层","starlight_kick",1],
	"meteor":["星焰陨落",2,2,0.9,"meteor","引爆全部灼烧（每层+0.5×，留1层）","star_meteor",1],
	"aim":["瞄准",0,1,0.0,"aim","下个攻击必中、+40%伤且暴+15%","spark_peck",0],
	"focus":["凝神",0,1,0.0,"focus","力量 +2（首回合释放额外 +1）","charge",0],
	"crack":["碎甲",1,1,0.55,"crack","挂易伤2；若击破格挡返还 1 星能","bramble_crush",1],
	"cut":["追月",2,2,0.72,"cut","必中二连；对易伤目标伤害 +20%","starlight_kick",2],
	"flurry":["碎浪连击",1,1,0.65,"flurry","快捷二连击，助推连招与多段被动","aqua_pop",2],
	"moon":["月华瞬斩",2,2,0.55,"moon","必中；本轮每先出1招追加 +1 段","starlight_kick",2],
	"fast":["抢先一步",1,1,0.6,"fast","0.6×伤+0.8×盾（抗重击时盾翻倍）","pom_hop",1],
	"rush":["冲锋",0,1,0.8,"rush","若本轮已出≥2招则变为 1.2× 伤害","starlight_kick",1],
	"bud":["星喵光弹",2,2,1.4,"bud","1.4×吸30%；耗尽归0时1.85×+1×盾","starlight_meow",1],
	"sword_plume":["苍羽剑舞",2,2,0.95,"sword_plume","二连+易伤2；若已易伤追第3段","sword_feather_slash",2]
}
const ONCE=["focus","brace","spine","wellspring","blood_mana"]
const SETS={
	0:["blood_mana","gather","fast","crack","roots","shell","meteor"],
	1:["gather","crack","cut","flurry","bloom","bank_energy","moon"],
	2:["brace","gather","bank_energy","wave","surge","bloom","moon"],
	3:["gleam","crack","wellspring","meteor","cut","flurry","wave"],
	8:["shell","bank_energy","wave","crack","spine","thorn","surge"],
	9:["gather","bank_energy","crack","cut","surge","moon","wave"],
	10:["venom","bloom","roots","shell","surge","bank_energy","thorn"],
	11:["brace","fire","shell","surge","thorn","wellspring","meteor"],
	12:["crack","fire","cut","fast","blood_mana","wave","moon"],
	13:["surge","spring","roots","bloom","gather","shell","wave"],
	15:["crack","cut","gleam","fast","blood_mana","thorn","moon"]
}
static func pool(k):
	return ["aim","focus","rush"]+SETS[k]

static func skill(key,element):
	if key=="": return {"key":"","name":"待领悟","desc":"","cost":99,"scale":0.,"hits":0,"effect":"","heavy":false}
	var m=MOVES[key]
	return {"key":key,"name":m[0],"type":element,"rarity":m[1],"cost":m[2],"scale":m[3],"effect":m[4],"desc":m[5],"id":m[6],"hits":m[7],"kind":"attack" if m[7] else "guard","heavy":m[2]>=2 or key in ["meteor","wave","moon"]}

static func get_type_info(id:String)->Dictionary:
	return TYPES.get(id,TYPES.flower)

static func get_pet(k:int,lv:int=1)->Dictionary:
	var s=SPEC[k]
	var base_hp:=26.0+4.0*mini(lv,10)+2.8*maxi(0,lv-10)
	var base_atk:=4.0+0.55*mini(lv-1,9)+0.36*maxi(0,lv-10)
	var base_def:=4.0+0.48*mini(lv-1,9)+0.32*maxi(0,lv-10)
	var h:=roundi(base_hp*s[2])
	var atk:=roundi(base_atk*s[3])
	var defense:=roundi(base_def*s[4])
	var full_desc:String=str(s[7])+("  ·  "+str(s[8]) if lv>=10 else "  （"+str(s[8])+"）")
	return {"id":k,"level":lv,"name":s[0],"type":s[1],"color":TYPES[s[1]].color,"hp":h,"max_hp":h,
		"atk":atk,"def":defense,
		"crit":minf(35.,5.+.5*(lv-1)+{12:15,15:10}.get(k,0)),
		"dodge":minf(18.,3.+.35*(lv-1)+(8 if k==1 else 0)),
		"passive_name":s[6],"passive_desc":full_desc,"base_passive":s[7],"awake_passive":s[8]}

static func need(lv):
	if lv==1: return 10
	return (8+2*lv)*(2 if lv<=10 else 3)

static func reward(lv,enemy_lv):
	var gap=lv-enemy_lv
	var ratio=1. if gap<=2 else (.8 if gap<=4 else (.6 if gap<=6 else (.35 if gap<=9 else .15)))
	return maxi(1,roundi((8+2*enemy_lv)*ratio*1.65))
