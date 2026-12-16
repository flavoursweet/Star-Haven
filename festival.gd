extends "res://art.gd"

const GROUND=preload("res://meadow.gdshader")
const WATER=preload("res://pool.gdshader")
const WIND=preload("res://grass.gdshader")
const PET_SHADER=preload("res://shaders/pet_toon.gdshader")
const POOL=Vector3(-4.5,0,4.83)
const MILL=Vector3(-4.85,0,-5.4)
const INN=Vector3(4.62,0,-6.1)
const SEEDS=[Vector3(-15.7,0,14.98),Vector3(-6.64,0,-.91),Vector3(12,0,11.7)]
const PORCH=Vector3(-20.1,0,-16.52)
var lanterns=[]
var bulbs=[]
var motes=[]
var wings=[]
var fluffs=[]
var bells=[]
var water_root
var pennants=[]
var faces=[]
var pet_scenes={}
var npc_scenes={}
var pet_rigs=[]
var pet_toon_mat:ShaderMaterial
var npc
var glow_paint:StandardMaterial3D

func shader_on(obj,shader):
	var mat=ShaderMaterial.new()
	mat.shader=shader
	obj.material_override=mat

func rod(t,p,q,r,col):
	var a=drum(t,(p+q)*0.5,r,r,p.distance_to(q),col,8)
	a.quaternion=Quaternion(Vector3.UP,(q-p).normalized())
	return a

func lamp(t,p,s,light=false):
	var node=joint(t,p)
	node.scale=Vector3.ONE*s
	drum(node,Y*0.32,0.28,0.081,0.16,"254554",8)
	drum(node,-Y*0.318,0.176,0.25,0.13,"254554",8)
	drum(node,Vector3.ZERO,0.177,0.216,0.53,"ffdb79",8)
	for j in 4:
		var a=j*PI/2
		rod(node,Vector3(cos(a)*0.176,-0.26,sin(a)*0.176),Vector3(cos(a)*0.223,0.26,sin(a)*0.223),0.025,"714836")
	bulbs.append(node)
	if light:
		var l=OmniLight3D.new()
		node.add_child(l)
		l.light_color=Color("ffad58")
		l.omni_range=3.9
		l.light_energy=0
		lanterns.append(l)
	return node

func lamp_post(parent,p):
	var t=joint(parent,p)
	t.rotation.y=atan2(-p.x,-p.z)
	drum(t,Y*1.33,0.088,0.062,2.66,"563f3b",10)
	drum(t,Y*0.29,0.187,0.12,0.58,"29505a",8)
	for h in [0.566,2.26,2.57]:
		drum(t,Y*h,0.104,0.104,0.069,"dc9240",10)
	rod(t,Vector3(0,2.48,-0.19),Vector3(0,2.48,0.79),0.072,"674535")
	rod(t,Vector3(0,1.97,0),Vector3(0,2.47,0.44),0.045,"804c3b")
	rod(t,Vector3(0,2.47,0.63),Vector3(0,2.16,0.63),0.019,"654230")
	lamp(t,Vector3(0,1.91,0.63),0.86,true)
	orb(t,Y*2.75,Vector3.ONE*0.115,"eea639")
	tall.append([t,1.0,1.91])
	return t

func ribbon(t,p,q,count):
	var last=p
	for i in range(1,count+1):
		var f=i/float(count)
		var n=p.lerp(q,f)-Y*(sin(PI*f)*0.59)
		rod(t,last,n,0.015,"5c4031")
		var center=(last+n)*0.5
		var flag=drum(t,center-Y*0.186,0.002,0.204,0.405,["e05840","ffd074","25a59f","fff4c8"][i%4],4)
		flag.scale.z=0.083
		flag.rotation.y=-atan2(n.z-last.z,n.x-last.x)
		pennants.append(flag)
		last=n

func bloom(t,p,size,tone):
	var node=joint(t,p)
	node.scale=Vector3.ONE*size
	node.rotation.x=rng.randf_range(-0.3,1.1)
	for i in 5:
		var a=i*TAU/5
		orb(node,Vector3(cos(a),0,sin(a))*0.099,Vector3(0.085,0.039,0.085),tone,8)
	orb(node,Y*0.022,Vector3(0.072,0.068,0.072),"ffb129",8)

func basket(t,p,size=1.0):
	var b=joint(t,p)
	b.scale=Vector3.ONE*size
	drum(b,Y*0.204,0.24,0.331,0.414,"b4613f",10)
	drum(b,Y*0.407,0.355,0.355,0.09,"e38d58",10)
	for i in 5:
		var a=i*TAU/5
		var v=Vector3(cos(a)*0.22,0.48,sin(a)*0.22)
		orb(b,v,Vector3(0.143,0.14,0.156),"41935b",8)
		bloom(b,v+Y*rng.randf_range(0.12,0.28),0.9,"ff675f" if i%2 else "fff3cb")

func window(t,p,wide):
	var v=joint(t,p)
	block(v,Vector3.ZERO,Vector3(wide+0.19,1.105,0.14),"643635")
	block(v,Vector3(0,0,0.072),Vector3(wide,0.94,0.08),"ffdb79")
	for s in [-1,1]:
		block(v,Vector3(s*(wide*0.5+0.17),0,0.074),Vector3(0.23,1.031,0.084),"1b7478")
		for h in [-0.28,0.28]:
			block(v,Vector3(s*(wide*0.5+0.17),h,0.13),Vector3(0.231,0.066,0.049),"45928a")
	block(v,Vector3(0,0,0.128),Vector3(0.065,1,0.056),"904435")
	block(v,Vector3(0,0,0.129),Vector3(wide,0.06,0.054),"904435")
	block(v,Vector3(0,-0.62,0.062),Vector3(wide+0.39,0.17,0.32),"714732")
	for i in 5:
		var q=Vector3((i-2)*wide*0.241,-0.465,0.19)
		orb(v,q,Vector3.ONE*0.106,"448247",9)
		bloom(v,q+Y*0.068,0.51,"ff7b68" if i%2 else "fff0e0")

