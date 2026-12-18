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
const NAMES=["王奇奇","桃桃兔","泡泡鲸","铃羽雀"]
const SKILLS=["萌芽","花舞","浪涌","焰羽"]
const TRAITS=["萌芽  ·  回复 3 点","花舞  ·  回复 4 点","浪涌  ·  伤害 +1","焰羽  ·  伤害 +2"]
var base: Control
var tags=[]
var pet_tags:Dictionary={}
var xiaojian_tag:Button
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
var skill_btns=[]
const SkillIcons=preload("res://ui/skill_icons.gd")
var end_button:Button
var swap_button:Button
var catch_button:Button
var font: Font
var bold: Font
var game
var energy=[]
var tasks=preload("res://ui/task_index.gd").new()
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


# Center the existing HUD; the camera renders into both side margins.
func center_layout(root:Control):
	root.set_anchors_preset(Control.PRESET_CENTER)
	root.offset_left=-640
	root.offset_right=640
	root.offset_top=-360
	root.offset_bottom=360
	if OS.has_feature("web"):
		get_window().size_changed.connect(_fit_landscape,CONNECT_DEFERRED)
		_fit_landscape()

func _fit_landscape():
	var win=get_window()
	var wide=win.size.x*9>win.size.y*16
	var aspect=Window.CONTENT_SCALE_ASPECT_EXPAND if wide else Window.CONTENT_SCALE_ASPECT_KEEP
	if win.content_scale_aspect!=aspect: win.content_scale_aspect=aspect

func full_width(node:Control,zoom=false):
	var viewport=get_viewport()
	var resize=func():
		var width=maxf(1280.,viewport.get_visible_rect().size.x)
		if zoom:
			node.pivot_offset=Vector2(640,360)
			node.scale=Vector2.ONE*(width/1280.)
		else:
			node.position.x=(1280.-width)*.5
			node.size.x=width
	viewport.size_changed.connect(resize)
	node.tree_exiting.connect(func(): viewport.size_changed.disconnect(resize),CONNECT_ONE_SHOT)
	resize.call()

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
	if k==0 or k>=4:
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
	center_layout(base)
	world=rect(Control.new(),base,0,0,1280,720)
	for i in [1,2,3,8,9,10,11,12,13]:
		var nm:String=pet_name(i)
		var w:float=clampf(float(nm.length())*16.0+79.0,128.0,160.0)
		var tag=button(world,"     "+nm,0,0,w,36,game.approach.bind(i),"19394cee",WHITE,15)
		portrait(tag,i,6,2,30)
		pet_tags[i]=tag
		if i in [1,2,3]:
			tags.append(tag)
	xiaojian_tag=button(world,"     小剑",0,0,114,36,game.approach_xiaojian,"19394cee",WHITE,15)
	portrait(xiaojian_tag,15,6,2,30)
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

	button(world,"星灵仓库",1115,25,136,49,game.book,GOLD,INK,19)
	mute=button(world,"音效  开",26,130,128,44,game.sound_switch,"12324ce8",WHITE,16)
	quality_btn=button(world,"画质  中",868,25,116,49,game.cycle_quality,"12324ce8",WHITE,16)
	map_btn=button(world,"世界地图",740,25,116,49,game.open_world_map,"1a6b73ee",WHITE,16)
	var mini_frame=panel(world,1092,88,158,158,"122f41eb",20,"ffffff6a",2,6)
	minimap=MinimapCanvas.new()
	rect(minimap,mini_frame,6,6,146,146)
	minimap.setup(bold)
	minimap.town=game.art
	minimap.map_clicked.connect(game.open_world_map)
	quest=button(world,"",26,619,294,76,game.open_quest,"fff2cbf8",INK,17)
	tasks.setup(self)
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
			quest.position=Vector2(26,421)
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

