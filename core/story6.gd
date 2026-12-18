extends RefCounted

enum { MARKET, RABBIT, PAYMENT, LAB, DELIVERY, RECEIPT, DONE }
const OBJECTIVES=["去果香集市找小敏","击败或收服桃桃兔","找小敏领工钱","找小莹打听活儿","给彩票店老板送货","把收条交给小莹","两份差事已完成"]
const CONTACT=[1,-1,1,0,5,0,-1]
const D=preload("res://core/battle_data.gd")
const BATCH=5
const LIMIT=50
const PRICE=5
const PRIZES=[
	["特等奖",1000,5],["一等奖",100,50],["二等奖",20,500],
	["三等奖",8,2000],["安慰奖",3,2445],["未中奖",0,5000]]
var stage=MARKET
var vouchers=0
var day=""
var paid=0
var target=0
var last=-1
var rabbit_seen=false
var rng=RandomNumberGenerator.new()

func restore(c):
	stage=clampi(c.get_value("story6","stage",0),MARKET,DONE)
	vouchers=clampi(c.get_value("story6","vouchers",0),0,1)
	day=c.get_value("story6","day","")
	paid=clampi(c.get_value("story6","paid",0),0,LIMIT)
	# 已买完整轮的旧档固定一个低级目标，重载时不会换目标。
	var legacy=1+day.hash()%3 if paid>0 and paid<LIMIT and paid%BATCH==0 else 0
	target=c.get_value("story6","target",legacy)
	last=clampi(c.get_value("story6","last",-1),-1,5)
	rabbit_seen=c.get_value("story6","rabbit_seen",false)

func store(c):
	for key in ["stage","vouchers","day","paid","target","last","rabbit_seen"]:
		c.set_value("story6",key,get(key))

func wild_win(kind):
	if kind==1:
		rabbit_seen=true
		if stage==RABBIT:
			stage=PAYMENT
			return "  ·  找小敏领工钱"
	return ""

const REWARDS={
	PAYMENT:{"gold":80,"fruit1":1,"ball1":2,"xp":20},
	RECEIPT:{"gold":120,"ticket":1,"xp":60}
}

func advance(expected,npc,r):
	if expected!=stage or npc!=CONTACT[stage] or npc<0: return ""
	match stage:
		MARKET:
			stage=PAYMENT if rabbit_seen else RABBIT
			return "你已经赶走了桃桃兔，找我结账吧。" if rabbit_seen else "去找桃桃兔吧，别伤着它。"
		LAB:
			stage=DELIVERY
			return "收到货物 · 一包印着星灵爪印的票纸"
		DELIVERY:
			stage=RECEIPT
			return "收到盖章的收条 · 带回去交给小莹"
	var learned=""
	var rewards=REWARDS[stage]
	for key in rewards:
		match key:
			"gold": r.journal.gold+=rewards[key]
			"ticket": vouchers+=rewards[key]
			"xp": learned=r.gain(r.captain(),rewards[key])
			_: r.stock[key]=r.stock.get(key,0)+rewards[key]
	stage+=1
	var line="你接过来翻看了一圈，果皮亮堂堂的压根没磕碰。" if expected==PAYMENT else "小莹把体验券塞进你手里，叮嘱你收好。"
	if learned: line+="\n%s 升级  ·  %s"%[r.D.SPEC[r.captain().kind][0],learned]
	return line

func wanted(today):
	return target if today==day else 0

func remaining(today):
	if day!=today: return BATCH
	if target or paid>=LIMIT: return 0
	return mini(BATCH-paid%BATCH,LIMIT-paid)

func pick_target(growth):
	var level=1
	for uid in growth.team:
		level=maxi(level,growth.pets[uid].level)
	var candidates=[]
	var ready=[]
	for k in D.WILD_IDS:
		if D.LEVELS[k]>level+2: continue
		candidates.append(k)
		if growth.available(k): ready.append(k)
	var pool=ready if ready else candidates
	return pool[rng.randi_range(0,pool.size()-1)]

func report_capture(kind,today):
	if not target or wanted(today)!=kind: return false
	target=0
	return true

func prize(ticket):
	for i in PRIZES.size():
		ticket-=PRIZES[i][2]
		if ticket<=0: return i
	return 5

func draw(j,today,free,growth):
	if free:
		if vouchers<1: return "没有体验券"
		vouchers-=1
	else:
		if wanted(today): return "先新捕获一只%s，再来买票吧。"%D.SPEC[target][0]
		if remaining(today)<=0: return "今天的 %d 张已经买完了。"%LIMIT
		if j.gold<PRICE: return "金币不足，留着下次吧。"
		if today!=day:
			paid=0
			day=today
			target=0
		j.gold-=PRICE
		paid+=1
		if paid%BATCH==0 and paid<LIMIT: target=pick_target(growth)
	last=prize(rng.randi_range(1,10000))
	var result=PRIZES[last]
	j.gold+=result[1]
	return ("体验券 ×1" if free else "花费 %d 金币"%PRICE)+"    ·    "+result[0]+("   +%d 金币"%result[1] if result[1] else "")
