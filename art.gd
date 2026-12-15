extends RefCounted

# All models face local +Z. Unit primitives share geometry and paint.
var paints := {}
var shapes := {}
var rng := RandomNumberGenerator.new()
var blades: Node3D
var clouds := []
var bits := []
var obstacles := []
var tall := []
const Y := Vector3.UP

func paint(tone: String) -> StandardMaterial3D:
	if not paints.has(tone):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(tone.trim_prefix("!"))
		m.roughness = 0.9
		if tone.begins_with("!"):
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if m.albedo_color.a < 1:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paints[tone] = m
	return paints[tone]

func joint(parent, p = Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = p
	return n

func part(parent, mesh, p, size, tone) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	parent.add_child(n)
	n.mesh = mesh
	n.position = p
	n.scale = size
	n.material_override = paint(tone)
	if tone.begins_with("!"):
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func orb(parent, p, size, tone, seg=16):
	if not shapes.has(seg):
		var m := SphereMesh.new()
		m.radius = 1.0
		m.height = 2.0
		m.radial_segments = seg
		m.rings = seg/2
		shapes[seg] = m
	return part(parent, shapes[seg], p, size, tone)

func block(parent, p, size, tone):
	if not shapes.has("cube"):
		shapes.cube = BoxMesh.new()
	return part(parent, shapes.cube, p, size, tone)

func drum(parent, p, r, top, h, tone, sides=24):
	var key := str([r,top,h,sides])
	if not shapes.has(key):
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = r
		mesh.top_radius = top
		mesh.height = h
		mesh.radial_segments = sides
		shapes[key] = mesh
	return part(parent, shapes[key], p, Vector3.ONE, tone)

func ring(parent, p, r, width, tone):
	var mesh := TorusMesh.new()
	mesh.outer_radius = r + width
	mesh.inner_radius = r - width
	mesh.rings = 48
	mesh.ring_segments = 8
	return part(parent,mesh,p,Vector3.ONE,tone)

func star(parent,p,r,tone):
	var pivot := joint(parent,p)
	for i in 2:
		var gem = orb(pivot,Vector3.ZERO,Vector3(r*0.31,r,r*0.33),tone,8)
		gem.rotation.z = i * PI/2
	return pivot

func shadow(parent, radius):
	orb(parent,Y*0.025, Vector3(radius,0.012,radius*0.85),"!254a5836")

func explorer(parent):
	var hero := joint(parent)
	shadow(hero,0.51)
	var body := joint(hero)
	for s in [-1,1]:
		var foot := joint(body, Vector3(0.146*s,0.36,0))
		orb(foot,Vector3(0,-0.075,0),Vector3(0.122,0.17,0.12),"35485e")
		orb(foot,Vector3(0,-0.21,0.045),Vector3(0.145,0.135,0.19),"713d36")
		drum(foot,Vector3(0,-0.12,0),0.139,0.14,0.06,"e49d51")
	drum(body, Y*0.61,0.37,0.24,0.53,"14878a")
	drum(body, Y*0.385,0.375,0.364,0.05,"ffcd56")
	orb(body,Vector3(0,0.66,-0.287),Vector3(0.313,0.302,0.151),"914427")
	orb(body,Vector3(0,0.757,-0.32),Vector3(0.31,0.178,0.16),"cf6d34")
	orb(body,Vector3(0,0.68,-0.47),Vector3(0.055,0.055,0.026),"ffdf80")
	for s in [-1,1]:
		var arm = orb(body,Vector3(s*0.344,0.66,0),Vector3(0.126,0.24,0.147),"ffefd6")
		arm.rotation.z = s*0.34
		orb(body,Vector3(0.398*s,0.492,0.06),Vector3(0.112,0.119,0.115),"ffc18a")
	orb(body,Y*0.89,Vector3(0.385,0.116,0.362),"f24930")
	star(body,Vector3(0,0.87,0.36),0.11,"ffdf55")
	orb(body,Vector3(0,1.294,-0.048),Vector3(0.548,0.505,0.508),"552e35",24)
	orb(body,Vector3(0,1.266,0.093),Vector3(0.495,0.425,0.467),"ffd19c",28)
	for s in [-1,1]:
		orb(body,Vector3(s*0.45,1.36,0.22),Vector3(0.117,0.238,0.143),"683535")
		orb(body,Vector3(s*0.2,1.26,0.519),Vector3(0.043,0.086,0.03),"34243a")
		orb(body,Vector3(s*0.205,1.295,0.546),Vector3.ONE*0.014,"!ffffff")
		orb(body,Vector3(s*0.302,1.173,0.458),Vector3(0.071,0.038,0.027),"ff8579")
	for i in range(-2,3):
		var hair = orb(body,Vector3(i*0.139,1.57,0.439-0.015*i*i),Vector3(0.144,0.145+0.036*cos(i*3.0),0.094),"663336")
		hair.rotation.z = -0.45
	orb(body,Vector3(0,1.146,0.546),Vector3(0.044,0.02,0.016),"a34945")
	var hat := joint(body,Y*1.642)
	hat.rotation.z = -0.07
	orb(hat,Vector3.ZERO,Vector3(0.782,0.086,0.72),"eda13c",32)
	orb(hat,Y*0.035,Vector3(0.773,0.08,0.711),"ffcb5d",32)
	orb(hat,Y*0.082,Vector3(0.535,0.377,0.505),"ffcb5d",24)
	drum(hat,Y*0.157,0.545,0.52,0.124,"13848a")
	orb(hat,Vector3(0.435,0.36,0.263),Vector3(0.105,0.336,0.066),"0cafa3").rotation.z = -0.63
	star(hat,Vector3(0.335,0.2,0.444),0.143,"fff19b").rotation.z = 0.17
	return hero

func pet(parent,kind):
	var root := joint(parent)
	shadow(root,0.495)
	var b := joint(root, Y*0.58)
	var main = ["71de94","ff9495","54bdef","ffb032"][kind]
	var trim = ["168767","de4970","176ac2","e0572c"][kind]
	var cream = "fff3d6"
	for s in [-1,1]:
		orb(b,Vector3(0.236*s,-0.392,0.117),Vector3(0.166,0.119,0.187),trim)
		orb(b,Vector3(0.489*s,-0.097,0.006),Vector3(0.133,0.245,0.189),main).rotation.z = 0.76*s
	orb(b,Vector3.ZERO,Vector3(0.575,0.511,0.514),main,28)
	orb(b,Vector3(0,-0.091,0.167),Vector3(0.503,0.406,0.394),cream,28)
	match kind:
		0:
			for s in [-1,1]:
				orb(b,Vector3(s*0.254,0.631,0),Vector3(0.194,0.367,0.129),trim).rotation.z = -s*1.05
			orb(b,Y*0.55,Vector3.ONE*0.138,"ffb329")
		1:
			for s in [-1,1]:
				orb(b,Vector3(s*0.298,0.623,0),Vector3(0.163,0.483,0.145),main).rotation.z = -s*0.24
				orb(b,Vector3(s*0.304,0.675,0.096),Vector3(0.088,0.307,0.06),trim).rotation.z = -s*0.24
			star(b,Vector3(-0.349,0.435,0.207),0.177,"ffe456")
			orb(b,Vector3(0,-0.136,-0.508),Vector3.ONE*0.223,cream)
		2:
			orb(b,Vector3(0,0.469,-0.075),Vector3(0.09,0.268,0.186),trim).rotation.x=-0.4
			for s in [-1,1]:
				orb(b,Vector3(s*0.235,0.204,-0.55),Vector3(0.169,0.351,0.103),main).rotation.z = -s*0.93
				orb(b,Vector3(s*0.312,0.259,0.304),Vector3.ONE*0.059,cream)
		3:
			for i in 3:
				orb(b,Vector3(0,0.498-i*0.044,-0.18+i*0.14),Vector3(0.083,0.262-i*0.04,0.124),trim).rotation.x=-0.62
			orb(b,Vector3(0,-0.026,0.555),Vector3(0.115,0.069,0.087),"ff7921")
	for s in [-1,1]:
		orb(b,Vector3(0.197*s,0.021,0.514),Vector3(0.058,0.083,0.037),"23233b")
		orb(b,Vector3(0.194*s-0.009,0.052,0.548),Vector3.ONE*0.018,"!ffffff")
		orb(b,Vector3(0.311*s,-0.059,0.475),Vector3(0.064,0.035,0.029),"ff897a")
		if kind!=3:
			orb(b,Vector3(s*0.034,-0.057,0.56),Vector3(0.043,0.014,0.013),"4f3146").rotation.z=s*0.39
	return root


func tree(parent,p,k,size):
	var t := joint(parent,p)
	t.scale=Vector3.ONE*size
	drum(t,Y*0.81,0.186,0.124,1.62,"904c32",9)
	if k==0:
		for j in 3:
			drum(t,Y*(1.34+0.61*j),1.09-0.186*j,0.074,1.54,"217863" if j==0 else ("29996c" if j==1 else "54bf75"),11)
	else:
		var hues = ["","7fcc42","ff9284","2fb887"]
		var high = ["","b1e349","ffb385","56d67b"]
		orb(t,Y*2.336,Vector3(1.133,1.204,1.044),hues[k],10)
		orb(t,Vector3(-0.692,1.946,0.128),Vector3.ONE*0.748,hues[k],10)
		orb(t,Vector3(0.52,2.49,0.266),Vector3.ONE*0.813,high[k],10)
		if k==1:
			for j in 5:
				var a = j*2.4
				orb(t,Vector3(cos(a),2.15+0.36*sin(2*a),sin(a)), Vector3.ONE*0.145,"ff673b",10)
	shadow(t,0.8)
	return t

func mill(parent,p):
	var t := joint(parent,p)
	t.rotation.y=0.395
	drum(t,Y*1.69,1.356,0.879,3.38,"ffebbe",16)
	for j in [0.155,2.366,3.3]:
		var r = 1.41-j*0.137
		drum(t,Y*j,r,r,0.152,"a85d3d",16)
	drum(t,Y*4.045,1.41,0.03,1.53,"cc3e32",16)
	drum(t,Y*3.372,1.448,1.395,0.175,"ed5832",16)
	orb(t,Y*4.853,Vector3.ONE*0.145,"ffbd37")
	block(t,Vector3(0,0.59,1.284),Vector3(0.783,1.18,0.172),"824538")
	orb(t,Vector3(0,1.164,1.284),Vector3(0.391,0.391,0.086),"824538")
	orb(t,Vector3(0.239,0.73,1.403),Vector3.ONE*0.079,"ffbd37")
	for s in [-1,1]:
		var w := joint(t,Y*1.61)
		w.rotation.y = s*1.074
		block(w,Vector3(0,0,1.123), Vector3(0.532,0.68,0.098),"72463b")
		block(w,Vector3(0,0,1.182), Vector3(0.403,0.561,0.055),"399ca2")
		block(w,Vector3(0,0,1.212), Vector3(0.045,0.588,0.055),"fff5cf")
		block(w,Vector3(0,0,1.212), Vector3(0.406,0.049,0.055),"fff5cf")
	blades=joint(t,Vector3(0,3.175,1.52))
	for i in 4:
		var vane := joint(blades)
		vane.rotation.z=PI*0.5*i
		block(vane,Vector3(0,1.28,0),Vector3(0.105,2.56,0.131),"744134")
		block(vane,Vector3(0.273,1.656,0),Vector3(0.484,1.625,0.078),"fff1cc")
		for j in 5:
			block(vane,Vector3(0.266,0.858+j*0.398,0.044),Vector3(0.572,0.052,0.065),"bc6c3b")
	orb(blades, Vector3.ZERO,Vector3(0.302,0.302,0.235),"a43827")
	orb(blades,Vector3(0,0,0.16),Vector3.ONE*0.15,"ffbf3b")
	blades.rotation.z = 0.65

func island(parent,r,depth):
	drum(parent,-Y*0.197,r*0.985,r,0.38,"7ac65a",64)
	drum(parent,-Y*0.497,r*0.948,r*0.988,0.243,"50a655",64)
	drum(parent,-Y*(0.565+depth/2),0.18*r,0.953*r,depth,"ae7861",16)
	for i in 13:
		var a=i*TAU/13
		drum(parent,Vector3(cos(a)*r*0.665,-depth*0.62-0.625,sin(a)*r*0.665),0.048*r,0.294*r,depth*rng.randf_range(0.83,1.22),"986457" if i%2 else "bd8260",6)

func park(parent):
	rng.seed=731
	island(parent,9.6,5.7)
	# Sky islands float behind the playable meadow.
	for i in 12:
		var a = TAU*i/12+0.12
		var dist = rng.randf_range(27,39)
		var t := joint(parent,Vector3(sin(a)*dist,rng.randf_range(-2,4.3),cos(a)*dist))
		var r = rng.randf_range(1.8,4.4)
		island(t,r,r*1.4)
		tree(t,Vector3(0.45,0,0.0),0,1.14)
		tree(t,Vector3(-0.81,0,0.43),1,0.67)
	for i in 46:
		var a = i*TAU/46
		var dist = rng.randf_range(20,48)
		var c := joint(parent,Vector3(sin(a)*dist,rng.randf_range(-9.5,-2.4),cos(a)*dist))
		clouds.append(c)
		for j in 5:
			var sz=rng.randf_range(1.7,4.8)
			orb(c, Vector3(j*1.71-3.42,rng.randf_range(0,1.23),rng.randf_range(-1,1)),Vector3(sz,sz*0.68,sz),"!f7ffff" if i%2 else "!e5f7ff",12)
	# Curving sand paths, with broad open sight lines around the center.
	for row in [[Vector3(-3.76,0,-4.21), Vector3(-0.27,0,0.12)],[Vector3(-0.27,0,0.12), Vector3(0.96,0,8.57)],[Vector3(-0.27,0,0.12), Vector3(7.89,0,-1.93)]]:
		for j in 26:
			var f=j/25.0
			var p=row[0].lerp(row[1],f)+Vector3(sin(f*TAU)*0.384,0,sin(f*TAU)*0.251)
			orb(parent,p-Y*0.016,Vector3(0.994,0.038,0.957),"e4b871",16)
	for i in 70:
		var p = Vector3(rng.randf_range(-8.6,8.6),0,rng.randf_range(-8.6,8.6))
		if p.length()<8.68:
			orb(parent,p-Y*0.024,Vector3(rng.randf_range(0.33,1.26),0.03,rng.randf_range(0.33,1.08)),"8ace5b" if i%2 else "75c955",12)
	for i in 18:
		var z=-0.5+i*0.477
		orb(parent,Vector3(sin(i*8)*0.53+0.13*z,0.022,z),Vector3(0.19,0.023,0.139),"ffe294",10)
	mill(parent,Vector3(-4.08,0,-5.16))
	tall.append([blades.get_parent(),1.0,3.1])
	obstacles.append(Vector3(-4.08,1.84,-5.16))
	for v in [[-7.49,-3.03,0,1.22],[-6.7,-4.4,0,0.88],[-8.05,0.6,1,1.05],[-6.9,4.58,3,0.80],[-2.3,-8.2,0,0.9],[0,-7.71,3,1.11],[2.52,-7.4,0,1.29],[3.85,-6.61,0,0.8],[6.1,-4.38,2,1.3],[7.6,-2.96,1,0.81],[7.76,2.1,0,1.05],[6.32,4.71,0,0.86],[4.11,7.24,3,0.9],[-4.48,7.52,2,1.1]]:
		var tree_node=tree(parent,Vector3(v[0],0,v[1]),v[2],v[3])
		tall.append([tree_node,v[3],2.1])
	for i in 52:
		var a=TAU*i/52
		var rad=rng.randf_range(8.05,9.27)
		var p=Vector3(sin(a)*rad,0,cos(a)*rad)
		var r=rng.randf_range(0.28,0.88)
		orb(parent,p,Vector3(r,r*rng.randf_range(0.55,1.3),r*0.9),["43ac59","64c647","299763","a6b5ac"][i%4],9)
	for i in 22:
		if i in [0,1,3,4,6,11,12,13,17,18,19,21]: continue
		var fence := joint(parent)
		fence.rotation.y=i*TAU/22
		for s in [-1,1]:
			block(fence,Vector3(s*1.035,0.428,7.48),Vector3(0.168,0.866,0.165),"ab6336")
			drum(fence,Vector3(s*1.035,0.914,7.48),0.146,0.025,0.144,"f5ae59",4)
		for h in [0.35,0.698]:
			block(fence,Vector3(0,h,7.49),Vector3(2.15,0.127,0.115),"df964d")
	for i in 255:
		var a = rng.randf_range(-PI,PI)
		var p = Vector3(cos(a),0,sin(a))*sqrt(rng.randf_range(2.3,84.0))
		if abs(p.x-0.14*p.z)<1.21 or (p.x>0 and abs(p.z+p.x*0.26)<1.19) or (p.x<0 and abs(p.x-p.z)<1.41): continue
		var t := joint(parent,p)
		t.rotation.y=a
		for s in [-1,1]:
			orb(t,Vector3(0.076*s,0.096,0),Vector3(0.058,0.168,0.046),"439f46" if i%2 else "c5ea48",7).rotation.z=-s*0.42
		if i%3==0:
			var tone=["fffce0","ff7149","ffe143","ffada8"][i%4]
			orb(t,Y*0.243,Vector3.ONE*0.079,"ff9c15",8)
			for j in 5:
				orb(t,Vector3(cos(j*TAU/5)*0.095,0.221,sin(j*TAU/5)*0.095),Vector3.ONE*0.075,tone,7)
	for i in 42:
		var p=Vector3(rng.randf_range(-8,8),rng.randf_range(0.2,2.56),rng.randf_range(-8,8))
		bits.append([star(parent,p,rng.randf_range(0.035,0.093),"!fff495"),p])

func animate(time,dt):
	blades.rotation.z-=0.29*dt
	for i in bits.size():
		var b=bits[i]
		b[0].position=b[1]+Vector3(0.36*sin(i+time*0.52),0.23*sin(time*1.27+i),0)
		b[0].scale=Vector3.ONE*(0.56+0.43*sin(i+time*2.4))
		b[0].rotation.y=time*0.5+i
	for i in clouds.size():
		clouds[i].position.x+=0.124*dt*cos(time*0.043+i)

