extends SceneTree
const DB=preload("res://core/save_slots.gd")
var dir=""
var g
var count=0
var failures=0
func _initialize(): run.call_deferred()
func check(ok,what):
	count+=1
	if not ok:
		print("FAIL ",what)
		failures+=1
func start():
	if is_instance_valid(g):
		g.queue_free()
		await process_frame
	g=load("res://island.tscn").instantiate()
	g.slots.root=dir
	root.add_child(g)
	g.sound_on=false
	for i in 4: await process_frame
func snap(tag):
	if DisplayServer.get_name()=="headless": return
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.get_base_dir().path_join("save_"+tag+".png"))
func run():
	var folder=OS.get_environment("WINDBELL_QA_DIR")
	if folder.is_empty(): folder="user://"
	dir=folder.path_join("saveqa-"+str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(dir)
	var db=DB.new()
	db.root=dir
	var original="user://friends.cfg"
	if FileAccess.file_exists(original):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(original),db.path(1))
		check(db.read(db.path(1))!=null,"existing player data")
	await start()
	db=g.slots
	check(not db.blocked and db.active==1,"first launch")
	var j=g.life.journal
	var before=j.gold
	check(g.save_game(),"save")
	check(db.read(db.path(1))!=null,"reload")
	for n in range(1,6):
		j.gold=before+n
		check(g.save_game(),"write "+str(n))
	check(g.save_game(),"repeat")
	for i in range(1,4):
		var old=db.read(db.path(1)+".bak%d"%i)
		check(old!=null and old.get_value("economy","gold")==before+5-i,"backup "+str(i))
	var c=db.read(db.path(1))
	if not c:
		quit(1)
		return
	var txt=db.encode(c)
	var imported=db.decode(txt)
	check(imported!=null,"decode")
	if not imported:
		quit(1)
		return
	check(db.digest_of(db.fields(c))==db.digest_of(db.fields(imported)),"cross device")
	check(db.decode(txt.replace("gold","fake"))==null,"checksum")
	check(db.decode("[]")==null,"format")
	var bad=JSON.parse_string(txt)
	var payload=JSON.parse_string(bad.data)
	payload.growth.team=[888]
	bad.data=JSON.stringify(payload)
	bad.sha256=bad.data.sha256_text()
	check(db.decode(JSON.stringify(bad))==null,"bad team")
	check(db.select(2),"selection")
	await start()
	check(g.slots.active==2 and g.growth.team.size()==1 and g.life.journal.gold==0,"empty slot")
	g.saves.open()
	g.saves.import_text(txt,3)
	check(not FileAccess.file_exists(db.path(3)),"confirm first")
	await snap("confirm")
	g.saves.write_slot(3,imported)
	check(db.read(db.path(3)).get_value("economy","gold")==before+5,"import")
	await snap("slots")
	g.saves.backups(1)
	await snap("backups")
	db.select(3)
	await start()
	check(g.life.journal.gold==before+5 and g.slots.active==3,"reopen")
	g.life.journal.gold=777
	check(g.save_game(),"independent")
	check(db.read(db.path(1)).get_value("economy","gold")==before+5,"original intact")
	check(db.write(3,db.read(db.path(3)+".bak1")),"rollback")
	check(db.read(db.path(3)+".bak1").get_value("economy","gold")==777,"undo rollback")
	db.select(1)
	db.atomic(db.path(1),"[broken]\n")
	await start()
	check(g.life.journal.gold==before+4 and not g.slots.blocked,"automatic recovery")
	db.select(2)
	db.atomic(db.path(2),"[broken]\n")
	await start()
	check(g.slots.blocked and not g.save_game(),"corrupt with no backup")
	print("SAVE ",count," FAILED ",failures)
	if DisplayServer.get_name()=="headless": g.queue_free()
	await process_frame
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
	quit(1 if failures else 0)
