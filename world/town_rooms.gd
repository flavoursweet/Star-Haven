extends RefCounted

const PLACE=Vector3(0,384,0)
const MODELS=["","field_lab","herbal_clinic","chime_loft","field_lab"]
var g
var life
var ui
var index=0
var root
var actor
var pal
var hud
var control
var destination
var visiting=false
var stride=0.
var camera_far
var clerk
var glow

func setup(owner):
	life=weakref(owner)
	g=owner.g
	ui=g.ui

func enter(id):
	if g.mode!="island" or id not in [1,2,3,4]: return
	index=id
	g.mode="room"
	g.set_outside_paused(true)
	g.notice=0
	g.clear_intent()
	g.touch_input.reset()
	ui.joystick.reset()
	ui.world.hide()
	root=Node3D.new()
	g.add_child(root)
	root.position=PLACE
	var scene=load("res://assets/models/windbell/"+MODELS[id]+".glb").instantiate()
	root.add_child(scene)
	var mat=g.art.pigment("interior")
	mat.set_shader_parameter("room_windows",true)
	mat.set_shader_parameter("dusk",g.lighting)
	for mesh in scene.find_children("*","MeshInstance3D",true,false): mesh.material_override=mat
	g.art.block(root,Vector3(0,0,-5.4),Vector3(42,30,.35),"152944")
	g.art.block(root,Vector3(0,-.56,0),Vector3(42,.3,25),"152944")
	glow=OmniLight3D.new()
	root.add_child(glow)
	glow.position=Vector3(0,3.1,.2)
	glow.light_color=Color("ffda97")
	glow.omni_range=10.
	glow.light_energy=2.1 if g.night else .76
	if id==4: decorate_counter()
	clerk=g.art.resident_actor(root,[0,0,4,2,5][id])
	clerk.scale=Vector3.ONE*0.87
	clerk.position=Vector3(0,.22,-3.19)
	actor=g.art.ranger(root)
	actor.position=Vector3(0,.12,2.52)
	actor.rotation.y=-.58
	pal=g.art.pet(root,life.get_ref().current_pet())
	pal.position=Vector3(1.26,.12,2.5)
	pal.scale=Vector3.ONE*.83
	pal.rotation.y=-.27
	if g.lit: g.art.crown(pal)
	if id==2:
		var kitten=g.art.pet(root,1)
		kitten.position=Vector3(-5.22,1.04,-.82)
		kitten.scale=Vector3.ONE*.73
	if id==1:
		var sprout=g.art.pet(root,0)
		sprout.position=Vector3(2.97,.07,-2.14)
		sprout.scale=Vector3.ONE*.81
	camera_far=g.camera.far
	g.camera.far=31.
	g.camera.fov=45.
	g.camera.position=PLACE+Vector3(0,6.85,9.52)
	g.camera.look_at(PLACE+Vector3(0,1.12,-.46))
	hud=ui.rect(Control.new(),ui.base,0,0,1280,720)
	var title=ui.panel(hud,26,24,280,82,"122f41ed",22,"ffffff69",2,3)
	ui.label(title,g.art.STOPS[10 if id==4 else id][0],19,4,230,42,23,ui.WHITE,true,0)
	ui.label(title,["","自然观察室","草药工坊","钟楼值守室","彩票柜台"][id]+"  /  "+("夜晚" if g.night else "白天"),20,45,240,26,15,"a8ecdb",true,0)
	ui.button(hud,"回到小镇",1086,26,164,52,leave,ui.NAVY,ui.WHITE)
	control=ui.button(hud,"",0,0,188,43,visit,ui.GOLD,ui.INK,16)
	ui.joystick.reparent(hud,false)
	ui.joystick.visible=ui.touch_ui_active
	destination=null
	visiting=false
	tick(0.)

