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
	task_button=ui.button(ui.world,"",26,182,284,45,tracker,GOLD,INK,16)
	refresh_story()
	ui.button(ui.world,"旅行背包",171,130,139,43,bag,TEAL,PAPER,17)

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

func bag(section=0):
	if g.mode not in ["town_page","island","book"]: return
	tab=clampi(section,0,1)
	var p=page(924,510)
	ui.label(p,"旅行背包",33,19,192,50,27,INK,true,0)
	for i in 2:
		ui.button(p,["随身行囊","访客伙伴"][i],261+i*158,22,144,45,bag.bind(i),TEAL if i==tab else "eee3ca",PAPER if i==tab else INK,17)
	match tab:
		0:
			wallet(p,31,95)
			ui.label(p,"小镇手记   %d / 15"%life.get_ref().local_count(),570,95,312,43,18,TEAL,true,2)
			var box=ui.panel(p,31,164,862,296,"f4ecd8",20,"dfd1b0",2)
			ui.label(box,"我的行囊与生计账本",28,22,420,38,22,INK,true,0)
			paragraph(box,"集市找小敏买道具，诊所找药店老板，研究所找小莹补习或寄送星灵。\n\n金币不够？找小翔接跑腿活，或去镇上找宝箱。",28,74,800,120,17,"3e5f68")
			ui.button(box,"队伍与仓库",28,218,242,52,g.training.roster,TEAL,PAPER)
			ui.button(box,"道具与技能书",302,218,242,52,g.training.inventory,GOLD,INK)
			ui.button(box,"小镇导览",576,218,242,52,g.guide_from_bag,TEAL,PAPER)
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
	paragraph(card,"咳，我只是顺手把琴谱抄给你。敲错也没事，我就在这儿。",24,22,596,100,18,INK)

	if room_id==3:
		var hint="风灯点亮后，夜晚才能奏响三铃。" if not g.night else ("已唤醒星灯狸，夜里去钟楼附近看看吧。" if data.melody else "试试按「星 → 月 → 日」顺序敲响三铃："+"  ".join(tune))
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
		talk(2,3,"星灯狸回应了夜曲！夜里去钟楼附近找它吧。")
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
		"经验果特价，三十金币。姑娘，来一个？",
		["原价多少？","能赊账吗？"],
		["也是三十。特地给你报个价，简称特价。","能啊，梦里随便赊。醒了记得来结账。"],
		"哎，你有星灵！仓库那只桃桃兔，净挑甜的啃。帮我赶走它，给你二十。"],
	2:[
		"好家伙，少吃两颗果子，省下的钱够付你工钱了。",
		["说好二十，一枚不能少。","下回还找我啊！"],
		["数两遍了！拿着，再给你俩球，别说我小气。","行，先给你俩球。下回连兔子一块儿带回来。"],
		"这颗果子也拿走，快过期了。研究所的小莹正缺人手，你去问问。"],
	3:[
		"今天发工资。交完房租，买完星灵饲料，还剩八个金币。",
		["好歹还有八个。","你手上那张是彩票？"],
		["现在剩三个了。另五个变成了一个梦想。","嘘！等中了头奖，我就把早上叫我起床的铃羽雀也送去度假。"],
		"帮我把这包票纸送到镇东的「明天就发财」吧。带回收条，四十金币归你。"],
	4:[
		"小莹托你送来的？正好，店里的票纸用完了。来，给你盖个章。",
		["她真中过奖吗？","这票上怎么还有爪印？"],
		["中过一枚。她说那是辞职路上的第一桶金。","桃桃兔踩的。小莹说印上去讨个好彩头。"],
		"收条拿好。先回去领工钱吧，买不买彩票都不耽误交差。"],
	5:[
		"收条给我，工钱给你。还有张店里送的体验券，我忍住没用！",
		["中了头奖请你吃饭。","你要是真发财了呢？"],
		["我要吃两碗面，一碗加蛋，一碗也加蛋。","先睡到自然醒。再给咱俩一人买栋房，门口种满经验果。"],
		"券去镇东店里用就行。我先回去干活了，今天的梦做到这儿。"]
}

func refresh_story():
	task_button.text="主线  ·  "+story.OBJECTIVES[story.stage]

