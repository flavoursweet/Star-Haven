extends SceneTree
var g
var dir=OS.get_environment("WINDBELL_QA_DIR")
var checks=0
var errors=0
func _initialize(): run.call_deferred()
func check(ok,label):
	checks+=1
	if not ok:
		print("FAIL ",label)
		errors+=1
func button(text):
	for b in g.ui.overlay.get_child(-1).find_children("*","Button",true,false):
		if b.text==text: return b
	return null
func snap(tag):
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir.path_join("lab_"+tag+".png"))
func run():
	if dir.is_empty(): quit(2); return
	g=load("res://island.tscn").instantiate()
	g.slots.root=dir.path_join("lab_%d"%Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(g.slots.root)
	root.add_child(g)
	await process_frame
	g.sound_on=false
	var j=g.life.journal
	var t=g.training
	var pet=g.growth.add(2,5,1)
	j.gold=179
	g.life.pages.talk(0)
	button("研究所服务").pressed.emit()
	check(button("提升品质")!=null,"lab entry")
	button("提升品质").pressed.emit()
	check(t.section=="lab" and t.selected==pet.uid,"pending skills do not block")
	button("升至金色 · 180 金币").pressed.emit()
	check(button("确认提升 · 180 金币").disabled,"funds")
	button("取消").pressed.emit()
	check(j.gold==179 and pet.q==1,"cancel")
	j.gold=300
	t.confirm_quality()
	await snap("confirm")
	button("确认提升 · 180 金币").pressed.emit()
	check(pet.q==2 and j.gold==120 and button("已达金色品质").disabled,"success")
	await snap("success")
	var cfg=ConfigFile.new()
	check(cfg.load(g.save_path)==OK and cfg.get_value("growth","pets")[pet.uid].q==2 and cfg.get_value("economy","gold")==120,"persist")
	print("LAB ",checks," FAILED ",errors)
	quit(1 if errors else 0)
