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
	check(p.known.size()+p.miss.size()+r.pending(p).size()==6 and 2 not in p.miss and p.slots.size()<=4,"five rolls")
	r.gain(p,300)
	check(p.level>16,"uncapped")
	for k in D.ROSTER_IDS:
		var pool=D.pool(k)
		check(pool.size()==20 and D.get_pet(k).level==1,"compatible "+str(k))
		for key in pool: check(pool.count(key)==1 and key in D.MOVES,"valid "+key)
		var trial=r.add(k,16,0)
		check(trial.known.size()+trial.miss.size()+r.pending(trial).size()==6 and trial.streak<=1,"history")
		var original=trial.duplicate(true)
		var ok=func(): return true
		j.gold=59
		check(not r.promote(trial.uid,0,ok) and j.gold==59 and trial==original,"insufficient funds")
		j.gold=240
		check(not r.promote(trial.uid,0,func(): return false) and j.gold==240 and trial==original,"save rollback")
		check(r.promote(trial.uid,0,ok) and j.gold==180 and trial.q==1,"normal quality")
		check(not r.promote(trial.uid,0,ok) and j.gold==180,"stale confirmation")
		original.q=2
		check(r.promote(trial.uid,1,ok) and j.gold==0 and trial==original,"preserve skill history")
		j.gold=500
		check(not r.promote(trial.uid,2,ok) and j.gold==500,"max quality")
	var extra=r.add(1,5,0)
	check(extra.uid!=2 and extra.kind==1 and extra.uid not in r.team,"duplicate")
	j.gold=0
	r.buy("hp1")
	check(r.stock.hp1==2,"funds")
	r.release(1)
	check(1 in r.pets,"locked")
	var quote=r.release_price(extra)
	extra.hp=0
	check(quote==16 and r.release_price(extra)==quote,"research ignores wounds")
	var sample=extra.duplicate(true)
	sample.level=16
	check(r.release_price(sample)>quote,"research stats")
	sample.q=2
	check(r.release_price(sample)>55,"research quality")
	r.release(extra.uid)
	check(j.gold==quote and not r.pets.has(extra.uid),"research")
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
	p.hp=0
	j.gold=4
	r.treat_all()
	check(learner.hp==1 and p.hp==0 and j.gold==4,"no free healing")
	j.gold=10
	r.treat_all()
	check(not r.needs_treatment() and j.gold==5,"one fee heals team and storage")
	r.treat_all()
	check(j.gold==5,"no charge when full")
	learner.hp=0
	r.gain(learner,1)
	check(learner.hp==0,"XP alone does not heal")
	r.gain(learner,D.need(learner.level))
	check(learner.hp==0,"level does not revive fainted pet")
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
	var action=b.intent.duplicate(true)
	check(b.switch_to(2) and b.energy==2,"pay one energy")
	check(not b.switch_to(1) and b.intent==action and b.turn==0,"intent locked")
	b.player.hp=0
	check(b.switch_to(3),"forced switch")
	check(b.energy==2,"forced switch preserves shared energy")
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
	check(j.gold==0 and j.winter.phase==0,"no legacy errand")
	j.gold=35
	g.training.service(1)
	g.training.buy("ball1",0)
	g.life.pages.close()
	check(j.gold==15 and r.stock.ball1==6,"shop")
	g.start_duel(1)
	b.player.hp=3
	g.retreat()
	g.return_home()
	check(r.captain().hp==3,"retreat retains HP")
	g.start_duel(1)
	check(b.player.hp==3,"carry into next battle")
	r.spawn[1].quality=2
	b.enemy.hp=1
	r.rng.seed=123
	r.stock.ball3=1
	g.use_item("ball3")
	check(g.mode=="result" and b.captured and r.stock.ball3==0,"captured")
	check(r.captain().hp==3+(D.get_pet(0,2).hp-D.get_pet(0,1).hp),"capture level up adds delta")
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
	g.training.confirm_skill(1,2,r.pending(r.captain())[0].cards[0])
	g.training.toggle("bud")
	g.training.toggle("bud")
	g.life.pages.close()
	g.start_duel(1)
	b.player.hp=b.player.max_hp # Isolate potion cooldown from the preceding low-HP capture.
	b.enemy.atk=1
	b.enemy.dodge=0
	b.enemy.hp=99
	b.enemy.max_hp=99
	r.stock.en1=4
	for i in 3:
		b.energy=0
		g.use_item("en1")
		check(b.energy==1 and not g.can_item("en1"),"one free potion per round")
		g.end_turn()
	check(b.turn==3 and b.potions==0 and b.energy==3 and r.stock.en1==1,"item cap")
	b.player.hp=2
	g.switch_pet(2)
	check(g.chosen==1 and b.turn==3 and b.player.id==1,"stage swap")
	b.enemy.hp=1
	# Isolate XP from the random block left by the previous enemy combo.
	b.enemy.shield=0
	b.enemy.atk=1
	g.act(0)
	check(b.won and r.pets[2].level==2 and r.pets[3].xp==0,"participant XP")
	g.return_home()
	check(r.pets[1].hp==2,"no heal on victory without level")
	g.preview_duel(12)
	check(not g.can_item("ball1") and b.preview,"trial")
	g.return_home()
	check(r.pets[1].hp==2,"preview leaves HP unchanged")
	var before_loss=j.gold
	g.start_duel(13)
	b.enemy.atk=999
	for i in 3:
		if g.mode!="duel": break
		b.player.hp=1
		b.player.dodge=0
		b.intent=[D.skill("hit","water")]
		g.end_turn()
		if not b.finished:
			for id in r.team:
				if b.can_switch(id):
					g.switch_pet(id)
					break
	check(g.mode=="result" and not b.won and j.gold==before_loss,"loss keeps coins")
	g.return_home()
	check(g.mode=="island" and r.team.all(func(id): return r.pets[id].hp==ceili(D.get_pet(r.pets[id].kind,r.pets[id].level).hp*.5)),"half HP after wipe")
	check(r.pets[4].hp==D.get_pet(3,5).hp,"healthy reserve stays healthy")
	r.pets[1].hp=0
	r.pets[4].hp=3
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
	check(g.growth.pets[1].hp==0 and g.growth.pets[4].hp==3,"HP survives reload")
	g.life.journal.gold=8
	g.training.service(3)
	g.training.heal_all()
	check(g.life.journal.gold==3 and not g.growth.needs_treatment(),"clinic button restores all")
	if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("GROWTH ",count," FAILED ",errors)
	quit(1 if errors else 0)
