extends CanvasLayer

const NAVY="173854"
const INK="1c4157"
const MINT="116b63"
const WHITE="fffbee"
const GOLD="ffce58"
const COLORS=["66cd8b","ff9c9b","78d6fc","ffbe4c"]
const NAMES=["豆芽团","桃桃兔","泡泡鲸","铃羽雀"]
const SKILLS=["萌芽","花舞","浪涌","焰羽"]
const TRAITS=["萌芽  ·  回复 3 点","花舞  ·  回复 4 点","浪涌  ·  伤害 +1","焰羽  ·  伤害 +2"]
var base: Control
var tags=[]
var progress: Label
var toast: Label
var mute: Button
var overlay: Control
var world: Control
var battle: Control
var hp_me: Label
var hp_them: Label
var bar_me: Panel
var bar_them: Panel
var special: Button
var intent: Label
var report: Label
var font=SystemFont.new()
var bold=SystemFont.new()
var game
var energy=[]
var quest:Button
var sign:Button


func rect(node,parent,x,y,w,h):
	parent.add_child(node)
	node.position=Vector2(x,y)
	node.size=Vector2(w,h)
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return node

func style(tone,r=16,border="",thick=1,shade=0):
	var st=StyleBoxFlat.new()
	st.bg_color=Color(tone)
	st.set_corner_radius_all(r)
	st.anti_aliasing=true
	if border!="":
		st.border_color=Color(border)
		st.set_border_width_all(thick)
	if shade:
		st.shadow_color=Color("0d30462b")
		st.shadow_size=shade
		st.shadow_offset=Vector2(0,3)
	return st

func panel(parent,x,y,w,h,tone,r=18,edge="",width=1,depth=0):
	var n=rect(Panel.new(),parent,x,y,w,h)
	n.add_theme_stylebox_override("panel",style(tone,r,edge,width,depth))
	return n

func label(parent,msg,x,y,w,h,pt=18,tone=WHITE,strong=false,align=1):
	var n=rect(Label.new(),parent,x,y,w,h)
	n.text=msg
	n.horizontal_alignment=align
	n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	n.add_theme_font_override("font",bold if strong else font)
	n.add_theme_font_size_override("font_size",pt)
	n.add_theme_color_override("font_color",Color(tone))
	return n

func button(parent,msg,x,y,w,h,action,tone=GOLD,fg=INK,pt=18):
	var b=rect(Button.new(),parent,x,y,w,h)
	b.text=msg
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",bold)
	b.add_theme_font_size_override("font_size",pt)
	for state in ["normal","hover","pressed","disabled"]:
		var tint = Color(tone)
		if state=="hover": tint=tint.lightened(0.17)
		if state=="pressed": tint=tint.darkened(0.11)
		if state=="disabled": tint=Color("d3dfe2")
		b.add_theme_stylebox_override(state,style(tint,mini(h/2,19),"fff0c58c",1,4))
	for state in ["font_color","font_hover_color","font_pressed_color"]:
		b.add_theme_color_override(state,Color(fg))
	b.add_theme_color_override("font_disabled_color",Color("708999"))
	b.pressed.connect(action)
	return b

func badge(parent,x,y,d,k):
	var n=rect(Control.new(),parent,x,y,d,d)
	n.draw.connect(func():
		var c=Vector2(d,d)*0.5
		var r=d*0.45
		if k==-1:
			n.draw_circle(c,r,Color(GOLD))
			var pts=PackedVector2Array()
			for i in 8:
				pts.append(c+Vector2.UP.rotated(PI*i/4)*r*(0.8 if i%2==0 else 0.29))
			n.draw_colored_polygon(pts,Color(INK))
			n.draw_circle(c,r*0.15,Color("fff3c7"))
			return
		var fill=Color(COLORS[k])
		var mid=c+Vector2.DOWN*r*0.18
		for s in [-1,1]:
			if k==0 or k==1:
				var f=mid+Vector2(s*r*0.29,-r*0.47)
				n.draw_line(f,f+Vector2(s*r*(0.39 if k==0 else 0.15),-r*(0.32 if k==0 else 0.57)),Color("24a269") if k==0 else fill,r*0.36,true)
				n.draw_circle(f+Vector2(s*r*(0.39 if k==0 else 0.15),-r*(0.32 if k==0 else 0.57)),r*0.18,Color("24a269") if k==0 else fill)
			else:
				n.draw_circle(mid+Vector2(s*r*0.75,0),r*0.22,fill)
		if k==3 or k==2: n.draw_circle(mid+Vector2.UP*r*0.78,r*0.24,Color("f37730" if k==3 else "418fd5"))
		n.draw_circle(mid,r*0.85,fill)
		n.draw_circle(mid+Vector2.DOWN*r*0.151,r*0.633,Color(WHITE))
		for s in [-1,1]:
			n.draw_circle(mid+Vector2(s*r*0.306,r*0.11),r*0.081,Color(NAVY))
			n.draw_circle(mid+Vector2(s*r*0.461,r*0.27),r*0.078,Color("ff9b94"))
		n.draw_circle(mid+Vector2.DOWN*r*0.24,r*0.059,Color("d87948"))
	)
	return n

