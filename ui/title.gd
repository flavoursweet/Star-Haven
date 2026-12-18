extends Control

const GAME="res://island.tscn"
const INK="243354"
const GOLD="ffcf59"
const TEAL="186e68"
const NAVY="162c46"
const PAPER="fffbee"
var ui=preload("res://ui.gd").new()
var db=preload("res://core/save_slots.gd").new()
var selected=1
var loading=false
var start:Button
var caption:Label
var new_btn:Button
var slots:Button
var slot_chip:Panel
var slot_lbl:Label
var picker:Control
var confirm_box:Control
var cg_layer:Control
var cg_tex:TextureRect
var cg_speaker_pill:Panel
var cg_speaker_lbl:Label
var cg_threat_pill:Panel
var cg_dialogue:Label
var cg_next_btn:Button
var cg_flash:ColorRect
var cg_step:int=-1
var cg_fresh:bool=false
var cg_lock_ms:int=0
var cg_tween:Tween
var pulse:Tween

func _ready():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-"):
			get_tree().change_scene_to_file.call_deferred(GAME)
			return
	add_child(ui)
	ui.center_layout(self)
	ui.font=preload("res://assets/fonts/noto_sc_medium.otf")
	ui.bold=FontVariation.new()
	ui.bold.base_font=ui.font
	ui.bold.variation_embolden=.28
	var art=ui.rect(TextureRect.new(),self,0,0,1280,720)
	ui.full_width(art)
	var cover=ShaderMaterial.new()
	cover.shader=preload("res://shaders/title_wide.gdshader")
	art.material=cover
	var fit=func(): cover.set_shader_parameter("ratio",art.size.x/1280.)
	art.resized.connect(fit)
	fit.call()
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_SCALE
	art.texture=preload("res://assets/cover_wonder.jpg")
	for pt in [Vector2(72,390),Vector2(980,64),Vector2(1216,138),Vector2(860,408),Vector2(455,642)]:
		spark(self,pt)
	slots=title_button(22,17,192,58,open_slots)
	ui.label(slots,"载入存档",25,0,142,52,23,INK,true)
	for x in [26,166]: spark(slots,Vector2(x,27))
	slot_chip=ui.panel(self,226,22,410,46,"142b47d6",23,"fff3cb90",1,4)
	slot_lbl=ui.label(slot_chip,"",16,0,378,46,16,PAPER,true,0)
	start=title_button(530,616,272,74,func(): launch(false))
	caption=ui.label(start,"开始冒险",24,0,224,66,30,INK,true)
	caption.add_theme_color_override("font_shadow_color",Color("fff4ca"))
	caption.add_theme_constant_override("shadow_offset_y",2)
	for x in [32,240]: spark(start,Vector2(x,34))
	new_btn=ui.button(self,"新的旅程",818,624,138,58,confirm_new_journey,"ffebf0f2",INK,18)
	for st in ["normal","hover","pressed"]:
		var box:StyleBoxFlat=new_btn.get_theme_stylebox(st)
		box.set_corner_radius_all(29)
		box.border_color=Color(INK)
		box.set_border_width_all(3)
	pulse=start.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(start,"scale",Vector2.ONE*1.028,1.2)
	pulse.tween_property(start,"scale",Vector2.ONE,1.2)
	choose(db.last_slot())

func _has_save(slot:int)->bool:
	return db.read(db.path(slot))!=null

func _slot_brief(slot:int)->String:
	var c=db.read(db.path(slot))
	if c:
		var pets=c.get_value("growth","pets")
		var pet=pets[c.get_value("growth","team")[0]]
		var clear_tag:String="  ·  第一章已通关" if c.get_value("town","gate_pass",false)==true else ""
		return "存档 %d  ·  %s Lv.%d  ·  %d 金币%s"%[slot,ui.pet_name(pet.kind),pet.level,c.get_value("economy","gold"),clear_tag]
	return "存档 %d  ·  新的冒险"%slot

func _refresh_cta():
	var has_data:=_has_save(selected)
	caption.text="继续冒险" if has_data else "开始冒险"
	new_btn.visible=has_data
	slot_lbl.text=_slot_brief(selected)

func title_button(x,y,w,h,action):
	var b=ui.rect(Button.new(),self,x,y,w,h)
	b.flat=true
	b.self_modulate=Color.TRANSPARENT
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.focus_mode=Control.FOCUS_NONE
	b.pivot_offset=b.size*.5
	b.pressed.connect(action)
	b.mouse_entered.connect(func(): b.modulate=Color(1.08,1.08,1.08))
	b.mouse_exited.connect(func(): b.modulate=Color.WHITE)
	b.button_down.connect(func(): b.modulate=Color(.9,.9,.9))
	b.button_up.connect(func(): b.modulate=Color.WHITE)
	ui.panel(b,0,4,w,h-1,"1b2747",h/2,"1b2747",1,8)
	ui.panel(b,0,0,w,h-2,"f2983f",h/2-1,INK,4)
	ui.panel(b,5,4,w-10,h-16,GOLD,h/2-8,"fff5c6",3)
	ui.panel(b,20,9,w-40,roundi(h*.3),"fff8d26b",11)
	return b