func lodge(parent,p):
	var t=joint(parent,p)
	t.rotation.y=-0.487
	block(t,Y*1.162,Vector3(4.26,2.324,2.86),"ffe3a8")
	block(t,Y*0.195,Vector3(4.33,0.39,2.92),"907b6b")
	for s in [-1,1]:
		for a in [-1,1]:
			block(t,Vector3(2.085*s,1.32,1.41*a),Vector3(0.167,2.382,0.175),"753f34")
		window(t,Vector3(s*1.312,1.267,1.464),0.76)
		var side=joint(t,Vector3(s*2.164,1.35,0))
		side.rotation.y=s*PI/2
		window(side,Vector3.ZERO,1.165)
		for k in 13:
			var f=k/13.0
			block(t,Vector3(0,2.316+1.54*f,s*0.01),Vector3(4.16*(1-f),0.155,2.814),"f0b67b")
		for j in 8:
			var d=(j+0.52)/8.0
			var half=block(t,Vector3(s*2.61*d,3.949-1.86*d,0),Vector3(0.474,0.175,3.68),"20515b" if j%2 else "24656a")
			half.rotation.z=-s*0.62
			for k in range(-5,6):
				var tile=block(t,Vector3(s*2.61*d,4.016-1.86*d,k*0.328),Vector3(0.436,0.158,0.31),["387f80","428e88","348184","489591"][rng.randi()%4])
				tile.rotation.z=-s*0.62
			rod(t,Vector3(0,3.98,1.85),Vector3(2.65*s,2.061,1.85),0.117,"763e2c") if j==0 else null
		rod(t,Vector3(0,3.88,1.473),Vector3(1.937*s,2.395,1.473),0.102,"924b35")
		block(t,Vector3(0.62*s,1.24,1.483),Vector3(0.119,2.438,0.146),"703e38")
		basket(t,Vector3(s*0.89,0,1.93),0.85)
	block(t,Vector3(0,2.318,1.473),Vector3(4.36,0.155,0.172),"814437")
	rod(t,Vector3(0,4.027,-1.93),Vector3(0,4.027,1.933),0.147,"244654")
	var oculus=Vector3(0,2.965,1.501)
	orb(t,oculus,Vector3(0.401,0.401,0.081),"673d32",24)
	orb(t,oculus+Vector3.BACK*0.058,Vector3(0.318,0.318,0.058),"ffdb79",24)
	for i in 2:
		block(t,oculus+Vector3.BACK*0.124,Vector3(0.626,0.064,0.048),"804634").rotation.z=i*PI/2
	block(t,Vector3(0,0.944,1.494),Vector3(1.02,1.889,0.141),"754034")
	for j in 6:
		block(t,Vector3((j-2.5)*0.146,0.949,1.575),Vector3(0.136,1.64,0.041),"298280")
	orb(t,Vector3(0.304,0.87,1.652),Vector3.ONE*0.08,"ffc44e")
	star(t,Vector3(0,1.37,1.653),0.216,"ffde85")
	for i in 11:
		var col="e86043" if i%2 else "fff6d6"
		block(t,Vector3((i-5)*0.197,2.017,1.945),Vector3(0.2,0.092,0.91),col).rotation.x=0.347
		orb(t,Vector3((i-5)*0.197,1.817,2.351),Vector3(0.103,0.16,0.072),col)
	block(t,Vector3(-1.127,3.56,-0.58),Vector3(0.651,1.785,0.714),"b65843")
	block(t,Vector3(-1.127,4.43,-0.58),Vector3(0.805,0.23,0.86),"733f3c")
	for i in 5:
		fluffs.append(orb(t,Vector3(-1.127,4.6,-0.58),Vector3.ONE*0.14,"!ffefe679",12))
	lamp(t,Vector3(-0.66,1.387,1.955),0.55,true)
	tall.append([t,1.0,2.9])
	obstacles.append(Vector3(p.x,2.74,p.z))

func pool(parent):
	var t=joint(parent,POOL)
	water_root=t
	var water=drum(t,Y*0.013,1,1,0.073,"39969f",64)
	water.scale=Vector3(2.01,1,2.01)
	shader_on(water,WATER)
	obstacles.append(Vector3(POOL.x,2.13,POOL.z))
	for i in 34:
		var a=i*TAU/34
		var sz=rng.randf_range(0.227,0.433)
		var p=Vector3(sin(a)*2,0,cos(a)*2)
		orb(t,p,Vector3(sz,sz*rng.randf_range(0.39,1.05),sz),["627970","acaa8e","8a9588","8b966c"][i%4],10)
		if i%3==0:
			for j in 5:
				var reed=orb(t,p+Vector3(rng.randf_range(-0.21,0.21),0.248,0),Vector3(0.035,rng.randf_range(0.29,0.58),0.063),"538338",7)
				reed.rotation.z=rng.randf_range(-0.46,0.46)
	for i in 10:
		var a=i*2.3
		var p=Vector3(sin(a),0.077,cos(a))*rng.randf_range(0.99,1.58)
		p.y=0.076
		drum(t,p,0.226,0.226,0.026,"74ba4e" if i%3 else "4d9952",12)
		if i%3==0: bloom(t,p+Y*0.047,0.93,"ffacba")
	for i in 4:
		var ripple=ring(t,Vector3(sin(i*3.9),0.056,cos(i*3.9)),0.25,0.011,"!ecffffae")
		motes.append(ripple)


