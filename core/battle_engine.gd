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
var intent={}
var captured=false
var preview=false
var tutorial=false
var participants=[]
var guarding=false

func unit(k,lv,side,keys):
	var u=Data.get_pet(k,lv)
	u.merge({"side":side,"shield":0,"statuses":{},"skills":[],"charge":2 if k==9 else 1})
	if k==2: u.shield=ceili(u.hp*.12)
	for key in ["hit","guard"]+keys: u.skills.append(Data.skill(key,u.type))
	while u.skills.size()<6: u.skills.append(Data.skill("",u.type))
	return u

func begin(roster,k,trial=false):
	party.clear()
	participants.clear()
	finished=false
	won=false
	captured=false
	preview=trial
	swapped=false
	potions=0
	turn=0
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
	energy=player.charge
	var lv=Data.LEVELS[k]
	tutorial=k==1 and roster.wins==0
	enemy=unit(k,lv,"enemy",["fast","sword_plume","cut","moon"] if k==15 else Data.SCHOOLS[Data.SPEC[k][8]])
	if lv in [3,5]:
		enemy.max_hp=roundi(enemy.max_hp*.92)
		enemy.hp=enemy.max_hp
	elif lv>5:
		# The tortoise already punishes every hit. Give the deer a stronger opener.
		var strength={10:1.22,11:1.06,12:1.18,13:1.12}.get(k,1.12)
		enemy.atk=roundi(enemy.atk*strength)
		enemy.max_hp=roundi(enemy.max_hp*(1.06 if k==11 else 1.1))
		enemy.hp=enemy.max_hp
	if tutorial:
		enemy.hp=18
		enemy.max_hp=18
		enemy.atk=4
	plan()

func plan():
	var key="hit"
	var school=["fast","sword_plume","cut","bloom","thorn","moon"] if enemy.id==15 else Data.SCHOOLS[Data.SPEC[enemy.id][8]]
	if not tutorial:
		if enemy.charge>=5: key=school[5]
		elif enemy.charge==4 and enemy.level>=10 and player.hp>enemy.atk*2: key="hit"
		elif enemy.charge>=3: key=school[4]
		elif enemy.hp<enemy.max_hp*.4 and "bloom" in school and enemy.charge>=2 and turn%3!=0 and not enemy.get("healed",false): key="bloom"
		elif turn%4==1 and enemy.level>=5: key="focus"
		elif turn%4==2 and enemy.charge>=2: key=school[2]
		elif turn==0 and enemy.charge>=1: key=school[0] if enemy.id!=2 else "hit"
	intent=Data.skill(key,enemy.type)

func damage(a,b,sk):
	var defense=b.def*(.65 if b.statuses.has("def_down") else 1.)
	var value=sk.power*.01*a.atk*2.*a.atk/(a.atk+defense)
	if b.id==8 and b.hp*2<b.max_hp: value*=.8
	if guarding and b.side=="player": value*=.6
	return maxi(1,roundi(value)) if sk.power>0 else 0

func get_enemy_intent()->Dictionary:
	var move=intent.duplicate()
	move.est_dmg=damage(enemy,player,move)
	return move

func can_cast(i:int)->bool:
	return not finished and player.hp>0 and i>=0 and i<player.skills.size() and player.skills[i].cost<=energy

func can_switch(id):
	return not finished and id!=active and id in party and party[id].hp>0 and (player.hp<=0 or (not swapped and energy>=2))

func switch_to(id):
	if not can_switch(id): return false
	if player.hp>0:
		energy-=2
		swapped=true
		if active not in participants: participants.append(active)
	player.charge=energy
	active=id
	player=party[id]
	energy=player.charge
	return true

func popup(u,text,events):
	events.append({"type":"popup","side":u.side,"text":text,"color":"ffe599"})

func heal(u,amount,events):
	var delta=mini(u.max_hp-u.hp,amount)
	if delta>0 and u.hp>0:
		u.hp+=delta
		popup(u,"+%d"%delta,events)

