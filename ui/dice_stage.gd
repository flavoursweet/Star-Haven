extends SubViewportContainer

# 面朝镜头的点数依次为 1..6，对面点数之和为 7。
const FACES=[Vector3.BACK,Vector3.RIGHT,Vector3.UP,Vector3.DOWN,Vector3.LEFT,Vector3.FORWARD]
const PATTERNS=[[4],[0,8],[0,4,8],[0,2,6,8],[0,2,4,6,8],[0,2,3,5,6,8]]
var vp=SubViewport.new()
var dice=[]
var start=[]
var finish=[]
var elapsed:=0.
var sound:Callable
var done:Callable
var beats=0

func material(color):
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(color)
	mat.roughness=.44
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	return mat

func shell():
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps=[-.62,-.57,-.51,-.455,.455,.51,.57,.62]
	var edge=Vector3.ONE*.455
	for n in FACES:
		var x=Vector3.RIGHT if n.x==0 else Vector3.BACK
		var y=n.cross(x)
		for i in steps.size()-1:
			for j in steps.size()-1:
				for offset in [Vector2i.ZERO,Vector2i.ONE,Vector2i.RIGHT,Vector2i.ZERO,Vector2i.DOWN,Vector2i.ONE]:
					var v=n*.62+x*steps[i+offset.x]+y*steps[j+offset.y]
					var inner=v.clamp(-edge,edge)
					var normal=(v-inner).normalized()
					st.set_normal(normal)
					st.add_vertex(inner+normal*.165)
	st.index()
	return st.commit()

func setup():
	vp.size=Vector2i(size)
	vp.own_world_3d=true
	vp.transparent_bg=true
	add_child(vp)
	var cam=Camera3D.new()
	vp.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=3.15
	cam.position.z=8
	for i in 2:
		var light=DirectionalLight3D.new()
		vp.add_child(light)
		light.rotation_degrees=Vector3(-36,28,0) if i==0 else Vector3(24,-58,0)
		light.light_energy=1.18 if i==0 else .48
	var mesh=shell()
	var pip=SphereMesh.new()
	pip.radial_segments=12
	pip.rings=5
	pip.radius=.092
	pip.height=.039
	var ink=material("152b44")
	var red=material("c03123")
	for i in 2:
		var die=MeshInstance3D.new()
		die.mesh=mesh
		die.material_override=material("fff1d2" if i==0 else "abe9e2")
		vp.add_child(die)
		dice.append(die)
		for f in 6:
			var n=FACES[f]
			var x=Vector3.RIGHT if n.x==0 else Vector3.BACK
			for cell in PATTERNS[f]:
				var dot=MeshInstance3D.new()
				dot.mesh=pip
				dot.material_override=red if f in [0,3] else ink
				die.add_child(dot)
				dot.basis=Basis(Quaternion(Vector3.UP,n))
				dot.position=n*.616+x*((cell%3-1)*.31)+n.cross(x)*((floori(cell/3.)-1)*.31)
		die.position=Vector3((i*2-1)*1.5,-.33,0)
		die.basis=pose(i,1+i*5)
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	set_process(false)

func pose(i,face):
	return Basis.from_euler(Vector3(.32,(1-i*2)*.26,(i*2-1)*.08))*Basis(Quaternion(FACES[face-1],Vector3.BACK))

func roll(a,b,on_hit,on_done):
	start=[dice[0].basis,dice[1].basis]
	finish=[pose(0,a),pose(1,b)]
	sound=on_hit
	done=on_done
	elapsed=0.
	beats=0
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	set_process(true)

func _process(dt):
	elapsed+=dt
	var hits=[.08,.16,.23,.68,.76,.97,1.05,1.19,1.27]
	while beats<hits.size() and elapsed>=hits[beats]:
		sound.call()
		beats+=1
	for i in 2:
		if elapsed<.25:
			var shake=sin(elapsed*TAU*12.)*.12
			dice[i].position.x=(i*2-1)*(1.5+shake)
			dice[i].basis=Basis(Vector3.BACK,shake)*start[i]
			continue
		var t=clampf(elapsed-.25-i*.08,0.,.94)
		var u=t/.94
		var h=0.
		for arc in [[0.,.43,.86],[.43,.72,.38],[.72,.94,.13]]:
			if t>=arc[0] and t<=arc[1]:
				var k=inverse_lerp(arc[0],arc[1],t)
				h=arc[2]*4.*k*(1.-k)
		var ease=1.-(1.-u)*(1.-u)
		var axis=Vector3(1,i*2-1,.36).normalized()
		dice[i].basis=Basis(axis,TAU*2.*ease)*start[i].slerp(finish[i],ease)
		dice[i].position=Vector3((i*2-1)*(1.5-.46*sin(PI*u)),-.33+h,0)
	if elapsed>=1.27:
		set_process(false)
		vp.render_target_update_mode=SubViewport.UPDATE_ONCE
		done.call()