func meadow(parent):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors=[Color("5caa51"),Color("79bc51"),Color("98cc55"),Color("8ebf36")]
	for i in 3200:
		var a=rng.randf()*TAU
		var p=Vector3(sin(a),0,cos(a))*sqrt(rng.randf_range(1.75,127.8))
		if p.distance_to(POOL)<2.05 or p.distance_to(INN)<2.08: continue
		if p.z>-0.5 and absf(p.x+0.32*sin(1.1*p.z)-0.061*p.z)<0.99: continue
		if p.z<0 and (absf(p.x-p.z*0.9)<1.31 or absf(p.x+p.z*0.76)<1.33): continue
		if p.x>0 and absf(p.z-p.x*0.19)<0.69: continue
		if i%20==0:
			var col=["ff9c45","fff6ca","fffdf0","ff7161","afa0fa"][rng.randi()%5]
			for k in 3:
				var loc=p+Vector3(rng.randf_range(-0.24,0.24),0.139,rng.randf_range(-0.24,0.24))
				bloom(parent,loc,rng.randf_range(0.36,0.79),col)
		var h=rng.randf_range(0.062,0.213)
		var c=colors[rng.randi()%4]
		for k in 4:
			var ang=k*TAU/4+a
			var d=Vector3(cos(ang),0,sin(ang))
			var right=Vector3(-d.z,0,d.x)*h*0.126
			var origin=p+0.034*d
			st.set_color(Color("497933"))
			st.set_uv(Vector2.ZERO)
			st.add_vertex(origin-right)
			st.add_vertex(origin+right)
			st.set_color(c)
			st.set_uv(Vector2.ONE)
			st.add_vertex(origin+(Y+d*rng.randf_range(0.17,0.88))*h*rng.randf_range(0.68,1.3))
	st.generate_normals()
	var node=part(parent,st.commit(),Vector3.ZERO,Vector3.ONE,"70bb40")
	shader_on(node,WIND)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func tree(parent,p,k,size):
	var t=joint(parent,p)
	t.scale=Vector3.ONE*size
	drum(t,Y*1.064,0.282,0.142,2.136,"795141",12)
	var colors=[["125251","1c7563","439570"],["418349","81b547","b3d350"],["dc6651","ef866b","ffba8c"],["126857","2a8c68","5db96a"]][k]
	for i in 5:
		var a=i*TAU/5
		var d=Vector3(sin(a),0,cos(a))
		rod(t,Y*0.42,d*0.477,0.095,"744936")
		rod(t,Y*(1.27+i*0.14),Y*(1.99+i*0.12)+d*0.78,0.092,"704133")
	if k==0:
		for j in 5:
			var r=1.4-0.201*j
			drum(t,Y*(1.678+0.601*j),r,0.076,1.545,colors[mini(2,j/2)],13)
			for i in 7:
				var a=(i+j*0.43)*TAU/7
				orb(t,Vector3(cos(a)*r*0.671,1.265+0.61*j,sin(a)*r*0.671),Vector3(r*0.352,r*0.324,r*0.356),colors[mini(2,j/2)],9)
	else:
		for j in 3:
			for i in 7-j*2:
				var a=(i+j*0.475)*TAU/(7-j*2)
				var d=Vector3(sin(a),0,cos(a))
				var q=Y*rng.randf_range(1.894,2.414)+Y*j*0.567+d*(1.034-0.317*j)
				orb(t,q,Vector3(0.796,0.786,0.868),colors[j],14)
				for m in 4:
					var off=Vector3(rng.randf_range(-0.404,0.404),rng.randf_range(-0.28,0.392),rng.randf_range(-0.4,0.4))
					orb(t,q+off+d*0.51,Vector3.ONE*rng.randf_range(0.19,0.441),colors[mini(2,j+m%2)],10)
				if k==1 or k==2:
					orb(t,q+d*0.766-0.18*Y,Vector3.ONE*0.134,"ff7737" if k==1 else "fff0d9",10)
	return t

