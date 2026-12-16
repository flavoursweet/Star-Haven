extends RefCounted
const Icons=preload("res://ui/item_icons.gd")
const D=preload("res://core/battle_data.gd")
const INK="19394c"
const TEAL="137568"
const GOLD="ffd270"
const PAPER="fffbee"
const SOFT="e6efeb"
const COLORS=["757b80","297dba","b3650e"]
var g
var ui
var r
var pages
var note=""
var selected=1
var section=""
var item=""
var offset=0

func setup(game):
	g=game
	ui=g.ui
	r=g.growth
	pages=g.life.pages

func save(msg):
	note=msg
	if not g.save_game(): note="存档失败，请检查可用空间"

func frame(title,back):
	var p=pages.page(980,604)
	ui.label(p,title,34,16,405,54,26,INK,true,0)
	ui.label(p,"金币  %d"%r.journal.gold,468,22,172,44,18,"a05719",true)
	if back.is_valid(): ui.button(p,"上一级",716,22,115,44,back,SOFT,INK,16)
	ui.label(p,note,36,545,903,39,16,TEAL,true,0)
	note=""
	return p

func nav(p,total,index,callback):
	var n=maxi(1,ceili(total/6.))
	ui.button(p,"上一页",339,490,113,45,callback.bind(index-1),SOFT,INK,16).disabled=index==0
	ui.label(p,"%d / %d"%[index+1,n],452,490,76,45,16,INK,true)
	ui.button(p,"下一页",528,490,113,45,callback.bind(index+1),SOFT,INK,16).disabled=index+1>=n

func roster():
	section="team"
	list_pets(0)

func service(npc):
	match npc:
		0:
			section="lab"
			list_pets(0)
		1: shop(0)
		2:
			if r.shift<0:
				r.shift=[0,1,2,4,5,6,7,8,9][r.rng.randi_range(0,8)]
				g.save_game()
			var dest=r.shift
			pages.close()
			if g.mode=="room": g.life.rooms.leave()
			g.info("小翔：顺路帮我去看看「"+g.art.STOPS[dest][0]+"」，自己走过去就能领 35 金币！",3.6)
		3:
			section="clinic"
			list_pets(0)

func list_pets(index):
	var ids=r.team.duplicate()
	for uid in r.pets:
		if uid not in ids: ids.append(uid)
	offset=clampi(index,0,(ids.size()-1)/6)
	var p=frame({"team":"星灵仓库","clinic":"爪印诊所","lab":"星灵研究所","use":"选择使用对象"}[section],inventory if section=="use" else Callable())
	if section=="team": ui.button(p,"星灵图鉴",716,22,115,44,g.ui.collection.bind(1,0),TEAL,PAPER,16)
	var tips={"team":"前三个队伍位置可出战。点管理调整技能、携带和锁定。","clinic":"每缺 5 生命收 1 金币，不足 5 点按 1 金币算。钱不够可救济到半血。","lab":"补习每次 60 金币。送研只能选择未锁定的仓库星灵，送出后无法找回。","use":r.item_name(item) if item!="" else ""}
	ui.label(p,tips[section],36,73,906,38,16,TEAL,true,0)
	for i in 6:
		var j=offset*6+i
		if j>=ids.size(): break
		var id=ids[j]
		var a=r.pets[id]
		var stats=D.get_pet(a.kind,a.level)
		var card=ui.panel(p,32+(i%2)*465,120+(i/2)*120,450,108,"e2f1e9" if id in r.team else "f2ead6",18)
		ui.portrait(card,a.kind,9,12,80)
		var pos=("首发" if j==0 else "队员") if id in r.team else "仓库"
		var lv_tag=ui.panel(card,98,8,74,30,"ffce58" if id in r.team else "dfd3b7",10)
		ui.label(lv_tag,"Lv.%d"%a.level,0,0,74,30,17,INK,true)
		ui.label(card,"%s  #%d   %s"%[stats.name,id,pos],178,7,258,32,18,INK,true,0)
		ui.label(card,"%s  %s"%[D.QUALITY[a.q],"锁定" if a.locked else ""],98,39,146,26,15,COLORS[a.q],true,0)
		ui.label(card,"生命 %d / %d  ·  经验 %d / %d"%[a.hp,stats.hp,a.xp,D.need(a.level)],98,68,259,30,14,INK,false,0)
		var text={"team":"管理","lab":"查看","clinic":"治疗 %d 金"%r.fee(a),"use":"使用"}[section]
		ui.button(card,text,302,40,137,48,select_pet.bind(id),TEAL,PAPER,15)
	nav(p,ids.size(),offset,list_pets)
	if section=="team": ui.button(p,"道具",781,490,158,45,inventory,GOLD,INK,16)

