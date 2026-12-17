extends RefCounted

const Icons=preload("res://ui/item_icons.gd")
const INK="1c4157"
const NAVY="173854"
const TEAL="116b63"
const PAPER="fffbee"
const GOLD="ffce58"

var life
var ui
var g
var data
var tune=[]
var tab=0

func setup(owner):
	life=weakref(owner)
	ui=owner.ui
	g=owner.g
	data=owner.journal
	story=g.story
	ui.button(ui.world,"旅行背包",995,25,108,49,bag,"12324ce8",PAPER,16)

func page(w,h):
	g.mode="town_page"
	g.touch_input.reset()
	ui.joystick.reset()
	g.notice=0
	ui.toast.get_parent().hide()
	var p=ui.modal(w,h)
	ui.button(p,"返回",w-133,22,103,44,close,NAVY,PAPER,16)
	return p

func close():
	tune.clear()
	ui.overlay.hide()
	ui.joystick.reset()
	g.touch_input.reset()
	g.mode="room" if life.get_ref().rooms.index else "island"

func paragraph(parent,text,x,y,w,h,size=16,color=INK):
	var line=ui.label(parent,text,x,y,w,h,size,color,false,0)
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return line

func wallet(p,x,y):
	var c1=ui.panel(p,x,y,196,44,"ffe39b",15)
	ui.label(c1,"金币   × %d"%data.gold,0,0,196,44,18,INK,true)
	var c2=ui.panel(p,x+212,y,196,44,"c9e6ec",15)
	ui.label(c2,"星币   × %d"%data.star_coins,0,0,196,44,18,INK,true)

func _item_icon_key(key:String)->String:
	if key in g.growth.D.MOVES:
		return "book"+str(g.growth.D.MOVES[key][1]+1)
	return key

func _item_desc(key:String)->String:
	if key=="ticket":
		return "彩票体验券 ×%d  ·  可在镇东彩票柜台免费体验一次"%story.vouchers
	if key in g.growth.D.MOVES:
		var m=g.growth.D.MOVES[key]
		return "%s ×%d  ·  %s · %s（点击即可让星灵学习）"%[g.growth.item_name(key),int(g.growth.stock.get(key,0)),g.growth.D.RARITY[m[1]],m[5]]
	var qty:int=int(g.growth.stock.get(key,0))
	var value=g.growth.ITEMS[key][2]
	if key.begins_with("ball"):
		return "%s ×%d  ·  捕获倍率 ×%s（野外战斗时使用）"%[g.growth.item_name(key),qty,str(value)]
	if key.begins_with("fruit"):
		return "%s ×%d  ·  增加 %d 点经验（点击即可使用）"%[g.growth.item_name(key),qty,int(value)]
	var stat_lbl:="恢复 %d 点生命"%int(value) if key.begins_with("hp") else "恢复 %d 点星能"%int(value)
	return "%s ×%d  ·  %s（战斗时使用）"%[g.growth.item_name(key),qty,stat_lbl]

