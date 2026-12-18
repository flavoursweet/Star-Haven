extends RefCounted

const ALBUM=4
var total_wild=preload("res://core/battle_data.gd").WILD_IDS.size()
var END=[3,3,preload("res://core/winter.gd").DONE,4,total_wild+2]
const TITLES=["果摊的小麻烦","一包票纸","圣诞慰问礼","风灯节的邀请","点亮图鉴"]
const HINTS=[
	["","桃桃兔盯上了小敏的果子。","果摊安静了，小敏还欠你一笔工钱。","小敏结清了工钱。"],
	["","小莹托你捎的票纸，彩票店还等着用。","收条盖好了，小莹这下能交差了。","小莹总算能按时下班了。"]
]
const CUES={
	"接到任务":["ffbd42",[659,831,988]],
	"任务更新":["2bdac6",[784,1047]],
	"任务完成":["ffa638",[523,659,784,1047]]
}
var states=[]
var selected=ALBUM
var events=[]
var timer=0.
var caption
var title

func setup(ui):
	var b=ui.quest
	var seal=ui.panel(b,13,12,46,46,"155e5b",23,"e4ac48",2)
	ui.label(seal,"记",0,0,46,46,21,"fff1bc",true)
	caption=ui.label(b,"任务手记",74,7,182,23,14,ui.MINT,true,0)
	title=ui.label(b,"",73,29,198,34,19,ui.INK,true,0)
	ui.label(b,"›",255,0,24,70,26,ui.MINT,true)

func refresh(g):
	var next=[
		mini(g.story.stage,3),maxi(0,g.story.stage-3),
		g.life.journal.winter.phase,
		4 if g.lit else g.found.size(),
		END[ALBUM] if g.life.journal.album_paid else 1+g.album_count()]
	if not states.is_empty():
		for k in TITLES.size():
			if next[k]==states[k]: continue
			var done=next[k]==END[k]
			var accepted=k!=3 and states[k]==0
			var message=TITLES[k]
			if k==ALBUM and not done:
				message="图鉴点亮 · 找小奇" if next[k]==total_wild+1 else "点亮图鉴   %d / %d"%[next[k]-1,total_wild]
			events.append(["任务完成" if done else ("接到任务" if accepted else "任务更新"),message])
			if not done: selected=k
	states=next
	if not active(selected) or (selected==3 and title.text==""):
		selected=-1
		for k in TITLES.size():
			if active(k):
				selected=k
				break
	if timer<=0: idle()

func active(k):
	return k>=0 and (k==3 or states[k]>0) and states[k]<END[k]

func idle():
	caption.text="任务手记"
	title.text="已全部完成" if selected<0 else TITLES[selected]
	if selected==ALBUM:
		title.text="找小奇领奖" if states[ALBUM]==total_wild+1 else "点亮图鉴   %d / %d"%[states[ALBUM]-1,total_wild]
	if selected==3:
		title.text="找回风铃    %d / 3"%states[3] if states[3]<3 else "风灯待点亮"

func tick(g,dt):
	if timer>0:
		timer-=dt
		if timer<=0: idle()
	if timer<=0 and not events.is_empty():
		var event=events.pop_front()
		timer=2.3
		caption.text=event[0]
		title.text=event[1]
		notify_task(g,event[0])