func park(parent, open_world = false):
	rng.seed=454
	glow_paint=paint("ffdb79")
	glow_paint.emission_enabled=true
	glow_paint.emission=Color("ffb357")
	glow_paint.emission_energy_multiplier=0.39
	if not open_world:
		island(parent,12.4,7.1)
	var turf=drum(parent,-Y*0.022,12.33,12.33,0.048,"6ba135",96)
	shader_on(turf,GROUND)
	if not open_world:
		for i in 13:
			var a=i*TAU/13
			var d=rng.randf_range(24,41)
			var t=joint(parent,Vector3(sin(a)*d,rng.randf_range(-5,0.7),cos(a)*d))
			island(t,3.82,6.15)
			for j in 7:
				var sz=rng.randf_range(1.09,3.62)
				var p=Vector3(sin(j)*2,0,cos(j)*2)
				drum(t,p+Y*sz*0.46,0.93,0.05,sz,"428173",8)
		for i in 41:
			var a=i*TAU/41
			var d=rng.randf_range(21,39)
			var c=joint(parent,Vector3(sin(a)*d,rng.randf_range(-9,-3.33),cos(a)*d))
			clouds.append(c)
			for j in 4:
				orb(c,Vector3(2*j-3,rng.randf(),0),Vector3(3.48,rng.randf_range(1.98,4.53),3),"e9fbff",14)
	mill(parent,MILL)
	var mill_node=blades.get_parent()
	tall.append([mill_node,1.0,3.1])
	obstacles.append(Vector3(MILL.x,1.86,MILL.z))
	for i in 6:
		var a=(i-3)*0.076
		var stone=block(mill_node,Vector3(0,0.057,1.48+i*0.228),Vector3(1.32+0.037*i,0.102,0.208),"b99e7e" if i%2 else "dbb58d")
		stone.rotation.y=a*0.28
	for s in [-1,1]:
		basket(mill_node,Vector3(s*0.81,0,1.207))
		lamp(mill_node,Vector3(s*0.594,1.319,1.116),0.68,true)
	for i in 14:
		var a=TAU*i/14
		block(mill_node,Vector3(sin(a)*1.323,0.351,cos(a)*1.323),Vector3(0.54,0.239,0.158),"bb8664").rotation.y=a
	for i in 5:
		var r=1.41-i*0.256
		drum(mill_node,Y*(3.486+0.281*i),r,r-0.269,0.321,"db553d" if i%2 else "c44231",22)
	lodge(parent,INN)
	pool(parent)
	for v in [[-8.2,-4.31,2,1.25],[-6.7,-8.4,0,1.24],[-10.17,-0.46,1,1.09],[-8.85,5.3,3,1.03],[-3.09,-9.5,0,1.17],[0.23,-10.57,3,1.32],[2.75,-10.02,0,1.41],[7.6,-7.29,2,1.16],[9.6,-3.74,1,1.54],[9.49,2.1,0,1.18],[7.66,6.22,0,1.23],[4.11,9.45,3,1],[-4.48,9.81,2,1.17]]:
		var t=tree(parent,Vector3(v[0],0,v[1]),v[2],v[3])
		tall.append([t,v[3],2.1])
	for i in 92:
		var a=TAU*i/92
		var r=rng.randf_range(9.46,11.93)
		var sz=rng.randf_range(0.55,1.33)
		var p=Vector3(sin(a)*r,0,cos(a)*r)
		orb(parent,p,Vector3(sz,sz*rng.randf_range(0.64,1.34),sz),["37875a","87b53d","2a7960","8a9f80"][i%4],12)
	for i in 28:
		if i in [0,2,5,9,11,12,15,16,18,21,23,25,27]: continue
		if open_world and i in [3,4,6,7,8,10]: continue
		var node=joint(parent)
		node.rotation.y=i*TAU/28
		for s in [-1,1]:
			block(node,Vector3(s*1.011,0.42,9.795),Vector3(0.166,0.914,0.166),"815035")
			drum(node,Vector3(s*1.011,0.942,9.795),0.132,0.021,0.152,"f7ac57",4)
		for h in [0.32,0.68]:
			block(node,Vector3(0,h,9.799),Vector3(2.184,0.13,0.12),"bf8045")
	for i in 72:
		var p=Vector3(sin(i*2.6),0,cos(i*2.6))*rng.randf_range(1.15,8.83)
		if p.distance_to(POOL)<2.35: continue
		var a=rng.randf_range(0.049,0.114)
		orb(parent,p,Vector3(a*1.68,a*0.58,a),"cab181" if i%2 else "e9c698",9)
	for i in 20:
		var z=i*0.433+0.421
		var x=0.062*z-0.32*sin(1.1*z)
		var p=Vector3(x+sin(3.3*i)*0.384,0.009,z)
		drum(parent,p,0.273,0.244,0.032,"ceaa78" if i%2 else "ddba87",7).scale=Vector3(1.37,1,0.809)
	meadow(parent)
	for p in [Vector3(-6.2,0,-1.9),Vector3(6.71,0,-1.32),Vector3(3.08,0,6.17),Vector3(-1.62,0,6.51),Vector3(-1.72,0,-6.47),Vector3(1.618,0,-6.217)]:
		lamp_post(parent,p)
		obstacles.append(Vector3(p.x,0.39,p.z))
	ribbon(parent,Vector3(-1.72,2.66,-6.47),Vector3(1.618,2.66,-6.217),8)
	ribbon(parent,Vector3(6.71,2.62,-1.32),Vector3(8.962,3.33,-3.82),9)
	ribbon(parent,Vector3(-6.2,2.59,-1.9),Vector3(-8.064,3.3,-3.55),8)
	for i in 74:
		var p=Vector3(rng.randf_range(-9,9),rng.randf_range(0.31,2.77),rng.randf_range(-9,9))
		bits.append([star(parent,p,rng.randf_range(0.027,0.061),"!fff395"),p])
	for i in 16:
		var t=joint(parent)
		for s in [-1,1]:
			var wing=joint(t)
			for j in 2:
				orb(wing,Vector3(s*0.055,0,j*0.079),Vector3(0.08-j*0.018,0.013,0.06),["ffe898","fffadc","ff9b84"][i%3],9)
		wings.append([t,Vector3(rng.randf_range(-7,7),rng.randf_range(0.48,1.43),rng.randf_range(-4.74,6.19))])
	setup_bells(parent)