func build(g):
	game=g
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
	bold.font_names=font.font_names
	bold.font_weight=700
	base=rect(Control.new(),self,0,0,1280,720)
	world=rect(Control.new(),base,0,0,1280,720)
	for i in range(1,4):
		var tag=button(world,"    "+NAMES[i],0,0,114,36,game.approach.bind(i),"19394cee",WHITE,16)
		badge(tag,6,2,30,i)
		tags.append(tag)
	var loc=panel(world,26,23,256,86,"122f41e9",24,"ffffff6a",2,6)
	badge(loc,11,13,56,-1)
	label(loc,"风铃屿",78,8,117,38,25,WHITE,true,0)
	label(loc,"星灵群岛",159,13,84,31,15,"9ae1d3",false,2)
	progress=label(loc,"",79,44,167,32,16,"ffdf89",true,0)
	button(world,"星灵图鉴",1115,25,136,49,game.book,GOLD,INK,19)
	mute=button(world,"音效  开",996,25,106,49,game.sound_switch,"12324ce8",WHITE,16)
	quest=button(world,"",26,619,294,76,game.open_quest,"fff2cbf8",INK,17)
	bell_icon(quest)
	sign=button(world,"点亮风灯",0,0,114,36,game.track.bind(3),GOLD,INK,16)
	sign.hide()
	panel(world,386,653,509,43,"12324bc9",21,"ffffff4a",1,3)
	label(world,"左键  移动 / 互动      ·      右键  旋转      ·      滚轮  缩放",386,653,509,43,16,WHITE,true)
	button(world,"视角复位",1125,652,124,44,game.reset_view,"12324bda",WHITE,16)
	overlay=rect(Control.new(),base,0,0,1280,720)
	overlay.visible=false
	var popup=panel(base,340,588,600,45,"12324bef",22,"ffffff55",1,5)
	toast=label(popup,"",0,0,600,45,18,"fff4cc",true)
	popup.hide()

func refresh():
	progress.text="结识岛上星灵   %d / 3" % (game.friends.size()-1) if game.friends.size()<4 else "全员集齐   3 / 3"
	mute.text="音效  开" if game.sound_on else "音效  关"
	for i in 3:
		tags[i].text="    "+NAMES[i+1]
		tags[i].visible=not game.friends.has(i+1)

func modal(w,h):
	for child in overlay.get_children():
		child.queue_free()
	overlay.show()
	var fog=panel(overlay,0,0,1280,720,"0b263a99",0)
	fog.mouse_filter=Control.MOUSE_FILTER_STOP
	return panel(overlay,(1280-w)/2,(720-h)/2,w,h,"fff9e9",30,"ffffff",3,10)

func collection():
	var p=modal(872,412)
	label(p,"星灵图鉴",38,22,260,45,28,INK,true,0)
	label(p,"已结识  %d / 4    ·    点击伙伴即可换上场"%game.friends.size(),40,70,610,28,16,"537180",false,0)
	button(p,"返回小岛",700,30,136,46,game.close_book,NAVY,WHITE)
	for i in 4:
		var active=game.chosen==i
		var owned=game.friends.has(i)
		var card=panel(p,32+i*204,120,194,260,"e0f5df" if active else "f1ebd8",22,"66bca3" if active else "ede2c8",2)
		badge(card,45,8,104,i)
		label(card,NAMES[i],0,116,194,39,23,INK,true)
		label(card,TRAITS[i],0,156,194,32,15,"467074")
		var act=button(card,"同行中" if active else ("一起出发" if owned else "尚未结识"),19,197,156,44,game.choose.bind(i),MINT,WHITE,17)
		act.disabled=active or not owned

func duel():
	world.hide()
	energy.clear()
	battle=rect(Control.new(),base,0,0,1280,720)
	for i in 2:
		var p=panel(battle,39 if i==0 else 865,36,376,100,"133651f2",23,"ffffff99",2,6)
		var k=game.chosen if i==0 else game.opponent
		badge(p,12,12,72,k)
		label(p,NAMES[k],97,11,130,43,23,WHITE,true,0)
		var value=label(p,"",238,11,109,43,19,"fff1cb",true,2)
		panel(p,97,61,250,15,"0f263d",8)
		var bar=panel(p,97,61,250,15,"54dda9" if not i else "ff9563",8)
		if i==0:
			hp_me=value
			bar_me=bar
		else:
			hp_them=value
			bar_them=bar
	var p=panel(battle,448,37,384,65,"fff7dd",23,"ffffff",2,4)
	intent=label(p,"",0,0,384,65,20,INK,true)
	panel(battle,163,541,954,154,"133651f5",27,"ffffff6b",2,7)
	report=label(battle,"",195,551,579,40,18,WHITE,true,0)
	label(battle,"星能",790,551,64,40,17,"ffdf94",true)
	for j in 3:
		var socket=panel(battle,861+j*76,564,68,15,"091f34",8,"456070",1)
		energy.append(panel(socket,2,2,64,11,"ffcd4d",6))
	button(battle,"轻击    3 伤害   +1 星能",189,605,252,64,game.act.bind(0),WHITE,INK)
	button(battle,"守护    免伤   +2 星能",454,605,250,64,game.act.bind(1),"9de7d9",INK)
	special=button(battle,"",717,605,370,64,game.act.bind(2),GOLD,INK,17)
	button(battle,"撤退",42,635,98,46,game.return_home,"133651ed",WHITE,16)