func notify_task(g,status):
	var b=g.ui.quest
	var cue=CUES[status]
	var color=Color(cue[0])
	b.pivot_offset=b.size*.5
	var pulse=b.create_tween()
	pulse.tween_property(b,"scale",Vector2.ONE*1.055,.16)
	pulse.tween_property(b,"scale",Vector2.ONE,.32).set_trans(Tween.TRANS_SINE)
	# Keep the effect outside the text. The entire layer ignores pointer input.
	var fx=g.ui.rect(Control.new(),b,0,0,b.size.x,b.size.y)
	fx.show_behind_parent=true
	var rim=g.ui.panel(fx,-2,-2,b.size.x+4,b.size.y+4,"00000000",21,cue[0],3)
	var box=rim.get_theme_stylebox("panel")
	box.shadow_size=13
	box.shadow_color=Color(color,.65)
	var fade=fx.create_tween()
	fade.tween_interval(.32)
	fade.tween_property(fx,"modulate:a",0.,.64)
	fade.tween_callback(fx.queue_free)
	for i in 9:
		var spark=Polygon2D.new()
		fx.add_child(spark)
		spark.polygon=PackedVector2Array([Vector2(0,-11),Vector2(3,-3),Vector2(9,0),Vector2(3,3),Vector2(0,11),Vector2(-3,3),Vector2(-9,0),Vector2(-3,-3)])
		spark.color=color if i%2 else Color("fffadd")
		spark.position=Vector2(16+(b.size.x-32)*i/8.,3 if i%3 else b.size.y-3)
		spark.scale=Vector2.ZERO
		var rise=spark.create_tween()
		rise.tween_interval(.033*i)
		rise.tween_property(spark,"scale",Vector2.ONE*(.72 if i%2 else 1.),.12)
		rise.parallel().tween_property(spark,"position:y",spark.position.y+(-23 if i%3 else 17),.54)
		rise.parallel().tween_property(spark,"scale",Vector2.ZERO,.34).set_delay(.18)
	if g.sound_on:
		var melody=fx.create_tween()
		melody.tween_interval(.19)
		for note in cue[1]:
			melody.tween_callback(g.chime.bind(note))
			melody.tween_interval(.115)

func hint(g,k):
	if k==ALBUM:
		if g.life.journal.album_paid: return "风铃小镇的星灵都到齐了，小奇已发放奖励。"
		if g.album_count()==total_wild: return "图鉴齐了，去南门找小奇领奖。"
		return "南门的小奇在收集图鉴。已点亮 %d / %d 种。"%[g.album_count(),total_wild]
	if k<2: return HINTS[k][states[k]]
	if k==2:
		return g.life.journal.winter.HINTS[states[k]]
	if g.lit: return "风灯亮了，星冠也有了归属。"
	if states[k]==3: return "风铃齐了，风车旁的灯还暗着。  奖励 %d 星币、%d 金币"%[g.FESTIVAL_PRIZE.star,g.FESTIVAL_PRIZE.gold]
	return "昨夜的风把三枚风铃吹散在镇里。    %d / 3"%states[k]

func focus(g,k):
	selected=k
	g.close_book()
	if timer<=0: idle()

func open(ui,expanded=false):
	var g=ui.game
	refresh(g)
	var keys=[]
	var archived=[]
	for k in TITLES.size():
		if active(k): keys.append(k)
		elif states[k]>0: archived.append(k)
	if ALBUM in keys:
		keys.erase(ALBUM)
		keys.push_front(ALBUM)
	var split=keys.size()
	if expanded: keys.append_array(archived)
	var extra=0 if archived.is_empty() else 62
	var page=ui.modal(736,104+98*keys.size()+extra)
	if extra:
		var text="已完成  ·  %d                         %s"%[archived.size(),"收起  −" if expanded else "展开  ＋"]
		var toggle=ui.button(page,text,26,82+98*split,684,50,open.bind(ui,not expanded),"e5e9db",ui.MINT,17)
		toggle.name="ArchiveToggle"
	ui.label(page,"任务手记",32,17,250,52,26,ui.INK,true,0)
	ui.button(page,"返回",594,20,112,46,g.close_book,ui.NAVY,ui.WHITE)
	if g.lit: ui.button(page,"切到白天" if g.night else "切到夜晚",430,20,144,46,g.toggle_festival)
	for i in keys.size():
		var k=keys[i]
		var row=ui.panel(page,26,82+98*i+(extra if i>=split else 0),684,88,"daeee3" if k==selected else "f3ecd7",16)
		row.name="Task%d"%k
		ui.label(row,TITLES[k],20,8,405,34,20,ui.INK,true,0)
		ui.label(row,hint(g,k),20,43,520,34,16,"426365",false,0)
		if k==ALBUM: ui.button(row,"看图鉴",420,19,112,48,ui.open_album,ui.GOLD,ui.INK,17)
		if active(k) and k!=selected:
			ui.button(row,"关注",548,20,114,48,focus.bind(g,k),ui.MINT,ui.WHITE,17)
		else:
			ui.label(row,"关注中" if active(k) else "已完成",548,20,114,48,17,ui.MINT,true)
