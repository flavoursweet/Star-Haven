extends "res://festival.gd"

# All local coordinates use the town foundation as their origin. Buildings face +Z.
const STOPS=[
	["金铃广场",Vector3(0,0,2.3),"听，喷泉的水声里藏着钟声。"],
	["星灵研究所",Vector3(-7.8,0,-1.4),"研究员的笔记 · 不同伙伴的绝招各有特长，打开右上角星灵仓库里的图鉴就能试用。"],
	["爪印诊所",Vector3(7.7,0,-1.6),"花 5 金币让所有星灵回满生命，包括仓库里的星灵。"],
	["晨光钟楼",Vector3(-3,0,-10.3),"钟声响起时，到钟楼背面找找守钟人的秘密。"],
	["果香集市",Vector3(5.1,0,6),"摊主悄悄说 · 向东绕到红棚后面，去看看货箱。"],
	["花房小径",Vector3(-14.5,0,-.7),"花匠日记 · 樱花瓣飘过西巷，在水边停了下来。"],
	["风车坡",Vector3(-19,0,-16),"三枚风铃集齐后，点亮星星路牌，就能看到夜晚的灯火。"],
	["南门",Vector3(0,0,22),"从门下直走就是镇外草地，回头看能望见钟楼。"],
	["追球草坪",Vector3(14,0,8),"点右下角抛球，和身边的伙伴一起玩。"],
	["花影小园",Vector3(-9,0,10.7),"在长椅旁歇一会，看看花间飞来的客人。"],
	["明天就发财 · 彩票店",Vector3(21.8,0,12.6),"进门找彩票店老板。"]
]
const LOCALS=[
	[1,-4.7,6.6,"桃桃兔把一片花瓣送给了你。"],
	[14,3.2,1.8,"豆芽团正跟着水花摇摆。"],
	[3,4.07,9.61,"铃羽雀啄了啄铺路石，又唱起歌来。"],
	[14,-14.3,.44,"温室里的豆芽团在晒太阳。"],
	[2,-16,13,"泡泡鲸吹出了一串水泡。"],
	[1,15,16,"桃桃兔正在等水果摊收摊。"],
	[3,-4.5,-18,"守钟的小家伙对着背街叫了两声。"]
]
var residents=[]
var jets=[]
var fountain:Node3D
var bounds=[]
var props={}
var models={}
var mesh_variants=[]
var actor_lods=[]
var jets_batch:MultiMesh
var lod_clock=0.
var gate_flags:Node3D
var small_details=[]
var rival_trainer:Node3D
var rival_wolf:Node3D

func register_pet_lod(actor):
	var body=actor.get_child(1)
	var rig=body.get_node_or_null("PetModel")
	if not rig: return
	var key="pet_%d_far"%actor.get_meta("pet_kind")
	if not models.has(key): models[key]=load("res://assets/models/pets/"+key+".glb")
	var distant=models[key].instantiate()
	body.add_child(distant)
	for part in distant.find_children("*","MeshInstance3D",true,false):
		part.material_override=get_pet_mat()
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	distant.hide()
	actor_lods.append([actor,rig,distant])

func update_actor_detail(pos,dt):
	lod_clock-=dt
	if dt>0 and lod_clock>0: return
	lod_clock=.17
	for pair in actor_lods:
		var reach=[6.,11.,20.][stage]+(1. if pair[1].visible else 0.)
		var near_pet=pair[0].global_position.distance_squared_to(pos)<reach*reach
		pair[1].visible=near_pet
		pair[2].visible=not near_pet
		pair[0].get_child(0).visible=near_pet or stage>0

var simple_meshes={}
const LIGHT_MODELS=["institute","clinic","market","market_tea","lantern","clock","gate","roses","pond_shore","fountain","bench","mill","crest_0","crest_1","crest_2"]

func mobile_pair(mesh,id):
	if id not in LIGHT_MODELS: return
	if not simple_meshes.has(id):
		var scene=load("res://assets/models/windbell/"+id+"_lite.glb").instantiate()
		simple_meshes[id]=scene.find_children("*","MeshInstance3D",true,false)[0].mesh
		scene.free()
	mesh_variants.append([mesh,mesh.mesh,simple_meshes[id]])
	if id in ["bench","lantern","roses"] or id.begins_with("crest_"): small_details.append(mesh)

func scenery(id,x,z):
	var node=load("res://assets/models/windbell/"+id+".glb").instantiate()
	street.add_child(node)
	node.position=Vector3(x,0,z)
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=pigment(id)
		mesh.visibility_range_end=50.
	return node

var mill_model:Node3D
var hub:Node3D
var street:Node3D
var creatures:Node3D

func obstacle(node,x,z,w,d,h,yaw=0.0,stop=-1):
	var body=StaticBody3D.new()
	hub.add_child(body)
	body.position=Vector3(x,h*.5,z)
	body.rotation.y=yaw
	body.collision_layer=4
	body.collision_mask=0
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(w,h,d)
	body.add_child(shape)
	bounds.append([Vector2(x,z),Vector2(w,d)*.5,yaw,body,node])
	if node and (h>1.4 or stop==0): props[body]=node
	if stop>=0: body.set_meta("stop",stop)
	return body

