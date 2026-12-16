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
var intent: Label
var intent_sub: Label
var report: Label
var passive_lbl: Label
var energy_lbl: Label
var skill_btns=[]
const SkillIcons=preload("res://ui/skill_icons.gd")
var end_button:Button
var swap_button:Button
var catch_button:Button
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

func collection(view_mode:int=0,page_idx:int=0):
	var p=modal(936,540)
	if view_mode==1:
		var roster:Array=BattleDataRef.ROSTER_IDS
		var cap_cnt:=0
		for sp_id in roster:
			if _is_species_captured(int(sp_id)):
				cap_cnt+=1
		label(p,"星灵图鉴",34,16,160,42,28,INK,true,0)
		label(p,"已收集 %d / %d 只星灵  ·  点击星灵查看详情"%[cap_cnt,roster.size()],36,64,600,26,15,"537180",false,0)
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
			if not owned:
				icon.material=_get_gray_mat()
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
	label(cap_pill,"已捕获" if owned else "未捕获",0,0,78,26,13,WHITE if owned else "5c6870",true,1)
	button(p,"返回图鉴",462,18,128,42,collection.bind(1,0),NAVY,WHITE,16)
	var frame_box=panel(p,34,78,194,256,"f2eddd" if owned else "eae6dc",20,"7bc4a4" if owned else "cfc8b8",2)
	var icon:TextureRect=portrait(frame_box,pid,25,22,144)
	if not owned:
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
func _inspect_intent(e):
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed):
		game.training.battle_menu("intent")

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
		var p=panel(battle,34 if i==0 else 850,20,396,141,"133651ee",22,"ffffff99",2,6)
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
		label(p,"Lv.%d  攻%d  防%d"%[u.level,u.atk,u.def],92,65,196,22,13,"b9d9e6",false,0)
		var st_box=rect(Control.new(),p,92,90,292,24)
		if i==0:
			hp_me=value; ghost_me=ghost; bar_me=bar; shield_me=sh_bar; shield_lbl_me=sh_lbl; status_box_me=st_box
		else:
			hp_them=value; ghost_them=ghost; bar_them=bar; shield_them=sh_bar; shield_lbl_them=sh_lbl; status_box_them=st_box

	intent_panel=panel(battle,446,20,388,96,"fff7dd",22,"ffffff",2,5)
	intent_panel.mouse_filter=Control.MOUSE_FILTER_STOP
	intent_panel.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	intent_panel.gui_input.connect(_inspect_intent)
	intent=label(intent_panel,"",14,6,360,36,18,INK,true)
	intent_sub=label(intent_panel,"",5,38,378,53,14,"586f78",true)

	# Center-top stylized Move / Awakening Banner (pops during skill casts!)
	banner_panel=panel(battle,425,120,430,48,"133651f2",20,"ffdc73",2,8)
	banner_lbl=label(banner_panel,"",12,0,406,48,20,"fff9e4",true)
	banner_panel.hide()

	panel(battle,32,478,1216,228,"133651f7",24,"ffffff72",2,6)
	report=label(battle,"",54,485,770,30,16,WHITE,true,0)
	passive_lbl=label(battle,"被动 · "+p_data.passive_name+"  "+p_data.passive_desc,54,515,780,22,14,"9cf0db",false,0)
	energy_lbl=label(battle,"星能",844,493,154,34,19,"ffdf94",true,2)
	for j in 3:
		panel(battle,1015+j*71,500,64,21,"091f34",10)
		energy.append(panel(battle,1018+j*71,503,58,15,"ffcd4d",8))
	for idx in 6:
		var sk=eng.player.skills[idx]
		var btn=button(battle,"",52+idx*198,546,186,83,game.act.bind(idx),["fffbee","9de7d9","ffe598","ffe598","ffe598","ffe598"][idx],INK,16)
		btn.button_down.connect(_inspect_down)
		btn.button_up.connect(_inspect_up)
		skill_btns.append(btn)
		if not sk.key:
			btn.text="待领悟"
			continue
		var icon=rect(TextureRect.new(),btn,9,7,40,40)
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.texture=SkillIcons.texture(sk.key)
		label(btn,sk.name,51,9,95,34,18,INK,true,0)
		var cost=panel(btn,146,10,30,30,NAVY,15)
		label(cost,str(sk.cost),0,0,30,30,17,GOLD,true)
		var value=label(btn,"",2,46,182,30,16,INK,true)
		value.name="Value"
		if idx==2: special=btn
	for i in 4:
		var action=game.training.battle_menu.bind(["swap","bag","ball","help"][i])
		var btn=button(battle,["换宠  1 能","背包","捕获  2 能","技能详情"][i],52+185*i,642,174,48,action,MINT,WHITE,17)
		btn.disabled=eng.preview and i in [1,2]
		if i==0: swap_button=btn
		if i==2: catch_button=btn
	button(battle,"撤退",792,642,145,48,game.return_home,"315978",WHITE,17)
	end_button=button(battle,"结束回合",949,642,279,48,game.end_turn,GOLD,INK,19)