func spark(parent,pt):
	var star=ui.rect(Control.new(),parent,pt.x,pt.y,0,0)
	star.draw.connect(func():
		star.draw_colored_polygon(PackedVector2Array([Vector2(0,-13),Vector2(3,-3),Vector2(11,0),Vector2(3,3),Vector2(0,13),Vector2(-3,3),Vector2(-11,0),Vector2(-3,-3)]),Color.WHITE)
	)
	var tw=star.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	var duration=.85+fmod(pt.x,7.)*.12
	tw.tween_property(star,"scale",Vector2.ONE*.22,duration)
	tw.tween_property(star,"scale",Vector2.ONE,duration)

func choose(slot):
	selected=slot
	if picker:
		picker.queue_free()
		picker=null
	_refresh_cta()

func _close_confirm():
	if confirm_box:
		confirm_box.queue_free()
		confirm_box=null

func confirm_new_journey():
	if loading or picker or confirm_box or cg_layer: return
	confirm_box=ui.rect(ColorRect.new(),self,0,0,1280,720)
	confirm_box.color=Color("121e359c")
	confirm_box.mouse_filter=Control.MOUSE_FILTER_STOP
	var card=ui.panel(confirm_box,340,196,600,320,"fffaeb",28,"fff2c7",3,12)
	ui.label(card,"开启新的旅程？",36,22,528,48,26,INK,true,0)
	var desc=ui.label(card,"确认后将从头播放王城门前开篇剧情，并以 Lv.1 王奇奇重置「存档 %d」当前进度。"%selected,36,84,528,118,18,"486273",false,0)
	desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	ui.button(card,"取消",42,226,224,58,_close_confirm,"e6efeb",INK,18)
	ui.button(card,"确认重新开始",294,226,264,58,func():
		_close_confirm()
		launch(true)
	,GOLD,INK,18)

func open_slots():
	if loading or picker or confirm_box or cg_layer: return
	picker=ui.rect(ColorRect.new(),self,0,0,1280,720)
	picker.color=Color("16214091")
	picker.mouse_filter=Control.MOUSE_FILTER_STOP
	var panel=ui.panel(picker,309,151,662,418,"fffaeb",32,"ffffff",3,12)
	ui.label(panel,"选择存档",35,18,300,54,26,INK,true,0)
	ui.button(panel,"返回",520,23,110,46,choose.bind(selected),INK,PAPER,18)
	for i in range(1,4):
		var file=db.path(i)
		var c=db.read(file)
		var info="新的冒险（含开篇 CG）"
		if c:
			var pets=c.get_value("growth","pets")
			var pet=pets[c.get_value("growth","team")[0]]
			var clear_tag:String="  ·  第一章已通关" if c.get_value("town","gate_pass",false)==true else ""
			info="%s  Lv.%d  ·  星灵 %d  ·  金币 %d%s"%[ui.pet_name(pet.kind),pet.level,pets.size(),c.get_value("economy","gold"),clear_tag]
		elif FileAccess.file_exists(file):
			info="进入时检查旧存档或恢复备份"
		else:
			for n in range(1,4):
				if FileAccess.file_exists(file+".bak%d"%n): info="进入时检查备份"
		var row=ui.button(panel,"",30,87+(i-1)*105,602,91,choose.bind(i),"ffe29a" if selected==i else "e1f2ef",INK)
		ui.label(row,"存档 %d"%i,10,0,104,91,20,INK,true)
		ui.label(row,info,122,0,460,91,18,INK,true,0)

func _unhandled_key_input(e):
	if loading or not e.pressed or e.echo: return
	if confirm_box:
		if e.keycode==KEY_ESCAPE: _close_confirm()
		return
	if cg_layer:
		if e.keycode in [KEY_ENTER,KEY_SPACE]: advance_cg()
		elif e.keycode==KEY_ESCAPE: finish_cg(cg_fresh)
		return
	if picker:
		if e.keycode==KEY_ESCAPE: choose(selected)
	elif e.keycode in [KEY_ENTER,KEY_SPACE]: launch(false)

func launch(force_new:bool=false):
	if loading or picker or confirm_box or cg_layer: return
	if selected!=db.last_slot() and not db.select(selected):
		caption.text="切换失败"
		return
	var is_empty:bool=not _has_save(selected)
	if force_new or is_empty:
		play_opening_cg(force_new)
		return
	_enter_island(false,false)

