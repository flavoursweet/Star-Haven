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
	for i in 8:
		var obj=load("res://assets/models/pets/pet_%d.glb"%i).instantiate()
		stage.add_child(obj)
		obj.rotation.y=-.16
		obj.position.y=[-.14,-.25,0.,0.,0.,0.,.15,0.][i]
		camera.size=[1.86,2.16,1.82,2.,1.87,2.02,1.78,1.69][i]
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