func put(id,x,z,yaw=0.,s=1.,stop=-1):
	if not models.has(id): models[id]=load("res://assets/models/windbell/"+id+".glb")
	var node=models[id].instantiate()
	street.add_child(node)
	node.position=Vector3(x,0,z)
	node.rotation.y=yaw
	node.scale=Vector3.ONE*s
	for mesh in node.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=pigment(id)
		mobile_pair(mesh,id)
		mesh.visibility_range_end=155 if id not in ["clock","gate"] else 330
	distant_shell(node,id)
	var dim=Vector3(6.6,6.2,5.94)
	match id:
		"institute": dim=Vector3(7.7,7,6)
		"dome": dim=Vector3(4.2,4.5,4.2)
		"clock": dim=Vector3(3.95,12,3.95)
		"fountain": dim=Vector3(4.68,1.19,4.68)
		"market","market_tea": dim=Vector3(3.66,2.92,2.44)
		"roses": dim=Vector3(2.19,.76,.67)
		"lantern": dim=Vector3(.35,3.4,.35)
		"bench": dim=Vector3(2,1,.64)
		"tree","cherry": dim=Vector3(.8,4,.8)
		"gate":
			for k in [-4,4]: obstacle(node,x+k,z,1.26,1.85,6,0,stop)
			var arch=obstacle(node,x,z,7.,1.54,3.,0,stop)
			arch.position.y=5.5
			arch.collision_layer=8
			bounds.pop_back()
			return node
	obstacle(node,x,z,dim.x*s,dim.z*s,dim.y*s,yaw,stop)
	if id in ["tree","cherry","fountain"]:
		var shade=obstacle(node,x,z,4.51*s if id!="fountain" else 2.9,3.8*s if id!="fountain" else 1.77,3.38*s)
		shade.position.y+=2.23*s if id!="fountain" else 1.2
		shade.collision_layer=8
		bounds.pop_back()
	return node