func setup_bells(parent):
	for j in SEEDS.size():
		var item=joint(parent,SEEDS[j])
		var bell=joint(item,Y*0.73)
		drum(bell,Vector3.ZERO,0.249,0.112,0.341,"ffb531",16)
		orb(bell,Y*0.133,Vector3(0.137,0.14,0.137),"ffba39")
		ring(bell,-Y*0.159,0.244,0.034,"!ffec97")
		orb(bell,-Y*0.188,Vector3.ONE*0.091,"e7553a")
		for s in [-1,1]:
			orb(bell,Vector3(s*0.109,0.286,0),Vector3(0.076,0.158,0.058),"d33426").rotation.z=-s
			star(bell,Vector3(s*0.331,s*0.11,0),0.112,"!fff09c")
		ring(item,Y*0.089,0.428,0.018,"!ffeda1")
		bells.append(item)
	npc=joint(parent,PORCH)
	drum(npc,Y*0.641,0.057,0.048,1.28,"673927",8)
	block(npc,Y*1.146,Vector3(0.809,0.549,0.106),"9f4f30")
	block(npc,Vector3(0,1.147,0.079),Vector3(0.742,0.486,0.051),"fff1bf")
	star(npc,Vector3(0,1.147,0.129),0.213,"f59423")
	npc.rotation.y=0.42

func animate(time,dt):
	super.animate(time,dt)
	blink(time)
	animate_pets(time)
	for i in fluffs.size():
		var f=fmod(time*0.242+0.2*i,1.0)
		fluffs[i].position=Vector3(-1.127+f*f*1.044,4.524+f*2.55,-0.58)
		fluffs[i].scale=Vector3.ONE*(0.028+0.381*sin(f*PI))
	for i in motes.size():
		motes[i].scale=Vector3.ONE*(0.21+fmod(time*0.47+i*0.618,1.0))
	for i in bells.size():
		var n=bells[i].get_child(0)
		n.position.y=0.753+0.119*sin(time*2.69+i)
		n.rotation.y=time*1.6
		n.rotation.z=0.21*sin(time*3.2+i)
	for i in wings.size():
		var w=wings[i][0]
		w.position=wings[i][1]+Vector3(sin(time*0.693+i),sin(time*1.888+i)*0.293,cos(time*0.66+i))
		w.rotation.y=time*0.92+i
		w.get_child(0).rotation.z=sin(time*19+i)
		w.get_child(1).rotation.z=-sin(time*19+i)
	for i in pennants.size():
		if not pennants[i].is_visible_in_tree(): continue
		pennants[i].rotation.x=0.19+0.22*sin(time*3+i*0.72)


func explorer(parent):
	var hero=super.explorer(parent)
	var b=hero.get_child(1)
	# Layered hair, satchel straps and a feather visible from the trailing camera.
	for j in range(-4,5):
		var a=j*.29
		var hair=orb(b,Vector3(.464*sin(a),1.19,-.068-.447*cos(a)),Vector3(.121,.247+.025*cos(j*4.),.083),"613434" if j%2 else "693635",12)
		hair.rotation.y=-a
		hair.rotate_object_local(Vector3.BACK,.22)
	for s in [-1,1]:
		block(b,Vector3(.19*s,.618,-.414),Vector3(.055,.25,.042),"763d28")
		block(b,Vector3(.19*s,.62,-.45),Vector3(.072,.075,.025),"ffc15c")
	orb(b,Vector3(.384,1.981,-.344),Vector3(.123,.361,.043),"65ad4c").rotation.z=-.55
	rod(b,Vector3(.247,1.782,-.412),Vector3(.505,2.204,-.396),.014,"ffe38d")
	orb(b,Vector3(.238,1.824,-.481),Vector3(.082,.082,.037),"ffb83f")
	for s in [-1,1]:
		orb(b,Vector3(0.49*s,1.239,0.116),Vector3(0.104,0.119,0.096),"f6ae85")
		orb(b,Vector3(0.498*s,1.143,0.162),Vector3.ONE*0.036,"ffbb4b")
		orb(b,Vector3(0.469*s,1.152,0.221),Vector3(0.067,0.175,0.086),"643834").rotation.z=s*0.18
		for i in 3:
			orb(b,Vector3(0.083*s,0.764-i*0.123,0.287+i*0.021),Vector3.ONE*0.023,"ffcf6b")
		var flap=orb(b,Vector3(0.291*s,0.758,0.267),Vector3(0.084,0.18,0.044),"dd5531")
		flap.rotation.z=s*0.83
	for i in 42:
		var a=i*TAU/42
		orb(b,Vector3(sin(a)*0.724,1.693-0.048*sin(a),cos(a)*0.66),Vector3(0.043,0.018,0.024),"bd7930",9).rotation.y=a
	drum(b,Y*0.497,0.354,0.339,0.08,"643527")
	block(b,Vector3(0,0.503,0.349),Vector3(0.111,0.097,0.027),"ffbf48")
	rod(b,Vector3(-0.298,0.786,0.135),Vector3(0.287,0.484,0.253),0.035,"744533")
	return hero

func get_pet_mat()->ShaderMaterial:
	if not pet_toon_mat:
		pet_toon_mat=ShaderMaterial.new()
		pet_toon_mat.shader=PET_SHADER
	return pet_toon_mat

