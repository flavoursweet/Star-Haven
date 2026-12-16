extends CanvasLayer

const WorldMapCanvas=preload("res://ui/world_map_view.gd")
const MinimapCanvas=preload("res://ui/minimap_view.gd")
const VirtualJoystickCls=preload("res://ui/virtual_joystick.gd")
const WorldLayoutData=preload("res://world/world_layout.gd")
const BattleDataRef=preload("res://core/battle_data.gd")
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
var pet_tags:Dictionary={}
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
var ghost_me: Panel
var ghost_them: Panel
var shield_me: Panel
var shield_them: Panel
var banner_panel: Panel
var banner_lbl: Label
var shield_lbl_me: Label
var shield_lbl_them: Label
var status_box_me: Control
var status_box_them: Control
var intent_panel: Panel
var intent: Label
var intent_sub: Label
var report: Label
var passive_lbl: Label
var energy_lbl: Label
var skill_btns=[]
var special: Button
var font: Font
var bold: Font
var game
var energy=[]
var quest:Button
var sign:Button
var quality_btn:Button
var map_btn:Button
var region_title:Label
var region_sub:Label
var explore_lbl:Label
var gold_lbl:Label
var star_coin_lbl:Label
var town_signs:Dictionary={}
var minimap:Control
var joystick:Control
var hint_lbl:Label
var touch_ui_active:bool=false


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

func pet_name(k:int)->String:
	var pd:Dictionary=BattleDataRef.get_pet(k)
	if pd.has("name"): return str(pd["name"])
	if k>=0 and k<NAMES.size(): return NAMES[k]
	return "星灵"

func badge(parent,x,y,d,k):
	if k>=4:
		var pd:Dictionary=BattleDataRef.get_pet(k)
		var ring_col:String=str(pd.get("color","8ed4f7"))
		var holder=panel(parent,x,y,d,d,ring_col,roundi(d*0.5),"ffffffcc",2)
		portrait(holder,k,roundi(d*0.07),roundi(d*0.07),roundi(d*0.86))
		return holder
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
	var web_font_path:="res://assets/fonts/noto_sc_medium.otf"
	if ResourceLoader.exists(web_font_path):
		var ff:=load(web_font_path) as Font
		font=ff
		var fv:=FontVariation.new()
		fv.base_font=ff
		fv.variation_embolden=0.28
		bold=fv
	else:
		var sf:=SystemFont.new()
		sf.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
		font=sf
		var sfb:=SystemFont.new()
		sfb.font_names=sf.font_names
		sfb.font_weight=700
		bold=sfb
	base=rect(Control.new(),self,0,0,1280,720)
	world=rect(Control.new(),base,0,0,1280,720)
	for i in [1,2,3,8,9,10,11,12,13]:
		var nm:String=pet_name(i)
		var w:float=clampf(float(nm.length())*16.0+79.0,128.0,160.0)
		var tag=button(world,"     "+nm,0,0,w,36,game.approach.bind(i),"19394cee",WHITE,15)
		portrait(tag,i,6,2,30)
		pet_tags[i]=tag
		if i in [1,2,3]:
			tags.append(tag)
	var loc=panel(world,26,23,286,98,"122f41e9",24,"ffffff6a",2,6)
	badge(loc,11,18,56,-1)
	region_title=label(loc,"风铃小镇",78,6,128,36,23,WHITE,true,0)
	region_sub=label(loc,"Lv.1–16",192,10,82,28,14,"9ae1d3",false,2)
	progress=label(loc,"",79,40,196,26,15,"ffdf89",true,0)
	explore_lbl=label(loc,"探索点  0 / 18",79,66,196,24,14,"9ff5dc",true,0)

	# Dual currency pills in the top row alongside World Map (defaults 0 / 0)
	var gold_box=panel(world,328,25,192,49,"122f41eb",22,"ffce5899",2,5)
	_currency_icon(gold_box,true,11,10,28)
	label(gold_box,"金币",44,0,46,49,15,"ffe494",true,0)
	gold_lbl=label(gold_box,"0",90,0,88,49,20,WHITE,true,2)

	var star_box=panel(world,532,25,192,49,"122f41eb",22,"7ce8ff99",2,5)
	_currency_icon(star_box,false,11,10,28)
	label(star_box,"星币",44,0,46,49,15,"9ef3ff",true,0)
	star_coin_lbl=label(star_box,"0",90,0,88,49,20,WHITE,true,2)

	button(world,"星灵图鉴",1115,25,136,49,game.book,GOLD,INK,19)
	mute=button(world,"音效  开",996,25,106,49,game.sound_switch,"12324ce8",WHITE,16)
	quality_btn=button(world,"画质  中",868,25,116,49,game.cycle_quality,"12324ce8",WHITE,16)
	map_btn=button(world,"世界地图",740,25,116,49,game.open_world_map,"1a6b73ee",WHITE,16)
	button(world,"小镇导览",26,130,136,43,game.guide,MINT,WHITE,17)
	var mini_frame=panel(world,1092,88,158,158,"122f41eb",20,"ffffff6a",2,6)
	minimap=MinimapCanvas.new()
	rect(minimap,mini_frame,6,6,146,146)
	minimap.setup(bold)
	minimap.town=game.art
	minimap.map_clicked.connect(game.open_world_map)
	quest=button(world,"",26,619,294,76,game.open_quest,"fff2cbf8",INK,17)
	bell_icon(quest)
	sign=button(world,"点亮风灯",0,0,114,36,game.track.bind(3),GOLD,INK,16)
	sign.hide()
	joystick=VirtualJoystickCls.new()
	rect(joystick,world,28,504,184,184)
	panel(world,336,653,660,43,"12324bc9",21,"ffffff4a",1,3)
	hint_lbl=label(world,"WASD 移动 · Shift 加速 · 右键旋转 · 滚轮缩放 · E/左键互动 · M 地图",336,653,660,43,14,WHITE,true)
	button(world,"视角复位",1125,652,124,44,game.reset_view,"12324bda",WHITE,16)
	var is_touch:=OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios") or DisplayServer.is_touchscreen_available()
	set_touch_mode(is_touch)
	overlay=rect(Control.new(),base,0,0,1280,720)
	overlay.visible=false
	var popup=panel(base,340,588,600,45,"12324bef",22,"ffffff55",1,5)
	toast=label(popup,"",12,0,576,45,15,"fff4cc",true)
	toast.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	popup.hide()