func bag(section=0,item_page:int=0):
	if g.mode not in ["town_page","island","book"]: return
	tab=clampi(section,0,1)
	var p=page(924,524)
	ui.label(p,"旅行背包",33,19,192,50,27,INK,true,0)
	for i in 2:
		ui.button(p,["随身行囊","访客伙伴"][i],248+i*158,22,144,45,bag.bind(i,0),TEAL if i==tab else "eee3ca",PAPER if i==tab else INK,17)
	ui.button(p,"星灵仓库",604,22,158,45,g.book,GOLD,INK,16)
	match tab:
		0:
			wallet(p,31,86)
			ui.label(p,"点击图标查看说明；经验果与技能书可直接使用",455,86,437,44,15,TEAL,true,2)
			var owned:Array=[]
			var order_prefixes=["ball","hp","en","fruit"]
			for pref in order_prefixes:
				for tier in ["1","2","3"]:
					var k:String=pref+tier
					if int(g.growth.stock.get(k,0))>0:
						owned.append([k,int(g.growth.stock[k])])
			if story.vouchers>0:
				owned.append(["ticket",int(story.vouchers)])
			for k in g.growth.stock.keys():
				if str(k) in g.growth.D.MOVES and int(g.growth.stock[k])>0:
					owned.append([str(k),int(g.growth.stock[k])])
			var bg=ui.panel(p,31,142,862,306,"f4ecd8",20,"dfd1b0",2)
			var info_lbl=ui.label(p,"只展示已收集到的道具，点击图标查看详情。",34,462,650,40,15,TEAL,true,0)
			if owned.is_empty():
				ui.label(bg,"还没有收集到道具。",0,115,862,60,21,TEAL,true)
				return
			var page_total:int=maxi(1,ceili(float(owned.size())/8.0))
			var cur_p:int=clampi(item_page,0,page_total-1)
			for i in 8:
				var idx:int=cur_p*8+i
				if idx>=owned.size(): break
				var entry:Array=owned[idx]
				var key:String=str(entry[0])
				var qty:int=int(entry[1])
				var col:int=i%4
				var row:int=i/4
				var usable:bool=key.begins_with("fruit") or (key in g.growth.D.MOVES)
				var captured_key:String=key
				var captured_usable:bool=usable
				var card_action:Callable=func():
					if captured_usable:
						g.training.choose_item(captured_key)
					else:
						info_lbl.text=_item_desc(captured_key)
				var card=ui.button(bg,"",20+col*208,16+row*140,196,128,card_action,"fff9e9",INK,14)
				var icon=Icons.put(ui,card,_item_icon_key(key),62,8,72)
				if icon: icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
				ui.label(card,g.growth.item_name(key) if key!="ticket" else "彩票体验券",6,80,184,24,14,INK,true)
				var badge_pill=ui.panel(card,128,8,58,24,"173854" if not usable else "116b63",12)
				badge_pill.mouse_filter=Control.MOUSE_FILTER_IGNORE
				ui.label(badge_pill,"×%d"%qty,0,0,58,24,13,PAPER,true)
				ui.label(card,"点击使用" if usable else "点击查看",6,104,184,20,12,"a05719" if usable else "587380",true)
			if page_total>1:
				ui.button(p,"上一页",700,460,90,42,bag.bind(0,cur_p-1),"eee3ca",INK,14).disabled=(cur_p==0)
				ui.button(p,"下一页",800,460,90,42,bag.bind(0,cur_p+1),"eee3ca",INK,14).disabled=(cur_p+1>=page_total)
		1:
			ui.label(p,"观察 %d / 4    ·    结识 %d / 4    ｜   探索伙伴只随行，出战仍由%s负责。"%[data.seen.size(),data.pals.size(),ui.pet_name(g.chosen)],32,80,870,43,16,TEAL,true,0)
			for i in 4:
				var x=29+437*(i%2)
				var y=133+174*(i/2)
				var card=ui.panel(p,x,y,426,162,"f2ebd9",18)
				ui.panel(card,13,13,82,82,data.VISITORS[i][5],41)
				ui.portrait(card,4+i,15,14,78)
				ui.label(card,data.VISITORS[i][0],107,8,112,42,20,INK,true,0)
				ui.label(card,data.VISITORS[i][1],215,9,192,39,15,TEAL,true,2)
				paragraph(card,data.VISITORS[i][2],107,45,306,49,15)
				var active=data.companion==i
				var available=data.available(i,g.night)
				ui.label(card,"随行中" if active else ("已结识" if i in data.pals else "足迹"),34,102,120,44,16,TEAL,true,0)
				if i in data.pals:
					ui.button(card,"结束随行" if active else "一起出发",244,101,161,45,equip.bind(-1 if active else i),TEAL,PAPER,16)
				else:
					var txt="前往观察" if available else ("夜曲未奏" if i==3 and not data.melody else ("白天出现" if i<2 else "夜晚出现"))
					ui.button(card,txt,244,101,161,45,go.bind(i),TEAL,PAPER,16).disabled=not available

func equip(i):
	if i>=0: data.befriend(i)
	else: data.companion=-1
	close()
	g.new_buddy()
	g.save_game()
	g.chime(988 if i>=0 else 660)

func go(id):
	close()
	life.get_ref().approach(id)