func tracker():
	if g.mode not in ["island","town_page"]: return
	var s=story.stage
	var p=page(740,360)
	ui.label(p,"第一章   /   先挣他一个亿",34,20,544,46,24,INK,true,0)
	var card=ui.panel(p,32,86,676,150,"f2ead6",18)
	ui.label(card,"兜里比脸还干净" if s<3 else "打工是不可能打工的",24,10,620,38,18,TEAL,true,0)
	paragraph(card,story.OBJECTIVES[s]+"\n"+["先到红棚下问问，有没有能挣钱的活。","到镇上找桃桃兔。图鉴里的试演不计入任务。","桃桃兔已经离开仓库，回果香集市结账吧。","研究所里外都能找到她。","点击店内老板交货，买不买彩票都可以。","收条盖好章了，回研究所找小莹。","去镇东试试体验券，或继续探索风铃小镇。"][s],24,48,625,90,18)
	ui.button(p,"前往彩票店" if s==story.DONE else "带我过去",213,265,314,57,track_story,GOLD,INK,19)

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
	ui.label(ribbon,"我" if n<0 else data.NPCS[n].name,0,0,213,43,19,PAPER,true)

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
	elif n==0 and s==story.DELIVERY: text="镇东那家，找老板拿收条，别忘了啊。"
	elif n==0 and story.last>=0:
		text=["头奖？！你还记得是谁带你去的吗？","一百金币？！这顿面我可要加俩蛋。","二十金币！够买不少饲料啦。","回本了！快收好。","跟我一样，一枚也是钱。","没事，咱俩又站在同一起跑线上了。"][story.last]
	ui.label(p,"你怎么回答？" if step==1 else who.name,308,88,545,47,26,INK,true,0)
	if step==1:
		for i in 2:
			ui.button(p,text[i],307,151+i*72,560,59,conversation.bind(n,2,i),GOLD if i==0 else TEAL,PAPER if i else INK,19)
		return
	paragraph(p,text,309,133,546,127,22)
	if active:
		if step==3:
			ui.button(p,["接下差事","","领工钱","接下送货","交货取收条","交收条领钱"][s],588,310,270,60,complete.bind(s,n),GOLD,INK,19)
		else:
			ui.button(p,"继续对话  ›",588,310,270,60,conversation.bind(n,step+1),GOLD,INK,19)
	elif n in [0,2,3] and not life.get_ref().rooms.index:
		ui.button(p,["去研究所","","去钟楼","去诊所"][n],588,310,270,60,go.bind([9,9,11,10][n]),GOLD,INK,18)
	if n!=3:
		var action=lottery if n==5 else g.training.service.bind(3 if n==4 else n)
		ui.button(p,["研究所服务","购买商品","接跑腿活","","查看队伍","看看彩票"][n],29,75,245,50,action,TEAL,PAPER,18)
	ui.label(p,"主线   /   "+story.OBJECTIVES[s],305,388,549,34,16,TEAL,true,0)

func complete(s,n):
	var result=story.advance(s,n,g.growth)
	if result=="": return
	if not g.save_game(): result+="\n未能保存，请检查磁盘空间。"
	refresh_story()
	g.chime(880)
	var paid=s in story.REWARDS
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
	ui.button(p,"稍后再去",40,h-98,190,56,close,TEAL,PAPER,17)
	ui.button(p,"去彩票店" if story.stage==story.DONE else story.OBJECTIVES[story.stage],256,h-98,458,56,track_story,GOLD,INK,18)

func reward_info(hint,key):
	var pet=g.growth.captain()
	hint.text={
		"gold":"金币 · 在果香集市购买道具。",
		"fruit1":"小经验果 · 在背包里使用，为指定星灵增加 20 经验。",
		"ball1":"普通星灵球 · 野外战斗中使用，对方生命越低越容易收服。",
		"xp":"首发经验 · 已计入 %s，当前 Lv.%d。"%[ui.pet_name(pet.kind),pet.level],
		"ticket":"彩票体验券 · 到镇东的彩票店免费抽一次。"
	}[key]

func lottery(note=""):
	if life.get_ref().rooms.index!=4: return
	var p=page(812,536)
	ui.label(p,"明天就发财   /   彩票柜台",32,17,600,50,25,"943e30",true,0)
	var left=story.remaining(Time.get_date_string_from_system())
	ui.label(p,"金币 %d     ·     体验券 %d     ·     今日还可买 %d / 5 张"%[data.gold,story.vouchers,left],35,74,733,38,18,TEAL,true,0)
	for i in 6:
		var prize=story.PRIZES[i]
		var card=ui.panel(p,32+(i%2)*378,125+(i/2)*61,368,53,"ffde91" if i==0 else "f2ead6",14)
		ui.label(card,"%s     %d 金币"%[prize[0],prize[1]],15,0,223,53,17,INK,true,0)
		ui.label(card,"%.2f%%"%(prize[2]/100.),226,0,123,53,16,TEAL,true,2)
	ui.label(p,note if note else "即时开奖，可能未中奖。体验券不占购买次数。",26,316,760,63,19,"953c26",true)
	ui.button(p,"使用体验券",35,395,350,60,buy_ticket.bind(true),TEAL,PAPER,19).disabled=story.vouchers<1
	ui.button(p,"花 5 金币买一张",416,395,357,60,buy_ticket.bind(false),GOLD,INK,19).disabled=left<=0 or data.gold<5
	ui.label(p,"仅限游戏金币   ·   每天按设备本地日期重置   ·   不影响主线进度",33,469,741,39,15,INK)

func buy_ticket(free):
	if life.get_ref().rooms.index!=4 or g.mode!="town_page": return
	var note=story.draw(data,Time.get_date_string_from_system(),free)
	if not g.save_game(): note+="  ·  保存失败"
	lottery(note)