func set_touch_mode(enabled:bool):
	touch_ui_active=enabled
	if joystick:
		joystick.visible=enabled
		if not enabled: joystick.reset()
	if quest:
		if enabled:
			quest.position=Vector2(26,184)
			quest.size=Vector2(286,70)
		else:
			quest.position=Vector2(26,619)
			quest.size=Vector2(294,76)
	if hint_lbl:
		hint_lbl.text="左摇杆/轻触 移动  ·  右屏拖动 旋转视角  ·  双指缩放" if enabled else "WASD 移动 · Shift 加速 · 右键旋转 · 滚轮缩放 · E/左键互动 · M 地图"

func refresh_quality(tier_label:String, fps_val:int=-1):
	if quality_btn:
		quality_btn.text=("画质 %s·%d"%[tier_label,fps_val]) if fps_val>=0 else ("画质  "+tier_label)

func _currency_icon(parent:Control, is_gold:bool, x:float, y:float, d:float):
	var c=rect(Control.new(),parent,x,y,d,d)
	c.draw.connect(func():
		var mid:=Vector2(d*0.5,d*0.5)
		var r:=d*0.44
		if is_gold:
			c.draw_circle(mid,r,Color("ffca45"))
			c.draw_circle(mid,r*0.74,Color("ffe788"))
			c.draw_colored_polygon(PackedVector2Array([
				mid+Vector2(0,-r*0.42),mid+Vector2(r*0.30,0),mid+Vector2(0,r*0.42),mid+Vector2(-r*0.30,0)
			]),Color("c97b18"))
		else:
			c.draw_circle(mid,r,Color("5ad6f5"))
			c.draw_circle(mid,r*0.76,Color("bdf7ff"))
			c.draw_colored_polygon(PackedVector2Array([
				mid+Vector2(0,-r*0.58),mid+Vector2(r*0.20,-r*0.18),mid+Vector2(r*0.58,0),mid+Vector2(r*0.20,r*0.18),
				mid+Vector2(0,r*0.58),mid+Vector2(-r*0.20,r*0.18),mid+Vector2(-r*0.58,0),mid+Vector2(-r*0.20,-r*0.18)
			]),Color("ffe570"))
	)
	return c