func park(parent,_open_world=false):
	hub=parent
	street=joint(parent)
	creatures=joint(parent)
	rng.seed=454
	blades=joint(parent)
	glow_paint=paint("ffdb79")
	glow_paint.emission_enabled=true
	glow_paint.emission=Color("ffb357")
	var plaza=PlaneMesh.new()
	plaza.size=Vector2(84,84)
	var ground=part(street,plaza,Vector3.ZERO,Vector3.ONE,"ffffff")
	ground.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shader_on(ground,preload("res://shaders/lanes.gdshader"))
	lanes=ground.material_override
	put("institute",-10,-5.7,.45,1.09,1)
	put("dome",-15.26,-3.35,0,1.,5)
	put("clinic",10,-5.35,-.51,1.06,2)
	put("clock",-3.6,-14,.12,1.,3)
	put("gate",0,25,0,1.,7)
	for i in 3:
		var board=load("res://assets/models/windbell/crest_%d.glb"%i).instantiate()
		street.add_child(board)
		board.position=[Vector3(-9.74,0,-1.54),Vector3(9.62,0,-1.48),Vector3(-1.82,0,-11.93)][i]
		board.rotation.y=[.48,-.51,.12][i]
		for mesh in board.find_children("*","MeshInstance3D",true,false):
			mesh.material_override=pigment("crest")
			mobile_pair(mesh,"crest_%d"%i)
			mesh.visibility_range_end=42.
		obstacle(board,board.position.x,board.position.z,.54,.48,2.39,0.,i+1)
	put("market_tea",7.5,6,-1.19,1.,4)
	put("market",9.2,2.15,-1.23,.93,4)
	fountain=put("fountain",0,-2,0,1.,0)
	waterworks()
	# Eight street silhouettes keep a readable edge without boxing in the plaza.
	for row in [
		["herb",-26,-6,1.48],["cider",-27,15,1.72],["ink",-13,24,2.78],
		["herb",15,24,-2.85],["cider",26,12,-1.43],["ink",25,-8,-1.24],
		["ink",3,-25,.13],["herb",-14,-24,.32]]:
		put(row[0],row[1],row[2],row[3],.94,10 if row[1]==26 else -1)
	var hoops=scenery("agility",14,5.)
	obstacle(hoops,14,5.,5.6,.32,1.73,0.,8)
	scenery("petal_garden",-9,11)
	put("bench",-9,9.12,0.,1.,9)
	put("bench",18.7,9.,-1.55)
	mobile_pair(mill_model.find_children("*","MeshInstance3D",true,false)[0],"mill")
	obstacle(mill_model,-23,-20,5.4,5.4,10,0.,6)
	if mill_model:
		var sweep=obstacle(mill_model,-21.5,-18,10.5,.8,10,.65)
		sweep.collision_layer=8
		sweep.position.y+=2.2
		bounds.pop_back()
	for s in [-1,1]:
		for i in [0,1,2,3]:
			var a=s*(.59+i*.77)
			if i==0 or i==2: put("roses",sin(a)*3.19,-2+cos(a)*3.19,a,.78)
			elif i==1: put("bench",sin(a)*3.19,-2+cos(a)*3.19,a,.81)
		for z in [21,28]:
			put("roses",s*4.62,z,-s*1.57)
		for z in [3.4,19.]:
			var x=s*(5.96 if z==3.4 or z<0 else 4.62)
			var lamp_node=put("lantern",x,z,atan2(-x,-z)+.23*s,.94)
			var light=OmniLight3D.new()
			lamp_node.add_child(light)
			light.position=Vector3(0,2.55,-.971)
			light.light_color=Color("ffb159")
			light.omni_range=6.5
			lanterns.append(light)
		for x in [11,23]:
			put("roses",x*s,19.13,PI)
	for row in [[-5.49,5.92,1.3],[-12,.17,.42],[11,13,0]]:
		put("roses",row[0],row[1],row[2],1.06)
	put("bench",-5.45,7.71,1.45)
	put("bench",5.47,-7.51,-.55)
	for row in [[-13.78,5.03],[-22.71,13.48],[21,-4],[-20,-11],[21.4,17.1]]:
		put("cherry" if row[0]<-12 else "tree",row[0],row[1],rng.randf()*PI,.89)
	for i in 15:
		var a=i*2.4
		var r=rng.randf_range(35,41)
		if absf(sin(a))>.27: put("tree",sin(a)*r,cos(a)*r,a,rng.randf_range(.94,1.29))
	gate_flags=joint(street)
	for j in [-1,1]:
		ribbon(gate_flags,Vector3(4.6*j,2.72,19),Vector3(4*j,4.57,25),6)
	var pond=joint(street,Vector3(-18,0,10))
	drum(pond,Y*.06,3.65,3.65,.16,"dcc497",48)
	drum(pond,Y*.17,3.48,3.43,.06,"49bceb",48).material_override=water_mat
	if not models.has("pond_shore"): models["pond_shore"]=load("res://assets/models/windbell/pond_shore.glb")
	var shore_node=models["pond_shore"].instantiate()
	pond.add_child(shore_node)
	for mesh in shore_node.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=pigment("pond_shore")
		mobile_pair(mesh,"pond_shore")
		mesh.visibility_range_end=155
	# Warm waterside bell lantern tucked cleanly inside the pond rim footprint (no obstacle footprint change)
	if not models.has("lantern"): models["lantern"]=load("res://assets/models/windbell/lantern.glb")
	var pond_lamp=models["lantern"].instantiate()
	pond.add_child(pond_lamp)
	pond_lamp.position=Vector3(2.85,0.0,2.25)
	pond_lamp.rotation.y=-2.25
	pond_lamp.scale=Vector3.ONE*.82
	for mesh in pond_lamp.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=pigment("lantern")
		mobile_pair(mesh,"lantern")
		mesh.visibility_range_end=155
	var pond_light=OmniLight3D.new()
	pond_lamp.add_child(pond_light)
	pond_light.position=Vector3(0,2.55,-.971)
	pond_light.light_color=Color("ffb159")
	pond_light.omni_range=6.4
	lanterns.append(pond_light)
	obstacle(null,-18,10,7.52,7.52,.32)
	for entry in LOCALS:
		var pal=pet(creatures,entry[0])
		pal.scale=Vector3.ONE*.66
		pal.position=Vector3(entry[1],0,entry[2])
		residents.append(pal)
	var npc_pts=[[-6.53,1.57,1.47],[5.52,7.37,-1.2],[3.25,-8.6,-.7],[-9.34,16,2.3]]
	var npc_kinds=[0,2,3,1]
	for idx in npc_pts.size():
		var entry=npc_pts[idx]
		var nk:int=npc_kinds[idx]
		var villager=npc_char(creatures,nk)
		villagers.append(villager)
		villager.position=Vector3(entry[0],0,entry[1])
		villager.rotation.y=entry[2]
		villager.scale=Vector3.ONE*0.87
	rival_trainer=npc_char(creatures,4)
	rival_trainer.position=Vector3(6.4,0.0,12.2)
	rival_trainer.rotation.y=-2.35
	rival_trainer.scale=Vector3.ONE*0.87
	rival_wolf=pet(creatures,15)
	rival_wolf.position=Vector3(7.75,0.0,11.65)
	rival_wolf.rotation.y=-2.45
	rival_wolf.scale=Vector3.ONE*0.95
	register_pet_lod(rival_wolf)
	setup_bells(parent)
	for bell in bells:
		_merge_costume(bell.get_child(0),"festival_bell",0)
	_merge_costume(npc,"lantern_post",0)
	contact_shade()
	gardens()

func animate(time,dt):
	super.animate(time,dt)
	if not street.visible: return
	for i in residents.size():
		var pal=residents[i]
		if walks.is_empty() or walks[i].path.is_empty(): pal.rotation.y=sin(.7*time+i)*.84
		pal.get_child(1).position.y=.63+.25*maxf(0.,sin(time*2.12+i))
	if rival_trainer and rival_trainer.is_visible_in_tree():
		rival_trainer.get_child(1).rotation.x=0.032*sin(time*1.92)
	for i in jets_batch.visible_instance_count:
		var f=fmod(jets[i][1]+time*1.63,1.)
		var pos=jets[i][0]*(1.89+.27*f)+Y*(.87+.791*f*(1.-f))
		jets_batch.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*(1.-f)*.076),pos))
	gust_time+=dt
	if gust_time<.032: return
	gust_time=0.
	for i in wisps.multimesh.visible_instance_count:
		var a=time*1.23+i*4.678
		var p=Vector3(sin(i*3.78)*13.8+2.21*sin(a*.72),fposmod(i*.674-time*.591,6.43),cos(i*3.1)*17.+3.24+1.31*cos(a))
		var basis=Basis.from_euler(Vector3(a,.61*a,a*.86))*Basis.from_scale(Vector3(.123,.026,.09))
		if dusk_mix>.01:
			var flutter=.074+.041*sin(a*2.3)
			var glow=Vector3(p.x+sin(a),1.68+sin(a*.94)+.46*cos(a*2.33),p.z)
			p=p.lerp(glow,dusk_mix)
			basis=Basis.from_euler(Vector3(a,.61*a,a*.86))*Basis.from_scale(Vector3(.123,.026,.09).lerp(Vector3.ONE*flutter,dusk_mix))
		wisps.multimesh.set_instance_transform(i,Transform3D(basis,p))

