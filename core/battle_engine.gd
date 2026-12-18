extends RefCounted
class_name BattleEngine

const Data = preload("res://core/battle_data.gd")

var player: Dictionary = {}
var enemy: Dictionary = {}
var energy: int = 0
var turn_total_energy: int = 0
var turn: int = 0
var finished: bool = false
var won: bool = false


func _snapshot() -> Dictionary:
	return {
		"p_hp": int(player["hp"]),
		"p_max": int(player["max_hp"]),
		"p_shield": int(player["shield"]),
		"p_statuses": player["statuses"].duplicate(true),
		"e_hp": int(enemy["hp"]),
		"e_max": int(enemy["max_hp"]),
		"e_shield": int(enemy["shield"]),
		"e_statuses": enemy["statuses"].duplicate(true),
		"energy": energy,
		"phase2_done": bool(enemy.get("phase2_done", false)),
	}


func _run_action_beat(actor: Dictionary, target: Dictionary, skill: Dictionary, events: Array[Dictionary], beats: Array[Dictionary], extra_hits: int = 0) -> void:
	var start_idx := events.size()
	_apply_action(actor, target, skill, events, false, extra_hits)
	var step_evs: Array[Dictionary] = []
	var hit_ev: Dictionary = {}
	for i in range(start_idx, events.size()):
		var ev: Dictionary = events[i]
		step_evs.append(ev)
		if ev["type"] == "hit":
			hit_ev = ev
	beats.append({
		"beat_type": "action",
		"side": actor["side"],
		"actor_name": actor["name"],
		"skill_id": str(skill.get("id", "")),
		"skill_name": str(skill["name"]),
		"element": str(skill.get("type", actor["type"])),
		"kind": str(skill.get("kind", "attack")),
		"heavy": bool(skill.get("heavy", false) or int(skill.get("cost", 0)) >= 2),
		"hit": hit_ev,
		"events": step_evs,
		"snap": _snapshot(),
	})


var party={}
var active=0
var rng=RandomNumberGenerator.new()
var shatter_used=false
var swapped=false
var potions=0
var intent=[]
var captured=false
const GATE_LEVEL=18
var gate=false
var blade_pending=false
var preview=false
var tutorial:bool=false
var participants=[]
var played_this_turn:int=0
var attacked_this_turn:bool=false

# Enemy legacy simple patterns (enemies use straightforward telegraphed moves)
const PATTERNS={
	0:["bud hit","guard hit hit","focus hit hit"],
	1:["fast hit","hit hit","guard rush"],
	2:["guard hit","guard hit hit","surge rush hit"],
	3:["fire hit","guard rush hit","fire rush hit"],
	8:["brace hit hit","guard hit hit","rush hit hit"],
	9:["flurry hit","surge cut","guard flurry"],
	10:["spring hit hit","surge hit rush","guard cut"],
	11:["guard hit hit","fire hit guard","crack hit hit"],
	12:["gleam hit","rush gleam","moon"],
	13:["venom surge hit","venom hit hit","venom cut"],
	15:["sword_plume hit","focus cut","guard cut"]
}

const ENEMY_FALLBACK={
	"hit":["普攻",1,1.0,1,""],"guard":["防守",1,0.0,0,"guard"],
	"focus":["凝神",1,0.0,0,"focus"],"rush":["冲锋",1,1.2,1,""],
	"crack":["碎甲",1,0.83,1,"vulnerable"],"fire":["焦痕",1,0.83,1,"burn"],
	"surge":["逆流",1,0.83,1,"weak"],"cut":["追月",2,1.15,2,"sure"],
	"moon":["月华瞬斩",3,1.10,3,"sure"],"sword_plume":["苍羽剑舞",2,1.10,2,"vulnerable"],
	"brace":["磐石",1,0.0,0,"tough"],"gleam":["琉光",2,1.90,1,"gleam"],
	"venom":["毒雾",1,0.55,1,"poison"],"flurry":["碎浪连击",2,0.77,3,""],
	"spring":["新芽",1,0.0,0,"regen"],"bud":["星喵光弹",2,2.10,1,"drain"],
	"fast":["抢先一步",1,0.83,1,"parry"]
}

func enemy_skill(key,element):
	var m=ENEMY_FALLBACK[key]
	var base_sk=Data.skill(key,element)
	base_sk.cost=m[1]
	base_sk.scale=m[2]
	base_sk.hits=m[3]
	base_sk.effect=m[4]
	base_sk.heavy=m[1]>=2
	return base_sk

func unit(k,lv,side,keys):
	var u=Data.get_pet(k,lv)
	u.merge({
		"powers":{},"cd":{},"echo":false,"evade":false,"riposte":false,"discount":false,
		"paid":false,"blocks":0,"embers":0,"attacks":0,"cycled":false,
		"side":side,"shield":0,"statuses":{},"skills":[],"used":{},"spent":{},
		"passive":false,"aw":lv>=10,
		"retain_pct":0.0,"bonus_energy":0,"next_energy":0,"next_dmg_boost":0.0,
		"aim_buff":false,"first_heal_done":false,"burn_passive_done":false,
		"multi_bonus_armed":false,"multi_bonus_used":false,
		"crit_energy_done":false,"dodge_energy_done":false,
		"counter_done":false,"elephant_stacks":0,"overflow_str":0
	})
	if side=="player":
		if k==2:
			u.shield=roundi(u.def*1.2)
			u.retain_pct=0.50 if u.aw else 0.25
		elif k==11:
			u.statuses.thorns=1
	else:
		if k==2: u.shield=u.def
		if k==8: u.statuses.tough=2
		if k==11: u.statuses.thorns=2
	for key in ["hit","guard"]+keys:
		u.skills.append(Data.skill(key,u.type))
	while u.skills.size()<6:
		u.skills.append(Data.skill("",u.type))
	return u