func refresh_currency(gold_val:int, star_val:int):
	if gold_lbl: gold_lbl.text=str(gold_val)
	if star_coin_lbl: star_coin_lbl.text=str(star_val)

func create_town_sign(id:int, title_txt:String, on_click:Callable):
	var btn=button(world,title_txt,0,0,126,34,on_click,"133651e8",WHITE,15)
	btn.hide()
	town_signs[id]=btn
	return btn

func refresh_explore(done_cnt:int, total_cnt:int):
	if explore_lbl:
		explore_lbl.text="全图探索点  %d / %d"%[done_cnt,total_cnt]

func set_region_display(r_name:String, sub_txt:String):
	if region_title: region_title.text=r_name
	if region_sub: region_sub.text=sub_txt

func update_minimap(xz:Vector2, yaw:float, cam_orbit:float):
	if minimap:
		minimap.update_pose(xz,yaw,cam_orbit)

func world_map_modal():
	var p=modal(1090,620)
	label(p,"星灵群岛 · 世界地图（1000×1000m 开放大陆）",32,16,560,40,23,INK,true,0)
	label(p,"12×12 分块流式加载  ·  点击地图节点查看详情并快速传送探索",32,52,660,24,14,"4d6b78",false,0)
	button(p,"返回世界",944,20,116,42,game.close_book,NAVY,WHITE,16)

	var map_frame=panel(p,28,84,610,510,"12324c",18,"1c4157",2,4)
	var map_view=WorldMapCanvas.new()
	rect(map_view,map_frame,6,6,598,498)
	map_view.setup(font,bold)
	map_view.selected_id=game.current_region_id
	map_view.set_player_pose(game.get_player_xz(),game.hero.rotation.y)

	var detail=panel(p,656,84,406,510,"f4ecd6",20,"dfd2b3",2)
	var r_title=label(detail,"",22,14,240,36,24,INK,true,0)
	var r_phase=label(detail,"",250,18,134,28,14,"116b63",true,2)
	var r_stats=label(detail,"",22,52,362,28,15,"8c5a2b",true,0)

	var mk_wrap=func(y,h,title_txt):
		label(detail,title_txt,22,y,362,22,14,"4d6b78",true,0)
		var body=Label.new()
		rect(body,detail,22,y+22,362,h)
		body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		body.add_theme_font_override("font",font)
		body.add_theme_font_size_override("font_size",14)
		body.add_theme_color_override("font_color",Color(INK))
		return body

	var r_landmark=mk_wrap.call(86,70,"场景特色与地标")
	var r_atmos=mk_wrap.call(184,52,"光影与生态氛围")
	var r_dungeon=mk_wrap.call(264,74,"箱庭 / 洞穴 / 副本预留")

	var active_rid := [game.current_region_id]
	var tp_btn=button(detail,"快速传送至该区域",22,372,362,46,func(): game.request_teleport(active_rid[0]),GOLD,INK,17)

	var legend_box=panel(detail,18,430,370,68,"e9dfc5",14,"d5c7a3",1)
	var legend_txt=Label.new()
	rect(legend_txt,legend_box,12,8,346,52)
	legend_txt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	legend_txt.add_theme_font_override("font",font)
	legend_txt.add_theme_font_size_override("font_size",12)
	legend_txt.add_theme_color_override("font_color",Color("375666"))
	legend_txt.text="图例：青金箭头=当前位置 · 淡金线=主干道(≥6m) · 金点=桥梁 · 亮蓝=河湖/护城河 · 顶层光环=浮空神域(+215m)"

	var update_detail=func(r:Dictionary):
		active_rid[0]=r["id"]
		r_title.text=r["name"]
		r_phase.text=r["phase"]
		var stars=""
		for i in 5: stars+="★" if i<int(r["danger"]) else "☆"
		r_stats.text="危险度 %s  ·  %s  ·  海拔 +%dm～%dm"%[stars,r["level_range"],int(r["base_elevation"]),int(r["peak_elevation"])]
		r_landmark.text=r["landmark"]
		r_atmos.text=r["atmosphere"]
		r_dungeon.text=r["future_dungeons"]
		tp_btn.text="传送至「%s」实景探索"%r["name"]

	map_view.region_selected.connect(update_detail)
	update_detail.call(WorldLayoutData.get_region(game.current_region_id))

