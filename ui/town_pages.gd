extends RefCounted

const INK="1c4157"
const NAVY="173854"
const TEAL="116b63"
const PAPER="fffbee"
const GOLD="ffce58"
const GOALS=[2,1,1,3]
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
	for i in 3:
		var card=ui.panel(p,x+165*i,y,152,44,["ffe39b","c9e6ec","ffd6bb"][i],15)
		ui.label(card,"%s   × %d"%[data.ITEMS[i],data.stock[i]],0,0,152,44,17,INK,true)

func bag(section=0):
	if g.mode not in ["town_page","island","book"]: return
	tab=section
	var p=page(924,534)
	ui.label(p,"旅行背包",33,19,192,50,27,INK,true,0)
	for i in 3:
		ui.button(p,["物品","居民委托","访客手册"][i],261+i*150,22,138,45,bag.bind(i),TEAL if i==tab else "eee3ca",PAPER if i==tab else INK,17)
	match section:
		0:
			wallet(p,31,95)
			ui.label(p,"小镇手记   %d / 15"%life.get_ref().local_count(),570,95,312,43,18,TEAL,true,2)
			for i in 3:
				var card=ui.panel(p,31,158+68*i,862,58,"f1ead7",14)
				ui.label(card,["打开宝箱","拾取晶簇","发现石碑"][i],19,0,166,58,18,TEAL,true,0)
				ui.label(card,["星币 +8    在果香集市买花蜜饼","星晶 +1    去诊所烘焙两份花蜜饼","花蜜饼 +1    送给小镇访客，邀请它随行"][i],189,0,498,58,16,INK,false,0)
				ui.button(card,["去集市","去诊所","找访客"][i],705,7,139,44,[go.bind(12),go.bind(10),bag.bind(2)][i],TEAL,PAPER,16)
			ui.label(p,"小镇纪念品    %d / 4"%data.jobs.count(2),34,375,451,42,20,INK,true,0)
			for i in 4:
				var unlocked=data.jobs[i]==2
				var c=ui.panel(p,31+i*219,428,204,72,"ffe4a1" if unlocked else "eee9dc",15)
				ui.label(c,data.JOBS[i][3],0,5,204,34,18,INK,true)
				ui.label(c,"已珍藏" if unlocked else "完成「"+data.JOBS[i][1]+"」",0,38,204,26,14,TEAL if unlocked else "8b785c")
		1:
			ui.label(p,"找居民接下委托，完成后交给本人。每份委托奖励 6 星币和一件纪念品。",35,83,854,40,16,TEAL,false,0)
			for i in 4:
				var line=ui.panel(p,30,140+i*93,864,82,"e1efe1" if data.jobs[i]==2 else "f2ead6",17)
				ui.label(line,data.JOBS[i][1],19,4,205,38,19,INK,true,0)
				ui.label(line,data.JOBS[i][0],20,42,202,30,15,TEAL,false,0)
				paragraph(line,data.JOBS[i][2],206,2,406,78,15)
				var n=data.progress(i,life.get_ref().local_count())
				ui.label(line,"%d / %d"%[n,GOALS[i]],617,0,75,82,17,INK,true)
				var b=ui.button(line,["去接取","去交付" if n==GOALS[i] else "找居民","已完成"][data.jobs[i]],703,18,143,46,go.bind([4,7,6,5][i]),TEAL,PAPER,16)
				b.disabled=data.jobs[i]==2
		2:
			ui.label(p,"观察 %d / 4    ·    结识 %d / 4    ·    花蜜饼 × %d   ｜   探索伙伴只随行，出战仍由%s负责。"%[data.seen.size(),data.pals.size(),data.stock[2],ui.NAMES[g.chosen]],32,80,870,43,16,TEAL,true,0)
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
				ui.label(card,"随行中" if active else ("已结识" if i in data.pals else ("已观察" if i in data.seen else "足迹")),34,102,120,44,16,TEAL,true,0)
				if i in data.pals:
					ui.button(card,"结束随行" if active else "一起出发",244,101,161,45,equip.bind(-1 if active else i),TEAL,PAPER,16)
				else:
					var txt="前往观察" if available else ("夜曲未奏" if i==3 and not data.melody else ("白天出现" if i<2 else "夜晚出现"))
					ui.button(card,txt,244,101,161,45,go.bind(i),TEAL,PAPER,16).disabled=not available
			ui.label(p,"找齐三枚风铃，在风车坡点灯后可切换昼夜。",33,479,860,36,16,TEAL,true,0)

func go(id):
	close()
	life.get_ref().approach(id)

