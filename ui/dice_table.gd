extends Control

const Rules=preload("res://core/dice.gd")
const Stage=preload("res://ui/dice_stage.gd")
const Icons=preload("res://ui/item_icons.gd")
const TEAL="136c62"
const PAPER="fff9e9"
const INK="183952"
const GOLD="ffcd55"
var game
var ui
var journal
var rules=Rules.new()
var stage=Stage.new()

func _notification(what):
	if what==NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree() and not is_visible_in_tree():
		# 退出时已写入本局结果，终止被遮挡的动画与声音。
		stage.set_process(false)
		if stage.is_inside_tree(): stage.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED

var stake=5
var pick=Rules.Pick.SMALL
var rolling=false
var balance
var bonus
var line
var result
var wager
var play
var modes=[]
var bets=[]
var options=[]
var faces=[]
var versus

func setup(g):
	game=g
	ui=g.ui
	journal=g.life.journal
	ui.label(self,"晨光钟楼   /   小翔的骰桌",32,17,465,50,24,TEAL,true,0)
	var wallet=ui.panel(self,592,21,194,44,"ffebbb",22)
	Icons.put(ui,wallet,"gold",9,3,38)
	balance=ui.label(wallet,"",48,0,138,44,20,INK,true)
	var wood=ui.panel(self,28,85,536,440,"754834",28,"a86c3f",4,4)
	var felt=ui.panel(wood,12,12,512,416,"115348",20,"e2ae68",2)
	ui.panel(felt,9,9,494,398,"135a4e",14,"f2cc862e",1)
	line=ui.label(felt,"",10,15,492,44,18,"ffedc8",true)
	for i in 2:
		ui.panel(felt,111+190*i,208,100,28,"06312c88",14)
		faces.append(ui.label(felt,"",88+190*i,238,146,38,19,PAPER,true))
	ui.rect(stage,felt,18,49,476,200)
	stage.setup()
	result=ui.label(felt,"",6,280,500,56,25,"ffda75",true)
	bonus=ui.label(felt,"",10,339,492,38,17,"ace4d1",true)
	for i in 2:
		modes.append(ui.button(self,["猜大小","比点数"][i],590+166*i,86,155,52,change_mode.bind(i)))
	ui.label(self,"选择金额",590,151,300,35,17,INK,true,0)
	for i in 3:
		var v=Rules.STAKES[i]
		bets.append(ui.button(self,"%d 金币"%v,590+110*i,192,101,51,choose_stake.bind(v),TEAL,PAPER,17))
	for i in 3:
		options.append(ui.button(self,["小  2–6","中  7","大  8–12"][i],590+110*i,276,101,59,choose_pick.bind(i),TEAL,PAPER,17))
	versus=ui.label(self,"各掷一颗，点数大的一方获胜。
平局退还本金。",590,260,322,87,18,INK,true)
	wager=ui.label(self,"",578,350,344,86,17,INK,true)
	play=ui.button(self,"",590,450,321,73,throw_dice,GOLD,INK,23)
	refresh()

func highlight(btn,selected):
	btn.add_theme_stylebox_override("normal",ui.style(TEAL if selected else "e2ede6",16,"fff3cd",1,2))
	btn.add_theme_stylebox_override("hover",ui.style("21877a" if selected else "d0e6dc",16))
	btn.add_theme_stylebox_override("pressed",ui.style(TEAL,16))
	for key in ["font_color","font_hover_color"]:
		btn.add_theme_color_override(key,Color(PAPER if selected else INK))
	btn.add_theme_color_override("font_pressed_color",Color(PAPER))

func change_mode(i):
	if rolling or (pick==Rules.Pick.DUEL)==(i==1): return
	pick=Rules.Pick.DUEL if i else Rules.Pick.SMALL
	refresh()

func choose_pick(i):
	if rolling: return
	pick=i
	refresh()

func choose_stake(v):
	if rolling or v>journal.gold: return
	stake=v
	refresh()

func refresh():
	var duel=pick==Rules.Pick.DUEL
	if stake>journal.gold: stake=5
	balance.text="%d 金币"%journal.gold
	versus.visible=duel
	for i in 2:
		highlight(modes[i],duel==(i==1))
		faces[i].text=["你","小翔"][i] if duel else ""
	for i in 3:
		bets[i].disabled=journal.gold<Rules.STAKES[i]
		highlight(bets[i],Rules.STAKES[i]==stake)
		options[i].visible=not duel
		highlight(options[i],pick==i)
	var win=stake*(6 if pick==Rules.Pick.SEVEN else 2)
	wager.text="猜中返还 %d 金币（含本金）
开出 7 点，猜大、猜小均输。"%win
	if duel: wager.text="获胜返还 %d 金币（含本金）"%win
	line.text="小翔：一人一颗，看看谁的点数大。" if duel else "小翔：两颗加起来，你猜有几点？"
	result.text="选好金额就可以掷骰子了" if duel else "猜小  ×2       猜中  ×6       猜大  ×2"
	bonus.text="两种玩法共用一次首胜奖励  +50 金币" if not journal.dice_won else "首胜奖励已领取"
	play.disabled=journal.gold<stake
	play.text="金币不足" if play.disabled else "掷骰子   ·   %d 金币"%stake

func throw_dice():
	if rolling or not is_visible_in_tree() or game.mode!="town_page" or game.life.rooms.index!=3: return
	var r=rules.play(journal,game.save_game.bind(false),pick,stake)
	if r.is_empty():
		refresh()
		result.text="本局未结算，未扣金币"
		return
	rolling=true
	for btn in modes+bets+options+[play]: btn.disabled=true
	play.text="投掷中…"
	result.text=""
	line.text="小翔：看好了！"
	game.sfx_impact("dice")
	stage.roll(r.a,r.b,game.sfx_impact.bind("dice"),reveal.bind(r))

func reveal(r):
	rolling=false
	for btn in modes+bets+options: btn.disabled=false
	refresh()
	if pick==Rules.Pick.DUEL:
		faces[0].text="你  %d 点"%r.a
		faces[1].text="小翔  %d 点"%r.b
	else:
		var total=r.a+r.b
		faces[0].text="%d + %d = %d"%[r.a,r.b,total]
		faces[1].text=["小","中","大"][signi(total-7)+1]
	line.text="小翔：承让了。" if r.net<0 else ("小翔：这把算平手。" if r.net==0 else "小翔：行，这把你赢了。")
	result.text="本局  %+d 金币"%r.net if r.net else "平局 · 已退还本金"
	if r.bonus: bonus.text="已含首胜奖励  +%d 金币"%r.bonus
	if r.net>0:
		game.chime(988)
		for i in 4:
			var coin=Icons.put(ui,self,"gold",265+i*20,390,32)
			coin.modulate.a=0.
			var flight=coin.create_tween()
			flight.tween_interval(i*.065)
			flight.tween_property(coin,"modulate:a",1.,.07)
			flight.tween_property(coin,"position",Vector2(604,27),.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			flight.tween_callback(coin.queue_free)
	for node in [balance,result]:
		node.pivot_offset=node.size*.5
		var tween=node.create_tween()
		tween.tween_property(node,"scale",Vector2.ONE*1.1,.13)
		tween.tween_property(node,"scale",Vector2.ONE,.24)