var elite=false
func begin(roster,k,trial=false,is_gate=false,is_elite=false):
	elite=is_elite
	party.clear()
	participants.clear()
	finished=false
	won=false
	captured=false
	preview=trial
	gate=is_gate
	blade_pending=false
	swapped=false
	shatter_used=false
	potions=0
	turn=0
	played_this_turn=0
	attacked_this_turn=false
	energy=Data.MAX_ENERGY
	turn_total_energy=Data.MAX_ENERGY
	for id in roster.team:
		var pet=roster.pets[id]
		var u=unit(pet.kind,pet.level,"player",pet.slots)
		if not trial: u.hp=pet.hp
		party[id]=u
	active=roster.team[0]
	for id in party:
		if party[id].hp>0:
			active=id
			break
	player=party[active]
	var lv=GATE_LEVEL if gate else Data.LEVELS[k]
	tutorial=k==1 and roster.wins==0 and not trial and not gate
	enemy=unit(k,lv,"enemy",Data.SETS[k].slice(0,4))
	if tutorial:
		enemy.max_hp=17
		enemy.atk=3
	elif gate:
		enemy.max_hp=roundi(enemy.hp*2.16)
		enemy.atk=roundi(enemy.atk*1.30)
	elif lv>=5:
		enemy.max_hp=roundi(enemy.hp*{3:1.27,8:1.24,9:1.18,10:1.51,11:1.21,12:1.36,13:1.48,15:1.08}.get(k,1.10))
		enemy.atk=roundi(enemy.atk*{3:1.0,8:1.10,11:1.05,12:1.0,13:1.20,15:1.0}.get(k,1.05))
	if elite:
		enemy.max_hp=roundi(enemy.max_hp*1.35)
		enemy.atk+=1
		add_status(enemy,"tough",2)
		enemy.name="精英"+enemy.name
	enemy.hp=enemy.max_hp
	res_rng.seed=rng.state
	plan()
	roll_resonance()

func plan():
	if blade_pending:
		intent=[enemy_skill("sword_plume",enemy.type)]
		blade_pending=false
		return
	var choices=[]
	for pattern in PATTERNS[enemy.id]:
		var valid=true
		for key in pattern.split(" "):
			if key in enemy.spent: valid=false
		if valid: choices.append(pattern)
	# Commit before input. A telegraphed wind-up always leads to the same move.
	if not tutorial and turn>0:
		if gate and turn%3==2: choices=["crack cut"]
		elif gate and turn%3==1: choices=["guard focus" if not enemy.spent.has("focus") else "guard hit"]
		elif enemy.id==11 and turn%3==1: choices=["guard fire guard"]
		elif enemy.id==9 and turn%2==1: choices=["flurry hit"]
		elif enemy.id==13 and player.statuses.has("poison"): choices=["venom cut"]
		elif enemy.id==12 and player.statuses.has("vulnerable"): choices=["moon"]
		elif enemy.id==12 and turn%2==1: choices=["crack gleam"]
		elif enemy.id==10 and enemy.hp*2<enemy.max_hp: choices=["spring cut","guard cut"]
		elif enemy.id==8 and enemy.statuses.get("tough",0)>=4: choices=["rush hit hit"]
		elif enemy.id==2 and turn%2==1: choices=["guard guard hit"]
		elif enemy.id==3 and player.statuses.has("burn"): choices=["fire rush hit"]
		elif enemy.id==1 and enemy.hp*2<enemy.max_hp: choices=["fast hit"]
	var pick="hit" if tutorial else choices[rng.randi_range(0,choices.size()-1)]
	intent=[]
	for key in pick.split(" "): intent.append(enemy_skill(key,enemy.type))

func awaken_if_needed(beats):
	if not gate or enemy.get("phase2_done",false) or enemy.hp<=0 or enemy.hp>enemy.max_hp/2: return
	enemy.phase2_done=true
	blade_pending=true
	var gain=roundi(enemy.def*1.0)
	enemy.shield+=gain
	add_status(enemy,"strength",2)
	beats.append({
		"beat_type":"phase2",
		"side":"enemy",
		"name":"剑羽觉醒",
		"events":[
			{"type":"shield","side":"enemy","amount":gain},
			{"type":"popup","side":"enemy","text":"力量 +2","color":"ffd459"}
		],
		"snap":_snapshot()
	})

const NEGATIVE=["burn","poison","weak","vulnerable"]
const RES_LABEL={"discount":"省1能","ward":"格挡+3","boost":"伤害+25%","haste":"冷却−1","life":"回血+2"}
var resonant=""
var blessing=""
var res_owner=-1
var res_rng=RandomNumberGenerator.new()

func roll_resonance():
	resonant=""
	blessing=""
	res_owner=active if player.hp>0 else -1
	if tutorial or player.hp<=0: return
	var options=[]
	for i in range(2,player.skills.size()):
		var sk=player.skills[i]
		if reason(sk)!="" or cost_of(sk)>energy+1: continue
		if sk.key: options.append(sk)
	if options.is_empty(): return
	var pick=options[res_rng.randi_range(0,options.size()-1)]
	var buffs=["ward"]
	if player.hp<player.max_hp: buffs.append("life")
	if pick.cost>0: buffs.append("discount")
	if pick.hits and pick.key!="wave": buffs.append("boost")
	if pick.key in Data.CD: buffs.append("haste")
	if cost_of(pick)>energy: buffs=["discount"]
	resonant=pick.key
	blessing=buffs[res_rng.randi_range(0,buffs.size()-1)]

func resonance(sk):
	return blessing if active==res_owner and sk.key==resonant and resonant!="" else ""

func cost_of(sk)->int:
	if sk.key in ["hit","guard"]: return sk.cost
	return maxi(0,sk.cost-int(resonance(sk)=="discount")-int(player.get("discount",false)))

func shatter_gain(shield:int)->int:
	var gain:=0
	for threshold in Data.SHATTER_THRESHOLDS:
		if shield<threshold: break
		gain+=1
	return mini(gain,maxi(0,Data.TURN_ENERGY_CAP-energy))

