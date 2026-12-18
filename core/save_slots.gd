extends RefCounted
# One writer per slot. Slot 1 keeps its pre-slot path.
const Story=preload("res://core/story6.gd")
const G=preload("res://core/growth.gd")
const LIMIT=4194304
const SECTIONS=["growth","story6","economy","town","festival","island","display","world"]
var root="user://"
var active=1
var message=""
var blocked=false

func path(slot):
	return root.path_join("friends.cfg" if slot==1 else "friends_%d.cfg"%slot)

func select(slot):
	if slot not in [1,2,3]: return false
	if not atomic(root.path_join("current_slot.txt"),str(slot)): return false
	active=slot
	return true

func last_slot():
	var pointer=root.path_join("current_slot.txt")
	if FileAccess.file_exists(pointer):
		return clampi(FileAccess.get_file_as_string(pointer).to_int(),1,3)
	return 1

func startup():
	active=last_slot()
	var file=path(active)
	if read(file)!=null: return
	if active==1 and FileAccess.file_exists(file):
		var legacy=ConfigFile.new()
		if legacy.load(file)==OK and not legacy.has_section("save") and not legacy.has_section("growth") and legacy.has_section("island"):
			return
	for i in range(1,4):
		var backup=read(file+".bak%d"%i)
		if backup!=null and atomic(file,backup.encode_to_text()):
			message="已从最近的有效备份恢复 %d 号档。"%active
			return
	if FileAccess.file_exists(file):
		blocked=true
		message="存档异常，已暂停写入。请在存档管理中切换或导入。"

func atomic(file,text):
	var tmp=file+".pending"
	var out=FileAccess.open(tmp,FileAccess.WRITE)
	if out==null: return false
	out.store_string(text)
	out.close()
	if FileAccess.get_file_as_string(tmp)!=text: return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(file))==OK

func number(n,lo=0,hi=2147483647):
	return n is int and n>=lo and n<=hi

func distinct(a,allowed):
	if not a is Array or a.size()>allowed.size(): return false
	var seen={}
	for i in a:
		if not allowed.has(i) or seen.has(i): return false
		seen[i]=true
	return true

func valid(d):
	for section in SECTIONS:
		if not d.get(section) is Dictionary: return false
	var g=d.growth
	var ids=G.D.ROSTER_IDS
	if not g.get("pets") is Dictionary or not g.get("stock") is Dictionary or not g.get("spawn") is Dictionary: return false
	if not number(g.get("next_id"),2): return false
	if not preload("res://core/winter.gd").valid(d.town.get("winter",{})): return false
	if not number(g.get("rotation")) or not number(g.get("wins")): return false
	if not distinct(g.get("team"),g.pets.keys()) or g.team.size() not in [1,2,3]: return false
	var starter=false
	for uid in g.pets:
		var p=g.pets[uid]
		if not number(uid,1,g.next_id-1) or not p is Dictionary or p.get("uid")!=uid: return false
		if not ids.has(p.get("kind")) or not number(p.get("level"),1,100000): return false
		if not number(p.get("q"),0,2) or not number(p.get("xp"),0,G.D.need(p.level)-1): return false
		if not number(p.get("hp")) or not p.get("locked") is bool or not number(p.get("streak"),0,2): return false
		if not distinct(p.get("miss"),G.D.NODES) or not distinct(p.get("known"),G.D.MOVES.keys()): return false
		if not distinct(p.get("slots"),p.known) or p.slots.size()>4 or "hit" in p.known or "guard" in p.known: return false
		var queue=p.get("choices",[])
		if not queue is Array or queue.size()>G.D.NODES.size(): return false
		var seen=p.known.duplicate()
		var nodes=[]
		for group in queue:
			if not group is Dictionary or group.get("node") not in G.D.NODES or group.node in nodes or group.node>p.level: return false
			nodes.append(group.node)
			if not distinct(group.get("cards"),G.D.pool(p.kind)) or group.cards.size() not in [1,2,3]: return false
			for key in group.cards:
				if key in seen: return false
				seen.append(key)
		if p.kind==0: starter=true
	if not starter: return false
	for key in g.stock:
		if (key not in G.ITEMS and key not in G.D.MOVES) or not number(g.stock[key]): return false
	if not g.stock.has("ball1"): return false
	for k in ids:
		if k==15 and not g.spawn.has(k): continue
		var spawn=g.spawn.get(k)
		if not spawn is Dictionary or not number(spawn.get("quality"),0,2) or not number(spawn.get("ready"),0,9999999999): return false
	var s=d.story6
	if not number(s.get("stage"),0,6) or not number(s.get("vouchers"),0,1) or not number(s.get("paid"),0,Story.LIMIT): return false
	var target=s.get("target",0)
	if not target is int or (target!=0 and (target not in G.D.WILD_IDS or s.paid==0 or s.paid>=Story.LIMIT or s.paid%Story.BATCH!=0)): return false
	if not number(s.get("last"),-1,5) or not s.get("day") is String or not s.get("rabbit_seen") is bool: return false
	if not d.town.get("dice_won",false) is bool: return false
	if not number(d.economy.get("gold")) or not number(d.economy.get("star_coins")): return false
	if not d.town.get("album_paid",false) is bool: return false
	if not d.town.get("collector_intro",false) is bool: return false
	if not d.town.get("gate_pass",false) is bool: return false
	if not distinct(d.town.get("seen"),[0,1,2,3]) or not distinct(d.town.get("pals"),[0,1,2,3]): return false
	if not number(d.town.get("companion"),-1,3) or not d.town.get("melody") is bool: return false
	if not distinct(d.festival.get("bells"),[0,1,2]) or not d.festival.get("lit") is bool or not d.festival.get("night") is bool: return false
	if not distinct(d.island.get("friends"),ids) or d.island.get("active") not in ids: return false
	if not d.island.get("sound") is bool or not number(d.display.get("quality"),0,2): return false
	if not d.world.get("explore_collected") is Array: return false
	for key in d.world.explore_collected:
		if not key is String: return false
	return true

