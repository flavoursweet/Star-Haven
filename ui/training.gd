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
var winter=preload("res://ui/winter.gd").new()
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
	winter.setup(game)

func save(msg):
	note=msg
	if not g.save_game(): note="存档失败，请检查可用空间"

func frame(title,back):
	var p=pages.page(980,604)
	ui.label(p,title,34,16,405,54,26,INK,true,0)
	ui.label(p,"金币  %d"%r.journal.gold,468,22,172,44,18,"a05719",true).name="Balance"
	if back.is_valid(): ui.button(p,"上一级",716,22,115,44,back,SOFT,INK,16)
	ui.label(p,note,36,545,903,39,16,TEAL,true,0)
	note=""
	return p

func nav(p,total,index,callback):
	var n=maxi(1,ceili(total/6.))
	ui.button(p,"上一页",339,490,113,45,callback.bind(index-1),SOFT,INK,16).disabled=index==0
	ui.label(p,"%d / %d"%[index+1,n],452,490,76,45,16,INK,true)
	ui.button(p,"下一页",528,490,113,45,callback.bind(index+1),SOFT,INK,16).disabled=index+1>=n

func pending_uid():
	for id in r.pets:
		if r.pending(r.pets[id]): return id
	return 0

func open_choice(uid):
	if uid not in r.pets or not r.pending(r.pets[uid]): return
	selected=uid
	section="team"
	var pet=r.pets[uid]
	var group=pet.choices[0]
	var p=frame("技能领悟  ·  "+D.SPEC[pet.kind][0],roster)
	ui.label(p,"Lv.%d    选择一招学会，返回可稍后再选"%group.node,36,86,908,44,20,TEAL,true)
	var x=490-group.cards.size()*150
	for key in group.cards:
		var m=D.MOVES[key]
		var card=ui.button(p,"",x+9,156,282,340,confirm_skill.bind(uid,group.node,key),"f1ebd9",INK,18)
		var face=ui.rect(TextureRect.new(),card,101,30,80,80)
		face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		face.texture=ui.SkillIcons.texture(key)
		ui.label(card,m[0],8,117,266,40,23,INK,true)
		ui.label(card,"%s  ·  %d能  ·  %s"%[D.RARITY[m[1]],m[2],D.limit(key)],6,159,270,33,16,TEAL,true)
		pages.paragraph(card,m[5],24,199,234,76,17).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		ui.label(card,"学会这招",22,278,238,44,19,"996119",true)
		x+=300

func confirm_skill(uid,node,key):
	if uid not in r.pets: return
	var a=r.pets[uid]
	if not r.pending(a) or a.choices[0].node!=node: return
	var backup=a.duplicate(true)
	if not r.choose(a,key): return
	if not g.save_game():
		r.pets[uid]=backup
		note="未保存，请重试"
		open_choice(uid)
		return
	g.chime(988)
	note="已学会"+D.MOVES[key][0]+("，请手动装备" if key not in a.slots else "，已装备")
	if r.pending(a): open_choice(uid)
	else: detail(a.known.find(key)/10)

func learn_after_battle():
	var uid=pending_uid()
	g.return_home()
	if g.mode=="island" and uid: open_choice(uid)

func elite_challenge():
	if r.wins<3 or g.life.rooms.index: return
	pages.close()
	g.start_duel([8,11,12,13][r.rotation%4],false,false,true)

func roster():
	section="team"
	list_pets(0)