func decorate_counter():
	for side in [-1,1]:
		var x=side*2.42
		g.art.block(root,Vector3(x,2.15,-3.89),Vector3(1.55,2.32,.16),"a33936")
		for y in [1.08,3.2]:
			g.art.block(root,Vector3(x,y,-3.77),Vector3(1.62,.075,.1),"ffca65")
		g.art.star(root,Vector3(x,2.17,-3.69),.47,"!ffda75")
		for i in 3:
			g.art.orb(root,Vector3(side*(1.2+i*.36),1.34,-1.96),Vector3.ONE*.29,["ffcb4e","ff7855","76dace"][i])
	var sign=Label3D.new()
	sign.font=ui.bold
	sign.text="明 天 就 发 财"
	sign.font_size=74
	sign.pixel_size=.006
	sign.modulate=Color("ffdf85")
	sign.outline_modulate=Color("8a2825")
	sign.outline_size=18
	sign.position=Vector3(0,3.33,-3.3)
	root.add_child(sign)

func visit():
	if g.mode!="room": return
	destination=Vector3(0,.12,-.91)
	visiting=true

func input(e):
	if e is InputEventScreenTouch and DisplayServer.get_name()!="headless" and not ui.touch_ui_active: ui.set_touch_mode(true)
	if ui.joystick.handle_touch_event(e): return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE: leave()
		elif e.keycode in [KEY_E,KEY_SPACE,KEY_F]: visit()
		return
	if not ((e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed)): return
	var ray=g.camera.project_ray_normal(e.position)
	var hit=Plane(Vector3.UP,PLACE.y+.12).intersects_ray(g.camera.position,ray)
	if hit==null: return
	var p=hit-PLACE
	if p.z< -1.15 and absf(p.x)<3.35:
		visit()
		return
	visiting=false
	destination=Vector3(clampf(p.x,-3.66,3.66),.12,clampf(p.z,-1.12,3.24))

func tick(dt):
	var input_dir=g._read_manual_input()
	var walk=Vector3(input_dir.x,0,-input_dir.y)
	if walk.length()>.08:
		destination=null
		visiting=false
	elif destination!=null:
		walk=destination-actor.position
		if walk.length()<.04:
			walk=Vector3.ZERO
			destination=null
			if visiting:
				visiting=false
				actor.rotation.y=PI
				life.get_ref().pages.talk([0,0,4,2,5][index],index)
				return
	var active=walk.length()>.01
	if active:
		var next=actor.position+walk.normalized()*minf(4.7*dt,walk.length() if destination!=null else 1.)
		actor.position=Vector3(clampf(next.x,-3.66,3.66),.12,clampf(next.z,-1.12,3.24))
		actor.rotation.y=lerp_angle(actor.rotation.y,atan2(walk.x,walk.z),1-exp(-18*dt))
		stride+=dt*14.
	g.art.stride(actor,stride,active,g.elapsed)
	clerk.get_child(1).position.y=.022*sin(g.elapsed*2.)
	var d=actor.position-pal.position
	if d.length()>1.34:
		pal.position=pal.position.move_toward(actor.position,minf(dt*6.,d.length()-1.21))
		pal.rotation.y=atan2(d.x,d.z)
	pal.get_child(1).position.y=(.98 if life.get_ref().current_pet() in [2,3,5] else .62)+.119*absf(sin(g.elapsed*3.2))
	var clerk_name:String=["","小莹","药店老板","小翔","彩票店老板"][index]
	var close_enough:bool=actor.position.z<=0.1
	control.text=("交谈 · %s  E" if (close_enough and not ui.touch_ui_active) else "%s")%clerk_name if close_enough else clerk_name
	var head_screen:Vector2=g.camera.unproject_position(clerk.global_position+Vector3.UP*2.05)-ui.base.position
	control.position=Vector2(clampf(head_screen.x-94.0,40.0,1080.0),clampf(head_screen.y-42.0,96.0,560.0))

func leave():
	if not index: return
	index=0
	ui.joystick.reset()
	ui.joystick.reparent(ui.world,false)
	hud.queue_free()
	root.queue_free()
	g.camera.fov=55
	g.camera.far=camera_far
	g.mode="island"
	g.set_outside_paused(false)
	ui.world.show()
	g.touch_input.reset()
	g.update_view(0)
	g.update_tags()
	g.chime(660)

