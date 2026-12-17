extends SceneTree
const Growth=preload("res://core/growth.gd")
const Journal=preload("res://core/town_journal.gd")
const B=preload("res://core/battle_engine.gd")
const D=Growth.D
const WILD=[1,2,3,9,8,10,11,12,13]
const N=100
var b=B.new()
var policy="adaptive"

func roster(levels,n):
	var r=Growth.new()
	r.rng.seed=2000+n
	r.setup(Journal.new())
	var p=r.captain()
	while p.level<levels[0]: r.gain(p,D.need(p.level))
	for i in range(1,levels.size()): r.add(i+1,levels[i],1)
	b.rng.seed=5000+n
	return r

# Attack-first, no items. Switch only on knockout.
func fight(r,k):
	b.begin(r,k,false,k==15)
	while not b.finished and b.turn<24:
		if b.player.hp<=0:
			for id in b.party:
				if b.can_switch(id):
					b.switch_to(id)
					break
			if b.player.hp<=0: return false
		for action in 10:
			var best=-1
			var score=0.
			for i in 6:
				if not b.can_cast(i): continue
				if policy!="adaptive" and i>2: continue
				var sk=b.player.skills[i]
				if policy=="signature_first" and i==2:
					best=i
					break
				var raw=b.damage(b.player,b.enemy,sk)*b._skill_hits(b.player,b.enemy,sk)
				var v=float(raw)
				if raw>=b.enemy.hp+b.enemy.shield: v+=100
				if raw>0: v+=0.3*b.guard_value(b.player,sk)
				if sk.key in ["fire","venom","crack"]: v+=3
				if sk.key=="gather" and b.turn_total_energy<D.TURN_ENERGY_CAP: v+=12
				v/=maxf(.5,sk.cost)
				if v>score:
					best=i
					score=v
			if best<0: break
			b.execute_turn(best)
			if b.finished or b.player.hp<=0: break
		if not b.finished and b.player.hp>0: b.end_turn()
	return b.won

func sample(k,levels):
	var wins=0
	for n in N:
		var r=roster(levels,n)
		r.wins=1
		if fight(r,k): wins+=1
	print(D.SPEC[k][0]," Lv",B.GATE_LEVEL if k==15 else D.LEVELS[k]," vs ",levels," ",wins,"/",N)

# Ignore respawn time. One starter, zero gold, no quests or consumables.
func route(old,clinic,skip):
	var counts=[]
	var stuck={}
	var visits=0
	for n in N:
		var r=roster([1],n)
		var p=r.captain()
		for i in 100:
			var k=1
			for j in WILD:
				if j in skip: continue
				if D.LEVELS[j]<=p.level: k=j
			var won=fight(r,k)
			p.hp=b.player.hp
			if won:
				r.wins+=1
				r.journal.gold+=clampi(2+ceili(b.enemy.level*.4),3,8)
				var before=p.level
				r.gain(p,D.reward(p.level,b.enemy.level))
				if old and p.level>before: p.hp=D.get_pet(p.kind,p.level).hp
				r.reroll(k,20)
			elif p.hp<=0: r.revive_after_wipe()
			if p.level>=16:
				counts.append(i+1)
				break
			if clinic and r.journal.gold>=5 and p.hp<D.get_pet(p.kind,p.level).hp*.75:
				r.treat_all()
				visits+=1
		if p.level<16: stuck[p.level]=stuck.get(p.level,0)+1
	counts.sort()
	print("policy=",policy," old=",old," clinic=",clinic," skip=",skip," reached16=",counts.size()," median=",counts[counts.size()/2] if counts else "-"," p90=",counts[ceili(.9*counts.size())-1] if counts else "-"," stopped=",stuck," visits/run=",float(visits)/N)

func _initialize():
	for k in WILD: sample(k,[D.LEVELS[k]])
	for team in [[12],[16],[12,8],[14,10],[10,7,5],[12,8,6],[14,10,8],[16,12,10]]: sample(15,team)
	route(false,false,[])
	route(true,false,[])
	route(false,true,[])
	route(false,true,[11])
	route(false,false,[11])
	policy="hit_first"
	route(false,false,[])
	route(false,true,[])
	policy="signature_first"
	route(false,false,[])
	route(false,true,[])
	quit()