var pond_event:Node3D
var event_timer=0.
var next_event=0.
var event_style=0
var event_rng=RandomNumberGenerator.new()

func pond_visit(local,dt,night):
	next_event-=dt
	if not pond_event:
		pond_event=joint(street,Vector3(-18,0,10))
		event_rng.randomize()
	if event_timer<=0 and next_event<=0 and local.distance_to(pond_event.position)<8.5:
		event_timer=13.
		next_event=event_rng.randf_range(29.,51.)
		event_style=2 if night else event_rng.randi_range(0,1)
		for i in (18 if stage>0 else 7):
			var sprite=joint(pond_event)
			if event_style==0:
				for s in [-1,1]:
					var wing=joint(sprite)
					orb(wing,Vector3(s*.11,0,0),Vector3(.13,.027,.092),["ffbc38","fff5df","ff80ad"][i%3],9)
					orb(wing,Vector3(s*.083,0,.11),Vector3(.081,.018,.069),"fffbd4",8)
			elif event_style==1:
				orb(sprite,Vector3.ZERO,Vector3.ONE*.145,"84fbff88",10)
				orb(sprite,Vector3(.065,.069,.085),Vector3.ONE*.035,"!ffffff",8)
			else:
				star(sprite,Vector3.ZERO,.12,"!fff27a")
		return ["一阵暖风吹过，花丛里的蝴蝶飞向了睡莲。","水面冒出彩色泡泡，泡泡鲸在水下吗？","萤火虫点亮了池塘，像是落进水里的星星。"][event_style]
	if event_timer>0:
		event_timer=maxf(0.,event_timer-dt)
		for i in pond_event.get_child_count():
			var item=pond_event.get_child(i)
			var t=event_timer+i*1.472
			var h=fposmod(t,3.)
			var r=1.9+sin(t*.69)*1.24
			item.position=Vector3(r*cos(t*.85),.37+(h if event_style==1 else 1.1+sin(t*1.26)),r*sin(t*.85))
			item.scale=Vector3.ONE*minf(1.,minf(13.-event_timer,event_timer))*(sin(h*PI/3.) if event_style==1 else 1.)
			if event_style==0:
				item.get_child(0).rotation.z=sin(t*19.)
				item.get_child(1).rotation.z=-sin(t*19.)
			if event_timer<=0: item.queue_free()
	return ""

func outfit(person,index):
	var palette=[["884670","ed9380"],["285d73","426b92"],["927048","64a975"],["684772","c67a6e"],["bb6336","e69a34"]][index]
	for mesh in person.find_children("*","MeshInstance3D",true,false):
		if mesh.material_override==paint("ffcb5d"): mesh.material_override=paint(palette[1])
		elif mesh.material_override==paint("14878a") or mesh.material_override==paint("13848a"): mesh.material_override=paint(palette[0])


var paint_sets={}
var lanes:ShaderMaterial
var flow_mat=ShaderMaterial.new()
var water_mat=ShaderMaterial.new()
var trimmings=[]
var villagers=[]
var walks=[]
var wisps:MultiMeshInstance3D
var walk_index=0
var stage=1
var gust_time=0.
var dusk_mix=0.

func pigment(kind):
	if not paint_sets.has(kind):
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://shaders/painted.gdshader")
		mat.set_shader_parameter("breeze",{"tree":.079,"cherry":.089,"clover":.171,"hedge":.032,"roses":.018,"pond_shore":.016}.get(kind,0.))
		mat.set_shader_parameter("tint",{"ink":1.,"herb":.43}.get(kind,0.))
		mat.set_shader_parameter("houses",kind in ["institute","clinic","herb","cider","ink"])
		mat.set_shader_parameter("lamp",kind=="lantern")
		paint_sets[kind]=mat
	return paint_sets[kind]

func detail_level(level,light):
	if stage!=level or (lod_pairs.size()>0 and lod_pairs[0][1].visibility_range_begin==0.):
		gate_flags.visible=level>0
		for mesh in small_details: mesh.visibility_range_end=[27.,42.,65.][level]
		for pair in mesh_variants:
			pair[0].mesh=pair[2] if level<2 else pair[1]
		var distance=[8.,18.,41.][level]
		for pair in lod_pairs:
			var swap=distance+pair[2]
			pair[0].visibility_range_end=swap
			pair[1].visibility_range_begin=swap
			pair[0].visibility_range_end_margin=.0
			pair[1].visibility_range_begin_margin=.0
	stage=level
	lod_clock=0.
	jets_batch.visible_instance_count=[16,24,32][level]
	dusk_mix=light
	lanes.set_shader_parameter("dusk",light)
	wisps.material_override.emission_energy_multiplier=light*2.35
	lanes.set_shader_parameter("detail",float(level>0))
	for mat in paint_sets.values():
		mat.set_shader_parameter("detail",float(level>0))
		mat.set_shader_parameter("dusk",light)
	for mat in [flow_mat,water_mat]: mat.set_shader_parameter("dusk",light)
	if pet_toon_mat: pet_toon_mat.set_shader_parameter("dusk",light)
	if wisps: wisps.multimesh.visible_instance_count=[20,52,100][level]
	for batch in trimmings:
		batch.visibility_range_end=[25.,40.,58.][level]