func service(npc):
	match npc:
		0:
			section="lab"
			list_pets(0)
		1: shop(0)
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
	var tips={"team":"前三个队伍位置可出战。点管理调整技能、携带和锁定。","clinic":"花 5 金币让队伍和仓库里的全部星灵回满生命，倒下的星灵也能恢复。","lab":"提升品质，今后更容易领悟稀有技能。送研仅限未锁定的仓库星灵。","use":r.item_name(item) if item!="" else ""}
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
		if section=="clinic":
			ui.label(card,"已满血" if a.hp==stats.hp else ("已倒下" if not a.hp else "受伤"),335,39,100,28,16,TEAL if a.hp==stats.hp else "b4542e",true)
			continue
		var text={"team":"管理","lab":"提升品质" if a.q<r.QUALITY_COST.size() else "查看 · 已满品","use":"使用"}[section]
		if section=="team" and r.pending(a): text="领悟 · %d"%a.choices.size()
		ui.button(card,text,302,40,137,48,select_pet.bind(id),TEAL,PAPER,15)
	nav(p,ids.size(),offset,list_pets)
	if section=="clinic":
		var hurt=r.needs_treatment()
		ui.button(p,"全部治疗  %d 金币"%r.CLINIC_PRICE if hurt else "全部已满血",690,489,250,48,heal_all,TEAL,PAPER,18).disabled=not hurt
	if section=="team" and not g.life.rooms.index:
		var elite=[8,11,12,13][r.rotation%4]
		ui.button(p,"精英 · "+D.SPEC[elite][0] if r.wins>=3 else "胜3场解锁精英",36,490,195,45,elite_challenge,TEAL,PAPER,16).disabled=r.wins<3
	if section=="team": ui.button(p,"道具",781,490,158,45,inventory,GOLD,INK,16)

func heal_all():
	if section!="clinic" or g.mode!="town_page": return
	var before=r.journal.gold
	var msg=r.treat_all()
	if before!=r.journal.gold:
		save(msg)
		g.chime(988)
	else:
		note=msg
		g.chime(330)
	list_pets(offset)

func select_pet(id):
	selected=id
	var a=r.pets[id]
	if section=="clinic": return
	if section=="use":
		if item.begins_with("fruit") and r.stock.get(item,0)>0:
			feed_fruit(a)
			return
		save(r.use(a,item))
		if r.stock.get(item,0)>0: list_pets(offset)
		else: inventory()
	elif section=="team" and r.pending(a): open_choice(id)
	else: detail(0)

