extends SceneTree
const Growth=preload("res://core/growth.gd")
const D=Growth.D
const B=preload("res://core/battle_engine.gd")
const Journal=preload("res://core/town_journal.gd")
var count=0
var errors=0
func check(ok,msg):
	count+=1
	if not ok:
		errors+=1
		print("FAIL ",msg)

func _initialize(): run.call_deferred()

func run():
	var r=Growth.new()
	var j=Journal.new()
	r.setup(j)
	r.rng.seed=444
	var p=r.captain()
	check(p.q==2 and p.locked and p.level==1 and p.slots==["bud"],"starter")
	r.gain(p,880)
	check(p.level==16 and p.xp==0,"curve")
	check(p.known.size()+p.miss.size()==6 and 2 not in p.miss and p.slots.size()<=4,"five rolls")
	r.gain(p,300)
	check(p.level>16,"uncapped")
	for k in D.ROSTER_IDS:
		var pool=D.pool(k)
		check(pool.size()==10 and D.get_pet(k).level==1,"compatible "+str(k))
		for key in pool: check(pool.count(key)==1 and key in D.MOVES,"valid "+key)
		var trial=r.add(k,16,0)
		check(trial.known.size()+trial.miss.size()==6 and trial.streak<=2,"history")
		if not trial.miss.is_empty():
			var n=trial.known.size()
			j.gold=60
			r.lesson(trial)
			check(j.gold==0 and trial.known.size()==n+1,"lesson")
	var extra=r.add(1,5,0)
	check(extra.uid!=2 and extra.kind==1 and extra.uid not in r.team,"duplicate")
	j.gold=0
	r.buy("hp1")
	check(r.stock.hp1==2,"funds")
	r.release(1)
	check(1 in r.pets,"locked")
	r.release(extra.uid)
	check(j.gold==5 and not r.pets.has(extra.uid),"research")
	j.gold=1000
	r.buy("aim")
	var learner=r.add(9,1,0)
	r.use(learner,"aim")
	check(j.gold==900 and "aim" in learner.known and r.stock.aim==0,"book")
	r.buy("aim")
	r.use(learner,"aim")
	check(r.stock.aim==1,"no duplicates")
	r.buy("fruit3")
	r.use(learner,"fruit3")
	check(learner.level==5 and learner.xp==26,"fruit carry")
	learner.hp=1
	j.gold=0
	r.treat(learner)
	check(learner.hp==ceili(D.get_pet(9,5).hp*.5),"aid")
	var cost=r.fee(learner)
	j.gold=cost
	r.treat(learner)
	check(r.fee(learner)==0 and j.gold==0,"clinic")
	check(r.catch_chance("ball1",1,25)==85 and r.catch_chance("ball3",1,25)==95 and r.catch_chance("ball1",25,25)==10,"capture odds")
	for lv in range(1,17):
		var pet=r.capture(1,lv)
		check(pet.level>=1 and lv-pet.level<=4 and pet.level<=lv and pet.q==r.spawn[1].quality,"drop")
	var b=B.new()
	b.begin(r,2)
	check(b.enemy.shield>0,"wave shield")
	b.begin(r,12)
	b.enemy.hp=999
	b.enemy.max_hp=999
	b.player.charge=3
	b.energy=3
	var action=b.intent.key
	check(b.switch_to(2) and b.party[1].charge==1,"pay energy")
	check(not b.switch_to(1) and b.intent.key==action and b.turn==0,"intent locked")
	b.player.hp=0
	check(b.switch_to(3),"forced switch")
	check(b.energy==1,"separate energy")
	var dir=OS.get_environment("WINDBELL_QA_DIR")
	if dir.is_empty(): dir="user://"
	var path=dir.path_join("growth-%d.cfg"%Time.get_ticks_usec())
	var g=load("res://island.tscn").instantiate()
	g.save_path=path
	root.add_child(g)
	await physics_frame
	g.set_process(false)
	g.sound_on=false
	r=g.growth
	b=g.battle_engine
	j=g.life.journal
	g.life.pages.bag()
	g.training.inventory()
	g.training.choose_item("fruit1")
	g.life.pages.close()
	g.training.service(2)
	check(r.shift>=0 and g.route.is_empty(),"errand assigned without forced autowalk")
	g.visit(r.shift)
	for i in 600:
		g.move_hero(.03)
		if g.route.is_empty(): break
	check(j.gold==35 and r.shift==-1,"wages")
	g.training.service(1)
	g.training.buy("ball1",0)
	g.life.pages.close()
	check(j.gold==15 and r.stock.ball1==6,"shop")
	g.start_duel(1)
	r.spawn[1].quality=2
	b.enemy.hp=1
	r.rng.seed=123
	r.stock.ball3=1
	g.use_item("ball3")
	check(g.mode=="result" and b.captured and r.stock.ball3==0,"captured")
	check(r.team.size()==2 and r.pets[2].q==2 and 1 in g.friends,"reveal")
	g.return_home()
	check(not g.wild_map[1].visible,"hidden temporarily")
	r.reroll(1,0)
	g.set_outside_paused(false)
	check(g.wild_map[1].visible,"respawn")
	r.add(3,4,1)
	r.add(3,5,2)
	g.training.roster()
	g.training.select_pet(1)
	g.training.toggle("bud")
	g.training.toggle("bud")
	g.life.pages.close()
	g.start_duel(1)
	b.enemy.atk=1
	b.enemy.dodge=0
	b.enemy.hp=99
	b.enemy.max_hp=99
	r.stock.en1=4
	for i in 3:
		b.energy=0
		b.player.charge=0
		g.use_item("en1")
	check(b.turn==3 and b.potions==3 and not g.can_item("en1") and r.stock.en1==1,"item cap")
	b.energy=2
	b.player.charge=2
	g.switch_pet(2)
	check(g.chosen==1 and b.turn==3 and b.player.id==1,"stage swap")
	b.enemy.hp=1
	b.enemy.atk=1
	g.act(0)
	check(b.won and r.pets[2].level==2 and r.pets[3].xp==0,"participant XP")
	g.return_home()
	g.preview_duel(12)
	check(not g.can_item("ball1") and b.preview,"trial")
	g.return_home()
	var before_loss=j.gold
	g.start_duel(13)
	b.enemy.atk=999
	b.intent=D.skill("cut","water")
	b.enemy.charge=5
	for i in 3:
		if g.mode!="duel": break
		b.player.hp=1
		b.player.dodge=0
		b.intent=D.skill("hit","water")
		g.act(0)
		if not b.finished:
			for id in r.team:
				if b.can_switch(id):
					g.switch_pet(id)
					break
	check(g.mode=="result" and not b.won and j.gold==before_loss,"loss keeps coins")
	g.return_home()
	check(g.mode=="island" and r.team.all(func(id): return r.fee(r.pets[id])==0),"return at full HP")
	g.life.rooms.leave()
	g.save_game()
	g.queue_free()
	await process_frame
	g=load("res://island.tscn").instantiate()
	g.save_path=path
	root.add_child(g)
	await process_frame
	check(g.growth.team==[1,2,3] and g.growth.pets[4].level==5 and g.growth.next_id==5,"reload roster")
	check(g.growth.pets[2].q==2 and g.growth.stock.ball3==0 and g.growth.pets[2].level==2,"reload state")
	if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("GROWTH ",count," FAILED ",errors)
	quit(1 if errors else 0)