func refresh():
	var caught:=0
	for pid in [1,2,3,8,9,10,11,12,13]:
		if game.friends.has(pid): caught+=1
	progress.text="结识星灵   %d / 9" % caught if caught<9 else "全镇星灵   9 / 9"
	mute.text="音效  开" if game.sound_on else "音效  关"
	for pid in [1,2,3,8,9,10,11,12,13]:
		if pet_tags.has(pid):
			pet_tags[pid].text="     "+pet_name(pid)+" "+str(game.growth.D.LEVELS[pid])
			pet_tags[pid].visible=game.growth.available(pid) and game.windbell_hub.visible

func modal(w,h):
	for child in overlay.get_children():
		child.queue_free()
	overlay.show()
	overlay.move_to_front()
	var fog=panel(overlay,0,0,1280,720,"0b263a99",0)
	fog.mouse_filter=Control.MOUSE_FILTER_STOP
	return panel(overlay,(1280-w)/2,(720-h)/2,w,h,"fff9e9",30,"ffffff",3,10)

func portrait(parent,k,x,y,d):
	var icon=rect(TextureRect.new(),parent,x,y,d,d)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture=load("res://assets/portraits/spirit_%d.png"%k)
	return icon

func collection(tab_idx:int=0):
	var p=modal(936,536)
	label(p,"星灵图鉴",34,16,170,42,28,INK,true,0)
	button(p,"风铃初始 (4)",206,20,156,42,collection.bind(0),MINT if tab_idx==0 else "eadfca",WHITE if tab_idx==0 else INK,16)
	button(p,"群岛新星灵 (6)",372,20,174,42,collection.bind(1),GOLD if tab_idx==1 else "eadfca",INK,16)
	button(p,"队伍与仓库",572,20,166,42,game.training.roster,MINT,WHITE,16)
	button(p,"返回探索",754,20,148,42,game.close_book,NAVY,WHITE,16)
	var starter_owned:=0
	for sid in [0,1,2,3]:
		if game.friends.has(sid): starter_owned+=1
	var extra_owned:=0
	for eid in [8,9,10,11,12,13]:
		if game.friends.has(eid): extra_owned+=1
	if tab_idx==0:
		label(p,"初始伙伴  %d / 4   ·   已累计结识 %d 只星灵   ·   图鉴显示一级属性，个体请查看队伍与仓库"%[starter_owned,game.friends.size()],36,68,860,26,15,"537180",false,0)
		for i in 4:
			var active=game.chosen==i
			var owned=game.friends.has(i)
			var pd=BattleDataRef.get_pet(i)
			var ti=BattleDataRef.get_type_info(pd["type"])
			var card=panel(p,34+i*220,112,208,382,"e0f5df" if active else "f1ebd8",22,"66bca3" if active else "ede2c8",2)
			portrait(card,i,50,12,108)
			var tp=panel(card,150,14,44,24,ti["color"],10)
			label(tp,ti["label"],0,0,44,24,13,INK,true)
			label(card,pd["name"],0,126,208,34,22,INK,true)
			label(card,"血%d 攻%d 防%d 速%d"%[pd["hp"],pd["atk"],pd["def"],pd["spd"]],0,162,208,24,13,"526d78",true)
			label(card,"特性 · "+pd["passive_name"],0,192,208,24,14,"116b63",true)
			var pdesc=Label.new()
			rect(pdesc,card,14,222,180,76)
			pdesc.text=pd["passive_desc"]
			pdesc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			pdesc.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			pdesc.add_theme_font_override("font",font)
			pdesc.add_theme_font_size_override("font_size",13)
			pdesc.add_theme_color_override("font_color",Color("466870"))
			var act=button(card,("管理队伍" if game.life.journal.companion>=0 else "出战中") if active else ("管理队伍" if owned else "尚未结识"),24,316,160,46,game.training.roster,MINT,WHITE,16)
			act.disabled=(active and game.life.journal.companion<0) or not owned
		return
	label(p,"群岛新星灵  %d / 6   ·   大象·锦鲤·长颈鹿·岩龟·灵狐·水母（试演无消耗，收服请到野外抛球）"%extra_owned,36,68,868,26,15,"537180",false,0)
	var extra_ids:Array[int]=[8,9,10,11,12,13]
	for idx in extra_ids.size():
		var pid:int=extra_ids[idx]
		var col:int=idx%3
		var row:int=idx/3
		var cx:int=30+col*296
		var cy:int=108+row*204
		var active:bool=(game.chosen==pid)
		var owned:bool=game.friends.has(pid)
		var pd:Dictionary=BattleDataRef.get_pet(pid)
		var ti:Dictionary=BattleDataRef.get_type_info(str(pd["type"]))
		var card=panel(p,cx,cy,282,192,"e0f5df" if active else "f1ebd8",20,"66bca3" if active else "ede2c8",2)
		portrait(card,pid,10,14,104)
		var tp=panel(card,14,126,50,24,ti["color"],10)
		label(tp,str(ti["label"]),0,0,50,24,13,INK,true)
		label(card,str(pd["name"]),120,10,152,30,20,INK,true,0)
		label(card,"血%d 攻%d 防%d 速%d"%[int(pd["hp"]),int(pd["atk"]),int(pd["def"]),int(pd["spd"])],120,42,154,20,12,"526d78",false,0)
		label(card,"特性·"+str(pd["passive_name"]),120,64,154,20,12,"116b63",true,0)
		var sk_names:Array[String]=[]
		for key in BattleDataRef.pool(pid).slice(3,6): sk_names.append(BattleDataRef.MOVES[key][0])
		var sk_lbl=Label.new()
		rect(sk_lbl,card,120,86,152,46)
		sk_lbl.text="技能："+" / ".join(sk_names)
		sk_lbl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		sk_lbl.add_theme_font_override("font",font)
		sk_lbl.add_theme_font_size_override("font_size",11)
		sk_lbl.add_theme_color_override("font_color",Color("466870"))
		if owned:
			var act=button(card,("管理队伍" if game.life.journal.companion>=0 else "出战中") if active else "管理队伍",14,144,124,38,game.training.roster,MINT,WHITE,14)
			act.disabled=(active and game.life.journal.companion<0)
			button(card,"再次切磋",146,144,122,38,game.preview_duel.bind(pid),GOLD,INK,14)
		else:
			button(card,"试演切磋",120,144,148,38,game.preview_duel.bind(pid),GOLD,INK,15)

