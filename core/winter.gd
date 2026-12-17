extends RefCounted

enum { NEW, SHOP, SHOW, ASK, DELIVER, REPORT, DONE }
const NAMES=["初雪围巾","圣诞绒帽","暖冬手套","圣诞毛衣"]
const HINTS=["","小翔想挑一份便宜又体面的礼物。","礼物挑好了，看看小翔的眼光。","小翔好像还有话没说完。","一份来历不太正规的加班慰问礼。","她很喜欢。有人还在等消息。","小莹真以为镇上发了加班福利。"]
const KEYS=["phase","gift","owned","worn","bonus","boss","badges","exchanged"]
var phase=NEW
var gift=-1
var owned=[]
var worn=[]
var bonus=false
var boss=false
var badges=0
var exchanged=false

static func valid(d):
	if not d is Dictionary: return false
	if d.is_empty(): return true
	for k in KEYS:
		if not d.has(k): return false
	for k in ["bonus","boss","exchanged"]:
		if not d[k] is bool: return false
	for k in ["phase","gift","badges"]:
		if not d[k] is int: return false
	if d.phase<0 or d.phase>DONE or d.badges<0 or d.badges>429496729: return false
	if d.gift< -1 or d.gift>=4 or (d.phase>=SHOW)!=(d.gift>=0): return false
	for k in ["owned","worn"]:
		if not d[k] is Array or d[k].size()>4: return false
		for id in d[k]:
			if not id is int or id<0 or id>3 or d[k].count(id)!=1: return false
			if k=="worn" and id not in d.owned: return false
	return true

func restore(d):
	if valid(d):
		for k in KEYS:
			if d.has(k): set(k,d[k])

func snapshot():
	var d={}
	for k in KEYS: d[k]=get(k)
	return d

func buy(j,id,present):
	if id<0 or id>=4 or j.star_coins<1: return false
	if present:
		if phase!=SHOP: return false
		gift=id
		phase=SHOW
	else:
		if id in owned: return false
		owned.append(id)
	j.star_coins-=1
	return true

func exchange(j):
	if j.star_coins<1 or j.gold>2147483547: return false
	j.star_coins-=1
	j.gold+=100
	if phase==SHOP: exchanged=true
	return true

func claim(r):
	if r.wins<(badges+1)*5: return false
	badges+=1
	r.journal.star_coins+=1
	return true

func defeat_boss(j):
	if boss: return false
	boss=true
	j.star_coins+=1
	return true

func advance(r,story,expected,extra=false):
	if expected!=phase or story.stage<story.LAB: return {}
	var prize={}
	match phase:
		NEW: prize={"star":2}
		SHOW: prize={"gold":80,"fruit1":2}
		ASK:
			bonus=extra
			if bonus: prize={"gold":5}
		DELIVER: pass
		REPORT: prize={"gold":60,"fruit2":1,"xp":30}
		_: return {}
	phase+=1
	for key in prize:
		match key:
			"gold": r.journal.gold+=prize[key]
			"star": r.journal.star_coins+=prize[key]
			"xp": r.gain(r.captain(),prize[key])
			_: r.stock[key]=r.stock.get(key,0)+prize[key]
	return prize
