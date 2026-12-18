extends SceneTree
var g
var errors=0
var checks=0
var p
var s
func _initialize(): run.call_deferred()

func check(ok,label):
	checks+=1
	if not ok:
		errors+=1
		print("FAIL ",label," ",g.mode," ",g.hero.position-g.WINDBELL_ORIGIN)

func walk(expected):
	p.track_story()
	for i in 1100:
		if g.mode!="island": break
		g.move_hero(.03)
		g.life.tick(.03)
	check(g.mode==expected,"path to "+s.OBJECTIVES[s.stage])

func visit_shop():
	walk("room")
	var room=g.life.rooms
	check(room.index==4,"lottery door")
	if room.index!=4: return
	room.visit()
	for i in 120:
		if g.mode!="room": break
		room.tick(.03)
	check(g.mode=="town_page","shopkeeper")

func speak(n,stage):
	p.conversation(n,1)
	p.conversation(n,2,1)
	p.conversation(n,3)
	p.complete(stage,n)
	check(s.stage==stage+1,"advance "+str(stage))
	check(s.advance(stage,n,g.growth)=="","no duplicate reward")

func run():
	var folder=OS.get_environment("WINDBELL_QA_DIR")
	if not folder: folder="user://"
	var path=folder.path_join("story6-%d.cfg"%Time.get_ticks_usec())
	g=load("res://island.tscn").instantiate()
	g.save_path=path
	root.add_child(g)
	await physics_frame
	await physics_frame
	g.set_process(false)
	g.sound_on=false
	p=g.life.pages
	s=g.story
	var r=g.growth
	var j=g.life.journal
	p.tracker()
	walk("town_page")
	speak(1,0)
	p.close()
	g.preview_duel(1)
	g.act(2)
	g.act(0)
	g.end_turn()
	g.act(2)
	g.return_home()
	check(s.stage==1 and j.gold==0 and not s.rabbit_seen,"no trial payout")
	p.tracker()
	walk("duel")
	if g.mode=="duel":
		g.act(0)
		g.act(2)
		g.end_turn()
		g.act(0)
		g.act(2)
		check(s.stage==2 and j.gold==3 and r.captain().hp==r.D.get_pet(r.captain().kind,r.captain().level).hp,"first win")
		g.return_home()
	else:
		quit(1)
		return
	walk("town_page")
	speak(1,2)
	check(j.gold==83 and r.stock.fruit1==1 and r.stock.ball1==7,"fruit and balls")
	walk("town_page")
	speak(0,3)
	visit_shop()
	speak(5,4)
	walk("town_page")
	speak(0,5)
	check(s.vouchers==1 and j.gold==203 and r.captain().level==5,"second payday")
	visit_shop()
	p.lottery()
	p.buy_ticket(true)
	check(s.vouchers==0 and s.last>=0,"voucher")
	var today=Time.get_date_string_from_system()
	check(s.draw(j,today,true,r)=="没有体验券","no second voucher")
	check(s.remaining(today)==5,"voucher excluded")
	j.gold=250
	for batch in 9:
		for i in 5: s.draw(j,today,false,r)
		var k=s.wanted(today)
		check(k in g.WILD_IDS and r.available(k) and s.remaining(today)==0,"assigned wild target")
		var before=j.gold
		s.draw(j,today,false,r)
		check(j.gold==before and s.wanted(today)==k and s.paid==(batch+1)*5,"blocked without capture")
		check(not s.report_capture(15,today) and not s.report_capture(k,"tomorrow"),"wrong pet or expired")
		if batch==0:
			p.lottery()
			check(g.save_game(),"save target")
			var pending=ConfigFile.new()
			pending.load(path)
			var imported=g.slots.decode(g.slots.encode(pending))
			var copy=s.get_script().new()
			copy.restore(imported)
			check(copy.wanted(today)==k and copy.remaining(today)==0,"portable target")
			copy.vouchers=1
			copy.draw(j,today,true,r)
			check(copy.wanted(today)==k and copy.vouchers==0,"free while locked")
			g.opponent=k
			g.battle_engine.begin(r,k)
			g.battle_engine.item_turn("ball1",1,true)
			g.settle()
			check(g.tickets_unlocked and g.caught_pet.kind==k and g.caught_pet.uid in r.pets,"real capture retained")
		else: check(s.report_capture(k,today),"unlock")
		check(not s.report_capture(k,today) and s.remaining(today)==5,"one batch only")
	for i in 4: s.draw(j,today,false,r)
	check(s.remaining(today)==1,"last ticket available")
	p.buy_ticket(false)
	var balance=j.gold
	p.buy_ticket(false)
	check(j.gold==balance and s.remaining(today)==0 and s.remaining("tomorrow")==5,"limit")
	var counts=[0,0,0,0,0,0]
	for i in range(1,10001): counts[s.prize(i)]+=1
	check(counts==[5,50,500,2000,2445,5000],"prize table")
	var c=ConfigFile.new()
	check(c.load(path)==OK,"saved")
	var portable=g.slots.decode(g.slots.encode(c))
	check(portable!=null and portable.get_value("story6","paid")==50,"portable quota")
	var excess=ConfigFile.new()
	excess.load(path)
	excess.set_value("story6","paid",51)
	check(g.slots.decode(g.slots.encode(excess))==null,"invalid quota")
	var payout=0
	for i in 6: payout+=counts[i]*s.PRIZES[i][1]
	check(payout==43335 and s.PRICE==5,"lottery return")
	var other=s.get_script().new()
	other.restore(c)
	check(other.stage==6 and other.vouchers==0 and other.remaining(today)==0 and other.last==s.last,"reload")
	other.vouchers=1
	other.draw(j,today,true,r)
	check(other.vouchers==0 and other.remaining(today)==0,"voucher after daily limit")
	other.draw(j,"tomorrow",false,r)
	check(other.remaining("tomorrow")==4,"new day purchase")
	for prize_index in 6:
		s.last=prize_index
		p.talk(0)
		var labels=g.ui.overlay.get_child(-1).find_children("*","Label",true,false)
		check(labels.any(func(lbl): return lbl.text=="白天上班，晚上送货……彩票能不能给我中个大奖。"),"daily dialogue after prize %d"%prize_index)
	j.gold=0
	s.draw(j,"tomorrow",false,r)
	check(j.gold==0 and s.remaining("tomorrow")==5,"insufficient")
	p.close()
	g.life.rooms.leave()
	g.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("STORY ",checks," FAILED ",errors)
	quit(1 if errors else 0)
