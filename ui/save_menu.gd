extends RefCounted
const INK="19394c"
const TEAL="116b63"
const GOLD="ffcf67"
const PAPER="fffbee"
const FADE="dfede6"
var g
var ui
var pages
var db
var callback
var loading=false

func setup(game):
	g=game
	ui=g.ui
	pages=g.life.pages
	db=g.slots
	ui.button(ui.world,"存档  ·  %d"%db.active,164,130,122,44,open,"12324ce8",PAPER,16)

func open():
	if g.mode!="island" or loading: return
	g.clear_intent()
	var note=db.message if db.blocked else ""
	if OS.has_feature("web") and not OS.is_userfs_persistent():
		note="浏览器不支持持久保存，请在离开前导出文件。"
	show_menu(note)

func summary(c):
	var pets=c.get_value("growth","pets")
	var a=pets[c.get_value("growth","team")[0]]
	return "%s   Lv.%d     ·     星灵 %d     ·     金币 %d"%[ui.pet_name(a.kind),a.level,pets.size(),c.get_value("economy","gold")]

func card(p,slot,c,y,backup=false):
	var active=not backup and db.active==slot
	var box=ui.panel(p,30,y,924,118,"e1f3e8" if active else "f4ecdc",18,"5eb397" if active else "e4d9bf",2)
	var label="备份 %d"%slot if backup else ("当前 %d"%slot if active else "存档 %d"%slot)
	ui.label(box,label,10,9,99,99,19,TEAL if active else INK,true)
	if c:
		var pet=c.get_value("growth","pets")[c.get_value("growth","team")[0]]
		ui.portrait(box,pet.kind,107,16,84)
		ui.label(box,summary(c),203,12,438,36,18,INK,true,0)
		ui.label(box,"小镇  ·  "+g.story.OBJECTIVES[c.get_value("story6","stage")],203,46,410,29,15,TEAL,true,0)
		ui.label(box,c.get_value("save","time","旧版进度"),203,76,430,26,14,"557077",false,0)
	return box

func show_menu(note=""):
	if loading: return
	var p=pages.page(984,588)
	ui.label(p,"本地存档",33,13,218,60,28,INK,true,0)
	ui.label(p,"自动保存   /   每档保留最近 3 份备份",211,21,450,46,16,TEAL,true,0)
	for slot in [1,2,3]:
		var file=db.path(slot)
		var c=db.read(file)
		var exists=FileAccess.file_exists(file)
		var current=slot==db.active
		var row=card(p,slot,c,86+(slot-1)*128)
		if not c:
			ui.label(row,"读取异常，请恢复备份或导入" if exists else "空档位   ·   从风铃小镇出发",123,23,450,70,18,INK,true,0)
		if current:
			ui.button(row,"立即保存",646,11,124,45,manual,TEAL,PAPER,16).disabled=db.blocked
		else:
			ui.button(row,"继续游戏" if c else "新建游戏",646,11,124,45,switch_confirm.bind(slot,c),TEAL,PAPER,16).disabled=exists and not c
		ui.button(row,"备份",780,11,124,45,backups.bind(slot),FADE,INK,16)
		ui.button(row,"导出",646,63,124,44,export_slot.bind(slot),FADE,INK,16).disabled=not c
		ui.button(row,"导入",780,63,124,44,import_slot.bind(slot),GOLD,INK,16)
	ui.label(p,note if note else "跨设备游玩时，先导出文件，传到另一台设备后点目标档位的「导入」。",35,472,917,44,17,TEAL,true)
	ui.label(p,"网页存档跟随浏览器和网址。换网址或清理浏览器数据前，请先导出。",33,521,919,36,15,"63777e")

func manual():
	show_menu("进度已保存" if g.save_game() else "保存失败，请检查剩余空间。")

func backups(slot):
	var p=pages.page(984,566)
	ui.label(p,"%d 号档   /   历史备份"%slot,32,16,555,55,24,INK,true,0)
	ui.button(p,"存档列表",686,22,143,44,show_menu,TEAL,PAPER,16)
	for i in [1,2,3]:
		var c=db.read(db.path(slot)+".bak%d"%i)
		var row=card(p,i,c,85+128*(i-1),true)
		if c:
			ui.button(row,"恢复此版本",700,33,194,53,confirm_write.bind(slot,c,true),GOLD,INK,17)
		else: ui.label(row,"暂无可用备份",130,25,470,68,17,"647679",false,0)
	ui.label(p,"上方为最近备份。恢复前会保留目前的有效进度。",36,481,900,54,16,TEAL,true)