func _draw_status_chips(box:Control, statuses:Dictionary):
	for ch in box.get_children(): ch.queue_free()
	var i=0
	for k in statuses.keys():
		var m=BattleDataRef.STATUS_META[k]
		var chip=panel(box,(i%4)*72,(i/4)*23,68,21,m.color,8)
		label(chip,"%s %d"%[m.label,statuses[k]],0,0,68,21,12,INK,true)
		i+=1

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
	end_button.disabled=locked or game.battle_engine.player.hp<=0 or game.battle_engine.finished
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
	shield_lbl_me.text="格挡 %d"%snap["p_shield"] if int(snap["p_shield"])>0 else ""
	shield_lbl_them.text="格挡 %d"%snap["e_shield"] if int(snap["e_shield"])>0 else ""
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
		intent.text="第 %d 轮  ·  "%(eng.turn+1)+(mv.name if mv.name else "持续伤害")
		intent_sub.text=mv.desc+"\n预计剩余生命 %d  ·  普通命中  ·  点看明细"%mv.hp
		intent_panel.add_theme_stylebox_override("panel",style("ffe0c4" if mv.heavy else "fff7dd",22,"ffffff",2,5))
	report.text=msg
	end_button.disabled=eng.finished or pu.hp<=0
	swap_button.text="换宠  1 能" if pu.hp>0 else "免费换宠"
	swap_button.disabled=not eng.party.keys().any(func(id): return eng.can_switch(id))
	catch_button.disabled=not eng.can_item("ball1")
	for idx in skill_btns.size():
		var sk=pu.skills[idx]
		var btn=skill_btns[idx]
		btn.disabled=not eng.can_cast(idx)
		if not sk.key: continue
		var value=btn.get_node("Value")
		var text=eng.preview_text(pu,eu,sk)
		if sk.key in pu.spent: text="本场已用"
		elif sk.key in pu.used: text="本轮已用"
		value.text=text
		value.add_theme_font_size_override("font_size",14 if text.length()>10 else 16)
		var raw=roundi(sk.scale*pu.atk)
		var actual=eng.damage(pu,eu,sk)
		var tone=INK
		if not btn.disabled:
			if actual>raw or (eng.guard_value(pu,sk)>0 and pu.statuses.has("tough")): tone="007344"
			elif actual<raw: tone="b62c28"
		value.add_theme_color_override("font_color",Color(tone))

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
	label(p,game.payout,18,185,674,120,16,INK,true)
	button(p,"返回探索",206,314,298,54,game.return_home,MINT,WHITE,18)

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
	label(page,"点地名自动步行。到门前点招牌，可进入研究所、诊所、钟楼或彩票店。",36,68,680,34,16,MINT,false,0)
	button(page,"关闭",619,20,96,42,game.close_book,NAVY,WHITE,16)
	for i in game.art.STOPS.size():
		var x=36+i%2*348
		var y=106+floori(i/2.)*55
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