func reason(sk)->String:
	var k=sk.key
	if not k: return "未领悟"
	if k in player.spent: return "已生效" if k in Data.POWERS else "本场已用"
	if k in player.used: return "本轮已用"
	if k in player.cd: return "冷却 %d 轮"%player.cd[k]
	if k=="reset" and not player.cd.values().any(func(v): return v>1): return "无冷却"
	if k=="shatter":
		if shatter_used: return "本轮已用"
		if energy>=Data.TURN_ENERGY_CAP: return "星能已满"
		if player.shield<Data.SHATTER_THRESHOLDS[0]: return "需5格挡"
	if k=="wave" and player.shield<2: return "需2格挡"
	if k in ["blood_mana","offering"] and player.hp<=(6 if k=="blood_mana" else 4): return "生命不足"
	if k in ["gather","blood_mana"] and turn_total_energy>=Data.TURN_ENERGY_CAP: return "星能上限"
	if k in ["double_fire","furnace"] and not enemy.statuses.has("burn"): return "需灼烧"
	if k in ["double_poison","antidote"] and not enemy.statuses.has("poison"): return "需中毒"
	if k in ["transfer","purify"] and not NEGATIVE.any(func(st): return player.statuses.has(st)): return "无负面状态"
	if k=="compress" and player.discount: return "减费待用"
	if k=="echo" and player.echo: return "回响待用"
	return ""

func can_cast(i:int)->bool:
	if finished or player.hp<=0 or i<0 or i>=player.skills.size(): return false
	var sk=player.skills[i]
	return reason(sk)=="" and cost_of(sk)<=energy

func can_switch(id):
	return not finished and id!=active and id in party and party[id].hp>0 and (player.hp<=0 or (not swapped and energy>=1))

func participate():
	if active not in participants: participants.append(active)

func switch_to(id):
	if not can_switch(id): return false
	if player.hp>0:
		energy-=1
		star_guard([])
		swapped=true
		participate()
	active=id
	var forced=player.hp<=0
	player=party[id]
	if forced and res_owner==-1: roll_resonance()
	return true

func popup(u,text,events):
	events.append({"type":"popup","side":u.side,"text":text,"color":"ffe599"})

func _grant_energy(events, amount:int):
	var room:=maxi(0, Data.TURN_ENERGY_CAP - maxi(energy,turn_total_energy))
	var actual:=mini(amount, room)
	if actual>0:
		energy+=actual
		turn_total_energy+=actual
		popup(player,"星能 +%d"%actual,events)

func heal(u,amount,events,from_skill:bool=true):
	if u.hp<=0 or amount<=0: return
	var overflow:=maxi(0,(u.hp+amount)-u.max_hp)
	var delta:=mini(u.max_hp-u.hp,amount)
	if delta>0:
		u.hp+=delta
		popup(u,"+%d"%delta,events)
	if overflow>0 and "overflow" in u.powers: block(u,overflow,events,false)
	if u.side=="player" and u.id==10 and from_skill and not u.first_heal_done and (delta>0 or overflow>0):
		u.first_heal_done=true
		block(u,amount,events,false)
		if u.aw and overflow>=3:
			u.overflow_str+=1
			popup(u,"蓄力 力量+1",events)

func block(u,raw_amount,events,active_cast:bool=true):
	var tough_mult:=1.0+0.10*float(u.statuses.get("tough",0))
	var amt:=roundi(float(raw_amount)*tough_mult)
	if amt<=0: return
	u.shield+=amt
	if "mirror" in u.powers and is_same(u,player):
		u.blocks+=1
		if u.blocks==2:
			u.blocks=0
			lose(enemy,Data.MIRROR_DAMAGE,"镜甲",events)
	events.append({"type":"shield","side":u.side,"amount":amt})
	if u.side=="player" and u.id==8 and active_cast and u.elephant_stacks<3:
		add_status(u,"tough",1)
		u.elephant_stacks+=1
		popup(u,"坚韧 +1",events)

func _skill_hits(a, b, sk, forecast:bool=true) -> int:
	if a.side=="enemy": return int(sk.hits)
	var hits:int=int(sk.hits)
	if sk.key=="moon":
		hits=2+mini(3,played_this_turn)
	elif sk.key=="sword_plume" and b.statuses.get("vulnerable",0)>0:
		hits=3
	elif sk.key=="wave" and a.shield<2:
		hits=0
	if hits>0 and a.id==9 and a.multi_bonus_armed and not a.multi_bonus_used:
		hits+=1
	return hits

func _enemy_incoming_raw(a, b) -> int:
	if a.side!="player": return 0
	var total:=0
	for ek in intent:
		if ek.hits>0:
			total+=damage(enemy, a, ek)*int(ek.hits)
	return total