func duel_update(msg):
	hp_me.text="%d / 12"%game.hp
	hp_them.text="%d / %d"%[game.enemy_hp,game.max_enemy()]
	bar_me.size.x=250.0*game.hp/12
	bar_them.size.x=250.0*game.enemy_hp/game.max_enemy()
	if game.enemy_hp==0:
		intent.text="挑战成功"
	elif game.hp==0:
		intent.text="挑战结束"
	else:
		intent.text="对手准备%s    ·    %d 点伤害"%["重击" if game.attack()>=5 else "轻击",game.attack()]
	report.text=msg
	for j in 3: energy[j].visible=j<game.charge
	special.text="%s    %d 伤害%s    消耗 2 星能"%[SKILLS[game.chosen],game.power(),(" + 恢复 %d"%(game.chosen+3)) if game.chosen<2 else ""]
	special.disabled=game.charge<2

func result(victory,full,fresh):
	var p=modal(518,342)
	badge(p,209,16,100,game.opponent)
	label(p,("全岛伙伴集齐！" if full else ("结识了"+NAMES[game.opponent]+"！" if fresh else "切磋获胜！")) if victory else "这次差了一点",0,118,518,52,29,INK,true)
	var line="到图鉴里选择新伙伴，一起探索风铃屿吧。"
	if not fresh: line="和伙伴的切磋结束了，回到岛上继续探险吧。"
	if full: line="三位新朋友都来啦！可以在图鉴里选择同行伙伴。"
	if not victory: line="对手准备重击时，试试守护，攒够星能再反击。"
	label(p,line,0,176,518,60,17,"426775")
	button(p,"返回小岛",57,252,190,57,game.return_home,"d8e8e3",INK)
	button(p,("带上新伙伴" if fresh else "换它同行") if victory else "再次挑战",267,252,190,57,game.take_friend if victory else game.retry)


func bell_icon(parent):
	var n=rect(Control.new(),parent,15,13,50,50)
	n.draw.connect(func():
		n.draw_circle(Vector2(25,25),24,Color("e99b41"))
		n.draw_circle(Vector2(25,25),21,Color("ae512d"))
		n.draw_circle(Vector2(25,35),4,Color("ffe394"))
		n.draw_circle(Vector2(25,22),10,Color("ffcf5a"))
		n.draw_circle(Vector2(25,12),3,Color("fff8cc"))
		n.draw_colored_polygon(PackedVector2Array([Vector2(15,21),Vector2(35,21),Vector2(38,32),Vector2(12,32)]),Color("ffcf5a"))
		n.draw_line(Vector2(13,32),Vector2(37,32),Color("fff6ce"),2.5,true)
		n.draw_line(Vector2(20,20),Vector2(18.7,26),Color("fff6ce"),2.5,true)
	)

func quest_text(count,done,dark):
	if done:
		quest.text="        风灯节    ·    切换到"+("白天" if dark else "夜晚")
	elif count==3:
		quest.text="         风铃已集齐   ·   去点灯"
	else:
		quest.text="         找回风铃    %d / 3    ›"%count

func journal(items):
	var page=modal(618,434)
	label(page,"风灯节的邀请",39,26,380,51,27,INK,true,0)
	button(page,"返回",475,29,105,44,game.close_book,NAVY,WHITE)
	label(page,"昨夜的风吹散了三枚风铃。找齐后，去风车旁的星星路牌点灯。",39,86,554,35,16,"4f6b72",false,0)
	for i in 3:
		var y=142+62*i
		var row=panel(page,36,y,546,54,"e9edd6" if i in items else "f5e6c7",14)
		label(row,["睡莲池边的风铃","小屋门前的风铃","东边花丛的风铃"][i],21,0,271,54,18,INK,true,0)
		var go=button(row,"已拾取" if i in items else "带我去",405,6,133,42,game.track.bind(i),MINT,WHITE,16)
		go.disabled=i in items
	label(page,"奖励    伙伴星冠  ·  昼夜切换",40,342,340,53,17,"986233",true,0)
	var finish=button(page,"去点亮风灯",412,342,170,54,game.track.bind(3))
	finish.disabled=items.size()!=3


func popup_number(side,word,tone,delay):
	var label_node=label(battle,word,785 if side else 242,244,240,68,42,tone,true)
	label_node.add_theme_color_override("font_outline_color",Color("19263c"))
	label_node.add_theme_constant_override("outline_size",9)
	label_node.modulate.a=0
	var tw=label_node.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(label_node,"modulate:a",1.0,0.047)
	tw.set_parallel(true)
	tw.tween_property(label_node,"position:y",132,0.54).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(label_node,"modulate:a",0.0,0.19).set_delay(0.33)
	tw.chain().tween_callback(label_node.queue_free)