func contact_shade():
	# Bake a soft contact field once. The road samples this even without shadow maps.
	var n=384
	var im=Image.create(n,n,false,Image.FORMAT_R8)
	im.fill(Color.WHITE)
	for b in bounds:
		var half=b[1]
		var origin=Vector2i((b[0]/84.+Vector2(.5,.5))*n)
		var r=ceili((half.length()+1.53)*n/84.)
		for x in range(maxi(0,origin.x-r),mini(n,origin.x+r+1)):
			for y in range(maxi(0,origin.y-r),mini(n,origin.y+r+1)):
				var p=(Vector2(x+.5,y+.5)/n-Vector2(.5,.5))*84.-b[0]
				var d=(p.rotated(b[2]).abs()-half).max(Vector2.ZERO).length()
				if b[0]==Vector2(0,-2): d=maxf(0.,p.length()-2.49)
				var ao=1.-.87*exp(-d*2.16)
				if d<1.52 and ao<im.get_pixel(x,y).r: im.set_pixel(x,y,Color(ao,0,0))
	lanes.set_shader_parameter("shade",ImageTexture.create_from_image(im))

func batch_prop(kind,poses):
	if kind in ["hedge","clover"]: kind+="_lite"
	if not models.has(kind): models[kind]=load("res://assets/models/windbell/"+kind+".glb")
	var template=models[kind].instantiate()
	var mesh=template.find_children("*","MeshInstance3D",true,false)[0].mesh
	template.free()
	var mult=MultiMesh.new()
	mult.transform_format=MultiMesh.TRANSFORM_3D
	mult.mesh=mesh
	mult.instance_count=poses.size()
	for i in poses.size():
		var a=poses[i]
		mult.set_instance_transform(i,Transform3D(Basis(Y,a[2]).scaled(Vector3.ONE*a[3]),Vector3(a[0],0,a[1])))
	var batch=MultiMeshInstance3D.new()
	batch.multimesh=mult
	batch.material_override=pigment(kind)
	street.add_child(batch)
	if kind=="clover_lite": batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trimmings.append(batch)

func gardens():
	# Keep decorative planters close to existing building and hedge footprints.
	var grass={}
	var trim=[]
	var rails=[]
	var seeds=RandomNumberGenerator.new()
	seeds.seed=2503
	for i in 490:
		var p=Vector2(seeds.randf_range(-39.,39.),seeds.randf_range(-39.,39.))
		if p.length()>40. or (p-Vector2(0,-2)).length()<9.3 or (p-Vector2(-18,10)).length()<4.35: continue
		if absf(p.x)<5.2 or absf(p.x+19)<2.41 or absf(p.x-17)<2.29: continue
		if absf(p.y-2)<3.13 or absf(p.y-16)<2.55 or absf(p.y+18)<2.49: continue
		var key=Vector2i((p/13.).floor())
		if not grass.has(key): grass[key]=[]
		grass[key].append([p.x,p.y,seeds.randf()*6.28,seeds.randf_range(.59,1.32)])
	for key in grass: batch_prop("clover",grass[key])
	for s in [-1,1]:
		for z in [13.33,21.47,27.84]:
			trim.append([s*5.09,z,-s*PI*.5,1.09])
		for x in [11.43,16.85,22.33]:
			trim.append([s*x,19.51,PI,.886])
		for z in [4.98,12.94]:
			trim.append([s*20.96,z,-s*1.571,.94])
		for x in [7,10,19,22]:
			if x==7 and s==1: continue # Keep the south gate keepsake chest accessible.
			rails.append([s*x,26.26,0,1.04])
			trim.append([s*x,26.88,0,.95])
		for x in [7.5,10.26,13.01,15.77]:
			rails.append([s*x,-20.68,0,.965])
		for z in [-5.9,6.,8.8]:
			rails.append([s*28.86,z,1.57,.97])
	for row in [[-5.88,5.6,1.43,.96],[-5.93,9.6,1.57,.91],[5.95,4.37,-1.35,.89],[-12.48,.16,.31,.87],[-14.,12.25,1.69,.85],[-14.3,8.32,1.61,.87],[11.7,13.3,0,1.04],[-12.77,18.57,3.14,1.]]:
		trim.append(row)
	# Keep the foreground planters independent from the far boundary.
	for group in [["hedge",trim],["fence",rails]]:
		var front=[]
		var rear=[]
		for pose in group[1]:
			if pose[1]>15: front.append(pose)
			else: rear.append(pose)
		batch_prop(group[0],front)
		batch_prop(group[0],rear)
	for fence in rails:
		obstacle(null,fence[0],fence[1],fence[3]*2.84,.19,1.05,fence[2])
	# Boundary stones run along the main lane and the base of the fountain.
	var mult=MultiMesh.new()
	mult.transform_format=MultiMesh.TRANSFORM_3D
	mult.use_colors=true
	mult.mesh=BoxMesh.new()
	var paving=[]
	for s in [-1,1]:
		for j in 41:
			var z=5.6+j*.69
			if absf(z-16.)<2.4 or absf(z-25.)<1.35: continue
			paving.append(Transform3D(Basis.IDENTITY.scaled(Vector3(.31,.162,.667)),Vector3(4.34*s,.069,z)))
		for j in 35:
			var x=4.96+j*.665
			if minf(absf(x*s+19.),absf(x*s-17.))<2: continue
			paving.append(Transform3D(Basis.IDENTITY.scaled(Vector3(.642,.127,.29)),Vector3(x*s,.046,17.94)))
	mult.instance_count=paving.size()
	for i in paving.size():
		mult.set_instance_transform(i,paving[i])
		mult.set_instance_color(i,Color("ead2ac") if i%3 else Color("f5dec3"))
	var curb=MultiMeshInstance3D.new()
	curb.multimesh=mult
	var stone=StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo=true
	curb.material_override=stone
	street.add_child(curb)
	var leaves=MultiMesh.new()
	leaves.transform_format=MultiMesh.TRANSFORM_3D
	leaves.use_colors=true
	var petal=SphereMesh.new()
	petal.radial_segments=6
	petal.rings=3
	leaves.mesh=petal
	leaves.instance_count=125
	for i in 125:
		leaves.set_instance_color(i,Color("ffacae") if i%3 else Color("fff0b8"))
	wisps=MultiMeshInstance3D.new()
	wisps.multimesh=leaves
	wisps.material_override=stone.duplicate()
	wisps.material_override.emission_enabled=true
	wisps.material_override.emission=Color("ffcd6a")
	wisps.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	street.add_child(wisps)

