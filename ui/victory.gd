extends RefCounted

const Icons=preload("res://ui/item_icons.gd")
const D=preload("res://core/battle_data.gd")

static func show(ui):
	var g=ui.game
	var pet=g.caught_pet
	var gold=not pet.is_empty() and pet.q==2
	var h=226+126*g.battle_rewards.size()
	var page=ui.modal(754,h)
	var head=ui.panel(page,15,15,724,104,"18425a",23,"efbf5a" if gold else "286175",2)
	var disk=ui.panel(head,16,9,86,86,"ffd064" if gold else "c6efdc",43,"fff3c9",3)
	ui.portrait(disk,g.opponent,4,4,78)
	disk.pivot_offset=Vector2(43,43)
	disk.scale=Vector2.ONE*.4
	disk.create_tween().tween_property(disk,"scale",Vector2.ONE,.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var name=ui.pet_name(g.opponent)
	var subtitle="对手  ·  "+name if not g.battle_book else "精英奖励  ·  "+g.growth.item_name(g.battle_book)
	if not pet.is_empty():
		subtitle="%s   %s   Lv.%d   ·   %s"%[name,D.QUALITY[pet.q],pet.level,"已入队" if pet.uid in g.growth.team else "已送到仓库"]
		if g.album_new: subtitle+="  ·  图鉴 %d/%d"%[g.album_count(),g.WILD_IDS.size()]
		if gold: g.chime(1568)
	ui.label(head,"战斗胜利" if pet.is_empty() else "收服成功",124,9,390,48,32,"ffdc7a",true,0)
	if g.tickets_unlocked:
		ui.label(head,"彩票店再开放 %d 张"%g.story.BATCH,290,15,245,38,18,"a1efda",true)
	if g.battle_book: Icons.put(ui,head,"book"+str(D.MOVES[g.battle_book][1]+1),121,52,42)
	ui.label(head,subtitle,169 if g.battle_book else 125,56,375 if g.battle_book else 418,34,17,"daf5ec",true,0)
	var purse=ui.panel(head,553,20,150,64,"102f44",32,"eebd59",2)
	Icons.put(ui,purse,"gold",9,5,54)
	ui.label(purse,"+%d"%g.battle_coins,65,0,74,64,26,"ffe195",true,0)
	for i in g.battle_rewards.size():
		reward_row(ui,page,g.battle_rewards[i],i)
	if g.training.pending_uid():
		ui.button(page,"领悟新技能",38,h-82,244,57,g.training.learn_after_battle,"ffdb78",ui.INK,20)
	else: ui.label(page,"升级只补生命上限增加的部分",41,h-81,370,56,18,ui.MINT,true,0)
	ui.button(page,"返回探索",474,h-82,251,57,g.return_home,ui.MINT,ui.WHITE,20)

static func reward_row(ui,page,r,i,fruit=false):
	var row=ui.panel(page,26,134+126*i,702,116,"f0efdb",19,"e4ddbe",1)
	var disk=ui.panel(row,14,13,90,90,"fffbee",45,"f5c359",3)
	ui.portrait(disk,r.kind,3,3,84)
	ui.label(row,ui.pet_name(r.kind),122,9,184,36,21,ui.INK,true,0)
	var level=ui.label(row,"",310,9,106,36,19,ui.MINT,true,2)
	var track=ui.panel(row,123,52,294,16,"cedacc",8)
	var fill=ui.panel(track,0,0,0,16,"20ab90",8)
	var count=ui.label(row,"",122,72,148,32,16,ui.INK,true,0)
	ui.label(row,"生命  %d / %d"%[r.hp,r.max_hp],270,72,147,32,16,ui.MINT if r.hp==r.max_hp else "a44b26",true,2)
	var gain=ui.panel(row,443,27,106,60,"d4eadd",20)
	Icons.put(ui,gain,"xp",4,9,42)
	ui.label(gain,"+%d"%r.gain,46,0,60,60,19,ui.MINT,true,0)
	var badge=ui.rect(Control.new(),row,552,8,144,100)
	if r.skill!="":
		var icon=ui.rect(TextureRect.new(),badge,47,2,50,50)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.texture=ui.SkillIcons.texture(r.skill)
		ui.label(badge,"领悟新招",0,51,144,21,13,"a36121",true)
		ui.label(badge,D.MOVES[r.skill][0],0,72,144,25,16,ui.INK,true)
	else:
		ui.label(badge,r.note if r.note else ("经验果" if fruit else "参战经验"),0,0,144,100,15,"58756c",true)
	badge.modulate.a=0.
	var tw=row.create_tween()
	var lv=r.level
	var xp=r.xp
	var left=r.gain
	paint(xp,lv,r.level,level,count,fill)
	tw.tween_interval(.12+i*.09)
	while left>0:
		var earned=mini(left,D.need(lv)-xp)
		tw.tween_method(paint.bind(lv,r.level,level,count,fill),float(xp),float(xp+earned),maxf(.18,1.05*earned/r.gain))
		left-=earned
		xp+=earned
		if xp==D.need(lv):
			lv+=1
			xp=0
			tw.tween_interval(.09)
			tw.tween_callback(paint.bind(0,lv,r.level,level,count,fill))
			if fruit: tw.tween_callback(ui.game.chime.bind(1047))
	tw.tween_property(badge,"modulate:a",1.,.18)
	return tw

static func paint(value,lv,old,level,count,fill):
	level.text=("升级  " if lv>old else "")+"Lv.%d"%lv
	count.text="经验   %d / %d"%[floori(value),D.need(lv)]
	fill.size.x=294.*value/D.need(lv)
	fill.visible=value>0
	fill.modulate=Color("ffcf5f") if value>=D.need(lv) else Color.WHITE