func damage(a,b,sk,after_spend:bool=false) -> int:
	var hits:=_skill_hits(a,b,sk,true)
	if hits<=0: return 0
	var str_mult:=1.0+0.10*float(a.statuses.get("strength",0))
	if sk.key=="wave" and a.side=="player":
		var used_sh:int=int(a.shield)/2
		var wave_val:float=float(roundi(float(used_sh)*2.0))
		var fac_w:float=(0.75 if a.statuses.has("weak") else 1.0)*(1.3 if b.statuses.has("vulnerable") else 1.0)
		if a.aim_buff: fac_w*=1.40
		if a.next_dmg_boost>0.0: fac_w*=(1.0+float(a.next_dmg_boost))
		return maxi(1,roundi(wave_val*fac_w)) if used_sh>0 else 0
	var sc:float=float(sk.scale)
	var bonus_flat:float=0.0
	if a.side=="player":
		var bud_rem:int=energy if after_spend else (energy-cost_of(sk))
		if sk.key=="meteor":
			sc=0.85+0.36*float(b.statuses.get("burn",0))
		elif sk.key=="rush" and played_this_turn>=2:
			sc=1.20
		elif sk.key=="bud" and bud_rem==0:
			sc=2.4
		elif sk.key=="thorn":
			bonus_flat=float(a.statuses.get("thorns",0))*float(a.def)*0.55
	var val:float=float(a.atk)*sc*str_mult+bonus_flat
	if a.side=="enemy" and a.id==9 and hits>1: val+=1.0
	var factor:float=(0.75 if a.statuses.has("weak") else 1.0)*(1.3 if b.statuses.has("vulnerable") else 1.0)
	if a.side=="player":
		if "crisis" in a.powers and a.hp*5<a.max_hp*2: factor*=1.30
		if resonance(sk)=="boost": factor*=1.25
		if sk.key=="cut" and b.statuses.get("vulnerable",0)>0: factor*=1.20
		if sk.key=="roots":
			var deb_cnt:=0
			for st in ["burn","poison","weak","vulnerable"]:
				if b.statuses.get(st,0)>0: deb_cnt+=1
			factor*=(1.0+0.35*float(deb_cnt))
		if a.aim_buff: factor*=1.40
		if a.next_dmg_boost>0.0: factor*=(1.0+float(a.next_dmg_boost))
		if a.id==10 and a.first_heal_done: factor*=1.25
		if a.id==13 and a.aw and b.statuses.get("poison",0)>=maxi(6,roundi(float(a.atk)*0.7)):
			factor*=1.25
		if a.id==9 and a.aw and a.attacks==2:
			factor*=1.25
	if {"water":"fire","fire":"grass","grass":"water","blade":"flower","flower":"light","light":"blade"}.get(a.type)==b.get("type",""): factor*=1.08
	return maxi(1,roundi(val*factor))

func guard_value(a,sk,after_spend:bool=false) -> int:
	if a.side=="enemy":
		var ratio={"guard":1.,"parry":.55,"shell":2.6,"tough":1.,"regen":.7,"spine":.85}.get(sk.effect,0.)
		return roundi(float(a.def)*ratio*(1.0+0.10*float(a.statuses.get("tough",0)))) if ratio else 0
	var r:float={"guard":1.0,"bank_energy":1.0,"brace":1.0,"shell":1.8,"spine":1.0,"spring":0.7}.get(sk.key,0.0)
	if sk.key=="fast":
		r=1.6 if _enemy_incoming_raw(a,enemy)>=a.max_hp*0.25 else 0.8
	elif sk.key=="thorn" and not intent.is_empty():
		var atk_incoming:=intent.any(func(ek): return ek.hits>0)
		if atk_incoming: r=1.0

	return roundi(float(a.def)*r*(1.0+0.10*float(a.statuses.get("tough",0)))) if r>0.0 else 0

func add_status(u,key,n):
	if n<=0: return
	u.statuses[key]=mini({"strength":5,"tough":4,"thorns":5,"poison":10,"burn":10}.get(key,8),u.statuses.get(key,0)+n)

func lose(u,amount,label,events):
	var n=mini(amount,u.hp)
	if n>0:
		u.hp-=n
		popup(u,label+" −%d"%n,events)

# Both the intent preview and live actions use this resolver. Forecasts never consume RNG.
func special(a,b,k,events,forecast):
	if k in Data.POWERS:
		a.powers[k]=true
		popup(a,Data.MOVES[k][0],events)
	match k:
		"shatter":
			var amount=shatter_gain(a.shield)
			if amount>0:
				a.shield=0
				if not forecast:
					# 清盾可突破本轮累计回能预算，仍占用普通回能额度。
					shatter_used=true
					energy+=amount
					turn_total_energy+=amount
					popup(a,"星能 +%d"%amount,events)
		"furnace":
			block(a,b.statuses.get("burn",0),events)
			b.statuses.erase("burn")
		"antidote":
			heal(a,b.statuses.get("poison",0),events)
			b.statuses.erase("poison")
		"transfer","purify":
			for st in NEGATIVE:
				if not a.statuses.has(st): continue
				if k=="transfer": add_status(b,st,a.statuses[st])
				else: block(a,3,events,false)
				a.statuses.erase(st)
				if k=="transfer": break
		"double_fire","burnmark": add_status(b,"burn",3 if k=="burnmark" else b.statuses.get("burn",0))
		"double_poison","mist": add_status(b,"poison",3 if k=="mist" else b.statuses.get("poison",0))
		"echo": a.echo=true
		"reset":
			var keys=a.cd.keys()
			keys.reverse()
			for key in keys:
				if a.cd[key]>1:
					a.cd[key]=1
					break
		"compress": a.discount=true
		"evade": a.evade=true
		"riposte": a.riposte=true
		"offering":
			lose(a,4,"血契",events)
			a.next_dmg_boost=maxf(a.next_dmg_boost,.4)
	if k in ["blood_mana","offering"] and "pact" in a.powers and not a.paid:
		a.paid=true
		add_status(a,"strength",2)

func linked(a,b,sk,events,old_burn,old_poison,hits):
	if a.id==3 and not a.burn_passive_done and b.statuses.get("burn",0)>old_burn:
		a.burn_passive_done=true
		add_status(b,"burn",1)
	if "ember" in a.powers and b.statuses.get("burn",0)>old_burn and a.embers<3:
		a.embers+=1
		block(a,2,events,false)
	if b.statuses.get("poison",0)>old_poison:
		if "toxic" in a.powers: add_status(b,"poison",1)
		if a.id==13 and not a.get("extra_poison",false):
			a.extra_poison=true
			add_status(b,"poison",1)
	if hits>0:
		a.attacks+=1
		if a.attacks==3 and "chain" in a.powers: lose(b,5,"连击",events)


