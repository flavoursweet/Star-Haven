# Godot --headless --path <project> --script res://tools/test_regions.gd
extends SceneTree
var count=0
var errors=0

func _initialize():
	run.call_deferred()

func check(ok,description):
	count+=1
	if not ok:
		print("FAIL ",description)
		errors+=1

func run():
	var g=load("res://island.tscn").instantiate()
	var tmp=OS.get_environment("WINDBELL_QA_DIR")
	if tmp.is_empty(): tmp="user://"
	g.save_path=tmp.path_join("regions-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	await physics_frame
	await physics_frame
	g.set_process(false)
	g.sound_on=false
	g.quality.touch_device=true
	g.quality.apply(root,g.sun,g.env,0)
	g.apply_light()
	g._sync_stream_chunks(true)
	var scale_before=root.scaling_3d_scale
	for i in 6: g.quality.adapt(root,28,.5)
	check(root.scaling_3d_scale<scale_before,"adaptive quality down")
	for i in 18: g.quality.adapt(root,60,.5)
	check(is_equal_approx(root.scaling_3d_scale,scale_before),"adaptive quality recovers")
	g._collect_explore_id("wb25_00")
	for r in g.WorldLayoutData.REGIONS:
		g.teleport_to_region(r.id,true)
		await physics_frame
		g._update_current_region()
		check(g.current_region_id==r.id and g.continent.active_region==r.id,"stay "+r.id+" actual "+g.current_region_id)
		check(g.continent.landmarks_root.get_child_count()==1,"landmarks "+r.id)
		check(g.chunks.active_chunks.size() in range(1,10),"terrain "+r.id)
		check(g.windbell_hub.visible==(r.id=="windbell_plains"),"hub "+r.id)
		check(g.on_sky_realm or g.TerrainH.is_walkable_xz(g.hero.position.x,g.hero.position.z),"spawn "+r.id+" "+str(g.hero.position))
		g.continent.animate(.5)
		g.explore.animate(.5)
	g.teleport_to_region("windbell_plains",true)
	for n in range(1,21):
		g.hero.position=g.WINDBELL_ORIGIN.lerp(Vector3(0,14,145),n*.05)
		g._update_current_region()
	check(g.current_region_id=="stardew_town","walk across border")
	g.teleport_to_region("windbell_plains",true)
	check("wb25_00" in g.explore.collected_ids,"collection retained")
	var chest=g.explore.nodes.wb25_00
	g.explore.update_area(chest.pos)
	check(chest.node!=null and chest.node.find_child("ChestLid",true,false).rotation.x < -1.6,"reloaded open chest")
	for stop in [8,9]:
		g.visit(stop)
		for j in 600:
			g.move_hero(.033)
			g.life.tick(.033)
			if g.route.is_empty(): break
		check(g.life.closest()==stop+5,"reach "+str(stop))
		g.life.interact()
		check(g.leisure.active,"play "+str(stop))
		for j in 255: g.move_hero(.033)
		check(not g.leisure.active and g.buddy.position.distance_to(g.hero.position)<2.,"return "+str(stop))
		g.life.interact()
		g.clear_intent()
		check(not g.leisure.active,"cancel "+str(stop))
	g.life.rooms.enter(1)
	check(g.mode=="room" and not g.continent.world_root.visible,"room")
	g.life.rooms.leave()
	check(g.windbell_hub.visible and g.continent.world_root.visible,"exit room")
	g.start_duel(1)
	check(g.mode=="duel" and not g.continent.world_root.visible,"duel")
	g.return_home()
	check(g.windbell_hub.visible and g.continent.world_root.visible,"exit duel")
	await process_frame
	if FileAccess.file_exists(g.save_path): DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("REGIONS ",count," FAILED ",errors)
	quit(1 if errors else 0)