func select_pet(id):
	selected=id
	var a=r.pets[id]
	if section=="clinic":
		save(r.treat(a))
		list_pets(offset)
	elif section=="use":
		save(r.use(a,item))
		if r.stock.get(item,0)>0: list_pets(offset)
		else: inventory()
	else: detail(0)

var skill_page=0
func detail(page_no=-1):
	if page_no>=0: skill_page=page_no
	var a=r.pets[selected]
	var s=D.get_pet(a.kind,a.level)
	var p=frame("%s  #%d    Lv.%d"%[s.name,selected,a.level],list_pets.bind(offset))
	ui.portrait(p,a.kind,40,89,172)
	ui.label(p,D.QUALITY[a.q]+"  ·  "+s.passive_name,36,260,194,40,20,COLORS[a.q],true)
	pages.paragraph(p,s.passive_desc,35,293,199,60,14,TEAL).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	ui.label(p,"生命  %d / %d     经验  %d / %d     攻 %d   防 %d   暴击 %.1f%%   闪避 %.1f%%"%[a.hp,s.hp,a.xp,D.need(a.level),s.atk,s.def,s.crit,s.dodge],244,81,716,40,16,INK,true,0)
	ui.label(p,"已装备 %d / 4    点已装备技能卸下，再点其他技能装上。未领悟 %d 次"%[a.slots.size(),a.miss.size()],244,121,710,32,15,TEAL,true,0)
	var sim=g.battle_engine
	var unit=sim.unit(a.kind,a.level,"player",[])
	var neutral={"statuses":{},"shield":0,"hp":s.max_hp}
	for i in 10:
		var index=skill_page*10+i
		if index>=a.known.size(): break
		var key=a.known[index]
		var m=D.MOVES[key]
		var on=key in a.slots
		var sk=D.skill(key,s.type)
		var dmg=sim.damage(unit,neutral,sk)
		var line=sim.preview_text(unit,neutral,sk)
		if sk.effect=="drain": line="伤害%d  ·  吸血30%%"%dmg
		if sk.effect=="heal": line="净化  ·  回复%d"%ceili(s.max_hp*.24)
		var caption=("%d · "%(a.slots.find(key)+1) if on else "")+m[0]+"  "+D.RARITY[m[1]]+"  %d能"%sk.cost
		var btn=ui.button(p,"",242+i%2*352,159+(i/2)*63,341,56,toggle.bind(key),TEAL if on else SOFT,PAPER if on else INK,15)
		var icon=ui.rect(TextureRect.new(),btn,12,7,42,42)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.texture=ui.SkillIcons.texture(key)
		ui.label(btn,caption,59,2,270,27,16,PAPER if on else INK,true,0)
		ui.label(btn,line,59,28,270,25,14,PAPER if on else INK,false,0)
	if a.known.size()>10:
		ui.button(p,"上一页",445,481,122,45,detail.bind(0),SOFT,INK,16).disabled=skill_page==0
		ui.button(p,"下一页",600,481,122,45,detail.bind(1),SOFT,INK,16).disabled=skill_page==1
	if section=="lab":
		ui.button(p,"补习  60 金币",36,370,182,50,change.bind("learn"),TEAL,PAPER,16).disabled=a.miss.is_empty()
		ui.button(p,"送交研究所",36,438,182,50,confirm_release,GOLD,INK,16).disabled=a.locked or selected in r.team or a.kind==0
	else:
		ui.button(p,"设为首发",36,362,182,47,change.bind("lead"),TEAL,PAPER,16).disabled=a.hp<=0
		ui.button(p,"移入仓库" if selected in r.team else "加入队伍",36,419,182,47,change.bind("team"),GOLD,INK,16).disabled=(selected in r.team and r.team.size()==1) or (selected not in r.team and r.team.size()==3)
		ui.button(p,"解锁" if a.locked else "锁定",36,476,182,47,change.bind("lock"),SOFT,INK,16).disabled=a.kind==0