func pet(parent,kind):
	var p_path="res://assets/models/pets/pet_%d.glb"%kind
	if ResourceLoader.exists(p_path):
		if not pet_scenes.has(kind):
			pet_scenes[kind]=load(p_path)
		var obj=joint(parent)
		shadow(obj,0.52)
		var b=joint(obj,Y*0.58)
		var model=pet_scenes[kind].instantiate()
		model.name="PetModel"
		b.add_child(model)
		var mat=get_pet_mat()
		var rig={}
		var eyes=[]
		for node in model.find_children("*","Node3D",true,false):
			if node is MeshInstance3D:
				node.material_override=mat
			var nm:String=node.name
			if nm in ["Torso","Head","EarL","EarR","WingL","WingR","FinL","FinR","ArmL","ArmR","FootL","FootR","Tail","SproutTop","Bubbles","StarHalo","Trunk","EyeL","EyeR"]:
				rig[nm]=[node,node.position,node.rotation,node.scale]
				if nm in ["EyeL","EyeR"]:
					eyes.append([node,node.scale])
		faces.append([weakref(obj),eyes])
		pet_rigs.append([weakref(obj),kind,rig])
		obj.set_meta("pet_kind",kind)
		obj.set_meta("pet_rig",rig)
		return obj
	var obj=super.pet(parent,kind)
	var b=obj.get_child(1)
	var eyes=[]
	for n in b.get_children():
		if absf(n.position.y-0.021)<0.001 or absf(n.position.y-0.052)<0.001: eyes.append([n,n.scale])
	faces.append([weakref(obj),eyes])
	for s in [-1,1]:
		orb(b,Vector3(s*0.194,-0.011,0.547),Vector3(0.031,0.022,0.01),"784857")
		orb(b,Vector3(s*0.219,-0.001,0.547),Vector3.ONE*0.009,"!ffffff")
		for j in 3:
			orb(b,Vector3(s*(0.261+j*0.043),-0.054,0.507-j*0.009),Vector3(0.006,0.018,0.006),"ec6565").rotation.z=-0.31
	match kind:
		0:
			for i in 10:
				var a=TAU*i/10
				var leaf=orb(b,Vector3(sin(a)*0.386,-0.292,cos(a)*0.418),Vector3(0.122,0.059,0.174),"209764" if i%2 else "3abe69")
				leaf.rotation.y=a
				leaf.rotate_object_local(Vector3.RIGHT,0.14)
			star(b,Vector3(0,-0.298,0.576),0.101,"ffbf56")
			bloom(b,Vector3(-0.189,0.512,0.214),0.726,"fff3c7")
		1:
			for s in [-1,1]:
				orb(b,Vector3(0.17*s,-0.339,0.461),Vector3(0.141,0.103,0.083),"dc3453").rotation.z=s*0.36
				orb(b,Vector3(0.49*s,-0.071,0.166),Vector3(0.1,0.149,0.134),"ffeadd")
			orb(b,Vector3(0,-0.318,0.514),Vector3.ONE*0.081,"ffce43")
			for j in 3:
				orb(b,Vector3(0.096*(j-1),0.319,0.381),Vector3(0.084,0.101,0.059),"ffbfc0").rotation.z=-0.41
		2:
			for s in [-1,1]:
				for i in 3:
					orb(b,Vector3(s*(0.459+i*0.05),0.106,-0.258+i*0.135),Vector3.ONE*(0.042+i*0.009),"c1faff")
				orb(b,Vector3(0.517*s,-0.022,0.071),Vector3(0.336,0.077,0.183),"3581e4").rotation.z=s*0.47
			for j in 4:
				orb(b,Vector3(sin(j*4)*0.18,0.719+0.084*j,-0.082),Vector3.ONE*(0.083-j*0.013),"!a2eeffbc")
		3:
			for s in [-1,1]:
				for i in 3:
					orb(b,Vector3(s*(0.488+0.049*i),-0.072+i*0.056,-0.089*i),Vector3(0.095,0.116,0.334),"cf5527" if i%2 else "ff8127").rotation.z=-s*0.88
				orb(b,Vector3(s*0.402,0.29,0.156),Vector3(0.079,0.243,0.103),"ef7128").rotation.z=-s*0.644
			star(b,Vector3(0,0.309,0.449),0.111,"fff6ae")
	return obj

func npc_char(parent,kind:int):
	var n_path="res://assets/models/npcs/npc_%d.glb"%kind
	if not ResourceLoader.exists(n_path):
		return super.explorer(parent)
	if not npc_scenes.has(kind):
		npc_scenes[kind]=load(n_path)
	var obj=joint(parent)
	shadow(obj,0.51)
	var b=joint(obj)
	var model=npc_scenes[kind].instantiate()
	model.name="NpcModel"
	b.add_child(model)
	var mat=get_pet_mat()
	var leg_l:Node3D=null
	var leg_r:Node3D=null
	var arm_l:Node3D=null
	var arm_r:Node3D=null
	var eyes=[]
	for node in model.find_children("*","Node3D",true,false):
		if node is MeshInstance3D:
			node.material_override=mat
		var nm:String=node.name
		if nm=="LegL": leg_l=node
		elif nm=="LegR": leg_r=node
		elif nm=="ArmL": arm_l=node
		elif nm=="ArmR": arm_r=node
		elif nm in ["EyeL","EyeR"]:
			eyes.append([node,node.scale])
	# Keep child 0 = LegL and child 1 = LegR so town.gd promenade() swings legs smoothly!
	if leg_l:
		leg_l.reparent(b,true)
		b.move_child(leg_l,0)
	if leg_r:
		leg_r.reparent(b,true)
		b.move_child(leg_r,1 if leg_l else 0)
	if not eyes.is_empty():
		faces.append([weakref(obj),eyes])
	obj.set_meta("glb_npc",kind)
	obj.set_meta("npc_arms",[arm_l,arm_r])
	return obj