func waterworks():
	flow_mat.shader=preload("res://shaders/rills.gdshader")
	flow_mat.set_shader_parameter("stream",true)
	water_mat.shader=flow_mat.shader
	for row in [[.858,2.273],[2.151,1.13]]:
		drum(fountain,Y*row[0],row[1],row[1],.015,"48cdec",48).material_override=water_mat
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a=i*PI/4.
		var forward=Vector3(sin(a),0,cos(a))
		var side=Vector3(cos(a),0,-sin(a))
		for j in 18:
			for k in 7:
				for offset in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
					var u=(k+offset.x)/7.
					var v=(j+offset.y)/18.
					var up=(Y*1.035-forward*(1.86-6.44*v)).normalized()
					var n=up*sin(u*TAU)+side*cos(u*TAU)
					var center=forward*(.927+1.035*v)+Y*(2.145+1.86*v-3.22*v*v)
					st.set_normal(n)
					st.set_uv(Vector2(u,v))
					st.add_vertex(center+n*(.081-.026*v))
		for j in 4:
			jets.append([forward,j*.25])
	var drops=MultiMeshInstance3D.new()
	jets_batch=MultiMesh.new()
	jets_batch.transform_format=MultiMesh.TRANSFORM_3D
	var bead=SphereMesh.new()
	bead.radial_segments=6
	bead.rings=2
	jets_batch.mesh=bead
	jets_batch.instance_count=jets.size()
	drops.multimesh=jets_batch
	drops.material_override=paint("!d6faff")
	drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fountain.add_child(drops)
	var jets_mesh=MeshInstance3D.new()
	jets_mesh.mesh=st.commit()
	jets_mesh.material_override=flow_mat
	jets_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fountain.add_child(jets_mesh)


# Reuse the player's clearance grid for daily rounds. Only one route is planned per tick.
func walks_setup(game):
	var ends=[
		Vector2(-8.,11.5),Vector2(4.65,1.86),Vector2(2.63,7.32),
		Vector2(-10.12,1.93),Vector2(-17.,15.5),Vector2(13.6,9.8),
		Vector2(-9.2,-18.),
		Vector2(-9.4,2.35),Vector2(5.,9.44),Vector2(5.3,-2.52),Vector2(-3.,16.12),
		Vector2(1.8,4.12),Vector2(-20.,15.4),Vector2(15.,7.7)]
	var actors=residents+villagers+game.wild.slice(1)
	for i in actors.size():
		var obj=actors[i]
		var key=("villager%d"%i) if i>=7 and i<11 else ("pet%d"%(LOCALS[i][0] if i<7 else i-10))
		if i>=7 and i<11: batch_costume(obj,key,true)
		else: register_pet_lod(obj)
		var p=obj.global_position-game.WINDBELL_ORIGIN
		var c=game.nearest_cell(p)
		if c!=null and not game.walkable_local(p):
			p=game.local_point(c)
			obj.global_position=game.wb_world(p)+Y*.08
		walks.append({"node":obj,"home":Vector2(p.x,p.z),"end":ends[i],"back":false,"path":[],"delay":2.5+fmod(i*.73,5.),"step":float(i)})