func toggle(key):
	var a=r.pets[selected]
	if key in a.slots: a.slots.erase(key)
	elif a.slots.size()<4: a.slots.append(key)
	else:
		note="请先卸下一个技能"
		detail()
		return
	save("出战技能已更新")
	detail()

func change(action):
	var a=r.pets[selected]
	var msg="已更新"
	match action:
		"learn": msg=r.lesson(a)
		"lock": a.locked=not a.locked
		"lead":
			if selected not in r.team and r.team.size()==3:
				note="队伍已满，请先移出一位队员"
				detail()
				return
			r.lead(selected)
			r.journal.companion=-1
			g.life.refresh()
		"team":
			if selected in r.team: r.team.erase(selected)
			elif r.team.size()<3: r.team.append(selected)
	if action in ["lead","team"]:
		g.chosen=r.captain().kind
		g.new_buddy()
	save(msg)
	detail()

func confirm_release():
	var a=r.pets[selected]
	var p=pages.page(610,298)
	ui.label(p,"确认送交研究所？",30,24,390,44,23,INK,true,0)
	ui.label(p,"%s #%d · %s · Lv.%d\n领取 %d 金币后，永久失去该个体和它的技能。"%[ui.pet_name(a.kind),selected,D.QUALITY[a.q],a.level,[5,10,50][a.q]],12,86,586,87,18,INK,true)
	ui.button(p,"取消",62,201,205,54,detail,TEAL,PAPER)
	ui.button(p,"确认送出",342,201,205,54,send_pet,GOLD,INK)

func send_pet():
	save(r.release(selected))
	list_pets(offset)

func inventory():
	items(false,0)

func shop(index):
	items(true,index)

func items(shop_mode,index):
	var keys=[]
	if shop_mode: keys=r.offers()
	else:
		for k in r.stock:
			if r.stock[k]>0: keys.append(k)
	index=clampi(index,0,maxi(0,(keys.size()-1)/6))
	var p=frame("果香集市" if shop_mode else "随身道具",Callable() if shop_mode else roster)
	ui.label(p,"稀有书随野外胜利轮换。每件商品按次购买。" if shop_mode else "点经验果或技能书后选择星灵。药水和球只能在野外战斗中使用。",34,73,900,40,16,TEAL,true,0)
	for i in 6:
		var j=index*6+i
		if j>=keys.size(): break
		var key=keys[j]
		var card=ui.panel(p,32+i%2*465,120+i/2*120,450,108,"f0ebdc",18)
		var book=key in D.MOVES
		var desc=""
		if book:
			var m=D.MOVES[key]
			desc=D.RARITY[m[1]]+" · "+m[5]
			var compatible=false
			for a in r.pets.values():
				if key in D.pool(a.kind) and key not in a.known: compatible=true
			if not compatible: desc+=" · 暂无人可学"
		else:
			var value=r.ITEMS[key][2]
			if key.begins_with("ball"): desc="捕获倍率 ×"+str(value)
			elif key.begins_with("fruit"): desc="经验 +"+str(value)
			else: desc=("生命 +" if key.begins_with("hp") else "星能 +")+str(value)
		Icons.put(ui,card,("book"+str(D.MOVES[key][1]+1)) if book else key,8,19,70)
		ui.label(card,r.item_name(key)+"  ×"+str(r.stock.get(key,0)),82,10,217,34,16,INK,true,0)
		pages.paragraph(card,desc,82,42,211,58,14,TEAL)
		if shop_mode:
			ui.button(card,"%d 金币"%r.price(key),300,26,130,52,buy.bind(key,index),GOLD,INK,16)
		else:
			var usable=book or key.begins_with("fruit")
			ui.button(card,"使用" if usable else "战斗用",300,26,130,52,choose_item.bind(key),TEAL,PAPER,16).disabled=not usable
	if keys.is_empty(): ui.label(p,"背包空了，去果香集市看看吧。",120,230,740,60,21,TEAL,true)
	nav(p,keys.size(),index,shop if shop_mode else inventory_page)

func inventory_page(index):
	items(false,index)

func buy(key,index):
	save(r.buy(key))
	shop(index)

func choose_item(key):
	item=key
	section="use"
	list_pets(0)