func _apply_action(a,b,sk,events):
	a.charge=clampi(a.charge+sk.gain-sk.cost,0,5)
	energy=player.charge
	match sk.effect:
		"guard":
			guarding=true
			if a.id==10: heal(a,ceili(a.max_hp*.08),events)
		"shield":
			a.shield=ceili(a.max_hp*.28)
			events.append({"type":"shield","side":a.side,"amount":a.shield})
		"heal":
			a.healed=true
			a.statuses.clear()
			heal(a,ceili(a.max_hp*.32),events)
	if sk.power==0: return
	if not tutorial and sk.effect!="sure" and rng.randf()*100<b.dodge:
		popup(b,"闪避",events)
		return
	var value=damage(a,b,sk)
	var crit=not tutorial and rng.randf()*100<a.crit
	if crit: value=roundi(value*(1.9 if a.id==12 else 1.5))
	var absorbed=mini(value,b.shield)
	b.shield-=absorbed
	var hit=mini(b.hp,value-absorbed)
	b.hp-=hit
	events.append({"type":"hit","side":b.side,"hp_dmg":hit,"shield_dmg":absorbed,"broke_shield":absorbed>0 and b.shield==0,"mult":1.5 if crit else 1.})
	if hit==0: return
	match sk.effect:
		"break": b.statuses.def_down=3
		"burn": b.statuses.burn=2
		"steal":
			b.charge=maxi(0,b.charge-1)
			energy=player.charge
		"drain": heal(a,ceili(hit*.3),events)
	if a.id==13: heal(a,ceili(hit*.15),events)
	if b.id==11:
		var reflected=maxi(1,roundi(hit*.15))
		a.hp=maxi(0,a.hp-reflected)
		popup(a,"反伤 −%d"%reflected,events)

func execute_turn(i:int)->Dictionary:
	if not can_cast(i): return {"ok":false}
	return resolve(player.skills[i])

func item_turn(key,amount,success):
	if finished or player.hp<=0: return {"ok":false}
	var pre=_snapshot()
	if key.begins_with("hp"):
		player.hp=mini(player.max_hp,player.hp+amount)
	elif key.begins_with("en"):
		energy=mini(5,energy+amount)
		player.charge=energy
	elif success:
		captured=true
		won=true
		finished=true
		if active not in participants: participants.append(active)
		return {"ok":true,"pre_snap":pre,"beats":[],"summary":"捕获成功！"}
	if not key.begins_with("ball"): potions+=1
	var result=resolve({})
	result.pre_snap=pre
	result.beats.push_front({"beat_type":"eot","snap":result.item_snap,"events":[]})
	result.summary="捕获失败，星灵挣脱了！" if key.begins_with("ball") else "已使用药水，本场还可用 %d 次"%(3-potions)
	return result

func resolve(sk):
	var pre=_snapshot()
	var beats:Array[Dictionary]=[]
	var events:Array[Dictionary]=[]
	if active not in participants: participants.append(active)
	var first=not sk.is_empty() and (sk.effect in ["fast","guard"] or (intent.effect!="fast" and player.spd>=enemy.spd))
	if first: _run_action_beat(player,enemy,sk,events,beats)
	if player.hp>0 and enemy.hp>0 and enemy.charge>=intent.cost:
		_run_action_beat(enemy,player,intent,events,beats)
	if not first and not sk.is_empty() and player.hp>0 and enemy.hp>0 and player.charge>=sk.cost:
		_run_action_beat(player,enemy,sk,events,beats)
	var end_events=[]
	if enemy.hp>0 and player.hp>0:
		for u in [player,enemy]:
			if u.statuses.has("burn"):
				var burn=ceili(u.max_hp*.07)
				u.hp=maxi(0,u.hp-burn)
				popup(u,"灼烧 −%d"%burn,end_events)
			if u.id==0: heal(u,ceili(u.max_hp*.05),end_events)
			for status in u.statuses.keys():
				u.statuses[status]-=1
				if u.statuses[status]<=0: u.statuses.erase(status)
	if not end_events.is_empty(): beats.append({"beat_type":"eot","snap":_snapshot(),"events":end_events})
	turn+=1
	swapped=false
	guarding=false
	var alive=false
	for u in party.values():
		if u.hp>0: alive=true
	finished=not alive or enemy.hp<=0
	won=enemy.hp<=0 and alive
	if not finished: plan()
	return {"ok":true,"beats":beats,"pre_snap":pre,"item_snap":pre,"summary":"第 %d 回合  ·  %s  /  %s"%[turn,sk.get("name","道具"),pre_move(beats)]}

func pre_move(beats):
	for beat in beats:
		if beat.get("side","")=="enemy": return beat.skill_name
	return "对方未行动"