func animate_pets(time:float):
	for i in range(pet_rigs.size()-1,-1,-1):
		var entry=pet_rigs[i]
		var ref_obj=entry[0].get_ref()
		if not ref_obj:
			pet_rigs.remove_at(i)
			continue
		if not ref_obj.is_visible_in_tree() or not ref_obj.get_child(1).get_child(0).visible: continue
		var kind:int=entry[1]
		var rig:Dictionary=entry[2]
		var ph:float=time+float(i)*1.17
		match kind:
			4,5,6,7:
				if rig.has("Tail"): rig.Tail[0].rotation.y=.48*sin(ph*3.7)
				for key in ["EarL","EarR","FinL","FinR","WingL","WingR"]:
					if not rig.has(key): continue
					var direction=-1.0 if key.ends_with("L") else 1.0
					if key.begins_with("Wing"):
						rig[key][0].rotation.y=direction*(.38+.47*sin(ph*12.))
					else: rig[key][0].rotation.z=direction*sin(ph*4.1)*(.26 if kind==6 else .146)
			0:
				for side in [["EarL",-1.0],["EarR",1.0]]:
					if rig.has(side[0]):
						var e=rig[side[0]]
						var twitch:float=pow(maxf(0.0,sin(ph*1.7+side[1]*0.9)),10.0)*0.18
						e[0].rotation.z=e[2].z+side[1]*(0.05+sin(ph*3.6+side[1]*0.5)*0.08+twitch)
						e[0].rotation.x=e[2].x+sin(ph*2.4)*0.05
				if rig.has("Head"):
					var h=rig["Head"]
					h[0].rotation.z=h[2].z+sin(ph*1.9)*0.07
					h[0].rotation.y=h[2].y+cos(ph*1.4)*0.06
				for side in [["ArmL",-1.0],["ArmR",1.0]]:
					if rig.has(side[0]):
						var a=rig[side[0]]
						a[0].rotation.z=a[2].z+side[1]*(0.06+sin(ph*3.3+side[1]*0.8)*0.16)
						a[0].rotation.x=a[2].x+sin(ph*3.3-side[1]*0.7)*0.14
				if rig.has("Tail"):
					var t=rig["Tail"]
					t[0].rotation.y=t[2].y+sin(ph*4.2)*0.28
					t[0].rotation.x=t[2].x+sin(ph*2.6)*0.08
				if rig.has("StarHalo"):
					var sh=rig["StarHalo"]
					sh[0].position.y=sh[1].y+sin(ph*2.8)*0.035
					sh[0].rotation.y=ph*1.15
			14:
				if rig.has("SproutTop"):
					var p=rig["SproutTop"]
					p[0].rotation.z=p[2].z+sin(ph*3.1)*0.11
					p[0].rotation.x=p[2].x+cos(ph*2.4)*0.07
				if rig.has("Tail"):
					var t=rig["Tail"]
					t[0].rotation.y=t[2].y+sin(ph*3.8)*0.22
				for side in [["ArmL",-1.0],["ArmR",1.0]]:
					if rig.has(side[0]):
						var a=rig[side[0]]
						a[0].rotation.z=a[2].z+side[1]*sin(ph*2.8)*0.14
			1:
				for side in [["EarL",-1.0],["EarR",1.0]]:
					if rig.has(side[0]):
						var e=rig[side[0]]
						e[0].rotation.z=e[2].z+side[1]*(0.06+sin(ph*3.4+side[1]*0.6)*0.11)
						e[0].rotation.x=e[2].x+sin(ph*2.1)*0.06
				if rig.has("Tail"):
					var t=rig["Tail"]
					t[0].rotation.y=t[2].y+sin(ph*5.2)*0.20
			2:
				for side in [["FinL",-1.0],["FinR",1.0]]:
					if rig.has(side[0]):
						var fn=rig[side[0]]
						fn[0].rotation.z=fn[2].z+side[1]*sin(ph*3.2)*0.28
				if rig.has("Tail"):
					var t=rig["Tail"]
					t[0].rotation.x=t[2].x+sin(ph*3.2-0.7)*0.22
				if rig.has("Bubbles"):
					var bu=rig["Bubbles"]
					bu[0].position.y=bu[1].y+sin(ph*2.6)*0.08
					bu[0].rotation.y=ph*0.9
			3:
				for side in [["WingL",-1.0],["WingR",1.0]]:
					if rig.has(side[0]):
						var w=rig[side[0]]
						w[0].rotation.z=w[2].z+side[1]*(0.12+sin(ph*7.2)*0.38)
				if rig.has("Tail"):
					var t=rig["Tail"]
					t[0].rotation.x=t[2].x+sin(ph*4.0)*0.15
				if rig.has("Head"):
					var h=rig["Head"]
					h[0].rotation.z=h[2].z+sin(ph*2.3)*0.06
			8:
				if rig.has("Trunk"):
					var tr=rig["Trunk"]
					tr[0].rotation.x=tr[2].x+sin(ph*2.8)*0.20
				for side in [["EarL",-1.0],["EarR",1.0]]:
					if rig.has(side[0]):
						var e=rig[side[0]]
						e[0].rotation.y=e[2].y+side[1]*sin(ph*2.2)*0.16
				if rig.has("SproutTop"):
					var sp=rig["SproutTop"]
					sp[0].rotation.z=sp[2].z+sin(ph*3.1)*0.12
				if rig.has("Tail"):
					var t=rig["Tail"]
					t[0].rotation.y=t[2].y+sin(ph*3.4)*0.18
			9:
				if rig.has("Torso"):
					var bo=rig["Torso"]
					bo[0].position.y=bo[1].y+sin(ph*2.9)*0.05
					bo[0].rotation.z=bo[2].z+sin(ph*2.9)*0.07
				for side in [["FinL",-1.0],["FinR",1.0]]:
					if rig.has(side[0]):
						var fn=rig[side[0]]
						fn[0].rotation.z=fn[2].z+side[1]*sin(ph*4.2)*0.28
				if rig.has("Tail"):
					var t=rig["Tail"]
					t[0].rotation.y=t[2].y+sin(ph*5.0)*0.34
				if rig.has("Bubbles"):
					var bu=rig["Bubbles"]
					bu[0].rotation.y=ph*1.05
			10:
				if rig.has("Head"):
					var h=rig["Head"]
					h[0].rotation.x=h[2].x+sin(ph*2.0)*0.08
					h[0].rotation.z=h[2].z+sin(ph*1.5)*0.05
				if rig.has("SproutTop"):
					var sp=rig["SproutTop"]
					sp[0].rotation.z=sp[2].z+sin(ph*2.9)*0.14
				if rig.has("Tail"):
					var t=rig["Tail"]
					t[0].rotation.y=t[2].y+sin(ph*3.6)*0.20
			11:
				if rig.has("Head"):
					var h=rig["Head"]
					h[0].rotation.x=h[2].x+sin(ph*2.1)*0.08
				if rig.has("Tail"):
					var t=rig["Tail"]
					t[0].rotation.y=t[2].y+sin(ph*4.4)*0.18
			12:
				for side in [["EarL",-1.0],["EarR",1.0]]:
					if rig.has(side[0]):
						var e=rig[side[0]]
						e[0].rotation.z=e[2].z+side[1]*(0.05+sin(ph*3.2)*0.09)
				if rig.has("Head"):
					var h=rig["Head"]
					h[0].rotation.z=h[2].z+sin(ph*2.2)*0.07
				if rig.has("Tail"):
					var t=rig["Tail"]
					t[0].rotation.y=t[2].y+sin(ph*3.8)*0.24
			13:
				if rig.has("Head"):
					var h=rig["Head"]
					h[0].position.y=h[1].y+sin(ph*2.8)*0.06
					var k_b:=1.0+0.06*sin(ph*2.8)
					h[0].scale=Vector3(h[3].x*(1.0/sqrt(k_b)),h[3].y*k_b,h[3].z*(1.0/sqrt(k_b)))
				for side in [["FinL",-1.0],["FinR",1.0]]:
					if rig.has(side[0]):
						var fn=rig[side[0]]
						fn[0].rotation.x=fn[2].x+sin(ph*3.4+side[1]*0.5)*0.16
				if rig.has("Tail"):
					var t=rig["Tail"]
					t[0].rotation.x=t[2].x+sin(ph*3.4)*0.14
			15:
				for side in [["WingL",-1.0],["WingR",1.0]]:
					if rig.has(side[0]):
						var w=rig[side[0]]
						w[0].rotation.z=w[2].z+side[1]*(0.04+sin(ph*3.1)*0.16)
						w[0].rotation.y=w[2].y+side[1]*cos(ph*2.2)*0.10
				for side in [["EarL",-1.0],["EarR",1.0]]:
					if rig.has(side[0]):
						var e=rig[side[0]]
						e[0].rotation.z=e[2].z+side[1]*sin(ph*3.4)*0.08
				if rig.has("Head"):
					var h=rig["Head"]
					h[0].rotation.y=h[2].y+sin(ph*1.8)*0.08
					h[0].rotation.z=h[2].z+cos(ph*1.5)*0.04
				if rig.has("Tail"):
					var t=rig["Tail"]
					t[0].rotation.y=t[2].y+sin(ph*4.0)*0.24
					t[0].rotation.x=t[2].x+sin(ph*2.6)*0.08