func play_opening_cg(is_fresh_reset:bool):
	cg_fresh=is_fresh_reset
	cg_step=0
	cg_lock_ms=Time.get_ticks_msec()+320
	slots.hide()
	slot_chip.hide()
	start.hide()
	new_btn.hide()
	pulse.kill()
	cg_layer=ui.rect(ColorRect.new(),self,0,0,1280,720)
	cg_layer.color=Color("0c1828")
	cg_layer.mouse_filter=Control.MOUSE_FILTER_STOP
	var stage=ui.rect(Control.new(),cg_layer,0,0,1280,720)
	ui.full_width(stage,true)
	stage.clip_contents=true
	stage.mouse_filter=Control.MOUSE_FILTER_STOP
	stage.gui_input.connect(func(e):
		if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed):
			advance_cg()
	)
	cg_tex=ui.rect(TextureRect.new(),stage,0,0,1280,720)
	cg_tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	cg_tex.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cg_tex.texture=preload("res://assets/cg_xiaojian_gate.jpg")
	cg_tex.scale=Vector2(1.42,1.42)
	cg_tex.position=Vector2(-6,-146)
	cg_flash=ui.rect(ColorRect.new(),stage,0,0,1280,720)
	cg_flash.color=Color(1,1,1,0)
	ui.button(cg_layer,"跳过 CG",1124,22,130,42,finish_cg.bind(cg_fresh),"132d48cc",PAPER,15)
	var box=ui.panel(cg_layer,96,536,1088,152,"0f233aee",22,"f6cb6a",2,8)
	cg_speaker_pill=ui.panel(box,26,16,184,34,GOLD,15)
	cg_speaker_lbl=ui.label(cg_speaker_pill,"旁白",0,0,184,34,16,INK,true,1)
	cg_threat_pill=ui.panel(box,222,18,176,30,"ff8f6e",14)
	ui.label(cg_threat_pill,"搭档：剑羽狼 Lv.30",0,0,176,30,14,INK,true,1)
	cg_threat_pill.hide()
	cg_dialogue=ui.label(box,"带着王奇奇离开风铃小镇一路向北，你们终于来到向往已久的星辉王城石门前……",26,56,844,82,20,PAPER,false,0)
	cg_dialogue.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	cg_next_btn=ui.button(box,"继续  ▶",892,88,170,46,advance_cg,GOLD,INK,17)
	cg_tween=cg_tex.create_tween()
	cg_tween.tween_property(cg_tex,"position",Vector2(-36,-122),4.5).set_trans(Tween.TRANS_SINE)

func advance_cg():
	if not cg_layer or loading or Time.get_ticks_msec()<cg_lock_ms: return
	if cg_step==0:
		cg_step=1
		cg_lock_ms=Time.get_ticks_msec()+400
		if cg_tween and cg_tween.is_valid(): cg_tween.kill()
		cg_tween=cg_tex.create_tween().set_parallel(true)
		cg_tween.tween_property(cg_tex,"scale",Vector2.ONE,0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		cg_tween.tween_property(cg_tex,"position",Vector2.ZERO,0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		cg_flash.color.a=0.35
		cg_flash.create_tween().tween_property(cg_flash,"color:a",0.0,0.38)
		cg_speaker_pill.add_theme_stylebox_override("panel",ui.style(TEAL,15))
		cg_speaker_lbl.text="小剑 · 守关少侠"
		cg_speaker_lbl.add_theme_color_override("font_color",Color(PAPER))
		cg_threat_pill.show()
		cg_dialogue.text="「等等——前面王城里可都是硬茬，你就这么带着王奇奇往里冲，用不了两回合就得让人抬回诊所！你先战胜我再进去吧。」"
		cg_next_btn.text="迎战小剑！"
		return
	finish_cg(cg_fresh)

func finish_cg(is_fresh_reset:bool):
	_enter_island(true,is_fresh_reset)

func _enter_island(with_opening_duel:bool, is_fresh_reset:bool):
	if loading: return
	loading=true
	var tree=get_tree()
	if with_opening_duel:
		tree.set_meta("windbell_opening_duel",true)
	if is_fresh_reset:
		tree.set_meta("windbell_fresh_start",true)
	if slots: slots.hide()
	if slot_chip: slot_chip.hide()
	if start: start.hide()
	if new_btn: new_btn.hide()
	if pulse: pulse.kill()
	var fade=ui.rect(ColorRect.new(),self,0,0,1280,720)
	ui.full_width(fade)
	fade.color=Color("fff9ec00")
	fade.mouse_filter=Control.MOUSE_FILTER_STOP
	await fade.create_tween().tween_property(fade,"color:a",.68,.26).finished
	if get_tree().change_scene_to_file(GAME)!=OK:
		fade.queue_free()
		loading=false
		if slots: slots.show()
		if slot_chip: slot_chip.show()
		if start: start.show()
		_refresh_cta()
