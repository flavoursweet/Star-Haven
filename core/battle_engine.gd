extends RefCounted
class_name BattleEngine

const Data = preload("res://core/battle_data.gd")

var player: Dictionary = {}
var enemy: Dictionary = {}
var energy: int = 0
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


func _run_action_beat(actor: Dictionary, target: Dictionary, skill: Dictionary, events: Array[Dictionary], beats: Array[Dictionary]) -> void:
	var start_idx := events.size()
	_apply_action(actor, target, skill, events)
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
		"heavy": bool(skill.get("heavy", false) or int(skill.get("cost", 0)) >= 3),
		"hit": hit_ev,
		"events": step_evs,
		"snap": _snapshot(),
	})


var party={}
var active=0
var rng=RandomNumberGenerator.new()
var swapped=false
var potions=0
var intent=[]
var captured=false
const GATE_LEVEL=18
var gate=false
var blade_pending=false
var preview=false
var tutorial=false
var participants=[]

# Each row is a complete, ordered enemy turn. Draw only at round boundaries.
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

func unit(k,lv,side,keys):
	var u=Data.get_pet(k,lv)
	# shield is the stage's existing wire name for temporary block.
	u.merge({"side":side,"shield":0,"statuses":{},"skills":[],"used":{},"spent":{},"passive":false})
	if k==2: u.shield=u.def
	if k==8: u.statuses.tough=2
	if k==11: u.statuses.thorns=2
	for key in ["hit","guard"]+keys: u.skills.append(Data.skill(key,u.type))
	while u.skills.size()<6: u.skills.append(Data.skill("",u.type))
	return u

func begin(roster,k,trial=false,challenge=false):
	gate=challenge and k==15 and not trial
	blade_pending=false
	party.clear()
	participants.clear()
	finished=false
	won=false
	captured=false
	preview=trial
	swapped=false
	potions=0
	turn=0
	energy=Data.MAX_ENERGY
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
	tutorial=k==1 and roster.wins==0 and not trial
	enemy=unit(k,lv,"enemy",Data.SETS[k].slice(0,4))
	if tutorial:
		enemy.max_hp=18
		enemy.atk=3
	elif lv>=5:
		enemy.max_hp=roundi(enemy.hp*{3:1.,8:.96,11:1.1,12:1.09,15:1.08}.get(k,1.12))
		enemy.atk=roundi(enemy.atk*{3:1.,8:1.,11:1.,12:1.,15:1.}.get(k,1.08))
	enemy.hp=enemy.max_hp
	plan()

func awaken_if_needed(beats):
	if not gate or finished or enemy.get("phase2_done",false) or enemy.hp*2>enemy.max_hp: return
	enemy.phase2_done=true
	enemy.atk+=2
	blade_pending=true
	var events=[]
	block(enemy,10,events)
	popup(enemy,"攻击 +2",events)
	beats.append({"beat_type":"phase2","name":"剑羽觉醒","snap":_snapshot(),"events":events})

func plan():
	if blade_pending:
		intent=[Data.skill("sword_plume",enemy.type)]
		blade_pending=false
		return
	var choices=[]
	for pattern in PATTERNS[enemy.id]:
		var valid=true
		for key in pattern.split(" "):
			if key in enemy.spent: valid=false
		if valid: choices.append(pattern)
	var pick="hit" if tutorial else choices[rng.randi_range(0,choices.size()-1)]
	intent=[]
	for key in pick.split(" "): intent.append(Data.skill(key,enemy.type))

func can_cast(i:int)->bool:
	if finished or player.hp<=0 or i<0 or i>=player.skills.size(): return false
	var sk=player.skills[i]
	return sk.cost<=energy and sk.key not in player.used and sk.key not in player.spent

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
	player=party[id]
	return true

func popup(u,text,events):
	events.append({"type":"popup","side":u.side,"text":text,"color":"ffe599"})

func heal(u,amount,events):
	var delta=mini(u.max_hp-u.hp,amount)
	if delta>0 and u.hp>0:
		u.hp+=delta
		popup(u,"+%d"%delta,events)