func _apply_action(a,b,sk,events,forecast:bool=false,extra_hits:int=0):
	if not forecast:
		if sk.key in Data.ONCE: a.spent[sk.key]=true
		elif sk.key not in ["hit","guard"]: a.used[sk.key]=true

	if a.side=="enemy":
		var eg_guard:=guard_value(a,sk)
		if eg_guard>0:
			a.shield+=eg_guard
			events.append({"type":"shield","side":a.side,"amount":eg_guard})
		match sk.effect:
			"focus": add_status(a,"strength",2)
			"tough": add_status(a,"tough",2)
			"regen": add_status(a,"regen",4)
			"thorns","spine": add_status(a,"thorns",2)
		var landed_e:=false
		for _hi in int(sk.hits):
			if a.hp<=0 or b.hp<=0: break
			var randomize_e:=not forecast and not tutorial
			if sk.effect!="sure" and (b.evade or (randomize_e and rng.randf()*100<b.dodge)):
				b.evade=false
				popup(b,"闪避",events)
				if b.id==1 and b.side=="player":
					lose(a,maxi(2,roundi(float(b.atk)*0.5)),"轻盈反击",events)
					add_status(a,"vulnerable",1)
					if b.aw and not b.dodge_energy_done:
						b.dodge_energy_done=true
						b.next_energy+=1
						popup(b,"下轮 +1 能",events)
				continue
			landed_e=true
			var dmg_e:=damage(a,b,sk)
			var mult_e:=1.0
			if randomize_e and rng.randf()*100<(a.crit+(10 if sk.effect=="gleam" else 0)):
				mult_e=1.5
				dmg_e=roundi(float(dmg_e)*mult_e)
			var ab_e:=mini(dmg_e,b.shield/2 if a.id==15 and b.statuses.has("vulnerable") else b.shield)
			b.shield-=ab_e
			var hit_e:=mini(b.hp,dmg_e-ab_e)
			b.hp-=hit_e
			events.append({"type":"hit","side":b.side,"hp_dmg":hit_e,"shield_dmg":ab_e,"broke_shield":ab_e>0 and b.shield==0,"mult":mult_e})
			if b.riposte and hit_e==0 and ab_e>0:
				b.riposte=false
				lose(a,6,"反击",events)
			if a.id==15 and ab_e>0 and b.shield==0 and a.aw: add_status(a,"strength",1)
			if b.side=="player" and not b.counter_done:
				if hit_e==0 and ab_e>0 and b.id==8 and b.aw:
					b.counter_done=true
					lose(a,roundi(float(b.def)*0.9),"重盾震击",events)
				if b.id==11:
					b.counter_done=true
					add_status(a,"burn",maxi(1,roundi(float(b.def)*0.20)))
					if b.aw:
						lose(a,roundi(float(b.def)*0.45),"熔壳灼反",events)
			var th_e:int=int(b.statuses.get("thorns",0))
			if th_e>0:
				lose(a,th_e*maxi(1,roundi(float(b.def)*0.16)),"荆棘",events)
		if landed_e:
			match sk.effect:
				"vulnerable": add_status(b,"vulnerable",2)
				"weak": add_status(b,"weak",2)
				"burn": add_status(b,"burn",maxi(2,roundi(float(a.atk)*0.35)))
				"poison": add_status(b,"poison",maxi(3,roundi(float(a.atk)*0.45)))
		return

	# === REWORKED PLAYER ACTION ===
	var ailments=NEGATIVE.filter(func(st): return b.statuses.has(st)).size()
	var old_burn=b.statuses.get("burn",0)
	var old_poison=b.statuses.get("poison",0)
	special(a,b,sk.key,events,forecast)
	var pre_shield:int=int(a.shield)
	var pre_aim:bool=bool(a.aim_buff)
	var hits:int=_skill_hits(a,b,sk,forecast)

	# Pre-hit effects & energy skills
	match sk.key:
		"wellspring":
			a.bonus_energy+=1
			popup(a,"每轮 +1 星能",events)
		"blood_mana":
			var hp_cost:=6
			a.hp=maxi(1,a.hp-hp_cost)
			popup(a,"借能 −%d"%hp_cost,events)
			if not forecast: _grant_energy(events,2)
		"gather":
			var deb_cnt:=0
			for st in ["burn","poison","weak","vulnerable"]:
				if b.statuses.get(st,0)>0: deb_cnt+=1
			if not forecast: _grant_energy(events, 2 if (deb_cnt>=2 or pre_shield>=roundi(float(a.def)*1.6)) else 1)
		"bank_energy":
			block(a,float(a.def)*1.0,events)
			a.next_energy+=2
			popup(a,"下轮 +2 星能",events)
		"brace":
			block(a,float(a.def)*1.0,events)
			add_status(a,"tough",2)
			a.retain_pct=maxf(float(a.retain_pct),0.40)
			popup(a,"壁垒留盾",events)
		"shell":
			if a.shield>0: a.shield=roundi(float(a.shield)*1.5)
			block(a,float(a.def)*1.8,events)
		"spine":
			block(a,float(a.def)*1.0,events)
			add_status(a,"thorns",2)
		"spring":
			block(a,float(a.def)*0.7,events)
			add_status(a,"regen",maxi(3,roundi(float(a.def)*0.40)))
		"bloom":
			for st in ["burn","poison","weak","vulnerable"]: a.statuses.erase(st)
			heal(a,ceili(float(a.max_hp)*0.24),events,true)
			if not attacked_this_turn:
				add_status(a,"regen",maxi(2,roundi(float(a.def)*0.30)))
		"aim":
			a.aim_buff=true
			popup(a,"蓄瞄 +40%",events)
		"focus":
			add_status(a,"strength",3 if turn==0 else 2)
		"guard":
			block(a,float(a.def)*1.0,events)
		"fast":
			var inc:=_enemy_incoming_raw(a,b)
			block(a,float(a.def)*(1.6 if inc>=a.max_hp*0.25 else 0.8),events)
		"thorn":
			if intent.any(func(ek): return ek.hits>0):
				block(a,float(a.def)*1.0,events)
	var base_dmg:=damage(a,b,sk,not forecast) if hits>0 else 0
	var detonated_burn:=false
	if sk.key=="wave":
		var used_sh:int=int(a.shield)/2
		a.shield-=used_sh
	elif sk.key=="meteor":
		var burns:int=int(b.statuses.get("burn",0))
		if burns>0:
			detonated_burn=true

	if hits>0:
		if sk.key=="meteor" and detonated_burn:
			b.statuses["burn"]=1
		if not forecast:
			attacked_this_turn=true
			a.aim_buff=false
			a.next_dmg_boost=0.0
		var landed:=false
		var any_crit:=false
		var any_broke:=false
		for _hi in hits:
			if a.hp<=0 or b.hp<=0: break
			var randomize:=not forecast and not tutorial
			var is_sure:bool=pre_aim or (sk.key in ["cut","moon"])
			if randomize and not is_sure and rng.randf()*100<b.dodge:
				popup(b,"闪避",events)
				continue
			landed=true
			var dmg:=base_dmg
			var mult:=1.0
			var crit_c:float=float(a.crit)+(10.0 if sk.key=="gleam" else 0.0)
			if randomize and rng.randf()*100<crit_c:
				var has_deb:=false
				for st in ["burn","poison","weak","vulnerable"]:
					if b.statuses.get(st,0)>0: has_deb=true
				mult=1.85 if (a.id==12 and has_deb) else 1.50
				dmg=roundi(float(dmg)*mult)
				any_crit=true
			var eff_sh:int=(int(b.shield)/2) if (a.id==15 and b.statuses.get("vulnerable",0)>0) else int(b.shield)
			var ab:=mini(dmg,eff_sh)
			b.shield-=ab
			var hit:=mini(b.hp,dmg-ab)
			b.hp-=hit
			var broke_this:bool=ab>0 and b.shield==0
			if broke_this: any_broke=true
			events.append({"type":"hit","side":b.side,"hp_dmg":hit,"shield_dmg":ab,"broke_shield":broke_this,"mult":mult})
			if sk.key=="sting": lose(b,b.statuses.get("poison",0),"蛰刺",events)
			elif sk.key=="roots": heal(a,ceili(float(hit)*0.40),events,true)
			var th_b:int=int(b.statuses.get("thorns",0))
			if th_b>0: lose(a,th_b*maxi(1,roundi(float(b.def)*0.16)),"荆棘",events)

		if landed:
			if a.id==12 and ailments>=2 and not a.crit_energy_done:
				a.crit_energy_done=true
				lose(b,2,"幻影",events)
				if a.aw and not forecast: _grant_energy(events,1)
			if a.id==9 and hits>=2 and not a.multi_bonus_used:
				if a.multi_bonus_armed:
					a.multi_bonus_used=true
				else:
					a.multi_bonus_armed=true
				if a.multi_bonus_used: a.multi_bonus_armed=false
			if a.id==3 and a.aw and detonated_burn and not forecast:
				_grant_energy(events,1)
			if any_crit:
				if a.id==1 and a.aw and not a.dodge_energy_done:
					a.dodge_energy_done=true
					a.next_energy+=1
					popup(a,"下轮 +1 能",events)
			if any_broke and a.id==15 and a.aw:
				add_status(a,"strength",1)
				popup(a,"破盾 力量+1",events)

			var p_stack:=maxi(3,roundi(float(a.atk)*0.65))
			var f_stack:=maxi(2,roundi(float(a.atk)*0.50))
			match sk.key:
				"crack":
					b.statuses["vulnerable"]=maxi(int(b.statuses.get("vulnerable",0)),2)
					if any_broke and not forecast: _grant_energy(events,1)
				"venom":
					add_status(b,"poison",p_stack)
				"surge":
					b.statuses["weak"]=maxi(int(b.statuses.get("weak",0)),2)
					if b.statuses.get("poison",0)>0 or b.statuses.get("burn",0)>0:
						var ext:=maxi(2,roundi(float(a.atk)*0.25))
						for st in ["burn","poison","weak","vulnerable"]:
							if b.statuses.get(st,0)>0:
								add_status(b,st,ext if st in ["burn","poison"] else 1)
				"fire":
					if b.statuses.get("burn",0)>0:
						add_status(b,"burn",maxi(2,roundi(float(f_stack)*0.65)))
						block(a,float(a.def)*1.0,events)
					else:
						b.statuses["burn"]=f_stack
				"gleam":
					if any_crit:
						var ext_g:=maxi(2,roundi(float(a.atk)*0.25))
						if b.statuses.get("burn",0)>0: add_status(b,"burn",ext_g)
						if b.statuses.get("vulnerable",0)>0: b.statuses["vulnerable"]+=2
				"sword_plume":
					b.statuses["vulnerable"]=maxi(int(b.statuses.get("vulnerable",0)),2)

	linked(a,b,sk,events,old_burn,old_poison,hits)