func confirm(title,detail,btn,action):
	var p=pages.page(760,354)
	ui.label(p,title,37,16,570,54,24,INK,true,0)
	pages.paragraph(p,detail,40,86,676,136,18)
	ui.button(p,"取消",40,256,208,56,show_menu,FADE,INK,18)
	ui.button(p,btn,275,256,440,56,action,GOLD,INK,18)

func switch_confirm(slot,c):
	var desc=summary(c) if c else "在空档位开启新旅程，初始伙伴为 1 级王奇奇。"
	confirm("切换至 %d 号档"%slot,desc+"\n"+("异常档案将保持原状。" if db.blocked else "切换前将保存当前进度。")+"进入后从小镇出发。","确认切换",switch_slot.bind(slot))

func switch_slot(slot):
	if loading or slot==db.active: return
	if FileAccess.file_exists(db.path(slot)) and not db.read(db.path(slot)):
		show_menu("目标存档异常，请先恢复。")
		return
	if not db.blocked and not g.save_game():
		show_menu("当前进度保存失败，已取消切换。")
		return
	if not db.select(slot):
		show_menu("无法记录选择，请检查存储空间。")
		return
	reload_game()

func reload_game():
	loading=true
	if g.get_tree().reload_current_scene()!=OK:
		loading=false
		db.blocked=true
		show_menu("请重新启动游戏载入存档。")

func confirm_write(slot,c,backup=false):
	var label="恢复" if backup else "导入"
	var old=db.read(db.path(slot))
	var desc=summary(c)+"\n小镇  ·  "+g.story.OBJECTIVES[c.get_value("story6","stage")]
	if old: desc+="\n将覆盖并备份原进度："+summary(old)
	elif FileAccess.file_exists(db.path(slot)): desc+="\n原文件异常，将保留原文件副本。"
	else: desc+="\n写入空档位，其他存档保持原样。"
	confirm("%s至 %d 号档"%[label,slot],desc,"确认"+label+("并重新载入" if slot==db.active else ""),write_slot.bind(slot,c))

func write_slot(slot,c):
	if loading: return
	if not db.write(slot,c):
		show_menu("写入失败，请检查存储空间。")
		return
	if slot==db.active: reload_game()
	else: show_menu("已写入 %d 号档，点「继续游戏」即可切换。"%slot)

func desktop_picker(slot,save,text=""):
	var dialog=FileDialog.new()
	g.add_child(dialog)
	dialog.access=FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode=FileDialog.FILE_MODE_SAVE_FILE if save else FileDialog.FILE_MODE_OPEN_FILE
	dialog.title="导出星灵存档" if save else "选择星灵存档"
	dialog.filters=PackedStringArray(["*.json ; Windbell"])
	dialog.use_native_dialog=true
	dialog.current_dir=OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if save:
		dialog.current_file=filename(slot)
		dialog.file_selected.connect(func(file):
			show_menu("存档文件已导出。" if db.atomic(file,text) else "导出失败，请换个文件夹。")
			dialog.queue_free())
	else:
		dialog.file_selected.connect(func(file):
			var f=FileAccess.open(file,FileAccess.READ)
			var raw=f.get_as_text() if f and f.get_length()<=db.LIMIT else ""
			import_text(raw,slot)
			dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered_ratio(.82)

func filename(slot):
	return "Windbell-%d-%s.json"%[slot,Time.get_datetime_string_from_system().replace(":","")]

func export_slot(slot):
	var c=db.read(db.path(slot))
	if not c:
		show_menu("无可用进度。")
		return
	var text=db.encode(c)
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(text.to_utf8_buffer(),filename(slot),"application/json")
		show_menu("已请求下载，请到浏览器的下载列表查看。")
	else: desktop_picker(slot,true,text)

func import_slot(slot):
	if not OS.has_feature("web"):
		desktop_picker(slot,false)
		return
	callback=JavaScriptBridge.create_callback(web_file.bind(slot))
	var win=JavaScriptBridge.get_interface("window")
	win.windbellRead=callback
	JavaScriptBridge.eval("""
	(()=>{
		const file=document.createElement('input');
		file.type='file'; file.accept='.json,application/json';
		file.onchange=async()=>{
			const f=file.files[0]; if(!f)return;
			let data='';
			try { if(f.size<=4194304)data=await f.text(); }catch(e){}
			window.windbellRead(data);
		};
		file.click();
	})()
	""",true)

func web_file(args,slot):
	if is_instance_valid(g) and args.size()==1:
		import_text(str(args[0]),slot)

func import_text(text,slot):
	if loading or g.mode!="town_page": return
	var c=db.decode(text)
	if c==null:
		show_menu("文件损坏、过大或版本不兼容，原进度未改动。")
		return
	confirm_write(slot,c)