func battle_menu(kind):
	if g.busy or g.mode!="duel": return
	var b=g.battle_engine
	if b.finished: return
	var p=ui.modal(792,442)
	var titles={"intent":"对方行动预告","swap":"更换出战星灵","bag":"药水  ·  本轮剩余 %d 次"%(1-b.potions),"ball":"捕获  ·  生命越低越容易","help":"招式与被动"}
	ui.label(p,titles[kind],32,21,596,44,24,INK,true,0)
	ui.button(p,"返回",644,20,118,44,ui.overlay.hide,TEAL,PAPER,17)
	if kind=="intent":
		var mv=b.get_enemy_intent()
		ui.label(p,"现在结束回合    ·    预计生命 %d → %d"%[b.player.hp,mv.hp],35,83,720,41,22,INK,true,0)
		ui.label(p,"本轮末持续效果   生命 %+d    ·    当前格挡 %d"%[-mv.tick_loss,b.player.shield],35,130,720,35,16,TEAL,true,0)
		for i in mv.details.size():
			ui.label(p,"%d    %s"%[i+1,mv.details[i]],35,180+i*48,724,45,18,INK,true,0)
		ui.label(p,"以上按普通命中计算，每段可能闪避或暴击。",35,357,730,45,17,TEAL,true,0)
		return
	if kind=="help":
		for i in 6:
			var sk=b.player.skills[i]
			if not sk.key: continue
			var limit="每场一次" if sk.key in D.ONCE else ("可重复" if i<2 else "每轮一次")
			ui.label(p,"%s  ·  %d 能  ·  %s    %s    %s"%[sk.name,sk.cost,limit,b.preview_text(b.player,b.enemy,sk),sk.desc],30,75+i*38,736,36,16,INK,true,0)
		ui.label(p,"对手 · "+b.enemy.passive_name+"  "+b.enemy.passive_desc,30,306,720,33,15,TEAL,true,0)
		for i in 2:
			var u=b.player if i==0 else b.enemy
			ui.label(p,"%s  暴击 %.1f%%  闪避 %.1f%%"%[u.name,u.crit if not b.tutorial else 0.,u.dodge if not b.tutorial else 0.],30+i*361,343,355,30,15,INK,true,0)
		ui.label(p,"普通命中数值，格挡先扣。每段独立判定，暴击 ×1.5。",30,379,507,40,15,INK,false,0)
		ui.button(p,"状态说明",566,378,188,44,status_help,TEAL,PAPER,16)
		return
	if kind=="swap":
		for i in r.team.size():
			var id=r.team[i]
			var u=b.party[id]
			ui.portrait(p,u.id,42,84+91*i,78)
			ui.label(p,"%s #%d  Lv.%d  生命 %d/%d"%[u.name,id,u.level,u.hp,u.max_hp],135,91+i*91,452,58,18,INK,true,0)
			ui.button(p,"出战中" if b.active==id else "换上",601,92+i*91,150,55,g.switch_pet.bind(id),GOLD,INK).disabled=not b.can_switch(id)
		ui.label(p,"每轮主动换宠限一次，消耗 1 星能。倒下后可免费换宠。",24,370,744,44,16,TEAL,true)
		return
	var keys=["ball1","ball2","ball3"] if kind=="ball" else ["hp1","hp2","hp3","en1","en2","en3"]
	for i in keys.size():
		var key=keys[i]
		var msg=r.item_name(key)+"  ×"+str(r.stock.get(key,0))
		if kind=="ball": msg+="    成功率 %d%%"%r.catch_chance(key,b.enemy.hp,b.enemy.max_hp)
		else: msg+="  +"+str(r.ITEMS[key][2])
		var width=704 if kind=="ball" else 342
		var btn=ui.button(p,msg,44+(i/3)*360,92+(i%3)*88,width,72,g.use_item.bind(key),GOLD,INK,17)
		btn.disabled=not g.can_item(key)
		Icons.put(ui,btn,key,12,9,54)
	ui.label(p,"捕获消耗 2 星能，药水免费。每轮仅可使用 1 瓶药水。",30,370,732,45,16,TEAL,true)


func status_help():
	var p=ui.modal(790,510)
	ui.label(p,"战斗状态",30,14,450,49,24,INK,true,0)
	ui.button(p,"返回",634,17,130,46,battle_menu.bind("help"),TEAL,PAPER,17)
	var i=0
	for m in D.STATUS_META.values():
		ui.label(p,m.label+"    "+m.desc,40,74+i*45,710,42,17,INK,true,0)
		i+=1
	ui.label(p,"格挡在己方下轮开始时清空。持续伤害与反击直接扣生命。",39,442,714,45,16,TEAL,true,0)