func talk(npc_idx:int, room_id:int=0, message:String=""):
	if room_id!=3:
		conversation(npc_idx)
		return
	var npc:Dictionary=data.NPCS[clampi(npc_idx,0,data.NPCS.size()-1)]
	var p=page(700,400)
	ui.label(p,"%s  ·  %s"%[npc["name"],npc["spot"]],32,20,470,48,26,INK,true,0)
	var card=ui.panel(p,28,84,644,142,"f2ead6",20,"ded0b1",1)
	paragraph(card,"呐，琴谱给你抄了一份放这儿了。自个儿对照着敲，别敲得满镇鸡飞狗跳就行。",24,22,596,100,18,INK)

	if room_id==3:
		var hint="风灯点亮后，夜晚才能奏响三铃。" if not g.night else ("夜曲已经响过，听说星灯狸半夜会在钟楼附近现身，天黑后去转转吧。" if data.melody else "试试按「星 → 月 → 日」顺序敲响三铃："+"  ".join(tune))
		ui.label(p,message if message else hint,30,240,640,36,16,TEAL,true)
		for k in 3:
			ui.button(p,["日铃","星铃","月铃"][k],44+k*214,292,184,64,ring.bind(k),["ffc958","9cdbd2","b6cdeb"][k],INK).disabled=not g.night or data.melody

func ring(k):
	if not g.night or data.melody: return
	g.chime([784,523,659][k])
	if k!=[1,2,0][tune.size()]:
		tune.clear()
		talk(2,3,"铃音散了。先星、再月、最后太阳，再试一次。")
		return
	tune.append(["日","星","月"][k])
	if tune.size()==3:
		data.melody=true
		tune.clear()
		life.get_ref().refresh()
		g.save_game()
		talk(2,3,"星灯狸回应夜曲啦！夜里去钟楼附近找它吧。")
	else:
		talk(2,3)

func pet(i):
	var p=page(646,340)
	var known=i in data.pals
	ui.portrait(p,4+i,26,13,101)
	ui.label(p,data.VISITORS[i][0],141,17,311,52,26,INK,true,0)
	ui.label(p,data.VISITORS[i][1]+"   ·   风铃镇小伙伴",142,69,460,42,17,TEAL,true,0)
	paragraph(p,["它把最甜的一瓣橘子留给了你。","小小的翅膀在你手心洒下星粉。","它伸出鳍，轻轻拍了拍你的手背。","尾灯一明一暗，正好是夜曲的节拍。"][i],34,132,578,64,18)
	ui.button(p,"一起出发" if known else "邀它随行",37,246,271,57,equip.bind(i))
	ui.button(p,"陪它玩一会",333,246,275,57,play.bind(i),TEAL,PAPER)

func play(i):
	close()
	life.get_ref().celebration=i
	life.get_ref().play_left=3.8
	var pet_node=life.get_ref().guests[i]
	var tw=pet_node.create_tween()
	tw.tween_property(pet_node,"scale",Vector3(1.09,.71,1.09),.16)
	tw.tween_property(pet_node,"scale",Vector3.ONE*.92,.41).set_trans(Tween.TRANS_ELASTIC)
	g.info(["蜜柑狐邀请伙伴一起追尾巴！","绒光蝶给伙伴送来一阵花香。","荷露螈朝伙伴吐了个小水泡。","星灯狸为伙伴哼起了夜曲。"][i])
	g.chime(987)

