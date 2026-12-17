extends RefCounted
const Icons=preload("res://ui/item_icons.gd")
const W=preload("res://core/winter.gd")
const ITEMS=["scarf","cap","mitts","knit"]
const INK="183950"
const TEAL="106f67"
const GOLD="ffcf61"
const PAPER="fffbee"
const SOFT="e2f1eb"
var g
var p
var ui
var j
var w
var yaw=.26

func setup(game):
	g=game
	p=g.life.pages
	ui=g.ui
	j=g.life.journal
	w=j.winter

func persist():
	if g.save_game(): return true
	var box=p.page(610,215)
	p.paragraph(box,"未能保存，请检查空间或存档状态。关闭游戏前请重试保存。",40,73,530,100,19)
	return false

func pop(icon):
	icon.pivot_offset=icon.size*.5
	icon.scale=Vector2.ONE*.3
	icon.create_tween().tween_property(icon,"scale",Vector2.ONE,.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	g.chime(880)

func header(title):
	var box=p.page(960,588)
	ui.label(box,title,33,15,300,55,25,INK,true,0)
	p.wallet(box,362,22)
	return box

func exchange_page(note=""):
	var box=header("果香集市  /  兑换")
	ui.button(box,"道具",34,89,146,47,g.training.shop.bind(0),SOFT,INK)
	ui.button(box,"服饰",190,89,146,47,catalog.bind(false),SOFT,INK)
	ui.button(box,"星币兑换",346,89,166,47,exchange_page,TEAL,PAPER)
	var card=ui.panel(box,34,162,892,278,"f2ebd8",24)
	for i in 2:
		var ic=Icons.put(ui,card,["star","gold"][i],182+396*i,28,132)
		if i and note: pop(ic)
		ui.label(card,["1 星币","100 金币"][i],105+396*i,173,286,55,26,INK,true)
	ui.label(card,"→",366,48,160,90,52,TEAL,true)
	ui.label(card,"单向兑换",362,137,168,50,19,INK,true)
	ui.label(box,note if note else "星币也能用来买服饰。兑换后不能换回星币。",40,449,880,44,17,TEAL,true)
	ui.button(box,"兑换 100 金币" if j.star_coins else "星币不足",324,501,312,60,convert,GOLD,INK,21).disabled=j.star_coins<1

func convert():
	if not w.exchange(j) or not persist(): return
	exchange_page("兑换成功   ·   金币 +100")

func achievements():
	var box=header("星币成就")
	ui.button(box,"回到背包",34,86,168,46,p.bag,SOFT,INK)
	var goal=(w.badges+1)*5
	var rows=[["常胜搭档","野外胜利  %d / %d   ·   每 5 场可领 1 星币"%[g.growth.wins,goal]],
		["王城门前","首次战胜小剑，自动获得 1 星币。"],
		["圣诞慰问礼","完成小敏的第一份差事后，听听小翔的烦心事。"]]
	for i in 3:
		var card=ui.panel(box,34,155+132*i,892,116,"f1ebda",20)
		Icons.put(ui,card,"star",24,21,74)
		ui.label(card,rows[i][0],118,14,540,38,22,INK,true,0)
		ui.label(card,rows[i][1],118,56,550,40,17,TEAL,true,0)
		if i==0:
			ui.button(card,"领 1 星币",680,28,182,59,claim,GOLD,INK).disabled=g.growth.wins<goal
		else:
			ui.label(card,"已获得" if (w.boss if i==1 else w.phase>0) else "未获得",668,32,194,50,18,TEAL,true)

func claim():
	if w.claim(g.growth) and persist(): rewards({"star":1},achievements,"星币成就")

func preview(box,equip):
	var frame=ui.panel(box,34,151,325,334,"bbdfd8",23,"ffffff",2)
	var view=ui.rect(SubViewportContainer.new(),frame,6,6,313,322)
	var vp=SubViewport.new()
	vp.size=Vector2i(313,322)
	vp.own_world_3d=true
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	view.add_child(vp)
	var actor=g.art.ranger(vp,true)
	g.art.dress(actor,equip)
	actor.rotation.y=yaw
	var cam=Camera3D.new()
	vp.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=3.05
	cam.position=Vector3(0,1.34,4)
	var light=DirectionalLight3D.new()
	vp.add_child(light)
	light.rotation_degrees=Vector3(-28,22,0)
	frame.mouse_filter=Control.MOUSE_FILTER_STOP
	frame.gui_input.connect(func(e):
		if (e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT) or e is InputEventScreenDrag:
			yaw+=e.relative.x*.014
			actor.rotation.y=yaw
			vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	)
	ui.label(box,"左右拖动查看试穿效果",34,492,325,49,16,TEAL,true)

func catalog(closet=false,id=0,note="",from_shop=false):
	var box=header("我的衣橱" if closet else "果香集市  /  服饰")
	if closet:
		ui.button(box,"返回商店" if from_shop else "回到背包",34,88,160,45,catalog.bind(false,id) if from_shop else p.bag,SOFT,INK)
		ui.label(box,"只改变小镇探索外观，不影响战斗属性。",215,87,490,46,17,TEAL,true,0)
	else:
		ui.button(box,"道具",34,89,146,47,g.training.shop.bind(0),SOFT,INK)
		ui.button(box,"服饰",190,89,146,47,catalog.bind(false,id),TEAL,PAPER)
		ui.button(box,"星币兑换",346,89,166,47,exchange_page,SOFT,INK)
		ui.button(box,"我的衣橱",742,89,184,47,catalog.bind(true,id,"",true),SOFT,INK)
	var equip=w.worn.duplicate()
	if id not in equip and not closet: equip.append(id)
	preview(box,equip)
	for i in 4:
		var card=ui.button(box,"",380+i%2*279,151+i/2*125,266,111,catalog.bind(closet,i,"",from_shop),"ffdf90" if i==id else "f2eddd",INK)
		var icon=Icons.put(ui,card,ITEMS[i],9,15,80)
		if i==id and note: pop(icon)
		ui.label(card,W.NAMES[i],91,16,165,42,20,INK,true,0)
		var status="已穿戴" if i in w.worn else "已拥有" if i in w.owned else "未拥有" if closet else "1 星币"
		ui.label(card,status,92,57,164,35,17,TEAL,true,0)
	var tip="从果香集市购买服饰后即可穿戴。" if closet else "每件 1 星币，购买后可在衣橱穿戴。"
	if not closet and w.phase==W.SHOP: tip="赠礼与自用分开购买，每件 1 星币。" if j.star_coins else "星币不足，可在旅行背包查看星币成就。"
	ui.label(box,note if note else tip,371,403,569,65,17,TEAL,true)
	if closet:
		ui.button(box,"脱下" if id in w.worn else "穿戴" if id in w.owned else "尚未拥有",383,482,543,65,wear.bind(id,from_shop),GOLD,INK,20).disabled=id not in w.owned
	else:
		var gift=w.phase==W.SHOP
		var own=id in w.owned
		ui.button(box,"已拥有" if own else "为自己购买" if j.star_coins else "星币不足",381,482,262 if gift else 542,65,purchase.bind(id,false),GOLD,INK,19).disabled=own or not j.star_coins
		if gift:
			ui.button(box,"作为礼物购买",659,482,266,65,purchase.bind(id,true),TEAL,PAPER,19).disabled=not j.star_coins

func wear(id,from_shop=false):
	if id not in w.owned: return
	if id in w.worn: w.worn.erase(id)
	else: w.worn.append(id)
	g.art.dress(g.hero,w.worn)
	if persist(): catalog(true,id,"已穿戴" if id in w.worn else "已脱下",from_shop)

func purchase(id,present):
	if not w.buy(j,id,present) or not persist(): return
	catalog(false,id,"礼物已包好，给小翔看看吧。" if present else "已放入衣橱，可在旅行背包里换装。")

const REACTIONS=["浅蓝色的……嗯，这个颜色挺适合她的。","她早上出门老嫌耳朵冷，这下好了。","她天天在研究所洗东西，手都冻红了。","这上头还有棵小树。她肯定喜欢。"]
const INTRO=[
	[2,"诶，问个事——你跟研究所的小莹熟吗？"],[-1,"怎么了？"],
	[2,"没啥……就是圣诞节快到了嘛，你说送女生什么礼物比较合适？"],
	[-1,"送一套房子。"],[2,"……"],[-1,"呦，这么认真，到底要送给谁啊？"],
	[2,"哪有送谁！就随便一问……咳，对了，手头正好有件事，能帮我个忙不？"],
	["什么事？","先说给多少钱。",[],[[2,"你怎么跟小敏一个德行了，张口闭口都是钱。"]]],
	[2,"我这里有两个星币。你去小敏那儿看看，有没有什么便宜又体面的物件，帮我带一个回来。"],
	[2,"剩下一个星币，你也可以挑个自己喜欢的。"],[-1,"这么大方？"],[2,"趁我还没反悔，赶紧去。"],
	[-1,"对了，喜欢什么颜色的？"],[2,"她喜欢浅蓝色。"],[-1,"她？"],[2,"……我说的是浅蓝色比较好看。"]]
const MARKET=[
	[1,"欢迎光临！今天买点啥？"],[-1,"有没有什么便宜又体面的东西？"],[1,"有啊。"],[-1,"什么？"],
	[1,"我给你包个漂亮盒子，里头你自己装。"],[-1,"……我有星币。"],
	[1,"哎呀！早说嘛，看看我刚进的新货！一个星币能换一百金币，也能挑一件衣服。衣服可只收星币。"],
	[-1,"送女生的话，你推荐哪个？"],[1,"送谁啊？"],
	["替小翔买的。","保密。",[[1,"哦——那挑浅蓝色的吧，小莹喜欢。"],[-1,"我还没说送谁呢。"],[1,"这镇上一共才几个人啊？"]],[[1,"行行行，做生意的嘴最严了。话说回来，小翔最近是不是发工资了？"]]],
	[1,"送人的记得跟我说一声，我给你包好。盒子算我送的！"]]
const ASK=[
	[2,"哎，等一下！"],[-1,"又怎么了？"],[2,"要不这个礼物你帮我送给小莹吧。千万别说是我送的哈，就说是镇上给天天加班的人送的慰问礼。"],
	[-1,"咱们镇什么时候有这福利了？"],[2,"今天刚有的。"],[-1,"那我天天在外面打工，怎么没有？"],[2,"你刚才不是已经拿了一个星币了吗？"],
	["行，包在我身上。","我这人嘴不太严。",[[2,"靠谱，没白认识你。"]],[[2,"……再加五个金币。"],[-1,"突然就严了。"]]]]
const ENDING=[
	[2,"送到了？"],[-1,"嗯。"],[2,"她说什么了？"],[-1,"她问能不能退货。"],[2,"啊？"],
	[-1,"换成金币买二十张彩票。"],[2,"……"],[-1,"逗你的。她喜欢得很，当场就试了。"],
	[2,"真的？"],[-1,"不信自己去看看呗。"],[2,"我又不闲。"],[-1,"那我走了啊。"],[2,"哎！"],[-1,"又怎么了？"],
	[2,"她穿着……合适吗？"],[-1,"合适，好看着呢。"],[2,"……那就好。"]]

func begin(n):
	if g.story.stage<g.story.LAB: return
	if n==1 and w.phase==W.SHOP:
		say(MARKET,"挑选礼物",catalog.bind(false))
		return
	if n==0 and w.phase==W.DELIVER:
		say([[0,"你来啦！等我一下啊，还有两份报告没写完。"],[-1,"我是来送东西的。镇上给天天加班的人准备的圣诞慰问礼。"],
			[0,"啊？咱们镇终于想起来还有我这么个人了？"],[0,"哇，"+W.NAMES[w.gift]+"！我试试，怎么样？",true],
			["挺好看的。","采购的人眼光不错。",[[0,"嘿嘿，没想到加班还有这好处。"]],[[0,"那得给镇上写封表扬信！"]]],
			[0,"这不是小敏家的新款吗？一个星币能换一百金币，一百金币能买二十张彩票……"],[-1,"你不会想拿去退了吧？"],
			[0,"怎么可能！我又没那么喜欢买彩票。"],[0,"……不过你知道小敏那儿支不支持退货吗？"],[-1,"……"],
			[0,"哈哈哈，开玩笑的，我很喜欢。明年镇上还有这福利，记得再算我一个！"]],"交付礼物",advance.bind(W.DELIVER))
		return
	if n!=2: return
	match w.phase:
		W.NEW: say(INTRO,"接下委托",advance.bind(W.NEW))
		W.SHOP:
			if not j.star_coins and w.exchanged:
				say([[2,"礼物呢？"],[-1,"星币让我换成金币了。"],[2,"……我让你去买礼物，你拿去套现了？"],[-1,"下次一定。"],[2,"你最好是。"]],"查看星币成就",achievements)
			elif not j.star_coins:
				say([[2,"你倒是把自己打扮好了。我的礼物呢？"]],"查看星币成就",achievements)
			else: say([[2,"小敏那儿的新货，挑好记得让她包成礼物。"]],"知道了",p.close)
		W.SHOW: say([[2,"回来了？买的什么？"],[2,REACTIONS[w.gift],true],[-1,"你还挺了解她的嘛。"],[2,"一个镇上住这么久，知道点很正常吧。谢谢你啊，这是给你的报酬。"]],"领取报酬",advance.bind(W.SHOW))
		W.ASK: say(ASK,"答应帮忙",advance.bind(W.ASK))
		W.DELIVER: say([[2,"记住啊，镇上发的。可别说漏了。"]],"知道了",p.close)
		W.REPORT: say(ENDING,"完成委托",advance.bind(W.REPORT))
		W.DONE: say([[2,"她还真信了？那明年镇上又得发一份了。"]],"离开",p.close)

func say(lines,action,callback,extra=false):
	var line=lines[0]
	var box=p.page(912,450)
	ui.label(box,"圣诞慰问礼",32,17,540,50,24,TEAL,true,0)
	var choice=line[0] is String
	var n=-1 if choice else line[0]
	p.character(box,n)
	ui.label(box,"你怎么回答？" if choice else ("我" if n<0 else j.NPCS[n].name),308,87,540,48,26,INK,true,0)
	if choice:
		for i in 2:
			var branch=line[2+i]+lines.slice(1)
			ui.button(box,line[i],308,158+80*i,555,62,say.bind(branch,action,callback,i==1),GOLD if not i else TEAL,INK if not i else PAPER,19)
		return
	if n>=0 and n!=2:
		ui.button(box,"研究所服务" if n==0 else "购买商品",29,75,245,50,g.training.service.bind(n),TEAL,PAPER,18)
	p.paragraph(box,line[1],308,135,545,143,21)
	if line.size()>2:
		var ic=Icons.put(ui,box,ITEMS[w.gift],317,271,104)
		if n==0: unwrap(box,ic)
		else: pop(ic)
	var next=say.bind(lines.slice(1),action,callback,extra) if lines.size()>1 else callback
	if lines.size()==1 and w.phase==W.ASK: next=advance.bind(W.ASK,extra)
	ui.button(box,"继续对话  ›" if lines.size()>1 else action,570,321,292,62,next,GOLD,INK,19)

func unwrap(box,icon):
	var wrap=ui.panel(box,327,308,86,65,"bc3456",9,"8d2544",3)
	ui.panel(wrap,34,0,18,65,"ffcf65",2)
	var lid=ui.panel(box,321,293,98,24,"e65062",6,"932845",2)
	ui.panel(lid,39,0,20,24,"ffe08a",1)
	for i in 2:
		var bow=ui.panel(lid,22+i*27,-15,28,17,"ef9951",9,"ffe597",5)
		bow.pivot_offset=bow.size*.5
		bow.rotation=-.39 if i else .39
	lid.pivot_offset=lid.size*.5
	icon.pivot_offset=icon.size*.5
	icon.scale=Vector2.ZERO
	g.chime(554)
	var tw=box.create_tween()
	tw.tween_interval(.14)
	tw.tween_property(lid,"position",Vector2(407,236),.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(lid,"rotation",1.2,.36)
	tw.parallel().tween_property(lid,"modulate:a",0.,.32).set_delay(.09)
	tw.parallel().tween_property(wrap,"modulate:a",0.,.25).set_delay(.12)
	tw.parallel().tween_property(icon,"scale",Vector2.ONE,.36).set_delay(.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if box.is_visible_in_tree(): g.chime(988)
	)

func advance(expected,extra=false):
	if w.phase!=expected: return
	var prize=w.advance(g.growth,g.story,expected,extra)
	if w.phase!=expected+1: return
	if expected==W.DELIVER: g.art.show_present(g.hero,w.gift)
	if not persist(): return
	if prize.is_empty():
		p.close()
		return
	rewards(prize,begin.bind(2) if expected==W.SHOW else p.close,"圣诞慰问礼")

func rewards(prize,callback,title):
	var box=p.page(740,376)
	ui.label(box,title+"   /   收到物品",33,18,555,48,24,INK,true,0)
	var x=370-prize.size()*91
	for key in prize:
		var card=ui.panel(box,x+9,89,164,170,"f4e9d0",19)
		var name={"star":"星币","gold":"金币","fruit1":"小经验果","fruit2":"中经验果","xp":"首发经验"}[key]
		if key=="star" and prize[key]==2:
			for i in 2:
				var coin=Icons.put(ui,card,key,8+67*i,19,80)
				coin.pivot_offset=coin.size*.5
				coin.scale=Vector2.ZERO
				var tw=coin.create_tween()
				tw.tween_interval(.17*i)
				tw.tween_callback(g.chime.bind(784+204*i))
				tw.tween_property(coin,"scale",Vector2.ONE,.33).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else: pop(Icons.put(ui,card,key,33,9,98))
		ui.label(card,name+" ×"+str(prize[key]),0,112,164,44,17,INK,true)
		x+=182
	ui.button(box,"继续对话" if w.phase==W.ASK and prize.has("fruit1") else "收下",216,289,308,57,callback,TEAL,PAPER,20)
