extends RefCounted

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
			paragraph(box,"集市找小敏买道具，诊所找小奇恢复生命，研究所找小莹补习或寄送星灵。\n\n金币不够？找小翔接跑腿活，或去镇上找宝箱。",28,74,800,120,17,"3e5f68")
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
	var npc:Dictionary=data.NPCS[clampi(npc_idx,0,data.NPCS.size()-1)]
	var p=page(700,400 if room_id==3 else 330)
	ui.label(p,"%s  ·  %s"%[npc["name"],npc["spot"]],32,20,470,48,26,INK,true,0)
	var card=ui.panel(p,28,84,644,142,"f2ead6",20,"ded0b1",1)
	paragraph(card,npc["line"],24,22,596,100,18,INK)

	if room_id==3:
		var hint="风灯点亮后，夜晚才能奏响三铃。" if not g.night else ("已唤醒星灯狸，夜里去钟楼附近看看吧。" if data.melody else "试试按「星 → 月 → 日」顺序敲响三铃："+"  ".join(tune))
		ui.label(p,message if message else hint,30,240,640,36,16,TEAL,true)
		for k in 3:
			ui.button(p,["日铃","星铃","月铃"][k],44+k*214,292,184,64,ring.bind(k),["ffc958","9cdbd2","b6cdeb"][k],INK).disabled=not g.night or data.melody
	else:
		if room_id==0 and npc_idx in [0,2,3]:
			var go_id=[9,9,11,10][npc_idx]
			ui.button(p,"去屋里看看",46,246,230,52,go.bind(go_id),TEAL,PAPER,16)
		ui.button(p,["研究所服务","购买商品","接跑腿活","治疗星灵"][npc_idx],321 if room_id==0 and npc_idx!=1 else 215,246,235,52,g.training.service.bind(npc_idx),GOLD,INK,17)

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
