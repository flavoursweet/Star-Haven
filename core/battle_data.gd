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
	"strength":{"label":"力量","color":"ffc475","desc":"每层使每次攻击伤害 +10%"},
	"tough":{"label":"坚韧","color":"9fdbff","desc":"每层使每次格挡 +10%"},
	"vulnerable":{"label":"易伤","color":"ffaf95","desc":"受到攻击伤害增加 30%，按攻击方回合递减"},
	"weak":{"label":"虚弱","color":"dbb6ff","desc":"攻击伤害降低 25%，自己回合结束减一"},
	"poison":{"label":"中毒","color":"b5e278","desc":"回合末失去层数等量生命，随后减一"},
	"burn":{"label":"灼烧","color":"ff996e","desc":"回合末失去层数 × 2 生命，随后减一"},
	"thorns":{"label":"荆棘","color":"f8b5df","desc":"受击时按防御与层数反击伤害，持续全场"},
	"regen":{"label":"再生","color":"82efcc","desc":"回合末回复层数等量生命，随后减一"}
}
const WILD_IDS=[1,2,3,8,9,10,11,12,13]
const ROSTER_IDS=[0]+WILD_IDS+[15]
const LEVELS={0:1,1:1,2:3,3:5,8:7,9:6,10:8,11:11,12:13,13:15,15:30}
const QUALITY=["垃圾","普通","金色"]
const RARITY=["普通","优秀","稀有","史诗","传说"]
const NODES=[2,5,8,11,14]

# Name, type, HP/ATK/DEF factors, starting move, passive name, base passive, Lv.10 awakened bonus
const SPEC={
	0:["王奇奇","light",1.02,1.04,1.00,"bud","星辉护心","每轮首次耗尽星能，获防御一半的格挡","10级觉醒：同时使下轮首个攻击+20%伤"],
	1:["桃桃兔","flower",0.84,1.02,0.85,"fast","轻盈步法","闪避率 +4%，闪避时反击并挂易伤","10级觉醒：闪避或暴击下轮 +1 星能"],
	2:["泡泡鲸","water",1.22,0.84,1.28,"shell","潮涌蓄盾","开场获 1.2×防格挡，回合末留 25% 残盾","10级觉醒：残盾保留提升至 50%"],
	3:["铃羽雀","fire",0.92,1.20,0.88,"fire","薪火之羽","施加灼烧额外 +1 层（每轮1次）","10级觉醒：星焰引爆灼烧后返还 1 星能"],
	8:["咚咚象","grass",1.22,0.90,1.22,"brace","森岩厚甲","每次主动获格挡叠 1 层坚韧（上限3）","10级觉醒：完全格挡反震 0.9×防御伤害"],
	9:["澜尾鱼","water",0.90,1.12,0.90,"flurry","顺流连击","打出多段技后下个攻击追加 +1 段","10级觉醒：每轮第三次攻击+25%伤"],
	10:["星斑鹿","flower",1.12,0.88,1.10,"spring","林间花影","首个治疗技获等量盾，本轮增伤25%","10级觉醒：溢出治疗≥3，下轮力量+1"],
	11:["炽岩龟","fire",1.18,0.88,1.20,"spine","熔核甲壳","开场 1 荆棘，受击挂灼烧（每轮1次）","10级觉醒：受击反击额外附加 0.45×防伤"],
	12:["琉璃狐","flower",0.88,1.22,0.86,"gleam","星尾幻影","暴击+5%，攻击有2种异常的目标追加2伤，每轮一次","10级觉醒：触发幻影时返还1星能"],
	13:["铃伞水母","water",1.06,0.96,1.04,"venom","深海毒潮","每轮首次施毒+1层，毒伤回血30%","10级觉醒：敌毒达标时对其伤害 +25%"],
	15:["剑羽狼","blade",1.04,1.22,0.96,"sword_plume","剑心澄明","暴击 +5%；打易伤无视 50% 格挡","10级觉醒：破盾后力量+1，最多5层"]
}