func feed_fruit(a):
	var before_hp=a.hp
	var before=a.known.size()
	var reward={"kind":a.kind,"xp":a.xp,"level":a.level,"gain":r.ITEMS[item][2],"skill":"","note":""}
	var result=r.use(a,item)
	var saved=g.save_game()
	section="fruit_result"
	reward.hp=a.hp
	reward.max_hp=D.get_pet(a.kind,a.level).hp
	if a.known.size()>before: reward.skill=a.known.back()
	reward.note=result.get_slice("  ",1)
	var p=pages.page(754,359)
	var icon=Icons.put(ui,p,item,30,25,88)
	icon.pivot_offset=Vector2(44,44)
	icon.scale=Vector2.ONE*.3
	icon.create_tween().tween_property(icon,"scale",Vector2.ONE,.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ui.label(p,"使用"+r.item_name(item),135,28,440,45,25,TEAL,true,0)
	ui.label(p,"剩余 %d 个"%r.stock[item] if saved else "存档失败，请检查可用空间",136,74,430,32,16,INK,true,0)
	g.chime(659)
	var tw=preload("res://ui/victory.gd").reward_row(ui,p,reward,0,true)
	var status=ui.label(p,"正在吸收经验…",35,274,350,54,17,TEAL,true,0)
	ui.button(p,"选择技能" if r.pending(a) else "回到背包",415,274,145,54,open_choice.bind(a.uid) if r.pending(a) else inventory,SOFT,INK,17)
	var more=ui.button(p,"再吃一个",571,274,152,54,repeat_fruit.bind(a.uid),GOLD,INK,17)
	more.disabled=true
	more.visible=r.stock[item]>0
	tw.tween_callback(func():
		if not p.is_visible_in_tree() or section!="fruit_result": return
		status.text=("已升级，倒下状态保留" if a.hp==0 else "升级成功，生命 +%d"%(a.hp-before_hp)) if a.level>reward.level else "再获得 %d 经验即可升级"%(D.need(a.level)-a.xp)
		more.disabled=false
	)

func repeat_fruit(uid):
	if section!="fruit_result" or r.stock.get(item,0)<1: return
	section="use"
	select_pet(uid)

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
	for i in 10:
		var index=skill_page*10+i
		if index>=a.known.size(): break
		var key=a.known[index]
		var m=D.MOVES[key]
		var on=key in a.slots
		var sk=D.skill(key,s.type)
		var line=sk.desc
		var caption=("%d · "%(a.slots.find(key)+1) if on else "")+m[0]+"  "+D.RARITY[m[1]]+"  %d能"%sk.cost
		if key in D.CD: caption+="  冷却%d"%D.CD[key]
		elif key in D.ONCE: caption+="  限1"
		var btn=ui.button(p,"",242+i%2*352,159+(i/2)*63,341,56,toggle.bind(key),TEAL if on else SOFT,PAPER if on else INK,15)
		var icon=ui.rect(TextureRect.new(),btn,12,7,42,42)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.texture=ui.SkillIcons.texture(key)
		ui.label(btn,caption,59,2,270,27,15,PAPER if on else INK,true,0)
		ui.label(btn,line,59,28,273,25,12 if line.length()>19 else 14,PAPER if on else INK,false,0)
	if a.known.size()>10:
		ui.button(p,"上一页",445,481,122,45,detail.bind(skill_page-1),SOFT,INK,16).disabled=skill_page==0
		ui.button(p,"下一页",600,481,122,45,detail.bind(skill_page+1),SOFT,INK,16).disabled=(skill_page+1)*10>=a.known.size()
	if section=="lab":
		var full=a.q>=r.QUALITY_COST.size()
		var text="已达金色品质" if full else "升至%s · %d 金币"%[D.QUALITY[a.q+1],r.QUALITY_COST[a.q]]
		ui.button(p,text,36,370,182,50,confirm_quality,TEAL,PAPER,16).disabled=full
		var tip="在星灵仓库选择待领悟的技能。" if r.pending(a) else "提升品质不会改变攻防或重抽已有技能。"
		if a.level>=D.NODES.back(): tip="已过最后一次升级领悟，提升品质不会增加技能。"
		ui.label(p,tip,242,527,702,26,15,INK,true,0)
		ui.button(p,"送研 · %d 金币"%r.release_price(a),36,438,182,50,confirm_release,GOLD,INK,16).disabled=a.locked or selected in r.team or a.kind==0
	else:
		ui.button(p,"设为首发",36,362,182,47,change.bind("lead"),TEAL,PAPER,16).disabled=a.hp<=0
		ui.button(p,"移入仓库" if selected in r.team else "加入队伍",36,419,182,47,change.bind("team"),GOLD,INK,16).disabled=(selected in r.team and r.team.size()==1) or (selected not in r.team and r.team.size()==3)
		ui.button(p,"解锁" if a.locked else "锁定",36,476,182,47,change.bind("lock"),SOFT,INK,16).disabled=a.kind==0

func toggle(key):
	var a=r.pets[selected]
	if key not in a.known: return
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

func confirm_quality():
	var a=r.pets[selected]
	if section!="lab" or a.q>=r.QUALITY_COST.size(): return
	var q=a.q
	var cost=r.QUALITY_COST[q]
	var p=frame("小莹  /  提升品质",detail)
	var card=ui.panel(p,35,88,910,188,"e6f0e7",22)
	ui.portrait(card,a.kind,22,14,160)
	ui.label(card,"%s  #%d   Lv.%d"%[ui.pet_name(a.kind),selected,a.level],212,16,650,44,23,INK,true,0)
	for i in 2:
		var box=ui.panel(card,212+i*367,74,282,87,"fff2cb" if q+i==2 else PAPER,16)
		ui.label(box,D.QUALITY[q+i],0,5,282,40,23,COLORS[q+i],true)
		ui.label(box,"基础领悟失败率  %d%%"%r.MISS_RATE[q+i],0,43,282,35,17,INK,true)
	ui.label(card,"→",495,79,82,72,33,TEAL,true)
	var next=0
	for lv in D.NODES:
		if lv>a.level:
			next=lv
			break
	var hint="下次领悟在 %d 级，品质越高，越容易出现稀有技能。"%next
	if not next: hint="已过最后一次升级领悟（%d 级），升品不会再带来新技能。"%D.NODES.back()
	elif a.streak: hint="上次未领悟，%d 级领悟必成。升品仍可提高稀有技能出现的概率。"%next
	ui.label(p,hint,32,285,916,48,20,TEAL if next else "ad4628",true)
	ui.label(p,"升品必成，不改变战斗属性，不重抽已学或待选技能，也不补回错过的领悟。",32,334,916,40,17,INK)
	var left=r.journal.gold-cost
	ui.label(p,"升级后剩余 %d 金币"%left if left>=0 else "还差 %d 金币"%(-left),32,385,916,42,19,TEAL if left>=0 else "ad4628",true)
	ui.button(p,"取消",164,454,254,65,detail,SOFT,INK,20)
	ui.button(p,"确认提升 · %d 金币"%cost,502,454,314,65,promote.bind(selected,q),GOLD,INK,20).disabled=left<0

func promote(uid,q):
	if g.mode!="town_page" or section!="lab" or selected!=uid or uid not in r.pets or r.pets[uid].q!=q: return
	if r.promote(uid,q,g.save_game.bind(false)):
		g.chime(988)
		note="%s 品质提升成功！  %s → %s"%[ui.pet_name(r.pets[uid].kind),D.QUALITY[q],D.QUALITY[q+1]]
	else: note="未能提升品质，未扣除金币。"
	detail()

func confirm_release():
	var a=r.pets[selected]
	var p=pages.page(610,298)
	ui.label(p,"确认送交研究所？",30,24,390,44,23,INK,true,0)
	ui.label(p,"%s #%d · %s · Lv.%d\n领取 %d 金币后，永久失去该个体和它的技能。"%[ui.pet_name(a.kind),selected,D.QUALITY[a.q],a.level,r.release_price(a)],12,86,586,87,18,INK,true)
	ui.button(p,"取消",62,201,205,54,detail,TEAL,PAPER)
	ui.button(p,"确认送出",342,201,205,54,send_pet,GOLD,INK)

func send_pet():
	save(r.release(selected))
	list_pets(offset)

func inventory():
	section="inventory"
	items(false,0)

func shop(index):
	items(true,index)

func items(shop_mode,index,feedback={}):
	var keys=[]
	if shop_mode: keys=r.offers()
	else:
		for k in r.stock:
			if r.stock[k]>0: keys.append(k)
	index=clampi(index,0,maxi(0,(keys.size()-1)/6))
	var p=frame("果香集市" if shop_mode else "随身道具",Callable() if shop_mode else roster)
	if shop_mode:
		ui.button(p,"服饰",578,72,155,42,winter.catalog.bind(false),TEAL,PAPER,17)
		ui.button(p,"星币兑换",747,72,183,42,winter.exchange_page,GOLD,INK,17)
	ui.label(p,"稀有书每胜一场轮换。" if shop_mode else "点经验果或技能书后选择星灵。药水和球只能在野外战斗中使用。",34,73,900,40,16,TEAL,true,0)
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
		var icon=Icons.put(ui,card,("book"+str(D.MOVES[key][1]+1)) if book else key,8,19,70)
		ui.label(card,r.item_name(key)+"  ×"+str(r.stock.get(key,0)),82,10,217,34,16,INK,true,0)
		pages.paragraph(card,desc,82,42,211,58,14,TEAL)
		if shop_mode:
			ui.button(card,"%d 金币"%r.price(key),300,26,130,52,buy.bind(key,index),GOLD,INK,16)
			if key==feedback.get("key"):
				purchase_fx(p,card,icon,feedback)
		else:
			var usable=book or key.begins_with("fruit")
			ui.button(card,"使用" if usable else "战斗用",300,26,130,52,choose_item.bind(key),TEAL,PAPER,16).disabled=not usable
	if keys.is_empty(): ui.label(p,"背包空了，去果香集市看看吧。",120,230,740,60,21,TEAL,true)
	nav(p,keys.size(),index,shop if shop_mode else inventory_page)

func inventory_page(index):
	items(false,index)

func buy(key,index):
	var before=r.journal.gold
	var message=r.buy(key)
	var spent=before-r.journal.gold
	if spent>0:
		save(message+"  ×1")
	elif key in r.offers():
		note="金币不够，还差 %d 枚。"%(r.price(key)-before)
	else:
		note=message
	items(true,index,{"key":key,"spent":spent,"before":before})

func purchase_fx(page,card,icon,data):
	var spent=data.spent
	var balance=page.get_node("Balance")
	var color="15997c" if spent else "c5503c"
	var border=ui.panel(card,0,0,450,108,"00000000",18,color,3)
	var pulse=border.create_tween()
	pulse.tween_interval(.38)
	pulse.tween_property(border,"modulate:a",0.,.48)
	pulse.tween_callback(border.queue_free)
	var sound=card.create_tween()
	g.chime(880 if spent else 330)
	sound.tween_interval(.105)
	sound.tween_callback(g.chime.bind(1319 if spent else 247))
	if not spent:
		balance.add_theme_color_override("font_color",Color(color))
		var shake=card.create_tween()
		var x=card.position.x
		for offset_x in [-5,5,-3,3,0]:
			shake.tween_property(card,"position:x",x+offset_x,.052)
		return
	icon.pivot_offset=icon.size*.5
	var pop=icon.create_tween()
	pop.tween_property(icon,"scale",Vector2.ONE*1.24,.14)
	pop.tween_property(icon,"scale",Vector2.ONE,.32).set_trans(Tween.TRANS_BOUNCE)
	var count=ui.panel(card,246,35,43,31,TEAL,15,"fff6ca",2)
	ui.label(count,"+1",0,0,43,31,17,PAPER,true)
	var coin=ui.panel(page,634,24,93,40,"fff0c1",20)
	Icons.put(ui,coin,"gold",4,3,34)
	ui.label(coin,"−%d"%spent,38,0,53,40,16,"aa511e",true)
	var counter=balance.create_tween()
	counter.tween_method(func(v): balance.text="金币  %d"%roundi(v),float(data.before),float(data.before-spent),.36)
	for badge in [count,coin]:
		var tw=badge.create_tween()
		tw.tween_property(badge,"position:y",badge.position.y-22 if badge==count else badge.position.y+12,.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_interval(.45)
		tw.tween_property(badge,"modulate:a",0.,.23)
		tw.tween_callback(badge.queue_free)
	for i in 6:
		var star=Icons.put(ui,card,"xp",34,44,19)
		var sparkle=star.create_tween().set_parallel()
		sparkle.tween_property(star,"position",star.position+Vector2.RIGHT.rotated(TAU*i/6.)*Vector2(35,49),.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		sparkle.tween_property(star,"modulate:a",0.,.32).set_delay(.14)
		sparkle.chain().tween_callback(star.queue_free)

func choose_item(key):
	item=key
	section="use"
	list_pets(0)


func battle_menu(kind):
	if g.busy or g.mode!="duel": return
	var b=g.battle_engine
	if b.finished: return
	var p=ui.modal(792,530 if kind=="help" else 442)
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
			var limit=D.limit(sk.key)
			ui.label(p,"%s  ·  %d 能  ·  %s     %s"%[sk.name,b.cost_of(sk),limit,sk.desc],30,75+i*38,736,36,16,INK,true,0)
		ui.label(p,"我方 · "+b.player.passive_name+"  "+b.player.passive_desc,30,302,735,32,15,TEAL,true,0)
		ui.label(p,"对手 · "+b.enemy.passive_name+"  "+b.enemy.passive_desc,30,336,720,33,15,TEAL,true,0)
		for i in 2:
			var u=b.player if i==0 else b.enemy
			ui.label(p,"%s  攻%d 防%d  暴击 %.1f%%  闪避 %.1f%%"%[u.name,u.atk,u.def,u.crit if not b.tutorial else 0.,u.dodge if not b.tutorial else 0.],30+i*361,382,355,30,15,INK,true,0)
		ui.label(p,"格挡先扣。星能上限5。属性优势伤害+8%。",30,448,507,40,15,INK,false,0)
		ui.button(p,"状态说明",566,448,188,44,status_help,TEAL,PAPER,16)
		return
	if kind=="swap":
		for i in r.team.size():
			var id=r.team[i]
			var u=b.party[id]
			ui.portrait(p,u.id,42,84+91*i,78)
			ui.label(p,"%s #%d  Lv.%d  生命 %d/%d"%[u.name,id,u.level,u.hp,u.max_hp],135,91+i*91,452,58,18,INK,true,0)
			ui.button(p,"出战中" if b.active==id else "换上",601,92+i*91,150,55,g.switch_pet.bind(id),GOLD,INK).disabled=not b.can_switch(id)
		ui.label(p,"主动换宠耗1能，每轮一次。后台保留状态，冷却继续。",24,370,744,44,16,TEAL,true)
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
	ui.label(p,"除保留护盾效果外，格挡在下轮开始时清空。10 级解锁全星灵二阶觉醒被动。",39,442,714,45,16,TEAL,true,0)