func can_echo(a,b,sk):
	return a.side=="player" and a.echo and _skill_hits(a,b,sk)==1 and sk.key not in Data.ONCE and sk.key!="wave"

func action_forecast(a,b,sk):
	var actor=a.duplicate(true)
	var target=b.duplicate(true)
	var repeats=can_echo(actor,target,sk)
	_apply_action(actor,target,sk,[],true)
	if repeats and actor.hp>0 and target.hp>0:
		actor.aim_buff=false
		actor.next_dmg_boost=0.
		_apply_action(actor,target,sk,[],true)
	return {"hp":b.hp-target.hp,"blocked":b.shield-target.shield,"self":actor.hp-a.hp}

func preview_text(a,b,sk):
	if not sk.key: return ""
	var parts:Array[String]=[]
	var hits:=_skill_hits(a,b,sk,true)
	var dmg:=damage(a,b,sk) if hits>0 else 0
	if dmg>0:
		var text:="%d×%d"%[dmg,hits] if hits>1 else "伤害%d"%dmg
		if a.side=="player" and (b.shield>0 or can_echo(a,b,sk) or ("chain" in a.powers and a.attacks==2) or a.id==12):
			var actual=action_forecast(a,b,sk)
			text="扣血%d"%actual.hp
		parts.append(text)
	var g:=guard_value(a,sk)
	if sk.key=="shell" and a.side=="player": return "格挡→%d"%(roundi(a.shield*1.5)+g)
	if g>0: parts.append("格挡%d"%g)
	if a.side=="player":
		match sk.key:
			"wellspring": parts.append("每轮+1能")
			"blood_mana": parts.append("+2能 耗6血")
			"gather":
				var dc:=0
				for st in ["burn","poison","weak","vulnerable"]:
					if b.statuses.get(st,0)>0: dc+=1
				parts.append("+2能" if (dc>=2 or a.shield>=roundi(float(a.def)*1.6)) else "+1能")
			"bank_energy": parts.append("下轮+2能")
			"brace": parts.append("坚韧2 留盾")
			"spine": parts.append("荆棘2")
			"spring":
				parts.append("再生3")
			"bloom": parts.append("净化 回%d"%mini(a.max_hp-a.hp,ceili(float(a.max_hp)*0.24)))
			"aim": parts.append("必中 +40%伤")
			"focus": parts.append("力量+%d"%(3 if turn==0 else 2))
			"crack": parts.append("易伤2")
			"venom":
				var ps:=maxi(3,roundi(float(a.atk)*0.65))+int("toxic" in a.powers)+int(a.id==13 and not a.get("extra_poison",false))
				parts.append("毒+%d"%ps)
			"fire":
				var fs:=maxi(2,roundi(float(a.atk)*0.50))
				var extra=int(a.id==3 and not a.burn_passive_done)
				parts.append("灼+%d 获盾"%(maxi(2,roundi(float(fs)*0.65))+extra) if b.statuses.get("burn",0)>0 else "灼烧+%d"%(fs+extra))
			"surge": parts.append("虚弱2")
			"meteor":
				if b.statuses.get("burn",0)>0: parts.append("引爆灼烧")
			"wave":
				if a.shield<2: parts.append("需有格挡")
	else:
		match sk.effect:
			"vulnerable": parts.append("易伤2")
			"weak": parts.append("虚弱2")
			"poison": parts.append("毒+%d"%maxi(3,roundi(float(a.atk)*0.45)))
			"burn": parts.append("灼+%d"%maxi(2,roundi(float(a.atk)*0.35)))
			"focus": parts.append("力量+2")
			"regen": parts.append("再生4")
			"thorns","spine": parts.append("荆棘2")
			"tough": parts.append("坚韧2")
			"gleam": parts.append("暴+10%")
	if sk.key=="mirror":
		if sk.key in a.powers: return "反击%d · %d/2"%[Data.MIRROR_DAMAGE,a.blocks]
		return "每2次格挡反击%d"%Data.MIRROR_DAMAGE
	if sk.key in Data.POWERS: return "本场持续"
	if a.side=="player":
		match sk.key:
			"shatter": return "清盾 回%d能"%shatter_gain(a.shield)
			"furnace": return "格挡+%d"%b.statuses.get("burn",0)
			"antidote": return "回血%d"%mini(a.max_hp-a.hp,b.statuses.get("poison",0))
			"double_fire": return "灼烧→%d"%mini(10,b.statuses.get("burn",0)*2)
			"double_poison": return "中毒翻倍"
			"echo": return "下次单段×2"
			"reset": return "缩短冷却"
			"compress": return "下招省1能"
			"offering": return "扣4血 增伤40%"
			"riposte": return "全挡反击6"
			"evade": return "闪避一段"
			"transfer": return "转移负面"
			"purify": return "净化获盾"
	if sk.key=="sting" and not b.shield and not can_echo(a,b,sk): parts.append("引毒%d"%b.statuses.get("poison",0))
	if parts.is_empty(): return sk.desc
	return " ".join(parts)

