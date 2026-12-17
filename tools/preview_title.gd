extends SceneTree
var folder=OS.get_environment("WINDBELL_QA_DIR")
var game
func _initialize(): run.call_deferred()
func snap(tag):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join("title_"+tag+".png"))
	print(tag)
func click(x,y):
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.position=Vector2(x,y)
		event.pressed=down
		event.button_index=MOUSE_BUTTON_LEFT
		root.push_input(event,true)
		await process_frame
func run():
	if folder.is_empty():
		quit(1)
		return
	var temp=folder.path_join("title_%d"%Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(temp)
	node_added.connect(func(node):
		if node.scene_file_path=="res://island.tscn":
			game=node
			node.slots.root=temp
	)
	var title=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	title.db.root=temp
	root.add_child(title)
	current_scene=title
	await create_timer(.4).timeout
	await snap("home")
	await click(88,49)
	await snap("slots")
	assert(title.picker)
	await click(600,380)
	assert(title.selected==2 and title.db.last_slot()==1)
	await click(665,666)
	await create_timer(1.2).timeout
	assert(game and game.slots.active==2 and game.mode=="island")
	await snap("town")
	print("TITLE OK")
	quit()
