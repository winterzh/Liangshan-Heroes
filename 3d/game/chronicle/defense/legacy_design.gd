extends RefCounted
## Only for an explicit copy of a local 3D 0.5.0 design or its saved battle.
## Neither a share-code decoder nor a replacement for normal deployment checks.
const Design=preload("res://chronicle/core/custom_config.gd")
const Rules=preload("res://chronicle/core/defs.gd")
const HEADER:=["name","start_gold","start_wood","pop_cap","hero_cap","units","abilities","waves"]
const WAVE:=["t","msg","groups","cata"]
const ADDED_EFFECT_FIELDS:={"yue_he_q":["push_range","push"],"zou_run_r":["ranged_reach"]}

static func _whole(value:Variant,low:int,high:int)->bool:
	if not (value is int or value is float):return false
	var n:=float(value)
	return is_finite(n) and low<=n and n<=high and floorf(n)==n

static func _keys(row:Variant,fields:Array)->bool:
	return row is Dictionary and row.size()==fields.size() and row.has_all(fields)

static func _legacy_roster(data:Dictionary)->bool:
	# The old editor wrote a full catalogue, six numbers per unit. In 0.5
	# abilities did not yet have editable cd_ranks or charge_recovery fields.
	var units:Variant=data.units
	var skills:Variant=data.abilities
	if not units is Dictionary or not skills is Dictionary:return false
	if units.is_empty() or skills.size()!=Rules.ABILITIES.size():return false
	var fields:=Design.UNIT_FIELDS+["name"]
	var count:=0
	for key in Rules.UNITS:
		var base:Dictionary=Rules.UNITS[key]
		if not Design.is_combat_unit(base):continue
		count+=1
		var row:Variant=units.get(key)
		if not _keys(row,fields) or not row.name is String or row.name!=base.get("name",key):return false
		if not (row.hp is int or row.hp is float) or row.hp<1.:return false
	if units.size()!=count:return false
	for key in Rules.ABILITIES:
		var spec:Dictionary=Rules.ABILITIES[key]
		var row:Variant=skills.get(key)
		var attrs:=["name","cd","radius"]
		if spec.has("effect"):attrs.append("effect")
		if not _keys(row,attrs) or not row.name is String or row.name!=spec.get("name",key):return false
		if not spec.has("effect"):continue
		var keys:Array=spec.effect.keys()
		for field in ADDED_EFFECT_FIELDS.get(key,[]):keys.erase(field)
		if not _keys(row.effect,keys):return false
		# Ordinary scalar and per-rank numbers are checked by Design.prepare.
		# Never accept a new effect kind or changed model as a numeric override.
		for field in keys:
			var known:Variant=spec.effect[field]
			var value:Variant=row.effect[field]
			if (known is String or known is bool) and (typeof(value)!=typeof(known) or value!=known):return false
			if known is Dictionary and not _keys(value,known.keys()):return false
	return true

static func convert(data:Variant)->Dictionary:
	# An unqualified convert() inside this script resolves to Godot's built-in.
	return _convert(data)

static func _convert(data:Variant)->Dictionary:
	if not _keys(data,HEADER) or not data.name is String or not Design.valid_name(data.name):return {}
	if not _whole(data.start_gold,0,99999) or not _whole(data.start_wood,0,99999):return {}
	if not _whole(data.pop_cap,1,999) or not _whole(data.hero_cap,1,108):return {}
	if not data.waves is Array or data.waves.is_empty():return {}
	var changed:bool=data.hero_cap>Design.MAX_HEROES
	var waves:=[]
	for index in data.waves.size():
		var wave:Variant=data.waves[index]
		if not _keys(wave,WAVE) or not wave.msg is String:return {}
		if not _whole(wave.t,1,3600) or not _whole(wave.cata,0,99):return {}
		if not wave.groups is Array or wave.groups.is_empty():return {}
		var groups:=[]
		for group in wave.groups:
			if not group is Array or group.size()!=4 or not group[0] is String:return {}
			if not _whole(group[1],1,999) or not _whole(group[2],0,2) or not _whole(group[3],1,2):return {}
			var key:String=group[0]
			if not Rules.UNITS.has(key) or Rules.UNITS[key].get("building",false):return {}
			var left:=int(group[1])
			if left>Design.MAX_TROOPS:changed=true
			while left>0:
				var part:=mini(left,Design.MAX_TROOPS)
				groups.append([key,part,int(group[2]),int(group[3])])
				left-=part
		# Old extra catapults used the rotating wave gate. Ordinary groups
		# participate in the enemy multiplier, unlike the nine fixed extras.
		var extra:=int(wave.cata)
		if extra>Design.MAX_SIEGE:
			changed=true
			groups.append(["siege_cata",extra-Design.MAX_SIEGE,index%3,2])
			extra=Design.MAX_SIEGE
		waves.append({"t":float(wave.t),"msg":wave.msg,"cata":extra,"groups":groups})
	if not changed or not _legacy_roster(data):return {}
	var candidate:Dictionary=data.duplicate()
	candidate.hero_cap=mini(int(data.hero_cap),Design.MAX_HEROES)
	candidate.waves=waves
	var checked:=Design.prepare(candidate)
	return checked.config if checked.ok else {}

static func local_copy(key:String)->Dictionary:
	if not Design.valid_name(key):return {}
	var path:=Design.LOCAL_SIEGES+key+".json"
	if not FileAccess.file_exists(path):return {}
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f:return {}
	var size:=f.get_length()
	if size<2 or size>Design.MAX_BYTES:return {}
	var bytes:=f.get_buffer(size)
	f.close()
	var raw:=bytes.get_string_from_utf8()
	if bytes.size()!=size or raw.to_utf8_buffer()!=bytes:return {}
	var parser:=JSON.new()
	if parser.parse(raw)!=OK:return {}
	var copy:=_convert(parser.data)
	if not copy.is_empty():copy.name=key
	return copy