# Name, rarity, energy cost, attack scale per hit, effect, description, visual, hits
const MIRROR_DAMAGE=6
const MOVES={
	"circuit":["星能循环",3,2,0.0,"circuit","本场耗尽星能，下轮+1能","charge",0],
	"pact":["以血为祭",2,1,0.0,"pact","主动扣血加2力量，每轮一次","charge",0],
	"overflow":["生命溢出",2,2,0.0,"overflow","本场过量治疗转为格挡","charge",0],
	"ember":["余烬",1,1,0.0,"ember","本场施加灼烧时格挡+2，每轮至多3次","charge",0],
	"toxic":["剧毒之心",2,2,0.0,"toxic","本场施毒额外+1层","charge",0],
	"chain":["连击本能",3,2,0.0,"chain","本场每轮第三次攻击追加5伤害","charge",0],
	"mirror":["镜面护甲",3,2,0.0,"mirror","本场每获两次格挡反击%d点"%MIRROR_DAMAGE,"charge",0],
	"crisis":["危机感知",2,1,0.0,"crisis","本场生命低于40%时伤害+30%","charge",0],
	"shatter":["破釜沉舟",1,0,0.0,"shatter","清盾，5/10/18/28/40点换1～5能","guard",0],
	"furnace":["熔炉",1,0,0.0,"furnace","消耗敌方全部灼烧，等量格挡","guard",0],
	"antidote":["毒素吸收",2,1,0.0,"antidote","消耗敌方全部中毒，等量回血","guard",0],
	"transfer":["痛苦转移",2,1,0.0,"transfer","转移自身首个负面状态给敌人","guard",0],
	"double_fire":["烈焰升腾",2,1,0.0,"double_fire","敌方灼烧翻倍，上限10","guard",0],
	"double_poison":["毒素扩散",2,1,0.0,"double_poison","敌方中毒翻倍，上限10","guard",0],
	"sting":["深海蛰刺",2,2,1.15,"sting","造成伤害，额外结算一次中毒","aqua_pop",1],
	"echo":["回响",4,1,0.0,"echo","本轮下次单段攻击重复，深海回响除外","guard",0],
	"reset":["时光回溯",3,1,0.0,"reset","最近的冷却技能下轮可用","guard",0],
	"compress":["星能压缩",1,0,0.0,"compress","下个耗能自选技少用1能","guard",0],
	"purify":["净化",0,1,0.0,"purify","清除负面状态，每种获3格挡","guard",0],
	"evade":["灵巧跳跃",2,1,0.0,"evade","本轮避开下一段非必中攻击","guard",0],
	"offering":["血契",1,0,0.0,"offering","扣4生命，下次攻击伤害+40%","guard",0],
	"burnmark":["火印",1,1,0.0,"burnmark","施加3层灼烧","guard",0],
	"riposte":["借力反击",1,1,0.0,"riposte","本轮完全格挡一次攻击时反击6点","guard",0],
	"mist":["毒刺",1,1,0.0,"mist","施加3层中毒","guard",0],
	"hit":["普攻",-1,1,1.0,"","基础攻击","pom_hop",1],
	"guard":["防守",-1,1,0.0,"guard","获得 1.0× 防御格挡","guard",0],
	"wellspring":["星泉涌动",3,2,0.0,"wellspring","每轮开始额外获得1星能","charge",0],
	"blood_mana":["燃血借能",2,0,0.0,"blood_mana","消耗6生命，获得2星能","charge",0],
	"gather":["聚星吐息",1,0,0.0,"gather","回1能。敌2种异常或己盾≥防×1.6则回2能","charge",0],
	"bank_energy":["蓄势待发",0,1,0.0,"bank_energy","1.0×防格挡，下轮 +2 星能","guard",0],
	"brace":["磐石",1,1,0.0,"brace","1.0×格挡+坚韧2，每轮留40%盾","guard",0],
	"shell":["水幕",1,2,0.0,"shell","现盾×1.5 再加 1.8×防御格挡","guard",0],
	"wave":["深海回响",3,2,0.0,"wave","耗半数当前格挡，打2倍所耗伤害","abyss_tide",1],
	"spine":["刺甲",1,1,0.0,"spine","1.0×防御格挡 + 荆棘 2","guard",0],
	"thorn":["荆棘突围",2,2,0.7,"thorn","荆棘增伤。敌要攻击时加盾","bramble_crush",1],
	"venom":["毒雾",1,1,0.35,"venom","0.35×轻伤，叠 0.65×攻 中毒","aqua_pop",1],
	"surge":["逆流",1,1,0.5,"surge","虚弱2。目标有火或毒则加深异常","aqua_pop",1],
	"spring":["新芽",1,1,0.0,"spring","获得格挡与3层再生","guard",0],
	"bloom":["春回",2,2,0.0,"bloom","净化并回血24%（未攻再获再生）","guard",0],
	"roots":["汲取",1,1,0.85,"roots","每多1种异常+35%伤，吸血40%","sprout_lash",1],
	"fire":["焦痕",1,1,0.65,"fire","叠灼烧。目标已燃则获得格挡","spark_peck",1],
	"gleam":["琉光",2,2,1.25,"gleam","1.25× 暴+10%；暴击使火/易伤延层","starlight_kick",1],
	"meteor":["星焰陨落",2,2,0.9,"meteor","引爆灼烧（每层+0.36×，留1层）","star_meteor",1],
	"aim":["瞄准",0,1,0.0,"aim","下个攻击必中，伤害+40%","spark_peck",0],
	"focus":["凝神",0,1,0.0,"focus","力量 +2（首回合释放额外 +1）","charge",0],
	"crack":["碎甲",1,1,0.55,"crack","挂易伤2；若击破格挡返还 1 星能","bramble_crush",1],
	"cut":["追月",2,2,0.72,"cut","必中二连；对易伤目标伤害 +20%","starlight_kick",2],
	"flurry":["碎浪连击",1,1,0.52,"flurry","两次攻击，每段52%攻击力","aqua_pop",2],
	"moon":["月华瞬斩",2,2,0.55,"moon","必中；每先出1招追加1段，最多3段","starlight_kick",2],
	"fast":["抢先一步",1,1,0.6,"fast","0.6×伤+0.8×盾（抗重击时盾翻倍）","pom_hop",1],
	"rush":["冲锋",0,1,0.8,"rush","本轮第3招起伤害增加50%","starlight_kick",1],
	"bud":["星喵光弹",2,2,1.8,"bud","耗尽星能时伤害从1.8倍升至2.4倍","starlight_meow",1],
	"sword_plume":["苍羽剑舞",2,2,0.95,"sword_plume","二连+易伤2；若已易伤追第3段","sword_feather_slash",2]
}
const POWERS=["circuit","pact","overflow","ember","toxic","chain","mirror","crisis"]
const ONCE=POWERS+["focus","brace","spine","wellspring","blood_mana","reset"]
const SHATTER_THRESHOLDS=[5,10,18,28,40]
const CD={"furnace":1,"antidote":2,"transfer":2,"double_fire":2,"double_poison":3,"sting":1,"echo":3,"compress":2,"purify":1,"evade":2,"offering":1,"burnmark":1,"riposte":1,"mist":1,"bloom":2,"roots":1,"spring":1,"gather":1,"meteor":1,"moon":1,"bank_energy":1}
const COMMON=["aim","focus","rush","reset","compress"]
const SETS={
	0:["blood_mana","gather","crack","roots","meteor","circuit","pact","crisis","offering","echo","mirror","shatter","wave","burnmark","bank_energy"],
	1:["gather","crack","cut","moon","evade","chain","riposte","echo","mist","crisis","offering","pact","blood_mana","burnmark","purify"],
	2:["gather","bank_energy","wave","surge","bloom","moon","mirror","shatter","overflow","riposte","purify","circuit","transfer","wellspring","burnmark"],
	3:["crack","wellspring","meteor","cut","double_fire","ember","furnace","gather","transfer","crisis","offering","pact","blood_mana","burnmark","mist"],
	8:["bank_energy","wave","crack","thorn","surge","mirror","shatter","riposte","overflow","bloom","circuit","gather","mist","purify","burnmark"],
	9:["gather","bank_energy","crack","cut","surge","moon","wave","chain","echo","mist","circuit","wellspring","evade","transfer","burnmark"],
	10:["bloom","roots","surge","bank_energy","mist","overflow","purify","transfer","pact","offering","crisis","antidote","mirror","riposte","gather"],
	11:["meteor","surge","thorn","wellspring","furnace","ember","double_fire","mirror","shatter","riposte","wave","burnmark","crisis","offering","transfer"],
	12:["crack","cut","blood_mana","antidote","moon","transfer","surge","echo","mist","offering","pact","crisis","burnmark","furnace","purify"],
	13:["surge","roots","bloom","gather","wellspring","toxic","double_poison","sting","antidote","transfer","purify","overflow","circuit","evade","bank_energy"],
	15:["sword_plume","cut","crack","evade","chain","circuit","mirror","gather","bank_energy","transfer","purify","echo","blood_mana","mist","surge"]
}
static func pool(k):
	return COMMON+SETS[k]