func crown(pet_node):
	var peak=joint(pet_node.get_child(1),Y*1.051)
	ring(peak,Vector3.ZERO,0.244,0.031,"ffdb79")
	for i in 5:
		var a=TAU*i/5
		var q=Vector3(sin(a)*0.245,0.094,cos(a)*0.245)
		drum(peak,q,0.079,0.018,0.193,"f6ab33",5)
		orb(peak,q+Y*0.1,Vector3.ONE*0.047,"ffdb79")
	star(peak,Vector3(0,0.09,0.316),0.085,"!ffffd5")

func light_festival(u):
	for j in bits.size():
		for n in bits[j][0].get_children():
			n.scale=Vector3(0.016,0.049,0.017)*(1.0+u*0.84)
	for c in fluffs: c.visible=u<0.55

func blink(time):
	for i in range(faces.size()-1,-1,-1):
		var face=faces[i]
		if not face[0].get_ref():
			faces.remove_at(i)
			continue
		var k=smoothstep(0.0,0.106,abs(fmod(time+i*0.64,3.59)-2.36))
		for eye in face[1]:
			eye[0].scale.y=eye[1].y*maxf(0.12,k)


func burst(area,k):
	var colors=["!7dffc3","!ff9ac9","!71e5ff","!ff954c"]
	for j in 18:
		var a=TAU*j/18
		var offset=Vector3(0,cos(a),sin(a))*0.56
		var p=Vector3(-1.66,1.16,0.42)+offset
		var ball=orb(area,p,Vector3(0.149,0.064,0.067),colors[k],8)
		var tw=ball.create_tween()
		tw.tween_interval(j*0.004)
		tw.tween_property(ball,"position",Vector3(1.81,1.01,0.49)+offset*0.44,0.173)
		tw.set_parallel(true)
		tw.tween_property(ball,"position",Vector3(1.99,1.16,0.61)+Vector3(cos(a),sin(a),0.21)*1.64,0.29).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(ball,"scale",Vector3.ONE*0.005,0.25)
		tw.chain().tween_callback(ball.queue_free)