func fields(c):
	var d={}
	for section in SECTIONS:
		if not c.has_section(section): continue
		d[section]={}
		for key in c.get_section_keys(section):
			d[section][key]=c.get_value(section,key)
	return d

func digest_of(d):
	return JSON.stringify(JSON.parse_string(JSON.stringify(d))).sha256_text()

func read(file):
	if not FileAccess.file_exists(file): return null
	var c=ConfigFile.new()
	if c.load(file)!=OK: return null
	var d=fields(c)
	if not c.has_section("save") and not d.has("story6") and d.has("growth"):
		preload("res://core/story6.gd").new().store(c)
		d=fields(c)
	if not valid(d): return null
	if c.has_section("save"):
		if c.get_value("save","version",0)!=1 or c.get_value("save","hash","")!=digest_of(d): return null
	return c

func write(slot,c):
	var d=fields(c)
	if not valid(d): return false
	var file=path(slot)
	var old=read(file)
	var digest=digest_of(d)
	if old and old.get_value("save","hash","")==digest: return true
	c.set_value("save","version",1)
	c.set_value("save","hash",digest)
	c.set_value("save","time",Time.get_datetime_string_from_system(false,true))
	if old and digest_of(fields(old))!=digest:
		for i in [2,1,0]:
			var prev=old if i==0 else read(file+".bak%d"%i)
			if prev and not atomic(file+".bak%d"%(i+1),prev.encode_to_text()): return false
	elif not old and FileAccess.file_exists(file):
		var damaged=FileAccess.get_file_as_bytes(file)
		var copy=file+".original-"+str(Time.get_ticks_usec())
		var f=FileAccess.open(copy,FileAccess.WRITE)
		if not f: return false
		f.store_buffer(damaged)
		f.close()
		if FileAccess.get_file_as_bytes(copy)!=damaged: return false
	if not atomic(file,c.encode_to_text()): return false
	return read(file)!=null

# Portable JSON only. No evaluation of ConfigFile text or deserialization of objects.
func encode(c):
	var data=JSON.stringify(fields(c))
	return JSON.stringify({"format":"Windbell-1","data":data,"sha256":data.sha256_text()})

func normalize(x):
	if x is float:
		return int(x) if absf(x)<1e12 and x==floor(x) else null
	if x is Array:
		for i in x.size(): x[i]=normalize(x[i])
	if x is Dictionary:
		for k in x: x[k]=normalize(x[k])
	return x

func decode(text):
	if text.length()>LIMIT: return null
	var envelope=JSON.parse_string(text)
	if not envelope is Dictionary or envelope.get("format")!="Windbell-1": return null
	var payload=envelope.get("data")
	if not payload is String or payload.sha256_text()!=envelope.get("sha256"): return null
	var d=normalize(JSON.parse_string(payload))
	if not d is Dictionary or not d.get("growth") is Dictionary: return null
	for field in ["pets","spawn"]:
		var raw=d.growth.get(field)
		if not raw is Dictionary: return null
		var mapped={}
		for k in raw:
			if not k.is_valid_int() or str(int(k))!=k: return null
			mapped[int(k)]=raw[k]
		d.growth[field]=mapped
	if not valid(d): return null
	var c=ConfigFile.new()
	for section in SECTIONS:
		for key in d[section]:
			if not key.is_valid_identifier(): return null
			c.set_value(section,key,d[section][key])
	return c