func block(u,amount,events):
	u.shield+=amount
	events.append({"type":"shield","side":u.side,"amount":amount})
	if u.id==10 and not u.passive:
		heal(u,2,events)
		u.passive=true

func damage(a,b,sk):
	if not sk.hits: return 0
	var value=roundi(a.atk*sk.scale)+a.statuses.get("strength",0)
	if sk.effect=="wave": value+=a.shield
	if a.id==9 and sk.hits>1: value+=1
	if a.id==3 and b.statuses.has("burn"): value+=2
	var factor=.75 if a.statuses.has("weak") else 1.
	if b.statuses.has("vulnerable"): factor*=1.5
	return maxi(1,roundi(value*factor))

func guard_value(a,sk):
	var ratio={"guard":1.,"parry":.55,"shell":2.6,"tough":1.,"regen":.7,"spine":.85}.get(sk.effect,0.)
	return roundi(a.def*ratio)+a.statuses.get("tough",0) if ratio else 0

func add_status(u,key,n):
	u.statuses[key]=u.statuses.get(key,0)+n

func lose(u,amount,label,events):
	var n=mini(amount,u.hp)
	if n>0:
		u.hp-=n
		popup(u,label+" −%d"%n,events)

# Both the intent preview and live actions use this resolver. Forecasts never consume RNG.
func _apply_action(a,b,sk,events,forecast=false):
	if sk.key in Data.ONCE: a.spent[sk.key]=true
	elif sk.key not in ["hit","guard"]: a.used[sk.key]=true
	var guard=guard_value(a,sk)
	if guard: block(a,guard,events)
	match sk.effect:
		"strength": add_status(a,"strength",2)
		"tough": add_status(a,"tough",2)
		"regen": add_status(a,"regen",4)
		"thorns","spine": add_status(a,"thorns",2)
		"heal":
			for key in ["burn","poison","weak","vulnerable"]: a.statuses.erase(key)
			heal(a,ceili(a.max_hp*.24),events)
	var landed=false
	for i in sk.hits:
		if a.hp<=0 or b.hp<=0: break
		var randomize=not forecast and not tutorial
		if randomize and sk.effect!="sure" and rng.randf()*100<b.dodge:
			popup(b,"闪避",events)
			if b.id==1: lose(a,2,"反击",events)
			continue
		landed=true
		var crit=randomize and rng.randf()*100<a.crit+(30 if sk.effect=="gleam" else 0)
		var mult=1.5 if crit else 1.
		var value=roundi(damage(a,b,sk)*mult)
		var absorbed=mini(value,b.shield)
		b.shield-=absorbed
		var hit=mini(b.hp,value-absorbed)
		b.hp-=hit
		events.append({"type":"hit","side":b.side,"hp_dmg":hit,"shield_dmg":absorbed,"broke_shield":absorbed>0 and b.shield==0,"mult":mult})
		if sk.effect=="drain": heal(a,ceili(hit*.3),events)
		lose(a,b.statuses.get("thorns",0),"荆棘",events)
	if landed:
		match sk.effect:
			"vulnerable","weak","burn": b.statuses[sk.effect]=2
			"poison": add_status(b,"poison",6 if a.id==13 else 4)

func action_forecast(a,b,sk):
	var actor=a.duplicate(true)
	var target=b.duplicate(true)
	_apply_action(actor,target,sk,[],true)
	return {"hp":b.hp-target.hp,"blocked":b.shield-target.shield,"self":actor.hp-a.hp}

func preview_text(a,b,sk):
	if not sk.key: return ""
	var dmg=damage(a,b,sk)
	var parts=[]
	if dmg:
		var text="%d×%d"%[dmg,sk.hits] if sk.hits>1 else "伤害%d"%dmg
		if a.side=="player" and b.shield>0:
			var actual=action_forecast(a,b,sk)
			text="扣血%d"%actual.hp
		parts.append(text)
	var guard=guard_value(a,sk)
	if guard: parts.append("格挡%d"%guard)
	match sk.effect:
		"drain":
			var gain=mini(a.max_hp-a.hp,ceili(clampi(dmg-b.shield,0,b.hp)*.3))
			if gain>0: parts.append("回%d"%gain)
		"weak": parts.append("虚弱2")
		"vulnerable": parts.append("易伤2")
		"poison": parts.append("毒%d"%(6 if a.id==13 else 4))
		"burn": parts.append("灼烧2")
		"strength": parts.append("力量+2")
		"regen": parts.append("再生4")
		"thorns","spine": parts.append("荆棘2")
		"tough": parts.append("坚韧2")
		"heal": parts.append("净化 回%d"%mini(a.max_hp-a.hp,ceili(a.max_hp*.24)))
		"sure": parts.append("必中")
		"gleam": parts.append("暴+30%")
	return " ".join(parts)

