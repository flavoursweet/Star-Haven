extends RefCounted

# A short, interruptible interaction. No progression or currency is tied to it.
var g
var effect
var active=false
var playing=false
var elapsed=0.
var start_pet:Vector3
var target:Vector3
var home:Vector3
var focus_offset=Vector3.ZERO

func cancel():
	if not active: return
	active=false
	effect.hide()
	effect.queue_free()
	focus_offset=Vector3.ZERO
	g.life.trail.clear()
	g.life.trail_timer=0.

func start(id):
	cancel()
	active=true
	playing=id==13
	elapsed=0.
	effect=g.art.joint(g)
	home=g.hero.position
	start_pet=g.buddy.position
	if playing:
		var center=g.wb_world(g.art.STOPS[8][1])
		# Pick a clear throw across the screen even after the player turns the camera.
		var side=Vector3(cos(g.orbit),0,-sin(g.orbit))
		var best=-1.
		target=center
		for offset in [Vector3(2.,0,-1.85),Vector3(-1.65,0,1.95),Vector3(1.84,0,1.75),Vector3(-1.,0,-1.7)]:
			var candidate=center+offset
			var delta=candidate-home
			var score=absf(delta.dot(side))+.15*delta.length()
			if score<=best or not g.clear_line_local(start_pet-g.WINDBELL_ORIGIN,candidate-g.WINDBELL_ORIGIN): continue
			best=score
			target=candidate
		target.y=g.sample_stand_y(target.x,target.z)
		g.art.orb(effect,Vector3.ZERO,Vector3.ONE*.206,"ef5344",12)
		g.art.orb(effect,Vector3.ZERO,Vector3(.216,.09,.216),"fff3b5",12)
		g.hero.rotation.y=atan2(target.x-home.x,target.z-home.z)
		g.info("接住！",1.2)
		g.chime(660)
	else:
		effect.position=g.wb_world(g.art.STOPS[9][1])
		for i in 6:
			var bug=g.art.joint(effect)
			for side in [-1,1]:
				g.art.orb(bug,Vector3(side*.079,0,0),Vector3(.095,.026,.135),["!ffcf63","!ff9bb8","!96ecff"][i%3],8)
		g.info("花影小园  ·  和伙伴听一会儿风铃吧",3.)
		g.chime(784)
	tick(0.)

func tick(dt):
	if not active: return
	if g.hero.position.distance_to(home)>.1 or g.mode!="island":
		cancel()
		return
	elapsed+=dt
	if not playing:
		focus_offset=(effect.position-home)*.34*sin(PI*elapsed/8.)
		for i in effect.get_child_count():
			var bug=effect.get_child(i)
			var a=elapsed*1.36+i*2.4
			bug.position=Vector3(sin(a)*1.6,.97+.54*cos(a*1.6),cos(a)*1.25)
			bug.rotation.y=a
			bug.scale=Vector3(.6+.39*sin(a*12.),1.,1.)*clampf(8.-elapsed,0.,1.)
		if elapsed>=8.: cancel()
		return
	var pet=g.buddy
	var t=clampf((elapsed-.12)/.94,0.,1.)
	var back=smoothstep(1.22,2.45,elapsed)
	var dest=home+home.direction_to(target)*1.24
	pet.position=start_pet.lerp(target,t).lerp(dest,back)
	pet.rotation.y=atan2(target.x-start_pet.x,target.z-start_pet.z) if elapsed<1.15 else atan2(home.x-target.x,home.z-target.z)
	pet.get_child(1).position.y=.66+.16*absf(sin(elapsed*11.))
	if elapsed<.72:
		var u=elapsed/.72
		var hand=home+Vector3.UP*1.35+home.direction_to(target)*.44
		effect.position=hand.lerp(target+Vector3.UP*.21,u)+Vector3.UP*(5.6*u*(1.-u))
	elif elapsed<1.06:
		var u=(elapsed-.72)/.34
		effect.position=target+Vector3.UP*(.21+1.6*u*(1.-u))
	else:
		effect.position=pet.position+Vector3(sin(pet.rotation.y)*.53,.62,cos(pet.rotation.y)*.53)
	effect.rotation.x=elapsed*9.
	if elapsed>=2.5:
		cancel()
		g.chime(988)
		g.info("好棒！伙伴把球带回来了。",2.)