var task_button
var story
const LINES={
	0:[
		"经验果今天特价，四十金币，姑娘来一颗不？",
		["四十金币也太贵了，你这经验果是金子做的？","能先赊账吗？"],
		["原价五十金币，经验果成本都多少了。看你这个穷酸样就卖你三十吧！","想得美，梦里啥都能赊，睡醒记得把钱送来。"],
		"哎，你有星灵！这附近的桃桃兔净挑甜果子啃。你帮我赶走它我就给你二十金币。"],
	2:[
		"行啊，这么快就赶走了。",
		["说好二十，一枚不能少。","下回还找我啊！"],
		["数两遍啦！拿着，再给你俩星灵球，别说我抠门。","行嘞，下次给你打折！"],
		"这颗果子磕了点皮不好卖，也给你吧。研究所的小莹是倒卖星灵的，不知道她还缺不缺人手，你要缺钱的话可以问问她。"],
	3:[
		"今天总算发工资了！",
		["听说你这里可以买卖星灵，你这里还缺人手吗","你手上那张是彩票吗？"],
		["我跟你说，倒卖星灵这一行并不是什么发家致富的方法。我现在每天都寄希望于买彩票挣大钱。","没错，每天买一张，总有一天能中的。真要中了头奖，我头一件事就是把工作辞了！"],
		"帮我把这包票纸送到「明天就发财」彩票店吧，我现在没有时间。老板签了收条带回来，四十金币归你。"],
	4:[
		"小莹让你送来的？来得正巧，店里票纸刚用见底。稍等，给你盖个章。",
		["她以前真中过奖吗？","这纸上怎么还有个爪印？"],
		["中过一回，一块钱！她当时差点把工牌扯了，算完房租又老实回去上班了。","路上被桃桃兔踩了一脚，小莹非说这叫招财印，擦都舍不得擦。"],
		"收条拿稳。先回去找小莹吧，买不买彩票都不耽误交差。"],
	5:[
		"收条拿回来啦？这是给你的金币。还有张老板塞的体验券，我死活忍住没刮，送你啦。",
		["真中头奖请你吃大餐。","你要是真发财了呢？"],
		["行。","那我高低得去王城买个大房子，每天躺平不上班，再养几只星灵，嘿嘿.."],
		"体验券去彩票店用就行。我继续埋头干活啦，白日梦今天就做到这儿。"]
}

func _item_child_holder(btn:Control)->Control:
	var h:=Control.new()
	h.mouse_filter=Control.MOUSE_FILTER_IGNORE
	btn.add_child(h)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	return h

func refresh_story():
	if is_instance_valid(task_button):
		task_button.text="主线  ·  "+story.OBJECTIVES[story.stage]

func tracker():
	if g.mode=="town_page": close()
	g.open_quest()

func track_story():
	close()
	if g.mode=="room": life.get_ref().rooms.leave()
	match story.stage:
		story.RABBIT:
			if not g.growth.available(1):
				g.info("桃桃兔休息中，稍等片刻。")
			else: g.find_pet(1)
		story.MARKET,story.PAYMENT: life.get_ref().approach(5)
		story.LAB,story.RECEIPT: life.get_ref().approach(4)
		_: life.get_ref().approach(15)

# Render only one frame of the current character in an isolated viewport.
func character(p,n):
	var box=ui.panel(p,29,132 if n>=0 and n!=3 else 86,245,292,"b2ddd0" if n>=0 else "ffdf98",23)
	var vc=ui.rect(SubViewportContainer.new(),box,0,0,245,292)
	var vp=SubViewport.new()
	vp.size=Vector2i(245,292)
	vp.own_world_3d=true
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	vc.add_child(vp)
	var model=g.art.ranger(vp) if n<0 else g.art.resident_actor(vp,n)
	model.rotation.y=.18
	var cam=Camera3D.new()
	vp.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2.24 if n<0 else 1.83
	cam.position=Vector3(0,1.56 if n<0 else 1.21,4)
	var light=DirectionalLight3D.new()
	vp.add_child(light)
	light.rotation_degrees=Vector3(-28,22,0)
	var ribbon=ui.panel(box,16,237,213,43,NAVY,16)
	ui.label(ribbon,"我" if n<0 else ("小剑" if n==6 else data.NPCS[n].name),0,0,213,43,19,PAPER,true)

func xiaojian_talk():
	var p=page(912,450)
	ui.label(p,"风铃东广场   /   剑羽少侠  ·  小剑",34,18,690,48,22,TEAL,true,0)
	character(p,6)
	ui.label(p,"小剑",308,68,260,44,26,INK,true,0)
	paragraph(p,"出剑讲究个稳准狠。我这搭档剑羽狼使一手「苍羽剑舞」，风都要被它劈开，敢不敢上场碰几招？",308,116,562,92,20)
	var badge_box=ui.panel(p,308,218,562,116,"f2ead6",18,"dcd0b0",2)
	ui.portrait(badge_box,15,12,8,98)
	ui.label(badge_box,"小剑专属星灵  ·  剑羽狼  （Lv.30）",124,14,420,30,19,INK,true,0)
	ui.label(badge_box,"剑系  ·  特性：剑心澄明（暴击率 +10%）",124,46,420,26,15,TEAL,true,0)
	ui.label(badge_box,"专属技：苍羽剑舞（二连击 · 易伤 2 轮）",124,74,420,26,15,"8c4e18",false,0)
	ui.button(p,"切磋 · 剑羽狼",588,354,270,56,func():
		close()
		g.preview_duel(15)
	,GOLD,INK,19)
	ui.button(p,"返回小镇",308,354,220,56,close,"e6efeb",INK,18)

