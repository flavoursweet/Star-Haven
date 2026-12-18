extends RefCounted
const D=preload("res://core/battle_data.gd")
const ITEMS={
	"fruit1":["小经验果",30,20],"fruit2":["中经验果",80,60],"fruit3":["大经验果",150,120],
	"ball1":["普通星灵球",20,1.],"ball2":["高级星灵球",50,1.5],"ball3":["特级星灵球",120,2.],
	"hp1":["小生命药水",15,12],"hp2":["中生命药水",35,30],"hp3":["大生命药水",65,60],
	"en1":["小星能药水",20,1],"en2":["中星能药水",45,2],"en3":["大星能药水",80,3]}
const QUALITY_COST=[60,180]
const MISS_RATE=[25,10,0]
const WEIGHTS=[[400,180,60,9,1],[350,250,150,45,5],[150,300,300,160,40]]
var pets={}
var team=[]
var next_id=1
var stock={"ball1":5,"hp1":2,"en1":1}
var spawn={}
var rng=RandomNumberGenerator.new()
var journal
var wins=0
var rotation=0

func setup(j):
	journal=j
	add(0,1,2)
	for k in D.LEVELS: reroll(k,0)

func reroll(k,delay):
	var r=rng.randi_range(1,100)
	spawn[k]={"quality":0 if r<=50 else (1 if r<=90 else 2),"ready":int(Time.get_unix_time_from_system())+delay}

func available(k):
	return Time.get_unix_time_from_system()>=spawn[k].ready

func restore(c,old,selected):
	if c.has_section_key("growth","pets"):
		for key in ["pets","team","next_id","stock","spawn","wins","rotation"]:
			set(key,c.get_value("growth",key,get(key)))
		for k in D.LEVELS:
			if not spawn.has(k): reroll(k,0)
		for p in pets.values():
			var full=D.get_pet(p.kind,p.level).hp
			p.hp=clampi(p.get("hp",full),0,full)
	else:
		for k in old:
			if k!=0: add(k,1,1)
		for uid in pets:
			if pets[uid].kind==selected: lead(uid)

func store(c):
	for key in ["pets","team","next_id","stock","spawn","wins","rotation"]:
		c.set_value("growth",key,get(key))

func add(k,lv,q):
	var id=next_id
	next_id+=1
	var p={"uid":id,"kind":k,"q":q,"level":1,"xp":0,"hp":D.get_pet(k).hp,"known":[],"slots":[],"miss":[],"streak":0,"locked":k==0}
	pets[id]=p
	learn(p,D.SPEC[k][5])
	if team.size()<3: team.append(id)
	while p.level<lv: gain(p,D.need(p.level))
	return p

func lead(id):
	if id not in pets: return
	team.erase(id)
	team.push_front(id)
	if team.size()>3: team.pop_back()

func captain():
	return pets[team[0]]

func learn(p,key):
	if key in p.known: return
	p.known.append(key)
	if p.slots.size()<4: p.slots.append(key)

func pending(p):
	return p.get("choices",[])

func reserved(p,key):
	for group in pending(p):
		if key in group.cards: return true
	return false

func roll(p,node):
	var pool=D.pool(p.kind).filter(func(k): return k not in p.known and not reserved(p,k))
	if pool.is_empty(): return "技能池已学完"
	if p.streak<1 and rng.randi_range(1,100)<=MISS_RATE[p.q]:
		p.streak+=1
		p.miss.append(node)
		return "本次未领悟"
	var cards=[]
	for i in mini(3,pool.size()):
		var buckets=[[],[],[],[],[]]
		for key in pool: buckets[D.MOVES[key][1]].append(key)
		var total=0
		for j in 5:
			if buckets[j]: total+=WEIGHTS[p.q][j]
		var draw=rng.randi_range(1,total)
		for j in 5:
			if buckets[j].is_empty(): continue
			draw-=WEIGHTS[p.q][j]
			if draw<=0:
				var key=buckets[j][rng.randi_range(0,buckets[j].size()-1)]
				cards.append(key)
				pool.erase(key)
				break
	p.streak=0
	if not p.has("choices"): p.choices=[]
	p.choices.append({"node":node,"cards":cards})
	return "有新技能待选"

func choose(p,key):
	if pending(p).is_empty() or key not in p.choices[0].cards or key in p.known: return false
	p.choices.pop_front()
	learn(p,key)
	return true

func reward_book(index,elite=false):
	var list=[]
	for key in D.pool(captain().kind):
		if D.MOVES[key][1]>=(2 if elite else 1) and key not in captain().known and not reserved(captain(),key) and stock.get(key,0)==0: list.append(key)
	var key=list[index%list.size()] if list else ("reset" if elite else "compress")
	stock[key]=stock.get(key,0)+1
	return key