func festival_reward(prize):
	var card=panel(world,450,116,380,60,"12324bf2",26,"ffe39c",2,4)
	label(card,"风灯节奖励",12,0,128,60,20,"ffe39c",true)
	for i in 2:
		var key=["star","gold"][i]
		ItemIcons.put(self,card,key,144+104*i,9,42)
		label(card,"+%d"%prize[key],188+104*i,0,72,60,21,WHITE,true,0)
	card.modulate.a=0
	var tween=card.create_tween()
	tween.tween_property(card,"modulate:a",1.,.2)
	tween.parallel().tween_property(card,"position:y",100.,.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_interval(3.)
	tween.tween_property(card,"modulate:a",0.,.35)
	tween.tween_callback(card.queue_free)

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
		tp_btn.disabled=game.castle_locked(r.id)
		tp_btn.text="通过小剑考核后开放" if tp_btn.disabled else "传送至「%s」实景探索"%r["name"]

	map_view.region_selected.connect(update_detail)
	update_detail.call(WorldLayoutData.get_region(game.current_region_id))

func refresh():
	progress.text="野生星灵   %d / %d"%[game.album_count(),game.WILD_IDS.size()]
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
	full_width(fog)
	fog.mouse_filter=Control.MOUSE_FILTER_STOP
	return panel(overlay,(1280-w)/2,(720-h)/2,w,h,"fff9e9",30,"ffffff",3,10)

func portrait(parent,k,x,y,d):
	var icon=rect(TextureRect.new(),parent,x,y,d,d)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture=load("res://assets/portraits/spirit_%d.png"%k)
	return icon

var _gray_mat: ShaderMaterial = null

func _get_gray_mat() -> ShaderMaterial:
	if _gray_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(vec3(g * 0.85), c.a * 0.78);
}"""
		_gray_mat = ShaderMaterial.new()
		_gray_mat.shader = sh
	return _gray_mat

func _is_species_captured(pid: int) -> bool:
	if game and pid in game.friends:
		return true
	if game and game.growth:
		for pet_data in game.growth.pets.values():
			if int(pet_data.get("kind", -1)) == pid:
				return true
	return false

func _manage_owned_pet(uid: int):
	if game and game.training:
		game.training.section = "team"
		game.training.select_pet(uid)

func open_album():
	game.mode="book"
	game.touch_input.reset()
	collection(1,0)

func collection(view_mode:int=0,page_idx:int=0):
	var p=modal(936,540)
	if view_mode==1:
		var roster:Array=BattleDataRef.ROSTER_IDS
		var cap_cnt=game.album_count()
		var j=game.life.journal
		var total=game.WILD_IDS.size()
		label(p,"星灵图鉴",34,16,160,42,28,INK,true,0)
		label(p,"野生星灵  %d / %d   ·   王奇奇和剑羽狼不计入收集"%[cap_cnt,total],36,64,600,26,15,"537180",false,0)
		var prize=panel(p,696,382,204,128,"173854",18,"efc86b",2)
		var icons=preload("res://ui/item_icons.gd")
		label(prize,"小奇的图鉴奖励",4,8,196,29,17,"ffe596",true)
		icons.put(self,prize,"star",17,43,37)
		icons.put(self,prize,"gold",99,43,37)
		label(prize,"×%d"%j.ALBUM_PRIZE.star,54,42,44,39,18,WHITE,true,0)
		label(prize,"×%d"%j.ALBUM_PRIZE.gold,137,42,65,39,17,WHITE,true,0)
		label(prize,"已领取" if j.album_paid else ("找小奇领奖" if cap_cnt==total else "还差 %d 种"%(total-cap_cnt)),4,88,196,30,16,"9aeadb",true)
		button(p,"星灵仓库",624,20,132,42,collection.bind(0,0),GOLD,INK,16)
		button(p,"返回探索",770,20,134,42,game.close_book,NAVY,WHITE,16)
		for idx in roster.size():
			var pid:int=int(roster[idx])
			var col:int=idx%4
			var row:int=idx/4
			var cx:int=36+col*220
			var cy:int=102+row*140
			var owned:bool=_is_species_captured(pid)
			var pd:Dictionary=BattleDataRef.get_pet(pid)
			var bg:String="f7f2e2" if owned else "e8e4da"
			var card_btn:Button=button(p,"",cx,cy,204,128,codex_detail.bind(pid),bg,INK,16)
			var st_n:StyleBoxFlat=style(bg,18,"7bc4a4" if owned else "cfc8b8",2 if owned else 1,3)
			var st_h:StyleBoxFlat=style(Color(bg).lightened(0.08),18,"5aa887" if owned else "a8a090",2,4)
			var st_p:StyleBoxFlat=style(Color(bg).darkened(0.05),18,"5aa887" if owned else "a8a090",2,2)
			card_btn.add_theme_stylebox_override("normal",st_n)
			card_btn.add_theme_stylebox_override("hover",st_h)
			card_btn.add_theme_stylebox_override("pressed",st_p)
			var icon:TextureRect=portrait(card_btn,pid,59,8,86)
			if not owned and pid!=15:
				icon.material=_get_gray_mat()
			if owned or pid==15:
				var mark=panel(card_btn,9,9,48,23,MINT if owned else NAVY,10)
				label(mark,"挑战" if pid==15 else ("初始" if pid==0 else "点亮"),0,0,48,23,13,WHITE,true)
			label(card_btn,str(pd["name"]),6,95,192,28,16,INK if owned else "6e7c84",true,1)
		return
	var growth=game.growth
	var ids:Array=[]
	for uid in growth.team:
		if uid in growth.pets:
			ids.append(uid)
	for uid in growth.pets:
		if uid not in ids:
			ids.append(uid)
	var total:int=ids.size()
	var max_page:int=maxi(0,(total-1)/6)
	var cur_page:int=clampi(page_idx,0,max_page)
	label(p,"星灵仓库",34,16,160,42,28,INK,true,0)
	label(p,"已拥有 %d 只星灵  ·  出战队伍 %d / 3  ·  点击管理可查看详情、升级与调整技能"%[total,growth.team.size()],36,64,580,26,15,"537180",false,0)
	button(p,"星灵图鉴",624,20,132,42,collection.bind(1,0),MINT,WHITE,16)
	button(p,"返回探索",770,20,134,42,game.close_book,NAVY,WHITE,16)
	var q_colors:Array[String]=["7a7c82","1a6b73","b86b11"]
	for i in 6:
		var j:int=cur_page*6+i
		if j>=total:
			break
		var uid:int=int(ids[j])
		var a:Dictionary=growth.pets[uid]
		var kind:int=int(a.kind)
		var lv:int=int(a.level)
		var in_team:bool=uid in growth.team
		var is_lead:bool=(not growth.team.is_empty() and int(growth.team[0])==uid)
		var stats:Dictionary=BattleDataRef.get_pet(kind,lv)
		var col:int=i%3
		var row:int=i/3
		var cx:int=30+col*296
		var cy:int=100+row*188
		var card=panel(p,cx,cy,282,176,"e3f5e4" if in_team else "f3eddc",20,"62ba9f" if in_team else "e6dac0",2)
		portrait(card,kind,12,14,88)
		var lv_bg:String=GOLD if in_team else "dfd3b7"
		var lv_pill=panel(card,108,14,96,42,lv_bg,14,"ffffffaa",1,2)
		label(lv_pill,"Lv.%d"%lv,0,0,96,42,22,INK,true,1)
		var pos_txt:String=("首发" if is_lead else "出战") if in_team else "仓库"
		var pos_bg:String=MINT if is_lead else ("2b8a78" if in_team else "bdb297")
		var pos_pill=panel(card,210,19,58,32,pos_bg,12)
		label(pos_pill,pos_txt,0,0,58,32,14,WHITE if in_team else INK,true,1)
		label(card,str(stats["name"]),108,62,162,30,20,INK,true,0)
		var q_idx:int=clampi(int(a.q),0,2)
		var lock_txt:String="  ·  锁定" if bool(a.locked) else ""
		label(card,"%s%s"%[str(BattleDataRef.QUALITY[q_idx]),lock_txt],108,90,162,22,13,q_colors[q_idx],true,0)
		label(card,"生命 %d/%d  ·  经验 %d/%d"%[int(a.hp),int(stats["hp"]),int(a.xp),BattleDataRef.need(lv)],16,108,250,24,13,"476878",false,0)
		button(card,"管理详情",16,134,250,32,_manage_owned_pet.bind(uid),MINT if in_team else "2a7972",WHITE,15)
	if max_page>0:
		button(p,"上一页",318,484,108,40,collection.bind(0,cur_page-1),"eadfca",INK,15).disabled=(cur_page==0)
		label(p,"%d / %d页"%[cur_page+1,max_page+1],432,484,74,40,15,INK,true,1)
		button(p,"下一页",512,484,108,40,collection.bind(0,cur_page+1),"eadfca",INK,15).disabled=(cur_page>=max_page)

func codex_detail(pid:int):
	var p=modal(620,446)
	var owned:bool=_is_species_captured(pid)
	var pd:Dictionary=BattleDataRef.get_pet(pid)
	var ti:Dictionary=BattleDataRef.get_type_info(str(pd["type"]))
	label(p,str(pd["name"]),34,18,220,42,28,INK,true,0)
	var tp=panel(p,172,26,48,26,ti["color"],10)
	label(tp,str(ti["label"]),0,0,48,26,14,INK,true,1)
	var cap_pill=panel(p,230,26,78,26,MINT if owned else "d5d0c4",10)
	label(cap_pill,"仅挑战" if pid==15 else ("已点亮" if owned else "未捕获"),0,0,78,26,13,WHITE if owned else "5c6870",true,1)
	button(p,"返回图鉴",462,18,128,42,collection.bind(1,0),NAVY,WHITE,16)
	var frame_box=panel(p,34,78,194,256,"f2eddd" if owned else "eae6dc",20,"7bc4a4" if owned else "cfc8b8",2)
	var icon:TextureRect=portrait(frame_box,pid,25,22,144)
	if not owned and pid!=15:
		icon.material=_get_gray_mat()
	label(frame_box,"一级基础属性",0,171,194,24,14,"537180",true,1)
	label(frame_box,"血%d  攻%d  防%d"%[int(pd["hp"]),int(pd["atk"]),int(pd["def"])],8,195,178,28,14,INK,true,1)
	label(frame_box,"暴击 %.1f%%   闪避 %.1f%%"%[pd.crit,pd.dodge],6,221,182,25,13,INK,true,1)
	var info_box=panel(p,246,78,344,256,"f6f1e3",20,"e5d9bc",2)
	label(info_box,"特性 · "+str(pd["passive_name"]),18,16,308,28,17,"116b63",true,0)
	var pdesc=Label.new()
	rect(pdesc,info_box,18,46,308,42)
	pdesc.text=str(pd["passive_desc"])
	pdesc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	pdesc.add_theme_font_override("font",font)
	pdesc.add_theme_font_size_override("font_size",14)
	pdesc.add_theme_color_override("font_color",Color("466870"))
	label(info_box,"代表技能",18,98,308,26,16,INK,true,0)
	var sample_keys=[BattleDataRef.SPEC[pid][5]]
	for key in BattleDataRef.SETS[pid]:
		if key not in sample_keys and sample_keys.size()<4: sample_keys.append(key)
	for idx in sample_keys.size():
		var m_key:String=str(sample_keys[idx])
		var m_arr:Array=BattleDataRef.MOVES[m_key]
		var glyph=rect(TextureRect.new(),info_box,14,128+idx*28,25,25)
		glyph.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		glyph.texture=SkillIcons.texture(m_key)
		label(info_box,"%s（%s）"%[str(m_arr[0]),str(m_arr[5])],43,128+idx*28,295,26,14,"355568",false,0)
	button(p,"试演切磋",164,364,148,46,game.preview_duel.bind(pid),GOLD,INK,16)
	if owned:
		button(p,"查看仓库",330,364,148,46,collection.bind(0,0),MINT,WHITE,16)
	else:
		button(p,"返回图鉴",330,364,148,46,collection.bind(1,0),"e3dac4",INK,16)

var hold_serial=0
var held=-1
var press_time=0
var tip
var round_btn
var controls
var fade_controls
var glow
var battle_log=[]
var star_count=-1
const ItemIcons=preload("res://ui/item_icons.gd")

func glyph(parent,key,x,y,d):
	var icon=rect(TextureRect.new(),parent,x,y,d,d)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.texture=SkillIcons.texture(key)
	return icon

func inspect_skill(i):
	if game.busy or game.mode!="duel" or overlay.visible: return
	var eng=game.battle_engine
	var sk=eng.player.skills[i]
	var limit=BattleDataRef.limit(sk.key)
	tip.get_node("Name").text="%s   ·   %d 星能   ·   %s"%[sk.name,eng.cost_of(sk),limit]
	tip.get_node("Info").text=sk.desc+("  ·  "+eng.RES_LABEL[eng.resonance(sk)] if eng.resonance(sk) else "")
	tip.show()
	for j in energy.size():
		energy[j].modulate=Color("ff9966") if j>=star_count-eng.cost_of(sk) else Color.WHITE

func clear_tip():
	hold_serial+=1
	if is_instance_valid(tip): tip.hide()
	for star in energy:
		if is_instance_valid(star): star.modulate=Color.WHITE

func press_skill(i):
	press_time=Time.get_ticks_msec()
	held=-1
	hold_serial+=1
	var ticket=hold_serial
	if not touch_ui_active: return
	await get_tree().create_timer(.4).timeout
	if ticket==hold_serial and is_instance_valid(battle):
		held=i
		inspect_skill(i)

func cast_card(i):
	clear_tip()
	if held!=i and (not touch_ui_active or Time.get_ticks_msec()-press_time<400): game.act(i)
	held=-1

func show_log(page=0):
	if game.busy or game.mode!="duel": return
	var p=modal(700,492)
	label(p,"战斗记录",30,15,330,52,24,INK,true,0)
	button(p,"返回",554,20,116,44,overlay.hide,NAVY,WHITE)
	for j in 8:
		var index=battle_log.size()-1-page*8-j
		if index<0: break
		label(p,battle_log[index],32,76+41*j,636,38,16,INK,true,0)
	button(p,"较早记录",32,418,148,48,show_log.bind(page+1)).disabled=(page+1)*8>=battle_log.size()
	button(p,"较新记录",520,418,148,48,show_log.bind(page-1)).disabled=page==0

func duel_menu():
	if game.busy or game.mode!="duel": return
	var p=modal(440,300)
	label(p,"战斗菜单",0,14,440,48,24,INK,true)
	button(p,"继续战斗",42,74,356,55,overlay.hide,MINT,WHITE)
	button(p,"招式与被动",42,143,356,55,game.training.battle_menu.bind("help"))
	button(p,"初战试炼中" if game.opening_duel else "撤退",42,212,356,55,game.retreat,NAVY,WHITE).disabled=game.opening_duel

func duel():
	world.hide()
	hold_serial+=1
	held=-1
	star_count=-1
	energy.clear()
	skill_btns.clear()
	battle=rect(Control.new(),base,0,0,1280,720)
	var eng=game.battle_engine
	for i in 2:
		var u=eng.player if i==0 else eng.enemy
		var pd=BattleDataRef.get_pet(u.id)
		var ti=BattleDataRef.get_type_info(pd.type)
		var p=panel(battle,26 if i==0 else 858,18,396,92,"122f49df",24,"fbe5aecc",2,5)
		var face=button(p,"",10,11,68,68,game.training.battle_menu.bind("help"),pd.color)
		for state in ["normal","hover","pressed"]:
			face.get_theme_stylebox(state).set_corner_radius_all(34)
		portrait(face,u.id,3,3,62)
		label(p,u.name,91,5,108,32,16 if eng.elite and i==1 else 20,WHITE,true,0)
		label(p,"Lv.%d"%u.level,192,6,52,32,15,"ffe3a3",true)
		var tp=panel(p,248,9,32,24,ti.color,10)
		label(tp,ti.label,0,0,32,24,14,INK,true)
		var value=label(p,"",281,6,101,32,16,"fff1cb",true,2)
		panel(p,92,40,290,12,"0f263d",6)
		var ghost=panel(p,92,40,290,12,"fff8de",6)
		var bar=panel(p,92,40,290,12,"54dda9" if i==0 else "ff9060",6)
		var sh_bar=panel(p,92,49,0,3,"8cefff",2)
		glyph(p,"guard",91,57,26)
		var sh_lbl=label(p,"",121,55,43,30,16,"aff6ff",true,0)
		var st_box=rect(Control.new(),p,165,57,216,26)
		if i==0:
			hp_me=value; ghost_me=ghost; bar_me=bar; shield_me=sh_bar; shield_lbl_me=sh_lbl; status_box_me=st_box
		else:
			hp_them=value; ghost_them=ghost; bar_them=bar; shield_them=sh_bar; shield_lbl_them=sh_lbl; status_box_them=st_box
	round_btn=button(battle,"",550,22,180,48,show_log,"fff6dd",INK,19)
	button(battle,"•••",1196,120,56,43,duel_menu,NAVY,WHITE,16)
	intent_panel=panel(battle,815,202,190,53,"fff8e6",24,"f3c268",2,5)
	intent_panel.mouse_filter=Control.MOUSE_FILTER_STOP
	intent_panel.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	intent_panel.gui_input.connect(func(e):
		if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed):
			game.training.battle_menu("intent")
	)
	banner_panel=panel(battle,425,120,430,48,"133651f2",20,"ffdc73",2,8)
	banner_lbl=label(banner_panel,"",12,0,406,48,20,"fff9e4",true)
	banner_panel.hide()
	controls=rect(Control.new(),battle,0,0,1280,720)
	var meter=panel(controls,520,466,240,46,"102f49ec",23,"ffe29a",2,4)
	for j in 5:
		var pts=PackedVector2Array()
		for n in 10:
			pts.append(Vector2.UP.rotated(n*PI/5.)*(18 if n%2==0 else 9.5))
		var halo=panel(meter,20+45*j,14,20,18,"74ebff" if j>=3 else "ffc231",9)
		halo.name="Halo%d"%j
		var halo_box=halo.get_theme_stylebox("panel")
		halo_box.shadow_size=10
		halo_box.shadow_color=Color("59dfff6e" if j>=3 else "ffb1296e")
		for layer in 2:
			var star=Polygon2D.new()
			meter.add_child(star)
			star.polygon=pts
			star.position=Vector2(30+45*j,23)
			star.color=Color(("7ef5ff" if j>=3 else "ffda65") if layer else "49677a")
			if layer: energy.append(star)
	var count=eng.player.skills.filter(func(sk): return sk.key!="").size()
	var x=640-count*76+6
	for idx in 6:
		var sk=eng.player.skills[idx]
		if not sk.key:
			skill_btns.append(null)
			continue
		var is_en_sk=sk.key in ["wellspring","blood_mana","gather","bank_energy"]
		var bg="fff9e9" if idx==0 else ("b7eee2" if idx==1 else ("d5f5ef" if is_en_sk else ("ffe2bd" if sk.hits else "e2dcff")))
		var btn=button(controls,"",x,548,140,148,cast_card.bind(idx),bg)
		x+=152
		skill_btns.append(btn)
		for state in ["normal","hover","pressed"]:
			var box=btn.get_theme_stylebox(state)
			box.border_color=Color("efae32" if sk.rarity>=2 else "fff3ca")
			box.set_border_width_all(3 if sk.rarity>=2 else 2)
		btn.button_down.connect(press_skill.bind(idx))
		btn.button_up.connect(clear_tip)
		btn.mouse_entered.connect(func():
			if not touch_ui_active: inspect_skill(idx)
		)
		btn.mouse_exited.connect(clear_tip)
		glyph(btn,sk.key,42,10,56)
		var cost=panel(btn,7,7,30,30,"0d7863" if sk.cost==0 else NAVY,15)
		label(cost,str(sk.cost),0,0,30,30,17,WHITE if sk.cost==0 else GOLD,true).name="Amount"
		cost.name="Cost"
		var star=panel(btn,1,-28,138,29,"ffdb74",12,"fff2b1",2)
		star.name="Resonance"
		star.mouse_filter=Control.MOUSE_FILTER_IGNORE
		label(star,"",0,0,138,29,14,INK,true).name="Effect"
		star.hide()
		label(btn,sk.name,2,66,136,33,19,INK,true)
		var value=label(btn,"",4,97,132,46,16,INK,true)
		value.name="Value"
		value.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for i in 3:
		var btn=button(controls,"",30,424+i*92,78,78,game.training.battle_menu.bind(["swap","bag","ball"][i]),"fff8e5")
		for state in ["normal","hover","pressed","disabled"]:
			btn.get_theme_stylebox(state).set_corner_radius_all(39)
		if i==0:
			swap_button=btn
			portrait(btn,game.chosen,18,4,42)
		elif i==1:
			panel(btn,31,5,16,13,"fff8e5",6,"83432c",3)
			panel(btn,22,11,34,32,"b95f36",9,"733b2b",2)
			panel(btn,20,11,38,17,"f6ad49",7,"85412a",2)
			panel(btn,34,22,10,11,GOLD,3,"793c2c",2)
			btn.disabled=eng.preview
		else:
			catch_button=btn
			ItemIcons.put(self,btn,"ball1",19,4,40)
		label(btn,["换宠","背包","捕获"][i],0,43,78,26,15,INK,true)
		if i!=1:
			var cost=panel(btn,55,-2,29,29,NAVY,15,"ffe39c",2)
			cost.name="Cost"
			label(cost,"1" if i==0 else "2",0,0,29,29,16,GOLD,true)
	end_button=button(controls,"结束回合",1110,572,146,90,game.end_turn,GOLD,INK,22)
	for state in ["normal","hover","pressed","disabled"]:
		end_button.get_theme_stylebox(state).set_corner_radius_all(45)
	tip=panel(controls,452,350,376,108,"122e49fa",18,"ffda83",2,5)
	label(tip,"",14,8,348,35,18,"ffda83",true).name="Name"
	var info=label(tip,"",16,44,344,56,16,WHITE,true)
	info.name="Info"
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	tip.hide()

func _draw_status_chips(box:Control, statuses:Dictionary):
	for ch in box.get_children(): ch.queue_free()
	var i=0
	for k in statuses.keys():
		var m=BattleDataRef.STATUS_META[k]
		var keys={"strength":"focus","tough":"brace","vulnerable":"crack","weak":"moon","poison":"venom","burn":"fire","thorns":"thorn","regen":"spring"}
		var chip=panel(box,(i%4)*54,(i/4)*28,51,25,m.color,11)
		glyph(chip,keys[k],1,1,23)
		label(chip,str(statuses[k]),24,0,26,25,14,INK,true)
		i+=1

var banner_tween:Tween
func show_move_banner(text:String, border_hex:String="ffdc73", hold:float=0.85):
	if not is_instance_valid(banner_panel): return
	banner_panel.add_theme_stylebox_override("panel",style("133651f5",20,border_hex,3,8))
	banner_lbl.text=text
	banner_panel.show()
	banner_panel.modulate.a=0.0
	banner_panel.position.y=106
	if banner_tween and banner_tween.is_valid(): banner_tween.kill()
	banner_tween=banner_panel.create_tween()
	var tw=banner_tween
	tw.set_parallel(true)
	tw.tween_property(banner_panel,"modulate:a",1.0,0.14)
	tw.tween_property(banner_panel,"position:y",120.0,0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(hold)
	tw.chain().tween_property(banner_panel,"modulate:a",0.0,0.22)
	tw.chain().tween_callback(banner_panel.hide)

func set_controls_locked(locked:bool):
	clear_tip()
	if fade_controls and fade_controls.is_valid(): fade_controls.kill()
	fade_controls=controls.create_tween().set_parallel()
	fade_controls.tween_property(controls,"modulate:a",.14 if locked else 1.,.16)
	fade_controls.tween_property(intent_panel,"modulate:a",0. if locked else 1.,.16)
	end_button.disabled=locked or game.battle_engine.player.hp<=0 or game.battle_engine.finished
	for idx in skill_btns.size():
		if is_instance_valid(skill_btns[idx]):
			skill_btns[idx].disabled=locked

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
	shield_lbl_me.text=str(snap["p_shield"])
	shield_lbl_them.text=str(snap["e_shield"])
	_draw_status_chips(status_box_me,snap["p_statuses"])
	_draw_status_chips(status_box_them,snap["e_statuses"])
	update_meter(int(snap.energy))

func update_meter(amount):
	if amount==star_count: return
	var previous=star_count
	star_count=amount
	for j in energy.size():
		var star=energy[j]
		star.visible=j<amount
		star.get_parent().get_node("Halo%d"%j).visible=star.visible
		if j>=previous and star.visible:
			star.scale=Vector2.ZERO
			var tw=star.create_tween()
			tw.tween_interval(j*.075)
			tw.tween_property(star,"scale",Vector2.ONE,.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if glow and glow.is_valid(): glow.kill()
	end_button.self_modulate=Color.WHITE
	if amount==0:
		glow=end_button.create_tween().set_loops()
		glow.tween_property(end_button,"self_modulate",Color(1.18,1.18,1.32),.65)
		glow.tween_property(end_button,"self_modulate",Color.WHITE,.65)

func update_intent():
	var eng=game.battle_engine
	for child in intent_panel.get_children(): child.queue_free()
	var mv=eng.get_enemy_intent()
	var x=10
	if eng.gate and eng.intent.size()==1 and eng.intent[0].key=="sword_plume":
		label(intent_panel,"苍羽剑舞",x,0,88,53,18,"136399",true)
		x+=88
	for part in mv.icons:
		glyph(intent_panel,part[0],x,9,34)
		var w=maxi(26,bold.get_string_size(part[1],HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+10)
		label(intent_panel,part[1],x+34,0,w,53,17,INK,true)
		x+=34+w
	if x==10:
		label(intent_panel,"持续效果",10,0,106,53,17,INK,true)
		x+=106
	intent_panel.size.x=x+10
	intent_panel.add_theme_stylebox_override("panel",style("ffd6ba" if mv.heavy else "fff8e6",24,"ebbf70",2,5))
	position_intent()

func position_intent():
	if not is_instance_valid(intent_panel) or not is_instance_valid(game.rival): return
	var pos=game.camera.unproject_position(game.rival.global_position+Vector3.UP*2.76)-base.position
	intent_panel.position=Vector2(clampf(pos.x-intent_panel.size.x*.5,20,1260-intent_panel.size.x),clampf(pos.y-65,171,330))

func record_actions(res):
	for beat in res.get("beats",[]):
		var parts=[]
		if beat.beat_type=="action": parts.append(beat.actor_name+" · "+beat.skill_name)
		for ev in beat.events:
			var who="我方" if ev.side=="player" else "对方"
			match ev.type:
				"hit":
					if ev.hp_dmg: parts.append(who+"生命 −%d"%ev.hp_dmg)
					if ev.shield_dmg: parts.append(who+"格挡 −%d"%ev.shield_dmg)
				"shield": parts.append(who+"格挡 +%d"%ev.amount)
				"popup": parts.append(who+ev.text)
		var line=""
		for part in parts:
			if bold.get_string_size(line+"  "+part,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>625:
				battle_log.append(line)
				line=""
			line+=("  " if line else "")+part
		if line: battle_log.append(line)

func duel_update(msg, animate_bars:bool=false):
	var eng=game.battle_engine
	var pu=eng.player
	var eu=eng.enemy
	apply_snapshot(eng._snapshot(),animate_bars)
	battle_log.append(msg)
	round_btn.text="第 %d 回合   ≡"%(eng.turn+1)
	if not eng.finished and pu.hp>0: update_intent()
	intent_panel.visible=not eng.finished and pu.hp>0
	end_button.disabled=eng.finished or pu.hp<=0
	end_button.text="请换宠" if pu.hp<=0 else "结束回合"
	swap_button.get_node("Cost").visible=pu.hp>0
	swap_button.disabled=not eng.party.keys().any(func(id): return eng.can_switch(id))
	catch_button.disabled=not eng.can_item("ball1")
	for btn in [swap_button,catch_button]: btn.modulate.a=.75 if btn.disabled else 1.
	if game.opening_duel:
		catch_button.disabled=true
		catch_button.modulate.a=.75
	for idx in skill_btns.size():
		var sk=pu.skills[idx]
		if not sk.key: continue
		var btn=skill_btns[idx]
		var usable=eng.can_cast(idx)
		btn.disabled=game.busy
		btn.modulate=Color.WHITE if usable else Color(.72,.79,.84,.84)
		var value=btn.get_node("Value")
		var text=eng.preview_text(pu,eu,sk)
		var reason=eng.reason(sk)
		if reason and not (sk.key=="mirror" and sk.key in pu.powers): text=reason
		btn.get_node("Cost/Amount").text=str(eng.cost_of(sk))
		var star=btn.get_node("Resonance")
		var bonus=eng.resonance(sk)
		if bonus and (not star.visible or star.get_meta("bonus","")!=bonus):
			star.set_meta("bonus",bonus)
			star.show()
			star.get_node("Effect").text="✦ "+eng.RES_LABEL[bonus]
			star.modulate.a=.5
			star.create_tween().tween_property(star,"modulate:a",1.,.3)
		elif not bonus: star.hide()
		value.text=text
		value.add_theme_font_size_override("font_size",14 if text.length()>10 else 16)
		var raw=roundi(sk.scale*pu.atk)
		var actual=eng.damage(pu,eu,sk)
		var g_now=eng.guard_value(pu,sk)
		var g_base=roundi(float(pu.def)*{"guard":1.0,"bank_energy":1.0,"brace":1.0,"shell":1.8,"spine":1.0,"spring":0.7,"fast":0.8}.get(sk.key,0.0))
		var tone=INK
		if usable:
			if actual>raw or g_now>g_base: tone="007344"
			elif actual<raw and sk.key!="wave": tone="b62c28"
			elif sk.key=="wave" and actual<=0: tone="b62c28"
		value.add_theme_color_override("font_color",Color(tone))

func gate_result(won):
	if won:
		chapter1_victory_cg()
		return
	var box=modal(718,434)
	var header=panel(box,20,18,678,106,NAVY,22,"ffdb89",2)
	portrait(header,15,20,7,92)
	var title="已撤退" if game.retreated else "考核未通过"
	label(header,title,129,9,524,49,29,"ffdb88",true,0)
	label(header,"小剑  ·  剑羽狼   Lv.%d"%game.battle_engine.enemy.level,130,58,486,35,18,WHITE,true,0)
	label(box,"保留剩余生命，可随时再挑战。" if game.retreated else "出战队伍已免费恢复全部生命",32,164,654,51,24,MINT,true)
	label(box,"半血时剑羽狼获得苍羽护盾与力量 +2，留意下一轮的苍羽剑舞。",20,224,678,42,17,INK,true)
	if not game.gate_saved: label(box,"存档失败，请先返回小镇检查存档。",25,315,668,31,16,"ae4131",true)
	button(box,"返回小镇",50,354,280,57,game.return_home,MINT,WHITE,19)
	button(box,"再次挑战",350,354,318,57,game.retry_gate,GOLD,INK,19)

func chapter1_victory_cg():
	for child in overlay.get_children(): child.queue_free()
	overlay.show()
	var root_cg=rect(ColorRect.new(),overlay,0,0,1280,720)
	root_cg.color=Color("0d1828")
	root_cg.mouse_filter=Control.MOUSE_FILTER_STOP
	var stage=rect(Control.new(),root_cg,0,0,1280,720)
	full_width(stage,true)
	stage.clip_contents=true
	stage.mouse_filter=Control.MOUSE_FILTER_STOP
	var cg_tex=rect(TextureRect.new(),stage,0,0,1280,720)
	cg_tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	cg_tex.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cg_tex.texture=preload("res://assets/cg_chapter1_victory.jpg")
	if DisplayServer.get_name()!="headless":
		cg_tex.scale=Vector2(1.07,1.07)
		cg_tex.position=Vector2(-24,-18)
		var zoom_tw=cg_tex.create_tween().set_parallel(true)
		zoom_tw.tween_property(cg_tex,"scale",Vector2.ONE,2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		zoom_tw.tween_property(cg_tex,"position",Vector2.ZERO,2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var reward_parts:Array[String]=[]
	var reward_names={"star":"星币","gold":"金币","fruit3":"大经验果"}
	for key in game.gate_rewards:
		reward_parts.append("%s +%s"%[reward_names.get(key,str(key)),str(game.gate_rewards[key])])
	var prize_pill=panel(root_cg,28,22,420,42,"10253ce2",21,"ffd875",1,4)
	label(prize_pill,("首胜奖励已存入："+" · ".join(reward_parts)) if not reward_parts.is_empty() else "王城考核已通过 · 存档已保存",16,0,388,42,14,"ffe6a3",true,0)
	var end_card=panel(root_cg,462,22,556,108,"10233ceb",24,"ffdc7e",2,10)
	label(end_card,"第一章 · 风铃小镇篇  完",0,12,556,46,29,GOLD,true,1)
	label(end_card,"感谢游玩！后续章节「星辉王城」即将开启（当前进度已保存）",0,62,556,30,15,WHITE,false,1)
	end_card.hide()
	var box=panel(root_cg,96,536,1088,152,"0f233aee",22,"f6cb6a",2,8)
	var sp_pill=panel(box,26,16,184,34,MINT,15)
	var sp_lbl=label(sp_pill,"小剑 · 守关少侠",0,0,184,34,16,WHITE,true,1)
	var line_lbl=label(box,"「呼……真让你赢下来了！风铃小镇这阵子没白跑啊，王奇奇这一身本事，现在倒真有点“硬茬”的样子了。」",26,56,834,82,20,WHITE,false,0)
	line_lbl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var state:Dictionary={"step":0,"lock":0}
	var apply_step=func(next_idx:int):
		state["step"]=next_idx
		if DisplayServer.get_name()!="headless": state["lock"]=Time.get_ticks_msec()+260
		var nb:Button=state["next_btn"]
		var sb:Button=state["skip_btn"]
		match next_idx:
			1:
				sp_pill.add_theme_stylebox_override("panel",style(MINT,15))
				sp_lbl.text="小剑 · 守关少侠"
				sp_lbl.add_theme_color_override("font_color",Color(WHITE))
				line_lbl.text="「我这人说话算话——王城大门给你让开了！不过里头的魔法学院和试炼塔，可比我还讲究门道，往里走前记得多备两瓶药水。」"
				nb.text="继续  ▶"
				end_card.hide()
			2:
				sp_pill.add_theme_stylebox_override("panel",style(GOLD,15))
				sp_lbl.text="旁白"
				sp_lbl.add_theme_color_override("font_color",Color(INK))
				line_lbl.text="告别风铃小镇的街坊与伙伴，属于你和星灵的星辉王城新篇，即将开启——"
				nb.text="返回主界面"
				sb.hide()
				end_card.show()
	state["next_btn"]=button(box,"继续  ▶",874,88,188,46,func():
		if Time.get_ticks_msec()<int(state["lock"]): return
		var cur:int=int(state["step"])
		if cur<2: apply_step.call(cur+1)
		else: game.finish_chapter1_to_title()
	,GOLD,INK,18)
	state["skip_btn"]=button(root_cg,"跳过 CG",1124,22,130,42,func():
		apply_step.call(2)
	,"132d48cc",WHITE,15)
	stage.gui_input.connect(func(e):
		if Time.get_ticks_msec()<int(state["lock"]): return
		if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed):
			var cur:int=int(state["step"])
			if cur<2: apply_step.call(cur+1)
	)

func enter_castle():
	if game.mode!="result" or not game.life.journal.gate_pass: return
	game.return_home()
	game._crossfade("starlight_castle",true)

func result(victory,_full,_fresh):
	banner_panel.hide()
	battle.hide()
	if game.gate_challenge:
		gate_result(victory)
		return
	if game.opening_duel:
		var p=modal(690,396)
		var head=panel(p,18,18,654,116,"203c52",22,"f2c76b",2)
		var disk=panel(head,20,12,92,92,"ffe5bd",46,"fff6df",3)
		portrait(disk,15,4,4,84)
		var title_txt:="居然挡住了剑羽狼！" if victory else "小剑收起了剑意"
		label(head,title_txt,132,12,500,46,28,"ffdc9a",true,0)
		label(head,"王城门前初战   ·   对手  剑羽狼 Lv.30",132,58,500,36,18,"edf7f6",true,0)
		var box=panel(p,24,152,642,138,"f6efdd",18,"dfd2b5",2)
		var talk:=Label.new()
		rect(talk,box,22,16,598,106)
		talk.text=("「有两下子！不过前面王城里强者如云，你和王奇奇先去风铃小镇再历练稳妥些。」" if victory else "「看吧——用不了两回合就得让人抬回诊所！\n王城还不是现在能硬闯的地方。先回风铃小镇历练，攒些金币、收服几位伙伴，等你变强了再来挑战我！」")
		talk.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		talk.add_theme_font_override("font",font)
		talk.add_theme_font_size_override("font_size",18)
		talk.add_theme_color_override("font_color",Color(INK))
		button(p,"前往风铃小镇",205,310,280,60,game.finish_opening_duel,GOLD,INK,20)
		p.pivot_offset=p.size*.5
		p.scale=Vector2.ONE*.92
		p.create_tween().tween_property(p,"scale",Vector2.ONE,.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	if victory and not game.battle_rewards.is_empty():
		preload("res://ui/victory.gd").show(self)
		return
	var preview=game.battle_engine.preview
	var p=modal(650,346)
	var head=panel(p,15,15,620,111,"203c52",22,"eec68c",2)
	var disk=panel(head,19,10,91,91,"ffe5bd",46,"fff6df",3)
	portrait(disk,game.chosen,4,4,83)
	var title="战斗失败" if not victory else "试演胜利"
	if preview and not victory and not game.retreated: title="试演惜败"
	label(head,title,130,12,460,48,29,"ffdc9a",true,0)
	var reason="主动撤退" if game.retreated else ("试演结束" if preview else "全队倒下")
	label(head,reason+"   ·   对手  "+pet_name(game.opponent),131,60,458,34,18,"edf7f6",true,0)
	label(p,game.payout,20,143,610,46,21,MINT,true)
	var note="本场试演不会改变队伍状态。" if preview else "没有获得经验和金币，也没有扣除金币。"
	label(p,note,20,191,610,34,17,INK,false)
	button(p,"返回探索",186,257,278,60,game.return_home,MINT,WHITE,20)
	p.pivot_offset=p.size*.5
	p.scale=Vector2.ONE*.92
	p.create_tween().tween_property(p,"scale",Vector2.ONE,.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func quest_text(_count,_done,_dark):
	tasks.refresh(game)

func journal(_items):
	tasks.open(self)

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
	label(page,"点地名自动步行。到门前点招牌，可进入研究所、诊所、钟楼或彩票店。",36,68,680,34,16,MINT,false,0)
	button(page,"关闭",619,20,96,42,game.close_book,NAVY,WHITE,16)
	for i in game.art.STOPS.size():
		var x=36+i%2*348
		var y=106+floori(i/2.)*55
		button(page,game.art.STOPS[i][0]+"      ›",x,y,328,52,game.visit.bind(i),MINT if i%3==0 else "f0dcaf",WHITE if i%3==0 else INK,19)
	var target=game.story.wanted(Time.get_date_string_from_system())
	var hint="彩票店老板想看新捕获的%s，抓到再开放 %d 张，不用上交。"%[pet_name(target),game.story.BATCH] if target else "想切磋？点击任意城镇星灵自动寻路："
	label(page,hint,36,442,680,34,16,INK,true,0)
	var town_pets:Array[int]=[1,2,3,8,9,10,11,12,13]
	for idx in town_pets.size():
		var k:int=town_pets[idx]
		var col:int=idx%5
		var row:int=idx/5
		var remaining=maxi(0,game.growth.spawn[k].ready-int(Time.get_unix_time_from_system()))
		var title=pet_name(k)+(" 休息" if remaining else " Lv."+str(BattleDataRef.LEVELS[k]))
		var btn=button(page,title,36+col*137,482+row*54,128,44,game.find_pet.bind(k),MINT if k==target else GOLD,WHITE if k==target else INK,15)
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