func conversation(n,step=0,choice=0):
	var s=story.stage
	var active=story.CONTACT[s]==n
	var who=data.NPCS[n]
	var p=page(912,450)
	ui.label(p,who.spot+"   /   "+["研究所打工人","商店老板","钟楼守钟人","小镇消息通","药店老板","彩票店老板"][n],34,18,690,48,22,TEAL,true,0)
	character(p,-1 if step==1 else n)
	var text=who.line
	if active:
		var lines=LINES[s]
		text=lines[step] if step!=2 else lines[2][choice]
	elif n==0 and s==story.DELIVERY: text="别忘了找彩票店老板签收条哈！"
	elif n==0 and story.last>=0:
		text=["真中头奖啦？！你可得请客啊。","一百金币？！","二十金币！","保本保本，快揣兜里！","跟我当年一个水平，一枚也是钱。","没事儿，咱俩明天继续老实打工挣钱！"][story.last]
	ui.label(p,"你怎么回答？" if step==1 else who.name,308,88,545,47,26,INK,true,0)
	if step==1:
		for i in 2:
			ui.button(p,text[i],307,151+i*72,560,59,conversation.bind(n,2,i),GOLD if i==0 else TEAL,PAPER if i else INK,19)
		return
	paragraph(p,text,309,133,546,158,22)
	if active:
		if step==3:
			ui.button(p,["接下差事","","领工钱","接下送货","交货取收条","交收条领钱"][s],588,310,270,60,complete.bind(s,n),GOLD,INK,19)
		else:
			ui.button(p,"继续对话  ›",588,310,270,60,conversation.bind(n,step+1),GOLD,INK,19)
	if n!=3:
		var action=lottery if n==5 else g.training.service.bind(3 if n==4 else n)
		ui.button(p,["研究所服务","购买商品","接跑腿活","","查看队伍","看看彩票"][n],29,75,245,50,action,TEAL,PAPER,18)

func complete(s,n):
	var result=story.advance(s,n,g.growth)
	if result=="": return
	var saved=g.save_game()
	if not saved: result+="\n未能保存，请检查磁盘空间。"
	refresh_story()
	g.chime(880)
	var paid=s in story.REWARDS
	if saved and not paid:
		close()
		return
	var h=436 if paid else 358
	var p=page(756,h)
	ui.label(p,("领取奖励" if paid else "差事进展")+"   /   "+data.NPCS[n].name,32,18,530,47,23,TEAL,true,0)
	if paid:
		var rewards=story.REWARDS[s]
		var hint=paragraph(p,result,40,252,676,72,18)
		hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var x=378-82*rewards.size()
		for key in rewards:
			var card=ui.button(p,"",x+8,88,148,154,reward_info.bind(hint,key),"f5e9ce",INK)
			Icons.put(ui,card,key,26,5,96)
			var amount=ui.panel(card,23,105,102,37,NAVY,18)
			ui.label(amount,("+" if key in ["gold","xp"] else "×")+str(rewards[key]),0,0,102,37,20,PAPER,true)
			x+=164
	else:
		paragraph(p,result,37,79,690,135,19)
	ui.button(p,"收下",283,h-98,190,56,close,GOLD,INK,18)

func reward_info(hint,key):
	var pet=g.growth.captain()
	hint.text={
		"gold":"金币 · 在果香集市购买道具。",
		"fruit1":"小经验果 · 在背包里使用，为指定星灵增加 20 经验。",
		"ball1":"普通星灵球 · 野外战斗中使用，对方生命越低越容易收服。",
		"xp":"首发经验 · 已计入 %s，当前 Lv.%d。"%[ui.pet_name(pet.kind),pet.level],
		"ticket":"彩票体验券 · 到镇东的彩票店免费抽一次。"
	}[key]