static func limit(key):
	if key=="shatter": return "全队每轮一次"
	if key in ONCE: return "每场一次"
	if key in CD: return "冷却%d轮"%CD[key]
	return "可重复" if key in ["hit","guard"] else "每轮一次"

static func skill(key,element):
	if key=="": return {"key":"","name":"待领悟","desc":"","cost":99,"scale":0.,"hits":0,"effect":"","heavy":false}
	var m=MOVES[key]
	return {"key":key,"name":m[0],"type":element,"rarity":m[1],"cost":m[2],"scale":m[3],"effect":m[4],"desc":m[5],"id":m[6],"hits":m[7],"kind":"attack" if m[7] else "guard","heavy":m[2]>=2 or key in ["meteor","wave","moon"]}

static func get_type_info(id:String)->Dictionary:
	return TYPES.get(id,TYPES.flower)

static func get_pet(k:int,lv:int=1)->Dictionary:
	var s=SPEC[k]
	var base_hp:=31.0+minf(lv,20)+0.35*maxi(0,lv-20)
	var base_atk:=5.0+0.18*mini(lv-1,19)+0.06*maxi(0,lv-20)
	var base_def:=4.0+0.17*mini(lv-1,19)+0.06*maxi(0,lv-20)
	var h:=roundi(base_hp*s[2])
	var atk:=roundi(base_atk*s[3])
	var defense:=roundi(base_def*s[4])
	var full_desc:String=str(s[7])+("  ·  "+str(s[8]) if lv>=10 else "  （"+str(s[8])+"）")
	return {"id":k,"level":lv,"name":s[0],"type":s[1],"color":TYPES[s[1]].color,"hp":h,"max_hp":h,
		"atk":atk,"def":defense,
		"crit":minf(12.,4.+.15*(lv-1)+{12:5,15:5}.get(k,0)),
		"dodge":minf(9.,2.+.08*(lv-1)+(4 if k==1 else 0)),
		"passive_name":s[6],"passive_desc":full_desc,"base_passive":s[7],"awake_passive":s[8]}

static func need(lv):
	if lv==1: return 10
	return (8+2*lv)*(2 if lv<=10 else 3)

static func reward(lv,enemy_lv):
	var gap=lv-enemy_lv
	var ratio=1. if gap<=2 else (.8 if gap<=4 else (.6 if gap<=6 else (.35 if gap<=9 else .15)))
	return maxi(1,roundi((8+2*enemy_lv)*ratio*1.65))
