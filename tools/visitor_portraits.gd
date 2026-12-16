# Bake transparent UI portraits from the in-game models using Godot's renderer.
extends SceneTree

func _initialize():
	bake.call_deferred()

func bake():
	var stage=SubViewport.new()
	stage.size=Vector2i(224,224)
	stage.transparent_bg=true
	stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	stage.own_world_3d=true
	stage.msaa_3d=Viewport.MSAA_4X
	root.add_child(stage)
	var camera=Camera3D.new()
	stage.add_child(camera)
	camera.position=Vector3(0,.32,3.)
	camera.look_at(Vector3(0,.073,0))
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-28,-32,0)
	light.light_energy=1.22
	stage.add_child(light)
	var art=preload("res://town.gd").new()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/portraits"))
	var portrait_cfg := {
		0: [-0.14, 1.86], 1: [-0.25, 2.16], 2: [0.0, 1.82], 3: [0.0, 2.00],
		4: [0.0, 1.87], 5: [0.0, 2.02], 6: [0.15, 1.78], 7: [0.0, 1.69],
		8: [-0.10, 2.65], 9: [-0.02, 2.10], 10: [-0.62, 2.85], 11: [0.08, 1.95],
		12: [-0.10, 2.15], 13: [-0.08, 2.15], 15: [-0.14, 2.38],
	}
	for i in [0,1,2,3,4,5,6,7,8,9,10,11,12,13,15]:
		var obj=load("res://assets/models/pets/pet_%d.glb"%i).instantiate()
		stage.add_child(obj)
		obj.rotation.y=-.16 if i != 9 else 0.42
		obj.position.y=float(portrait_cfg[i][0])
		camera.size=float(portrait_cfg[i][1])
		for part in obj.find_children("*","MeshInstance3D",true,false):
			part.material_override=art.get_pet_mat()
		await process_frame
		await RenderingServer.frame_post_draw
		var err=stage.get_texture().get_image().save_png("res://assets/portraits/spirit_%d.png"%i)
		if err!=OK:
			quit(1)
			return
		obj.queue_free()
		await process_frame
	quit(0)

