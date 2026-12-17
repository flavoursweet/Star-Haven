extends SceneTree
const Growth=preload("res://core/growth.gd")
const D=Growth.D
const Battle=preload("res://core/battle_engine.gd")
const Icons=preload("res://ui/skill_icons.gd")
var b=Battle.new()
var r=Growth.new()
var checks=0
var errors=0
func check(ok,msg):
	checks+=1
	if not ok:
		print("FAIL ",msg)
		errors+=1

func begin(k=2):
	b.begin(r,k)
	b.resonant=""
	b.enemy.crit=0
	b.enemy.dodge=0
	b.player.crit=0
	b.player.dodge=0

func _initialize():
	r.rng.seed=102
	b.rng.seed=123
	r.setup(null)
	r.wins=1
	var captain=r.captain()
	r.gain(captain,880)
	captain.slots=["bud","flurry","focus","shell"]
	for key in D.MOVES:
		check(Icons.texture(key)!=null,"texture "+key)
		var sk=D.skill(key,"grass")
		check(sk.cost in [0,1,2,3],"cost "+key)
		begin()
		b.player.hp=50
		b.enemy.hp=100
		b.enemy.max_hp=100
		b.tutorial=true
		var expected=b.action_forecast(b.player,b.enemy,sk)
		b.player.skills[2]=sk
		b.execute_turn(2)
		check(100-b.enemy.hp==expected.hp and b.player.hp-50==expected.self,"action "+key)
	for k in D.ROSTER_IDS:
		for pattern in Battle.PATTERNS[k]:
			begin(k)
			b.tutorial=true
			b.intent=[]
			var cost=0
			for key in pattern.split(" "):
				var sk=b.enemy_skill(key,b.enemy.type)
				cost+=sk.cost
				b.intent.append(sk)
			check(cost<=3,"legal intent "+pattern)
			b.player.shield=7
			b.player.statuses={"burn":1,"poison":2,"regen":1,"vulnerable":1}
			b.enemy.statuses.weak=1
			var p_hp0=b.player.hp
			var state=b.rng.state
			var predicted=b.get_enemy_intent()
			check(state==b.rng.state and b.player.shield==7 and b.player.hp==p_hp0,"pure preview")
			b.end_turn()
			check(predicted.hp==b.player.hp,"forecast "+pattern)
	begin()
	var p_max=b.player.max_hp
	check(b.energy==3 and b.turn==0 and b.player.hp==p_max,"opener")
	var pre=b.enemy.hp
	var g_one=b.guard_value(b.player,b.player.skills[1])
	b.execute_turn(1)
	b.execute_turn(1)
	b.execute_turn(1)
	check(b.player.shield==3*g_one+roundi(float(b.player.def)*0.5) and b.energy==0 and b.enemy.hp==pre and b.turn==0,"stack block and manual end")
	if b.player.aw: check(b.player.next_dmg_boost==0.20,"qiqi aw next boost")
	check(not b.can_item("ball1") and not b.can_cast(0),"empty")
	b.item_turn("en3",3,false)
	check(b.energy==3 and b.turn==0 and not b.can_item("hp1"),"potion")
	b.execute_turn(4)
	check(not b.can_cast(4) and b.player.statuses.strength==3,"focus")
	b.end_turn()
	check(b.turn==1 and b.energy==3 and b.player.shield==0 and not b.can_cast(4),"reset")
	b.execute_turn(2)
	check(not b.can_cast(2) and b.can_cast(0),"skill limit")
	b.end_turn()
	check(b.can_cast(2),"skill recharge")
	begin()
	b.item_turn("ball1",1,false)
	check(b.energy==1 and not b.finished and b.turn==0,"ball failure")
	begin()
	b.item_turn("ball1",1,true)
	check(b.energy==1 and b.finished and b.won and b.captured,"capture")
	begin()
	b.player.max_hp=54
	b.player.hp=54
	b.player.statuses={"poison":5,"burn":2,"regen":4,"weak":2,"strength":1}
	b.tick(b.player,[])
	check(b.player.hp==49 and b.player.statuses=={"poison":4,"burn":1,"regen":3,"weak":1,"strength":1},"ticks")
	begin()
	b.enemy.shield=0
	b.enemy.hp=100
	b.enemy.max_hp=100
	b.player.crit=100
	b.enemy.statuses.thorns=2
	var fl_dmg=roundi(float(b.damage(b.player,b.enemy,b.player.skills[3]))*1.5)
	var th_ret=2*maxi(1,roundi(float(b.enemy.def)*0.16))
	var p_start=b.player.hp
	var result=b.execute_turn(3)
	check(b.player.hp==p_start-2*th_ret and result.beats[0].events.size()==4 and b.enemy.hp==100-2*fl_dmg,"crit 2 hits and thorns")
	begin()
	b.enemy.dodge=100
	var hp=b.enemy.hp
	b.execute_turn(0)
	check(b.enemy.hp==hp,"dodge")
	b.player.skills[2]=D.skill("aim","light")
	b.execute_turn(2)
	check(b.enemy.hp==hp,"aim setup")
	b.execute_turn(0)
	check(b.enemy.hp<hp,"sure hit")
	begin()
	b.player.statuses.tough=2
	b.execute_turn(1)
	check(b.player.shield==roundi(float(b.player.def)*1.2),"tough")
	b.player.statuses.weak=2
	b.enemy.statuses.vulnerable=1
	check(b.damage(b.player,b.enemy,b.player.skills[0])==maxi(1,roundi(float(b.player.atk)*0.75*1.3)),"multipliers")
	# New V3.1 mechanics: 0-cost energy, 5-energy cap, bud exact-0, burn meteor, deer Lv.10 overflow
	begin()
	b.player.skills[2]=D.skill("wellspring","light")
	b.player.skills[3]=D.skill("bank_energy","light")
	b.player.skills[4]=D.skill("blood_mana","light")
	b.execute_turn(2)
	b.execute_turn(3)
	b.intent=[]
	b.end_turn()
	check(b.energy==D.TURN_ENERGY_CAP and b.turn_total_energy==D.TURN_ENERGY_CAP,"5 energy cap")
	b.execute_turn(4)
	check(b.energy==D.TURN_ENERGY_CAP,"hard cap stops overshoot")
	begin()
	var non_zero_bud=b.damage(b.player,b.enemy,b.player.skills[2])
	check(b.guard_value(b.player,b.player.skills[2])==0,"bud non-zero no block")
	b.execute_turn(0)
	check(b.damage(b.player,b.enemy,b.player.skills[2])>non_zero_bud and b.guard_value(b.player,b.player.skills[2])==0,"bud exact-zero boost")
	b.execute_turn(2)
	check(b.player.shield==roundi(b.player.def*.5),"only passive grants shield")
	begin()
	b.player.shield=10
	b.enemy.shield=0
	var wave=D.skill("wave","light")
	check(b.action_forecast(b.player,b.enemy,wave).hp==10,"wave consumes shield once")
	for key in ["blood_mana","gather"]:
		b.action_forecast(b.player,b.enemy,D.skill(key,"light"))
		check(b.energy==3 and b.turn_total_energy==3,"forecast preserves energy "+key)
	var fish_team=Growth.new()
	fish_team.setup(null)
	fish_team.lead(fish_team.add(9,6,1).uid)
	b.begin(fish_team,11)
	b.enemy.dodge=0
	b.player.crit=0
	b.execute_turn(2)
	check(b._skill_hits(b.player,b.enemy,b.player.skills[0])==2,"fish arms extra hit")
	b.execute_turn(0)
	check(b._skill_hits(b.player,b.enemy,b.player.skills[0])==1,"fish bonus consumed once")
	begin(8)
	var guard=b.enemy_skill("guard",b.enemy.type)
	var expected=b.guard_value(b.enemy,guard)
	var original=b.enemy.shield
	b._apply_action(b.enemy,b.player,guard,[])
	check(b.enemy.shield==original+expected,"enemy toughness applied once")
	var previous_team=r.team.duplicate()
	r.add(10,10,1)
	r.lead(r.pets.keys().back())
	begin(2)
	b.player.skills[2]=D.skill("bloom","flower")
	b.execute_turn(2)
	b.intent=[]
	b.end_turn()
	check(b.player.statuses.get("strength",0)==1,"deer lv10 overflow strength")
	r.team=previous_team
	begin()
	b.player.hp=1
	b.player.statuses.poison=1
	b.end_turn()
	check(b.finished and not b.won,"terminal poison")
	var cfg=ConfigFile.new()
	captain.known=["bud","fire","rush","crack"]
	captain.slots=captain.known.duplicate()
	r.store(cfg)
	var restored=Growth.new()
	restored.setup(null)
	restored.restore(cfg,[],0)
	b.begin(restored,1)
	check(b.player.skills[3].key=="fire" and b.player.skills[5].key=="crack","old slots")
	print("BATTLE7 ",checks," FAILED ",errors)
	quit(1 if errors else 0)
