extends RefCounted

enum Pick { SMALL, SEVEN, BIG, DUEL }
const STAKES=[5,10,20]
const BONUS=50
var rng=RandomNumberGenerator.new()

static func payout(pick:int,stake:int,a:int,b:int)->int:
	var total=a+b
	match pick:
		Pick.SMALL: return stake*2 if total<7 else 0
		Pick.SEVEN: return stake*6 if total==7 else 0
		Pick.BIG: return stake*2 if total>7 else 0
		Pick.DUEL: return stake*2 if a>b else (stake if a==b else 0)
	return 0

func play(j,save:Callable,pick:int,stake:int)->Dictionary:
	if stake not in STAKES or stake>j.gold or pick not in Pick.values(): return {}
	var a=rng.randi_range(1,6)
	var b=rng.randi_range(1,6)
	var paid=payout(pick,stake,a,b)
	var bonus=BONUS if paid>stake and not j.dice_won else 0
	var net=paid-stake+bonus
	j.gold+=net
	if bonus: j.dice_won=true
	if not save.call():
		j.gold-=net
		if bonus: j.dice_won=false
		return {}
	return {"a":a,"b":b,"net":net,"bonus":bonus,"paid":paid}