func gain(p,amount):
	var before=p.level
	var log=[]
	p.xp+=amount
	while p.xp>=D.need(p.level):
		p.xp-=D.need(p.level)
		p.level+=1
		if p.level in D.NODES: log.append(roll(p,p.level))
	if p.level>before and p.hp>0:
		var old_max:int=D.get_pet(p.kind,before).hp
		var new_max:int=D.get_pet(p.kind,p.level).hp
		p.hp=mini(new_max,p.hp+maxi(0,new_max-old_max))
	return "、".join(log)

func price(key):
	if key in ITEMS: return ITEMS[key][1]
	return [100,150,220,300,400][D.MOVES[key][1]]

func item_name(key):
	return ITEMS[key][0] if key in ITEMS else "技能书 · "+D.MOVES[key][0]

func offers():
	var result=ITEMS.keys()
	var rare=[]
	for key in D.MOVES:
		if D.SPEC.values().any(func(row): return row[5]==key): continue
		var rarity=D.MOVES[key][1]
		if rarity in [0,1]: result.append(key)
		if rarity>=2: rare.append(key)
	result.append(rare[rotation%rare.size()])
	return result

func buy(key):
	if key not in offers() or journal.gold<price(key): return "金币不够或已下架"
	journal.gold-=price(key)
	stock[key]=stock.get(key,0)+1
	return "购入 "+item_name(key)

func use(p,key):
	if stock.get(key,0)<1: return "库存不足"
	if key.begins_with("fruit"):
		stock[key]-=1
		return "经验 +%d  "%ITEMS[key][2]+gain(p,ITEMS[key][2])
	if key not in D.pool(p.kind): return "这只星灵不能学习"
	if reserved(p,key): return "请先完成技能领悟"
	if key in p.known: return "已经学会了"
	stock[key]-=1
	learn(p,key)
	return "已学会 "+D.MOVES[key][0]

func promote(uid:int,expected:int,persist:Callable)->bool:
	if uid not in pets or expected<0 or expected>=QUALITY_COST.size(): return false
	var pet=pets[uid]
	var cost=QUALITY_COST[expected]
	if pet.q!=expected or journal.gold<cost: return false
	pet.q+=1
	journal.gold-=cost
	if persist.call(): return true
	pet.q=expected
	journal.gold+=cost
	return false

func release_price(p)->int:
	var stats=D.get_pet(p.kind,p.level)
	var score:int=stats.atk+stats.def+floori(stats.max_hp/8.0)+floori((stats.crit+stats.dodge)/4.0)
	return [8,16,55][p.q]+clampi(score-7,0,35)

func release(id):
	if id not in pets or id in team or pets[id].locked or pets[id].kind==0: return "请先解除锁定并移出队伍"
	var pay=release_price(pets[id])
	journal.gold+=pay
	pets.erase(id)
	return "研究补贴 +%d 金币"%pay

const CLINIC_PRICE=5

func revive_after_wipe():
	for p in pets.values():
		p.hp=maxi(p.hp,ceili(D.get_pet(p.kind,p.level).hp*.5))

func needs_treatment():
	for p in pets.values():
		if p.hp<D.get_pet(p.kind,p.level).hp: return true
	return false

func treat_all():
	if not needs_treatment(): return "全部星灵已满血，没有扣费。"
	if journal.gold<CLINIC_PRICE: return "金币不够，还差 %d 枚。"%(CLINIC_PRICE-journal.gold)
	journal.gold-=CLINIC_PRICE
	for p in pets.values():
		p.hp=D.get_pet(p.kind,p.level).hp
	return "全部星灵已回满生命，花费 %d 金币。"%CLINIC_PRICE

func catch_chance(key,hp,max_hp):
	var ratio=float(hp)/max_hp
	var curve=[[0.,85.],[.1,70.],[.25,55.],[.5,35.],[.75,20.],[1.,10.]]
	var rate=85.
	if hp>1:
		for i in range(1,curve.size()):
			var a=curve[i-1]
			var b=curve[i]
			if ratio<=b[0]:
				rate=remap(ratio,a[0],b[0],a[1],b[1])
				break
	return mini(95,roundi(rate*ITEMS[key][2]))

func capture(k,lv):
	var drop=0
	if lv<=3: drop=rng.randi_range(0,1)
	elif lv<=7: drop=rng.randi_range(1,2)
	elif lv<=12: drop=rng.randi_range(1,3)
	else: drop=rng.randi_range(2,4)
	return add(k,maxi(1,lv-drop),spawn[k].quality)

