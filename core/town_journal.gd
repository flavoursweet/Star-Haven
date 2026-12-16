extends RefCounted

# Exploration companions have separate IDs from the four combatants.
const VISITORS = [
	["蜜柑狐","白天 · 果香集市","循着柑橘香找红棚，爱跟铃羽雀分果子。",Vector3(4.6,0,11.5),2,"ffb066"],
	["绒光蝶","白天 · 花房小径","落在温室花径，和晒太阳的豆芽团跳舞。",Vector3(-15.7,0,1.7),3,"d8baff"],
	["荷露螈","夜晚 · 睡莲池","点亮风灯后，循着泡泡鲸的水泡来听合唱。",Vector3(-17.6,0,14.65),4,"75dacc"],
	["星灯狸","夜晚 · 晨光钟楼","敲响钟楼的夜曲，它会来找守钟的铃羽雀。",Vector3(-5.5,0,-16.5),6,"8eb1f4"]
]
const JOBS = [
	["研究员  ·  栗安","初见的朋友","帮我看看镇上有哪些新客人。靠近两种访客，记下它们的习性吧。","观星镜"],
	["药师  ·  芙萝","薄荷茶会","小家伙们要来喝下午茶。来诊所用一枚星晶烤出两份点心吧。","薄荷胸针"],
	["守钟人  ·  诺尔","星灯夜曲","风灯节的夜晚，试试钟楼里的三枚铃。先听星，再听月，最后让太阳醒来。","夜曲乐谱"],
	["果商  ·  梅子","小巷寻宝","在风铃小镇留下三条探索手记，我就把集市的纪念章送给你。","金梨印章"]
]
const ITEMS = ["星币","星晶","花蜜饼"]
const DROPS = {"chest":[0,8],"crystal":[1,1],"vista":[2,1]}
var stock = [6,1,1]
var jobs = [0,0,0,0]
var seen = []
var pals = []
var companion = -1
var baked = false
var melody = false

func grant(kind):
	var drop = DROPS[kind]
	stock[drop[0]] += drop[1]
	return "%s +%d" % [ITEMS[drop[0]],drop[1]]

func restore(cfg):
	var counts = cfg.get_value("town","stock",[])
	if counts is Array and counts.size()==3:
		for i in 3:
			if counts[i] is int: stock[i]=maxi(counts[i],0)
	var saved_jobs=cfg.get_value("town","jobs",[])
	if saved_jobs is Array and saved_jobs.size()==4:
		for i in 4:
			if saved_jobs[i] is int: jobs[i]=clampi(saved_jobs[i],0,2)
	for key in ["seen","pals"]:
		var ids=cfg.get_value("town",key,[])
		var result=[]
		if ids is Array:
			for i in ids:
				if i is int and i>=0 and i<VISITORS.size() and i not in result: result.append(i)
		set(key,result)
	var active=cfg.get_value("town","companion",-1)
	companion=active if active in pals else -1
	baked=cfg.get_value("town","baked",false)==true
	melody=cfg.get_value("town","melody",false)==true

func store_in(cfg):
	for key in ["stock","jobs","seen","pals","companion","baked","melody"]:
		cfg.set_value("town",key,get(key))
	cfg.set_value("town","ledger",1)

func available(i,night):
	return night==(i>=2) and (i!=3 or melody)

func trade(recipe):
	var index=1 if recipe else 0
	var cost=1 if recipe else 3
	if stock[index]<cost: return false
	stock[index]-=cost
	stock[2]+=2 if recipe else 1
	if recipe: baked=true
	return true

func befriend(i):
	if i not in seen or i in pals or stock[2]<1: return false
	stock[2]-=1
	pals.append(i)
	companion=i
	return true

func progress(i,notes):
	return [mini(2,seen.size()),int(baked),int(melody),mini(3,notes)][i]

func job_action(i,notes):
	if jobs[i]==0:
		jobs[i]=1
		return "已接下「"+JOBS[i][1]+"」"
	if jobs[i]==1 and progress(i,notes)>=[2,1,1,3][i]:
		jobs[i]=2
		stock[0]+=6
		return "获得"+JOBS[i][3]+"  ·  星币 +6"
	return ""