var hold_serial=0
func _inspect_down():
	hold_serial+=1
	var ticket=hold_serial
	await get_tree().create_timer(.48).timeout
	if ticket==hold_serial and game.mode=="duel" and not game.busy: game.training.battle_menu("help")

func _inspect_up():
	hold_serial+=1

func duel():
	world.hide()
	energy.clear()
	skill_btns.clear()
	battle=rect(Control.new(),base,0,0,1280,720)
	var p_data=BattleDataRef.get_pet(game.chosen)
	var e_data=BattleDataRef.get_pet(game.opponent)
	var eng=game.battle_engine
	for i in 2:
		var u=eng.player if i==0 else eng.enemy
		var pd=p_data if i==0 else e_data
		var ti=BattleDataRef.get_type_info(pd["type"])
		var p=panel(battle,34 if i==0 else 850,20,396,120,"133651ee",22,"ffffff99",2,6)
		badge(p,12,12,70,pd["id"])
		label(p,pd["name"],92,8,120,34,22,WHITE,true,0)
		var tp=panel(p,206,13,40,24,ti["color"],10)
		label(tp,ti["label"],0,0,40,24,13,INK,true)
		var value=label(p,"",250,8,132,34,18,"fff1cb",true,2)
		panel(p,92,48,290,14,"0f263d",7)
		var ghost=panel(p,92,48,290,14,"fff8de",7)
		var bar=panel(p,92,48,290,14,"54dda9" if i==0 else "ff9060",7)
		var sh_bar=panel(p,92,48,0,14,"8cefff",7)
		var sh_lbl=label(p,"",294,65,88,22,13,"9cf4ff",true,2)
		label(p,"Lv.%d  攻%d  防%d  速%d"%[u.level,u.atk,u.def,u.spd],92,65,196,22,13,"b9d9e6",false,0)
		var st_box=rect(Control.new(),p,92,90,292,24)
		if i==0:
			hp_me=value; ghost_me=ghost; bar_me=bar; shield_me=sh_bar; shield_lbl_me=sh_lbl; status_box_me=st_box
		else:
			hp_them=value; ghost_them=ghost; bar_them=bar; shield_them=sh_bar; shield_lbl_them=sh_lbl; status_box_them=st_box

	intent_panel=panel(battle,446,20,388,88,"fff7dd",22,"ffffff",2,5)
	intent=label(intent_panel,"",14,6,360,36,18,INK,true)
	intent_sub=label(intent_panel,"",14,44,360,34,14,"586f78",true)

	# Center-top stylized Move / Awakening Banner (pops during skill casts!)
	banner_panel=panel(battle,425,120,430,48,"133651f2",20,"ffdc73",2,8)
	banner_lbl=label(banner_panel,"",12,0,406,48,20,"fff9e4",true)
	banner_panel.hide()

	panel(battle,32,496,1216,210,"133651f2",24,"ffffff72",2,6)
	report=label(battle,"",56,504,730,30,16,WHITE,true,0)
	passive_lbl=label(battle,"被动 · "+p_data.passive_name+"  "+p_data.passive_desc,56,534,700,22,14,"9cf0db",false,0)
	energy_lbl=label(battle,"星能",846,510,108,34,17,"ffdf94",true,2)
	for j in 5:
		panel(battle,968+j*50,520,44,17,"091f34",8)
		energy.append(panel(battle,970+j*50,522,40,13,"ffcd4d",6))
	for idx in 6:
		var btn=button(battle,"",54+idx*197,563,185,71,game.act.bind(idx),["fffbee","9de7d9","ffdc73","ffdc73","ffdc73","ffdc73"][idx],INK,15)
		btn.button_down.connect(_inspect_down)
		btn.button_up.connect(_inspect_up)
		skill_btns.append(btn)
		if idx==2: special=btn
	for i in 4:
		var action=game.training.battle_menu.bind(["swap","bag","ball","help"][i])
		var btn=button(battle,["换宠  −2 星能","背包","捕获","技能详情"][i],54+235*i,644,222,45,action,MINT,WHITE,16)
		btn.disabled=eng.preview and i in [1,2]
	button(battle,"撤退",994,644,232,45,game.return_home,"315978",WHITE,16)