func promenade(game,dt):
	if not creatures.visible or game.mode!="island": return
	walk_index=(walk_index+1)%walks.size()
	for i in walks.size():
		var w=walks[i]
		var actor=w.node
		if not actor.visible: continue
		var local=actor.global_position-game.WINDBELL_ORIGIN
		var human=i>=7 and i<11
		var selected=(human and game.life.approach_id==i-3) or (i<7 and game.visit_pet==i) or (i>=11 and game.target_id==i-10)
		if selected:
			var toward=game.hero.position-actor.global_position
			actor.rotation.y=lerp_angle(actor.rotation.y,atan2(toward.x,toward.z),minf(1.,dt*5.))
			continue
		if w.delay>0:
			w.delay-=dt
			if human:
				actor.get_child(1).rotation.x=.037*sin(w.step+game.elapsed*1.89)
			continue
		if w.path.is_empty():
			if walk_index!=i: continue
			var dest=w.home if w.back else w.end
			var route=game.town_path(Vector3(local.x,0,local.z),Vector3(dest.x,0,dest.y))
			w.back=not w.back
			w.path=route
			if route.is_empty(): w.delay=4.
			continue
		var goal=w.path[0]+Y*.08
		var v=goal-actor.global_position
		if v.length()>.05:
			actor.rotation.y=lerp_angle(actor.rotation.y,atan2(v.x,v.z),minf(1.,dt*8.))
		actor.global_position=actor.global_position.move_toward(goal,dt*(1.15 if human else .813))
		w.step+=dt*(7.48 if human else 6.7)
		var b=actor.get_child(1)
		if human:
			b.position.y=.045*abs(sin(w.step))
			b.rotation.x=.049
			b.get_child(0).rotation.x=.41*sin(w.step)
			b.get_child(1).rotation.x=-.41*sin(w.step)
			if actor.has_meta("npc_arms"):
				var arms=actor.get_meta("npc_arms")
				if arms[0]: arms[0].rotation.x=-.30*sin(w.step)
				if arms[1]: arms[1].rotation.x=.30*sin(w.step)
		else:
			b.position.y=.637+.149*abs(sin(w.step))
		if goal.distance_to(actor.global_position)<.006:
			w.path.pop_front()
			if w.path.is_empty():
				w.delay=2.5+fmod(i*1.836,5.)
				if human:
					b.position.y=0.
					b.get_child(0).rotation.x=0.
					b.get_child(1).rotation.x=0.
					if actor.has_meta("npc_arms"):
						var arms=actor.get_meta("npc_arms")
						if arms[0]: arms[0].rotation.x=0.
						if arms[1]: arms[1].rotation.x=0.

# Refit the existing clothes, satchel and hat to a three-head silhouette.
func explorer(parent):
	var walker=super.explorer(parent)
	var body=walker.get_child(1)
	for part_index in body.get_child_count():
		var piece=body.get_child(part_index)
		var y=piece.position.y
		if part_index<2:
			piece.position.y*=1.53
			piece.scale.y*=1.53
			var boot=piece.get_child(1)
			boot.scale.y*=.779
			boot.position.y-=.031
			piece.get_child(2).position.y-=.047
		elif y<.96:
			if piece.position.z<-.26:
				piece.position.y=1.044+(y-.66)*1.13
				piece.scale.y*=1.13
			elif absf(piece.position.x)>.32:
				piece.position.y=y*1.59
				piece.scale.y*=1.17 if y>.55 else .98
				piece.position.x*=1.106
			else:
				piece.position.y=y*1.57
				piece.scale.y*=1.57 if y<.846 else 1.02
			piece.position.x*=.94
			piece.scale.x*=.94
		else:
			piece.position=Vector3(piece.position.x*.806,1.42+(y-.9)*.806,piece.position.z*.806)
			piece.scale*=.806
	return walker


var lod_pairs=[]
var combined={}
var combined_mat=StandardMaterial3D.new()

func distant_shell(node,kind):
	if kind not in ["cherry","tree","herb","cider","ink"]: return
	var key=kind+"_far"
	if not models.has(key): models[key]=load("res://assets/models/windbell/"+key+".glb")
	var far_mesh=models[key].instantiate()
	var near_part=node.find_children("*","MeshInstance3D",true,false)[0]
	node.add_child(far_mesh)
	var far_part=far_mesh.find_children("*","MeshInstance3D",true,false)[0]
	far_part.material_override=pigment(kind)
	far_part.visibility_range_end=155.
	lod_pairs.append([near_part,far_part,2. if node.position.length()<18 else 0.])

# Batch rigid, opaque pieces. Leave eye blinks, legs and glow meshes independent.
func batch_costume(actor,key,human):
	if not human or actor.has_meta("glb_npc"): return
	var body=actor.get_child(1)
	for child in body.get_children():
		if child is MeshInstance3D and child.material_override and child.material_override.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED:
			child.visibility_range_end=16.
		if not child is MeshInstance3D:
			_merge_costume(child,key+"_"+str(child.get_index()),0)
	_merge_costume(body,key,2)