func job(i,message=""):
	var state=data.jobs[i]
	var n=data.progress(i,life.get_ref().local_count())
	var room=life.get_ref().rooms.index
	var p=page(748,475)
	ui.label(p,data.JOBS[i][0],32,19,479,50,25,INK,true,0)
	var card=ui.panel(p,29,87,690,154,"f1ead6",20)
	ui.label(card,data.JOBS[i][1],21,8,345,43,22,TEAL,true,0)
	ui.label(card,"获得  "+data.JOBS[i][3]+"  ·  6 星币",350,9,316,42,16,"96602b",true,2)
	paragraph(card,data.JOBS[i][2],22,52,640,54,17)
	ui.label(card,("已完成" if state==2 else "进度  %d / %d"%[n,GOALS[i]]),22,106,363,36,16,TEAL,true,0)
	wallet(p,31,255)
	var text=["接下委托","交付委托","已领取"][state]
	ui.button(p,text,534,255,180,45,claim.bind(i),TEAL,PAPER,17).disabled=state==2 or (state==1 and n<GOALS[i])
	if i==2 and room==3:
		var hint="风灯点亮后，夜晚才能奏响三铃。" if not g.night else "依次敲铃   "+"  ".join(tune)
		ui.label(p,message if message else hint,30,312,684,41,17,TEAL,true)
		for k in 3:
			ui.button(p,["日铃","星铃","月铃"][k],37+k*229,373,212,65,ring.bind(k),["ffc958","9cdbd2","b6cdeb"][k],INK).disabled=not g.night or data.melody
	else:
		var captions=["在访客手册查看时段与地点。","一枚星晶可以烤两份花蜜饼。","到晨光钟楼内找三铃琴。","三枚星币可换一份花蜜饼。"]
		ui.label(p,message if message else captions[i],30,313,688,44,17,TEAL,true)
		if i==3 or (room==2 and i==1):
			ui.button(p,"烘焙花蜜饼  × 2" if i==1 else "购买花蜜饼  × 1",197,375,354,61,trade.bind(i))
		elif i==0 and room==1:
			ui.button(p,"查阅观察记录",197,375,354,61,research)
		else:
			ui.button(p,["前往星灵研究所","前往爪印诊所","前往晨光钟楼"][i],197,375,354,61,go.bind(9+i))

func research():
	var p=page(734,426)
	ui.label(p,"栗安的观察簿",30,20,470,45,25,INK,true,0)
	for i in 4:
		ui.label(p,data.VISITORS[i][0],34,89+i*66,128,52,19,TEAL,true,0)
		ui.label(p,data.VISITORS[i][2] if i in data.seen else data.VISITORS[i][1]+"  ·  尚未观察",172,89+i*66,532,52,16,INK,false,0)
	ui.button(p,"回到委托",258,357,215,46,job.bind(0))

func claim(i):
	var msg=data.job_action(i,life.get_ref().local_count())
	if msg:
		g.save_game()
		g.chime(932)
	job(i,msg)

func trade(i):
	var ok=data.trade(i==1)
	if ok:
		g.save_game()
		g.chime(880)
	job(i,("花蜜饼已入包  +2" if i==1 else "花蜜饼已入包  +1") if ok else ("缺少星晶，去找找晶簇吧。" if i==1 else "星币不足，去找找宝箱吧。"))

func ring(k):
	if not g.night or data.melody: return
	g.chime([784,523,659][k])
	if k!=[1,2,0][tune.size()]:
		tune.clear()
		job(2,"铃音散了。听听诺尔说的顺序，再试一次。")
		return
	tune.append(["日","星","月"][k])
	if tune.size()==3:
		data.melody=true
		tune.clear()
		life.get_ref().refresh()
		g.save_game()
		job(2,"星灯狸回应了夜曲！去钟楼背街看看。")
	else: job(2)

func rumor():
	var p=page(660,304)
	ui.label(p,"巡游员  ·  竹青",32,22,433,43,25,INK,true,0)
	paragraph(p,"钟楼的背街传来一段细细的和声。去问问诺尔吧，只有风灯亮起的夜晚，才听得见最后一枚铃。 " if g.night else "红棚下的小狐狸只在白天分橘子。带上花蜜饼去看看，别忘了再去花房，绒光蝶最喜欢晒太阳。",32,85,595,104,18)
	ui.button(p,"去找诺尔" if g.night else "去找梅子",202,213,256,56,go.bind(6 if g.night else 5))

func pet(i):
	var p=page(646,348)
	var known=i in data.pals
	ui.portrait(p,4+i,26,13,101)
	ui.label(p,data.VISITORS[i][0],141,17,311,52,26,INK,true,0)
	ui.label(p,data.VISITORS[i][1]+"   ·   观察已记录",142,69,460,42,17,TEAL,true,0)
	paragraph(p,["它把最甜的一瓣橘子留给了你。","小小的翅膀在你手心洒下星粉。","它伸出鳍，轻轻拍了拍你的手背。","尾灯一明一暗，正好是夜曲的节拍。"][i],34,132,578,56,18)
	ui.label(p,"花蜜饼 × %d    ·    "%data.stock[2]+("可以邀请它再次随行。" if known else "赠送一份即可成为探索伙伴。"),34,191,590,40,16,TEAL,false,0)
	if known or data.stock[2]>0:
		ui.button(p,"一起出发" if known else "赠饼并随行",37,256,271,57,equip.bind(i))
	else: ui.button(p,"去集市购买",37,256,271,57,go.bind(12))
	ui.button(p,"陪它玩一会",333,256,275,57,play.bind(i),TEAL,PAPER)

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

func equip(i):
	if i>=0 and i not in data.pals and not data.befriend(i): return
	data.companion=i
	close()
	g.clear_intent()
	life.get_ref().refresh()
	g.new_buddy()
	g.chime(1047)
	g.info("与"+(data.VISITORS[i][0] if i>=0 else ui.NAMES[g.chosen])+"一起探索。")
	g.save_game()