func decay(u,key):
	if not u.statuses.has(key): return
	u.statuses[key]-=1
	if u.statuses[key]<=0: u.statuses.erase(key)

func tick(u,events):
	if u.hp<=0: return
	var st=u.statuses
	lose(u,st.get("poison",0),"中毒",events)
	if st.has("burn"): lose(u,3,"灼烧",events)
	heal(u,st.get("regen",0),events)
	for key in ["poison","burn","regen","weak"]: decay(u,key)

func enemy_guard(a,events):
	if a.id==0 and a.hp>0 and intent.reduce(func(total,sk): return total+sk.cost,0)==3:
		block(a,2,events)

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
	a.shield=mini(a.shield,10) if blade_pending else 0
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
		desc.append("格挡+2")
		icons.append(["guard","+2"])
	return {"icons":icons,"details":details,"tick_loss":tick_loss,"name":" → ".join(names),"desc":"  /  ".join(desc),"est_dmg":player.hp-b.hp,"heavy":b.hp==0,"hp":b.hp}

func check_end():
	var alive=party.values().any(func(u): return u.hp>0)
	finished=captured or not alive or enemy.hp<=0
	won=captured or (enemy.hp<=0 and alive)

func star_guard(events):
	if player.id==0 and energy==0 and not player.passive and player.hp>0:
		player.passive=true
		block(player,2,events)

func execute_turn(i:int)->Dictionary:
	if not can_cast(i): return {"ok":false}
	var pre=_snapshot()
	var beats:Array[Dictionary]=[]
	var events:Array[Dictionary]=[]
	var sk=player.skills[i]
	participate()
	energy-=sk.cost
	_run_action_beat(player,enemy,sk,events,beats)
	star_guard(beats.back().events)
	beats.back().snap=_snapshot()
	check_end()
	awaken_if_needed(beats)
	return {"ok":true,"pre_snap":pre,"beats":beats,"summary":sk.name+"  ·  "+("星能用完了，可用药或结束回合" if energy==0 else "还可继续行动")}

func can_item(key):
	if finished or preview or player.hp<=0: return false
	if key.begins_with("ball"): return enemy.id!=15 and energy>=2
	if potions: return false
	if key.begins_with("hp"): return player.hp<player.max_hp
	return key.begins_with("en") and energy<Data.MAX_ENERGY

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
		if key.begins_with("hp"): heal(player,amount,events)
		else: energy=mini(Data.MAX_ENERGY,energy+int(amount))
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
	# Keep unspent awakening guard through the telegraphed round.
	enemy.shield=mini(enemy.shield,10) if blade_pending else 0
	enemy.passive=false
	enemy.used.clear()
	if events or pre.e_shield: beats.append({"beat_type":"eot","snap":_snapshot(),"events":events.duplicate()})
	for sk in intent:
		if player.hp<=0 or enemy.hp<=0: break
		_run_action_beat(enemy,player,sk,events,beats)
	var dots=[]
	if player.hp>0: enemy_guard(enemy,dots)
	tick(enemy,dots)
	for u in party.values():
		u.shield=0
		u.used.clear()
		u.passive=false
		decay(u,"vulnerable")
	turn+=1
	swapped=false
	potions=0
	energy=Data.MAX_ENERGY
	check_end()
	if dots: beats.append({"beat_type":"eot","events":dots,"snap":_snapshot()})
	awaken_if_needed(beats)
	if not finished: plan()
	return {"ok":true,"pre_snap":pre,"beats":beats,"summary":"第 %d 轮  ·  星能已补满"%(turn+1)}