func decay(u,key):
	if not u.statuses.has(key): return
	u.statuses[key]-=1
	if u.statuses[key]<=0: u.statuses.erase(key)

func tick(u,events,opp=null):
	if u.hp<=0: return
	var st=u.statuses
	var p_dmg:int=int(st.get("poison",0))
	if p_dmg>0:
		lose(u,p_dmg,"中毒",events)
		if opp!=null and opp.side=="player" and opp.id==13 and opp.hp>0:
			heal(opp,maxi(1,roundi(float(p_dmg)*0.30)),events,false)
	var b_stacks:int=int(st.get("burn",0))
	if b_stacks>0:
		lose(u,b_stacks*2,"灼烧",events)
	heal(u,int(st.get("regen",0)),events,false)
	for key in ["poison","burn","regen","weak"]: decay(u,key)

func enemy_guard(a,events):
	if a.id==0 and a.hp>0 and intent.reduce(func(total,sk): return total+sk.cost,0)==3:
		block(a,2,events,false)

func get_enemy_intent():
	var a=enemy.duplicate(true)
	var b=player.duplicate(true)
	var names=[]
	var desc=[]
	var details=[]
	var icons=[]
	var events=[]
	tick(b,events)
	var tick_loss=player.hp-b.hp
	a.shield=mini(a.shield,roundi(float(a.def))) if blade_pending else 0
	for sk in intent:
		if not b.hp or not a.hp: break
		names.append(sk.name)
		desc.append(preview_text(a,b,sk))
		var icon="hit" if sk.hits else sk.key
		var text=desc.back().trim_prefix("伤害").trim_prefix("格挡")
		icons.append([icon,text if text else sk.name])
		var hp_before=b.hp
		var before=b.shield
		_apply_action(a,b,sk,events,true)
		details.append("%s    %s    格挡抵消 %d    扣血 %d"%[sk.name,desc.back(),before-b.shield,hp_before-b.hp])
	var guard_before=a.shield
	enemy_guard(a,events)
	if a.shield>guard_before:
		desc.append("格挡+%d"%(a.shield-guard_before))
		icons.append(["guard","+%d"%(a.shield-guard_before)])
	return {"icons":icons,"details":details,"tick_loss":tick_loss,"name":" → ".join(names),"desc":"  /  ".join(desc),"est_dmg":player.hp-b.hp,"heavy":b.hp==0,"hp":b.hp}