func _draw_status_chips(box:Control, statuses:Dictionary):
	for ch in box.get_children(): ch.queue_free()
	var x=0
	for k in statuses.keys():
		if not BattleDataRef.STATUS_META.has(k): continue
		var m=BattleDataRef.STATUS_META[k]
		var chip=panel(box,x,0,66,22,m["color"],9)
		label(chip,"%s %d"%[m["label"],int(statuses[k])],0,0,66,22,12,INK,true)
		x+=72
		if x>220: break

func show_move_banner(text:String, border_hex:String="ffdc73", hold:float=0.85):
	if not is_instance_valid(banner_panel): return
	banner_panel.add_theme_stylebox_override("panel",style("133651f5",20,border_hex,3,8))
	banner_lbl.text=text
	banner_panel.show()
	banner_panel.modulate.a=0.0
	banner_panel.position.y=106
	var tw=banner_panel.create_tween()
	tw.set_parallel(true)
	tw.tween_property(banner_panel,"modulate:a",1.0,0.14)
	tw.tween_property(banner_panel,"position:y",120.0,0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(hold)
	tw.chain().tween_property(banner_panel,"modulate:a",0.0,0.22)
	tw.tween_callback(banner_panel.hide)

func set_controls_locked(locked:bool):
	var eng=game.battle_engine
	for idx in skill_btns.size():
		if is_instance_valid(skill_btns[idx]):
			skill_btns[idx].disabled=true if locked else (not eng.can_cast(idx))

func _animate_bar_pair(bar:Panel, ghost:Panel, target_w:float, animate:bool):
	if not is_instance_valid(bar) or not is_instance_valid(ghost): return
	if not animate:
		bar.size.x=target_w
		ghost.size.x=target_w
		return
	var tw=bar.create_tween()
	tw.tween_property(bar,"size:x",target_w,0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var gtw=ghost.create_tween()
	if target_w<ghost.size.x:
		gtw.tween_interval(0.18)
		gtw.tween_property(ghost,"size:x",target_w,0.44).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		gtw.tween_property(ghost,"size:x",target_w,0.16)

func apply_snapshot(snap:Dictionary, animate:bool=true):
	if not is_instance_valid(hp_me): return
	var pw=290.0*float(snap["p_hp"])/maxf(1.0,float(snap["p_max"]))
	var ew=290.0*float(snap["e_hp"])/maxf(1.0,float(snap["e_max"]))
	hp_me.text="%d / %d"%[snap["p_hp"],snap["p_max"]]
	hp_them.text="%d / %d"%[snap["e_hp"],snap["e_max"]]
	_animate_bar_pair(bar_me,ghost_me,pw,animate)
	_animate_bar_pair(bar_them,ghost_them,ew,animate)
	var psw=minf(290.0,290.0*float(snap["p_shield"])/maxf(1.0,float(snap["p_max"])))
	var esw=minf(290.0,290.0*float(snap["e_shield"])/maxf(1.0,float(snap["e_max"])))
	if animate:
		shield_me.create_tween().tween_property(shield_me,"size:x",psw,0.20)
		shield_them.create_tween().tween_property(shield_them,"size:x",esw,0.20)
	else:
		shield_me.size.x=psw
		shield_them.size.x=esw
	shield_lbl_me.text="护盾 %d"%snap["p_shield"] if int(snap["p_shield"])>0 else ""
	shield_lbl_them.text="护盾 %d"%snap["e_shield"] if int(snap["e_shield"])>0 else ""
	_draw_status_chips(status_box_me,snap["p_statuses"])
	_draw_status_chips(status_box_them,snap["e_statuses"])
	energy_lbl.text="星能 %d / %d"%[int(snap["energy"]),BattleDataRef.MAX_ENERGY]
	for j in energy.size(): energy[j].visible=j<int(snap["energy"])

func duel_update(msg, animate_bars:bool=false):
	var eng=game.battle_engine
	var pu=eng.player
	var eu=eng.enemy
	apply_snapshot(eng._snapshot(),animate_bars)

	if eng.finished:
		intent.text="捕获成功" if eng.captured else ("挑战成功" if eng.won else "挑战结束")
		intent_sub.text=""
	elif pu.hp<=0:
		intent.text="请选择下一只星灵"
		intent_sub.text="本次换宠免费"
	else:
		var mv=eng.get_enemy_intent()
		intent.text="对方将用「%s」  星能 %d / 5"%[mv.name,eu.charge]
		intent_sub.text=("预计伤害 %d  ·  "%mv.est_dmg if mv.power else "")+mv.desc
		intent_panel.add_theme_stylebox_override("panel",style("ffe0c4" if mv.heavy else "fff7dd",22,"ffffff",2,5))
	report.text=msg
	energy_lbl.text="星能 %d / %d"%[eng.energy,BattleDataRef.MAX_ENERGY]
	for j in energy.size(): energy[j].visible=j<eng.energy
	for idx in skill_btns.size():
		var sk=pu["skills"][idx]
		var tag=("−%d 能"%sk.cost) if sk.cost>0 else ("+%d 能"%sk.gain if sk.gain else "免费")
		skill_btns[idx].text=("%s  %s\n%s"%[sk.name,tag,sk.desc]) if sk.key!="" else "待领悟"
		skill_btns[idx].disabled=not eng.can_cast(idx)

func result(victory,_full,fresh):
	banner_panel.hide()
	var p=modal(710,394)
	var gold=fresh and game.payout.begins_with("金色")
	var disk=panel(p,293,18,124,124,"ffd064" if gold else "cfeada",62)
	portrait(disk,game.opponent,8,8,108)
	if gold:
		disk.pivot_offset=Vector2(62,62)
		disk.scale=Vector2.ONE*.2
		disk.create_tween().tween_property(disk,"scale",Vector2.ONE,.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		game.chime(1568)
	label(p,"捕获了"+pet_name(game.opponent) if fresh else ("战斗胜利" if victory else "暂时撤退"),0,141,710,42,27,"b66a14" if gold else INK,true)
	label(p,game.payout,18,185,674,110,17,INK,true)
	button(p,"回到诊所" if game.visit_clinic else "返回探索",206,314,298,54,game.return_home,MINT,WHITE,18)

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
		label(row,["睡莲池边的风铃","研究所门前的风铃","东边花丛的风铃"][i],21,0,271,54,18,INK,true,0)
		var go=button(row,"已拾取" if i in items else "带我去",405,6,133,42,game.track.bind(i),MINT,WHITE,16)
		go.disabled=i in items
	label(page,"奖励    伙伴星冠  ·  昼夜切换",40,342,340,53,17,"986233",true,0)
	var finish=button(page,"去点亮风灯",412,342,170,54,game.track.bind(3))
	finish.disabled=items.size()!=3


func popup_number(side,word,tone,delay,y_off=0.0,big=false):
	var fsize=46 if big else (32 if word.length()>5 else 40)
	var label_node=label(battle,word,760 if side else 230,224+y_off,300,64,fsize,tone,true)
	label_node.pivot_offset=Vector2(150,32)
	label_node.add_theme_color_override("font_outline_color",Color("152036"))
	label_node.add_theme_constant_override("outline_size",10 if big else 8)
	label_node.modulate.a=0
	label_node.scale=Vector2.ONE*(1.55 if big else 1.25)
	var tw=label_node.create_tween()
	tw.tween_interval(delay)
	tw.set_parallel(true)
	tw.tween_property(label_node,"modulate:a",1.0,0.06)
	tw.tween_property(label_node,"scale",Vector2.ONE,0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(label_node,"position:y",122+y_off,0.72).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(label_node,"modulate:a",0.0,0.26).set_delay(0.48)
	tw.chain().tween_callback(label_node.queue_free)


func town_guide():
	var page=modal(750,612)
	label(page,"风铃小镇   /   漫游指南",35,20,370,45,26,INK,true,0)
	button(page,"小镇手记",467,20,139,42,game.notes,GOLD,INK,16)
	label(page,"点地名自动步行。到研究所、诊所或钟楼门前，点右下角按钮进入。",36,68,680,34,16,MINT,false,0)
	button(page,"关闭",619,20,96,42,game.close_book,NAVY,WHITE,16)
	for i in game.art.STOPS.size():
		var x=36+i%2*348
		var y=114+floori(i/2.)*64
		button(page,game.art.STOPS[i][0]+"      ›",x,y,328,52,game.visit.bind(i),MINT if i%3==0 else "f0dcaf",WHITE if i%3==0 else INK,19)
	label(page,"想切磋？点击任意城镇星灵自动寻路：",36,442,420,34,16,INK,true,0)
	var town_pets:Array[int]=[1,2,3,8,9,10,11,12,13]
	for idx in town_pets.size():
		var k:int=town_pets[idx]
		var col:int=idx%5
		var row:int=idx/5
		var remaining=maxi(0,game.growth.spawn[k].ready-int(Time.get_unix_time_from_system()))
		var title=pet_name(k)+(" 休息" if remaining else " Lv."+str(BattleDataRef.LEVELS[k]))
		var btn=button(page,title,36+col*137,482+row*54,128,44,game.find_pet.bind(k),GOLD,INK,15)
		btn.disabled=not (game.wild_map.has(k) and game.wild_map[k].visible)

func town_notes():
	var page=modal(824,558)
	var hints=["到钟楼背后找找","穿过樱树下的小巷","绕到红色货棚背后","沿西巷走到转角","出南门向东看","蓝顶小屋附近","温室旁边的花径","追球草坪东边","沿着池边的石径走","路口能看见钟楼","北坡吹来薄荷的清香","睡莲池北侧","南门内侧的大道","顺着北门的路走","卖苹果的长街"]
	var done=0
	for i in hints.size():
		var id="wb25_%02d"%i
		var entry=game.explore.nodes[id]["data"]
		var known=id in game.explore.collected_ids
		if known: done+=1
		var x=30+(i%3)*259
		var y=110+floori(i/3.)*79
		var row=panel(page,x,y,244,70,"dcf0df" if known else "f2e7ce",12)
		label(row,("%02d    "%(i+1))+(entry["title"] if known else "未发现"),13,4,219,24,15,MINT if known else "967453",true,0)
		var line=label(row,entry["reward"] if known else hints[i],13,26,216,42,14,INK,false,0)
		line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label(page,"风铃小镇   /   小镇手记       %d  /  15"%done,30,16,551,48,25,INK,true,0)
	label(page,"循着线索寻找宝箱、晶簇和观景碑。点一下，靠近后就会把故事记在这里。",30,61,741,30,16,MINT,false,0)
	button(page,"返回探索",655,25,138,43,game.close_book,NAVY,WHITE,17)