func _merge_costume(body,key,first):
	var parts=[]
	for j in range(first,body.get_child_count()):
		var obj=body.get_child(j)
		if obj is MeshInstance3D and obj.material_override and obj.material_override.shading_mode==BaseMaterial3D.SHADING_MODE_PER_PIXEL:
			parts.append(obj)
	if parts.is_empty(): return
	if not combined.has(key):
		var target=SurfaceTool.new()
		target.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part_node in parts:
			var source=part_node.mesh
			if source is SphereMesh:
				# Skip the individual stitches on the hat brim at street scale.
				if part_node.scale.length()<.047: continue
				source=source.duplicate()
				var large=part_node.scale.length()>.42
				source.radial_segments=12 if large else 7
				source.rings=6 if large else 3
			elif source is CylinderMesh:
				source=source.duplicate()
				source.radial_segments=12
				source.rings=1
			var arrays=source.surface_get_arrays(0)
			var colors=PackedColorArray()
			colors.resize(arrays[Mesh.ARRAY_VERTEX].size())
			colors.fill(part_node.material_override.albedo_color)
			arrays[Mesh.ARRAY_COLOR]=colors
			var item=ArrayMesh.new()
			item.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			target.append_from(item,0,part_node.transform)
		combined[key]=target.commit()
	for part_node in parts: part_node.hide()
	var outfit_mesh=MeshInstance3D.new()
	body.add_child(outfit_mesh)
	outfit_mesh.mesh=combined[key]
	combined_mat.vertex_color_use_as_albedo=true
	combined_mat.roughness=.91
	outfit_mesh.material_override=combined_mat


# The same accessories appear at the counter and on the dialogue portrait.
func resident_actor(parent,id):
	var actor=npc_char(parent,[0,2,3,1,1,2,4][id])
	var body=actor.get_child(1)
	if id==5:
		drum(body,Vector3(0,1.68,0),.455,.46,.055,"592442")
		drum(body,Vector3(0,1.83,0),.348,.365,.29,"862941")
		drum(body,Vector3(0,1.75,0),.354,.363,.08,"ffc25d")
		star(body,Vector3(0,1.79,.362),.092,"!ffe69e")
	elif id==4:
		drum(body,Vector3(0,1.727,0),.366,.388,.273,"e9fff6")
		drum(body,Vector3(0,1.606,0),.378,.378,.046,"218979")
		for size in [Vector3(.15,.043,.02),Vector3(.043,.15,.02)]:
			block(body,Vector3(0,1.745,.39),size,"228976")
	return actor

func ranger(parent,winter=false):
	var root=joint(parent)
	shadow(root,.49)
	var body=joint(root)
	var model=(preload("res://assets/models/pets/winter.glb") if winter else preload("res://assets/models/pets/ranger.glb")).instantiate()
	body.add_child(model)
	var rig={}
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		mesh.material_override=get_pet_mat()
		rig[str(mesh.name)]=mesh
	if winter:
		for name in ["Straw","Santa"]: rig[name].reparent(rig.Hat,false)
		for side in ["L","R"]:
			for name in ["Sleeve","Mitten"]:
				var mesh=rig[name+side]
				var parent_arm=rig["Arm"+side]
				mesh.position-=parent_arm.position
				mesh.reparent(parent_arm,false)
	root.set_meta("ranger_rig",rig)
	return root

# Use the same wardrobe meshes on the outdoor clerk, fitted to her shorter rig.
func show_present(hero,id):
	var body=villagers[0].get_child(1)
	if body.has_node("WinterGift"): return
	var rig=hero.get_meta("ranger_rig")
	var gift=Node3D.new()
	gift.name="WinterGift"
	body.add_child(gift)
	match id:
		0: accessory(gift,rig.Ice,Vector3(.56,.59,.57),Vector3(0,.393,0))
		1: accessory(gift,rig.Santa,Vector3(.73,.74,.73),Vector3(0,.18,-.02))
		2,3:
			if id==3: accessory(gift,rig.Jumper,Vector3(.61,.43,.64),Vector3(0,.595,0))
			var arms=villagers[0].get_meta("npc_arms")
			for i in 2:
				var side=["L","R"][i]
				var sign_x=2*i-1
				if id==2:
					var center=Vector3(sign_x*(.06 if i==0 else .05),-.27 if i==0 else -.33,.155 if i==0 else .055)
					accessory(arms[i],rig["Mitten"+side],Vector3.ONE*.51,center-Vector3(.43*sign_x,.736,.044)*.51)
				else:
					var size=Vector3(.54,.62 if i==0 else .72,.54)
					var sleeve=accessory(arms[i],rig["Sleeve"+side],size,Vector3.ZERO)
					sleeve.rotation.x=-.47 if i==0 else -.08
					sleeve.position=-(sleeve.basis*Vector3(.29*sign_x,1.22,0))

func accessory(parent,source,size,offset):
	var part=MeshInstance3D.new()
	part.mesh=source.mesh
	part.material_override=source.material_override
	parent.add_child(part)
	part.scale=size
	part.position=offset
	return part

func dress(actor,worn):
	var rig=actor.get_meta("ranger_rig")
	rig.Ice.visible=0 in worn
	rig.Straw.visible=1 not in worn
	rig.Santa.visible=1 in worn
	for side in ["L","R"]:
		rig["Mitten"+side].visible=2 in worn
		rig["Sleeve"+side].visible=3 in worn
	rig.Jumper.visible=3 in worn

func stride(actor,phase,moving,time):
	var rig=actor.get_meta("ranger_rig")
	var swing=sin(phase)*.56 if moving else 0.
	actor.get_child(1).position.y=absf(swing)*.13 if moving else .015*sin(time*2.4)
	rig.BootL.rotation.x=swing
	rig.BootR.rotation.x=-swing
	rig.ArmL.rotation.x=-swing*.78+.049*sin(time*2.)
	rig.ArmR.rotation.x=swing*.78-.049*sin(time*2.)
	rig.Hat.rotation.z=.028*sin(time*1.81)
	rig.Hat.position.y=.012*sin(time*3.)