func check_end():
	var alive=party.values().any(func(u): return u.hp>0)
	finished=captured or not alive or enemy.hp<=0
	won=captured or (enemy.hp<=0 and alive)

func star_guard(events):
	if energy==0 and "circuit" in player.powers and not player.cycled:
		player.cycled=true
		player.next_energy+=1
	if player.id==0 and energy==0 and not player.passive and player.hp>0:
		player.passive=true
		block(player,float(player.def)*0.5,events,false)
		if player.aw:
			player.next_dmg_boost=maxf(player.next_dmg_boost,0.20)
			popup(player,"觉醒 下招+20%",events)

func execute_turn(i:int)->Dictionary:
	if not can_cast(i): return {"ok":false}
	var pre=_snapshot()
	var beats:Array[Dictionary]=[]
	var events:Array[Dictionary]=[]
	var sk=player.skills[i]
	participate()
	var cost=cost_of(sk)
	var bonus=resonance(sk)
	var repeat_hit=can_echo(player,enemy,sk)
	energy-=cost
	if sk.cost>int(bonus=="discount") and i>=2: player.discount=false
	if sk.key in Data.CD:
		player.cd[sk.key]=Data.CD[sk.key]+1-int(bonus=="haste")
	_run_action_beat(player,enemy,sk,events,beats)
	if bonus=="ward": block(player,3,beats.back().events,false)
	if bonus=="life": heal(player,2,beats.back().events,false)
	if bonus!="":
		popup(player,"共鸣 "+RES_LABEL[bonus],beats.back().events)
	if repeat_hit:
		player.echo=false
		if player.hp>0 and enemy.hp>0:
			_run_action_beat(player,enemy,sk,events,beats)
	if bonus!="":
		resonant=""
		blessing=""
	played_this_turn+=1
	star_guard(beats.back().events)
	beats.back().snap=_snapshot()
	check_end()
	awaken_if_needed(beats)
	return {"ok":true,"pre_snap":pre,"beats":beats,"summary":sk.name+"  ·  "+("星能用完了，可用药或结束回合" if energy==0 else "还可继续行动")}

func can_item(key):
	if finished or preview or player.hp<=0: return false
	if key.begins_with("ball"): return not elite and enemy.id!=15 and energy>=2
	if potions: return false
	if key.begins_with("hp"): return player.hp<player.max_hp
	return key.begins_with("en") and energy<Data.TURN_ENERGY_CAP

func item_turn(key,amount,success):
	if not can_item(key): return {"ok":false}
	var pre=_snapshot()
	var events=[]
	var summary="本轮已使用药水"
	participate()
	if key.begins_with("ball"):
		energy-=2
		star_guard(events)
		captured=success
		summary="捕获成功！" if success else "捕获失败，星灵挣脱了！"
	else:
		potions+=1
		if key.begins_with("hp"): heal(player,amount,events,false)
		else:
			var room:=maxi(0,Data.TURN_ENERGY_CAP-energy)
			energy+=mini(int(amount),room)
	check_end()
	return {"ok":true,"pre_snap":pre,"beats":[{"beat_type":"eot","snap":_snapshot(),"events":events}],"summary":summary}

func end_turn():
	if finished or player.hp<=0: return {"ok":false}
	var pre=_snapshot()
	var beats:Array[Dictionary]=[]
	var events:Array[Dictionary]=[]
	participate()
	tick(player,events)
	decay(enemy,"vulnerable")
	enemy.shield=mini(enemy.shield,roundi(float(enemy.def))) if blade_pending else 0
	enemy.passive=false
	enemy.used.clear()
	if events or pre.e_shield: beats.append({"beat_type":"eot","snap":_snapshot(),"events":events.duplicate()})
	for sk in intent:
		if player.hp<=0 or enemy.hp<=0: break
		_run_action_beat(enemy,player,sk,events,beats)
	var dots=[]
	if player.hp>0: enemy_guard(enemy,dots)
	tick(enemy,dots,player)
	for u in party.values():
		if is_same(u,player): u.shield=floori(float(u.shield)*float(u.retain_pct))
		for key in u.cd.keys():
			u.cd[key]-=1
			if u.cd[key]<=0: u.cd.erase(key)
		u.evade=false
		u.riposte=false
		u.paid=false
		u.cycled=false
		u.echo=false
		u.attacks=0
		u.embers=0
		u.extra_poison=false
		u.used.clear()
		u.passive=false
		u.first_heal_done=false
		u.burn_passive_done=false
		u.multi_bonus_armed=false
		u.multi_bonus_used=false
		u.crit_energy_done=false
		u.dodge_energy_done=false
		u.counter_done=false
		if u.overflow_str>0:
			add_status(u,"strength",int(u.overflow_str))
			u.overflow_str=0
		if is_same(u,player): decay(u,"vulnerable")
	turn+=1
	swapped=false
	shatter_used=false
	potions=0
	played_this_turn=0
	attacked_this_turn=false
	var next_cap:=mini(Data.TURN_ENERGY_CAP, Data.MAX_ENERGY + int(player.bonus_energy) + int(player.next_energy))
	player.next_energy=0
	energy=next_cap
	turn_total_energy=next_cap
	check_end()
	if dots: beats.append({"beat_type":"eot","events":dots,"snap":_snapshot()})
	awaken_if_needed(beats)
	if not finished:
		plan()
		roll_resonance()
	return {"ok":true,"pre_snap":pre,"beats":beats,"summary":"第 %d 轮  ·  星能已补满"% (turn+1)}