func lottery(note="",reveal=false):
	if life.get_ref().rooms.index!=4: return
	var p=page(812,536)
	ui.label(p,"明天就发财   /   彩票柜台",32,17,600,50,25,"943e30",true,0)
	var left=story.remaining(Time.get_date_string_from_system())
	var prize_gold=story.PRIZES[story.last][1] if reveal else 0
	var balance=ui.label(p,"金币 %d     ·     体验券 %d     ·     今日还可买 %d / 5 张"%[data.gold-prize_gold,story.vouchers,left],35,74,733,38,18,TEAL,true,0)
	for i in 6:
		var prize=story.PRIZES[i]
		var card=ui.panel(p,32+(i%2)*378,125+(i/2)*61,368,53,"ffde91" if i==0 else "f2ead6",14)
		card.name="Prize%d"%i
		ui.label(card,"%s     %d 金币"%[prize[0],prize[1]],15,0,223,53,17,INK,true,0)
		ui.label(card,"%.2f%%"%(prize[2]/100.),226,0,123,53,16,TEAL,true,2)
	var result=ui.label(p,note if note else "即时开奖，可能未中奖。体验券不占购买次数。",26,316,760,63,19,"953c26",true)
	var voucher=ui.button(p,"使用体验券",35,395,350,60,buy_ticket.bind(true),TEAL,PAPER,19)
	voucher.disabled=story.vouchers<1
	var cash=ui.button(p,"花 5 金币买一张",416,395,357,60,buy_ticket.bind(false),GOLD,INK,19)
	cash.disabled=left<=0 or data.gold<5
	ui.label(p,"仅限游戏金币   ·   每天按设备本地日期重置   ·   不影响主线进度",33,469,741,39,15,INK)

	if not reveal: return
	voucher.disabled=true
	cash.disabled=true
	var winning=story.last
	var target=p.get_node("Prize%d"%winning)
	var ticket=ui.panel(p,118,316,576,63,"173854",16,"f1bd57",2)
	Icons.put(ui,ticket,"ticket",14,5,52)
	ui.label(ticket,"正在刮开彩票…",76,0,424,63,19,PAPER,true)
	var strip=ui.panel(ticket,9,52,558,5,"fed069",2)
	result.hide()
	var tw=p.create_tween()
	g.chime(523)
	tw.tween_property(strip,"size:x",0.,.65).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		if not p.is_visible_in_tree(): return
		ticket.hide()
		result.show()
		result.pivot_offset=result.size*.5
		result.scale=Vector2.ONE*.7
		balance.text="金币 %d     ·     体验券 %d     ·     今日还可买 %d / 5 张"%[data.gold,story.vouchers,left]
		ui.panel(target,0,0,368,53,"00000000",14,TEAL if prize_gold else "947969",3)
		g.chime(880 if prize_gold else 392)
		if prize_gold:
			for i in 8:
				var side=1 if i>=4 else -1
				var origin=391+side*207
				var coin=Icons.put(ui,p,"gold",origin,343,28)
				var t=coin.create_tween()
				var dx=side*(18.+(i%4)*47.)
				var height=22.+(i%3)*10.
				t.tween_method(func(f):
					coin.position=Vector2(origin+dx*sqrt(f),343-height*sin(f*PI)+17*f)
					coin.modulate.a=1.-f
				,0.,1.,.58)
				t.tween_callback(coin.queue_free)
	)
	tw.tween_property(result,"scale",Vector2.ONE,.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if not p.is_visible_in_tree(): return
		g.chime(1319 if prize_gold else 294)
		voucher.disabled=story.vouchers<1
		cash.disabled=left<=0 or data.gold<5
	)

func buy_ticket(free):
	if life.get_ref().rooms.index!=4 or g.mode!="town_page": return
	var today=Time.get_date_string_from_system()
	var valid=story.vouchers>0 if free else (story.remaining(today)>0 and data.gold>=5)
	var note=story.draw(data,today,free)
	if not g.save_game(): note+="  ·  保存失败"
	lottery(note,valid and DisplayServer.get_name()!="headless")
