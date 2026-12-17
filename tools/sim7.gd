extends SceneTree
const Growth=preload("res://core/growth.gd")
const B=preload("res://core/battle_engine.gd")
const D=Growth.D
var b=B.new()
func fight(r,k):
	b.begin(r,k)
	while not b.finished and b.turn<24:
		while not b.finished and b.energy>0:
			var best=-1
			var score=-1.
			for i in 6:
				if not b.can_cast(i): continue
				var sk=b.player.skills[i]
				var raw=b.damage(b.player,b.enemy,sk)*sk.hits
				var value=float(raw)
				if raw>=b.enemy.hp+b.enemy.shield: value+=100
				if sk.effect=="drain": value+=mini(b.player.max_hp-b.player.hp,ceili(raw*.3))
				if sk.effect=="burn" and not b.enemy.statuses.has("burn"): value+=5
				if sk.effect=="poison": value+=6
				if sk.effect=="vulnerable" and not b.enemy.statuses.has("vulnerable"): value+=b.player.atk
				if sk.effect=="energy": value+=float(b.player.atk)*1.2
				if sk.effect=="strength" and b.turn==0: value+=10
				var denom=maxf(0.5,float(sk.cost))
				if value/denom>score:
					best=i
					score=value/denom
			if best<0: break
			b.execute_turn(best)
		if not b.finished: b.end_turn()
	return b.won
func _initialize():
	for k in D.ROSTER_IDS:
		var wins=0
		var rounds=0
		for n in 100:
			var r=Growth.new()
			r.rng.seed=1000+n
			r.setup(null)
			var p=r.captain()
			while p.level<D.LEVELS[k]: r.gain(p,D.need(p.level))
			b.rng.seed=3000+n
			if fight(r,k): wins+=1
			rounds+=b.turn+1
		print(k," ",D.SPEC[k][0]," ",wins,"/100 avg ",rounds/100.)
	var results=[]
	for n in 100:
		var r=Growth.new()
		r.rng.seed=2000+n
		r.setup(null)
		b.rng.seed=5000+n
		var p=r.captain()
		for i in 100:
			var k=1
			for j in D.LEVELS:
				if j!=15 and D.LEVELS[j]<=p.level and D.LEVELS[j]>D.LEVELS[k]: k=j
			var won=fight(r,k)
			p.hp=b.player.hp
			if won:
				r.wins+=1
				r.gain(p,D.reward(p.level,D.LEVELS[k]))
				r.reroll(k,20)
			elif p.hp<=0: r.revive_after_wipe()
			if p.level>=16:
				results.append(i+1)
				break
	results.sort()
	print("Runs to level 16 ",results.size()," median ",results[results.size()/2] if results else 0)
	quit()
