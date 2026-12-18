extends SceneTree
const Growth=preload("res://core/growth.gd")
const Engine5=preload("res://core/battle_engine.gd")
func _initialize():
	for k in [1,2,3,8,9,10,11,12,13]:
		var wins=0
		var turns=0
		for n in 100:
			var g=Growth.new()
			g.rng.seed=1000+n
			g.setup(null)
			var b=Engine5.new()
			b.rng.seed=3000+n
			var p=g.captain()
			while p.level<g.D.LEVELS[k]: g.gain(p,g.D.need(p.level))
			b.begin(g,k)
			while not b.finished and b.turn<40:
				if b.energy==0:
					b.end_turn()
					continue
				var best=0
				for i in 6:
					if not b.can_cast(i): continue
					var sk=b.player.skills[i]
					var prev=b.player.skills[best]
					if b.damage(b.player,b.enemy,sk)*sk.hits>b.damage(b.player,b.enemy,prev)*prev.hits: best=i
				b.execute_turn(best)
			if b.won: wins+=1
			turns+=b.turn
		print(k," win% ",wins," avg ",turns/100.)
	distribution()
	quit()

# End-to-end acquisition, without rerolling identical learned moves.
func distribution():
	var r=Growth.new()
	r.rng.seed=321
	r.setup(null)
	var totals=[0,0,0]
	var rare=[0,0,0]
	var misses=[0,0,0]
	var levels=[0,0,0]
	var price_sum=0
	for i in 10000:
		r.reroll(13,0)
		var a=r.capture(13,15)
		var q=a.q
		totals[q]+=1
		levels[q]+=a.level
		var high=false
		for key in a.known:
			if r.D.MOVES[key][1]>=3: high=true
		if high: rare[q]+=1
		misses[q]+=a.miss.size()
		price_sum+=r.release_price(a)
		r.pets.erase(a.uid)
		r.team.erase(a.uid)
	print("Quality ",totals," epic or better ",rare," missed nodes ",misses," subsidy avg ",price_sum/10000.)
	for lv in [1,5,10,15]:
		var battles=0
		var xp=0
		var level=1
		while level<16:
			var foe=1
			for k in r.D.LEVELS:
				var candidate=r.D.LEVELS[k]
				if candidate<=mini(lv,level): foe=maxi(foe,candidate)
			xp+=r.D.reward(level,foe)
			battles+=1
			while xp>=r.D.need(level):
				xp-=r.D.need(level)
				level+=1
		print("enemy ceiling ",lv," battles to 16 ",battles)
