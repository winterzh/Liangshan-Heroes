class_name CustomConfig
## 据守设计使用独立目录。分享码只含 UTF-8 JSON，不包含存档和战役进度。

const SK = preload("res://chronicle/core/levels/skirmish.gd")
const WriteGate = preload("res://chronicle/archive/write_gate.gd")
const LOCAL_SIEGES := "user://sieges/"
const Bounded=preload("res://chronicle/core/bounded_json.gd")
const MAX_BYTES := 524288
const NAME_LIMIT := 65
const OPENING := {"start_gold":250,"start_wood":150,"pop_cap":20,"hero_cap":4}
const MAX_VALUE := 99999
const MAX_HEROES := 6
const SkillLimits = preload("res://chronicle/defense/skill_limits.gd")
const MAX_TROOPS := SkillLimits.GROUP
const MAX_SIEGE := 9

# 编辑器暴露可改的单位字段（皆数值）
const UNIT_FIELDS := ["hp", "atk", "defense", "range", "cd", "speed"]
# These are base values consumed by SagaUnit.setup, before bonuses such as worker speed.
const BASE_STATS := {"hp":100.,"atk":10.,"range":24.,"cd":1.,"speed":70.}


## 是否算「战斗单位」（编辑器列出的对象）：能打的兵/英雄/工人/箭楼/投石车；排除纯资源点与纯经济建筑。
static func is_combat_unit(d: Dictionary) -> bool:
	if d.has("res_kind"):
		return false
	return float(d.get("atk", 0.0)) > 0.0 or bool(d.get("hero", false)) \
		or bool(d.get("worker", false)) or bool(d.get("ranged", false))


## 默认配置 = 现行据守战快照（单位现值 + 全技能 + skirmish 波次）。
static func default_config() -> Dictionary:
	var cfg := {
		"name": "默认据守", "units": {}, "abilities": {}, "waves": [],
	}
	cfg.merge(OPENING)
	for key in Defs.UNITS:
		var d: Dictionary = Defs.UNITS[key]
		if not is_combat_unit(d):
			continue
		var u := {"name": String(d.get("name", key)), "defense":Defs.armor_for(key,d)}
		for f in BASE_STATS:
			u[f] = float(d.get(f, BASE_STATS[f]))
		cfg["units"][key] = u
	for id in Defs.ABILITIES:
		var a: Dictionary = Defs.ABILITIES[id]
		var ab := {"name": String(a.get("name", id)), "cd": float(a.get("cd", 0.0)),
			"radius": float(a.get("radius", 0.0))}
		# 与 SagaUnit._slot_cd 采用相同优先级，分级技和充能技有独立计时字段。
		if a.has("cd_ranks"):ab.cd_ranks=a.cd_ranks.duplicate()
		if a.has("charge_recovery"):ab.charge_recovery=float(a.charge_recovery)
		if a.has("effect"):
			ab["effect"] = (a["effect"] as Dictionary).duplicate(true)
		cfg["abilities"][id] = ab
	for w in SK.WAVES:
		var groups: Array = []
		for g in w["groups"]:
			# [兵种, 数量, 出兵口, 敌将技能等级(默认满级2)]
			groups.append([String(g[0]), int(g[1]), int(g[2]), 2])
		cfg["waves"].append({
			"t": float(w["t"]), "msg": String(w.get("msg", "")),
			"groups": groups, "cata": 1,
		})
	return cfg


## 把 config 的单位/技能覆盖合并进一场战斗的 _defs / _abilities（在任何 spawn 前调）。
static func apply_overrides(cfg: Dictionary, defs: Dictionary, abilities: Dictionary) -> void:
	var us: Dictionary = cfg.get("units", {})
	for key in us:
		if not defs.has(key):
			continue
		var ov: Dictionary = us[key]
		for f in UNIT_FIELDS:
			if ov.has(f):
				defs[key][f] = float(ov[f])
	var ab: Dictionary = cfg.get("abilities", {})
	for id in ab:
		if not abilities.has(id):
			continue
		var ov: Dictionary = ab[id]
		if ov.has("cd"):
			abilities[id]["cd"] = float(ov["cd"])
		if ov.has("radius"):
			abilities[id]["radius"] = float(ov["radius"])
		if ov.has("cd_ranks") and abilities[id].has("cd_ranks"):
			abilities[id]["cd_ranks"]=ov.cd_ranks.duplicate()
		if ov.has("charge_recovery") and abilities[id].has("charge_recovery"):
			abilities[id]["charge_recovery"]=float(ov.charge_recovery)
		if ov.has("effect") and abilities[id].has("effect"):
			var eff: Dictionary = ov["effect"]
			for k in eff:
				abilities[id]["effect"][k] = eff[k].duplicate(true) if eff[k] is Array or eff[k] is Dictionary else eff[k]


## 前台与分享码共用格式检查。允许旧三元组及部分数值覆盖，补足缺项后再交给编辑器。
static func valid_name(value: String) -> bool:
	if value.is_empty() or value.length()>NAME_LIMIT or value!=value.strip_edges():
		return false
	if value.begins_with(".") or value.ends_with(".") or not value.is_valid_filename():
		return false
	var stem:=value.get_slice(".",0).strip_edges().to_upper()
	if stem in ["CON","PRN","AUX","NUL"]:return false
	if stem.length()==4 and stem.left(3) in ["COM","LPT"] and stem.right(1) in ["1","2","3","4","5","6","7","8","9"]:
		return false
	for i in value.length():
		if value.unicode_at(i)<32:return false
	return true

static func _number(value: Variant, minimum:=0., maximum:=float(MAX_VALUE), whole:=false) -> bool:
	if not (value is int or value is float):return false
	var n:=float(value)
	return is_finite(n) and n>=minimum and n<=maximum and (not whole or floorf(n)==n)

static func _refused(message: String) -> Dictionary:
	return {"ok":false,"error":message,"config":{}}

static func _fields(source: Dictionary, target: Dictionary) -> bool:
	for key in target:
		if not source.has(key):continue
		var value: Variant=source[key]
		if target[key] is float or target[key] is int:
			if not _number(value):return false
			target[key]=float(value)
		elif target[key] is Array:
			var reference: Array=target[key]
			if reference.is_empty() or not reference.all(func(v):return v is int or v is float):continue
			if not value is Array or value.size()!=reference.size():return false
			for i in reference.size():
				if not _number(value[i]):return false
				reference[i]=float(value[i])
	return true

static func _overrides(data: Dictionary, cfg: Dictionary, collection: String) -> bool:
	var rows: Variant=data.get(collection,{})
	if not rows is Dictionary:return false
	for key in rows:
		if not cfg[collection].has(key):continue
		var row: Variant=rows[key]
		if not row is Dictionary or not _fields(row,cfg[collection][key]):return false
		if collection=="abilities":
			var spec:Dictionary=cfg.abilities[key]
			var changed:bool=row.has("cd") and not is_equal_approx(float(spec.cd),float(Defs.ABILITIES[key].get("cd",0.)))
			# 老配置只有一项冷却。明确改过的值用于各级；默认值保留该技能原有的分级曲线。
			if spec.has("cd_ranks") and not spec.cd_ranks.is_empty():
				if changed and not row.has("cd_ranks"):spec.cd_ranks.fill(spec.cd)
				spec.cd=float(spec.cd_ranks[0])
			if spec.has("charge_recovery"):
				if changed and not row.has("charge_recovery"):spec.charge_recovery=spec.cd
				spec.cd=float(spec.charge_recovery)
		if collection=="abilities" and row.has("effect"):
			if not row.effect is Dictionary:return false
			if not _fields(row.effect,cfg.abilities[key].get("effect",{})):return false
	return true

static func prepare(data: Variant, draft:=false) -> Dictionary:
	if not data is Dictionary or not data.get("waves") is Array or (data.waves.is_empty() and not draft):
		return _refused("至少需要一波来敌。")
	var title: Variant=data.get("name","导入的据守")
	if not title is String or not valid_name(title):
		return _refused("配置名无效，请避开保留名、首尾空格、句点和文件名保留字符。")
	var cfg:=default_config()
	cfg.name=title
	for key in OPENING:
		var n: Variant=data.get(key,OPENING[key])
		if not _number(n,0.,float(MAX_HEROES if key=="hero_cap" else MAX_VALUE)):
			return _refused("开局数值无效，英雄上限为 0 至 6。")
		cfg[key]=int(n)
	if not _overrides(data,cfg,"units") or not _overrides(data,cfg,"abilities"):
		return _refused("请检查单位和技能数值，每项均须在 0 至 99999 之间。")
	cfg.waves.clear()
	for index in data.waves.size():
		var wave: Variant=data.waves[index]
		if not wave is Dictionary or not wave.get("groups") is Array or not _number(wave.get("t")) or not wave.get("msg","") is String:
			return _refused("第 %d 波的时间、提示语或兵组无效。"%(index+1))
		var siege: Variant=wave.get("cata",1 if index<10 else 2)
		if not _number(siege,0.,float(MAX_SIEGE)):
			return _refused("第 %d 波的投石车数须在 0 至 9 之间。"%(index+1))
		var groups: Array=[]
		for group in wave.groups:
			if not group is Array or group.size() not in [3,4] or not group[0] is String or not cfg.units.has(group[0]):
				return _refused("第 %d 波含有无法识别的兵种。"%(index+1))
			var rank: Variant=group[3] if group.size()==4 else 2
			if not _number(group[1],1.,float(MAX_TROOPS),true) or not _number(group[2],0.,2.,true) or not _number(rank,0.,2.,true):
				return _refused("第 %d 波的兵数、出兵口或敌将等级超出范围。"%(index+1))
			groups.append([String(group[0]),int(group[1]),int(group[2]),int(rank)])
		cfg.waves.append({"t":float(wave.t),"msg":wave.get("msg",""),"cata":int(siege),"groups":groups})
	return {"ok":true,"error":"","config":cfg}

# Run on a prepared design or official trial, only when setting out. Editing,
# saving and sharing a work in progress must not discard the author's zeroes.
static func deployment_error(cfg:Dictionary) -> String:
	return String(deployment_issue(cfg).get("error",""))

static func deployment_issue(cfg:Dictionary) -> Dictionary:
	var values:Dictionary=cfg.get("units",{})
	var waves:Array=cfg.get("waves",[])
	var checked:Dictionary={}
	for i in waves.size():
		var wave:Dictionary=waves[i]
		var groups:Array=wave.get("groups",[])
		var extra:=int(wave.get("cata",1 if i<10 else 2))>0
		for j in range(groups.size()+int(extra)):
			var id: String="siege_cata" if j==groups.size() else String(groups[j][0])
			if checked.has(id):continue
			checked[id]=true
			var unit:Dictionary=Defs.UNITS.get(id,{})
			var custom:Dictionary=values.get(id,{})
			for field in ["hp","speed"]:
				if field=="speed" and unit.get("building",false):continue
				var value:Variant=custom.get(field,unit.get(field,BASE_STATS[field]))
				var valid:bool=_number(value) and (float(value)>=.01 if field=="speed" else float(value)>0.)
				if valid:continue
				var source:="另加" if j==groups.size() else "第 %d 组"%(j+1)
				var stat:="生命" if field=="hp" else "移速"
				return {"wave":i,"group":j if j<groups.size() else -1,"id":id,"field":field,
					"min":.01 if field=="speed" else 0.,
					"error":"第 %d 波 · %s%s的移速须至少为 0.01。"%[i+1,source,unit.get("name",id)] if field=="speed" \
					else "第 %d 波 · %s%s的%s须大于 0。"%[i+1,source,unit.get("name",id),stat]}
	# The same stat rows apply to the opening units, later production and
	# structures. Listing enemies first keeps their exact wave / group locator.
	var defenders:Array=Defs.UNITS.hall.produces.duplicate()
	for key in Defs.UNITS:
		var site:Dictionary=Defs.UNITS[key]
		if not site.get("buildable",false):continue
		defenders.append_array(site.get("produces",[]))
		if values.has(key):defenders.append(key)
	for id in defenders+["dragon_summon","tiger_summon"]:
		if checked.has(id) or not values.has(id):continue
		var unit:Dictionary=Defs.UNITS[id]
		for field in ["hp","speed"]:
			if field=="speed" and unit.get("building",false):continue
			# Actual summon health is provided by the spell. A direct wave
			# deployment of the same model is checked in the loop above.
			if field=="hp" and id.ends_with("_summon"):continue
			var value:Variant=values[id].get(field,unit.get(field,BASE_STATS[field]))
			if _number(value) and (float(value)>=.01 if field=="speed" else float(value)>0.):continue
			var note:="移速须至少为 0.01。" if field=="speed" else "生命须大于 0。"
			return {"section":"units","wave":0,"group":-1,"id":id,"field":field,
				"min":.01 if field=="speed" else 0.,"note":note,"error":str(unit.name)+" · "+note}
	return SkillLimits.launch_issue(cfg.get("abilities",{}))

static func share_code(data: Dictionary) -> String:
	var result:=prepare(data,true)
	if not result.ok:return ""
	var raw:=JSON.stringify(result.config)
	if raw.to_utf8_buffer().size()>MAX_BYTES:return ""
	return Marshalls.utf8_to_base64(raw)

static func _parse(raw: String, importing:=false, draft:=false) -> Dictionary:
	var bytes:=raw.to_utf8_buffer()
	if bytes.is_empty() or bytes.size()>MAX_BYTES or not Bounded.check(bytes) or raw.contains("\\u0000"):
		return _refused("未识别到完整的据守配置。")
	var decoder:=JSON.new()
	if decoder.parse(raw)!=OK or not decoder.data is Dictionary or not decoder.data.get("units") is Dictionary:
		return _refused("未识别到完整的据守配置。")
	var source:Dictionary=decoder.data
	var adjusted:=false
	# Old text codes allowed a title that Windows cannot use as a filename.
	# Do not read files from that text or change the rules for local saves.
	if importing and source.get("name") is String and not valid_name(source.name):
		var title:=String(source.name).strip_edges().left(NAME_LIMIT).strip_edges()
		for ch in ["/","\\",":","*","?","\"","<",">","|"]:
			title=title.replace(ch,"_")
		source.name=title if valid_name(title) else "导入的据守"
		adjusted=true
	var result:=prepare(source,draft)
	if adjusted and result.ok:result.name_adjusted=true
	return result

static func from_code(value: String, draft:=false) -> Dictionary:
	var malformed:=_refused("分享码无效，请检查是否完整复制。")
	if value.length()>MAX_BYTES*2:return malformed
	var raw:=value.strip_edges().replace("\n","").replace("\r","").replace(" ","").replace("\t","")
	if raw.length()%4!=0 or raw.is_empty() or raw.length()>ceili(MAX_BYTES/3.)*4:return malformed
	var padded:=false
	for i in raw.length():
		var c:=raw.unicode_at(i)
		if c==61 and i>=raw.length()-2:
			padded=true
			continue
		if padded or not ((c>=65 and c<=90) or (c>=97 and c<=122) or (c>=48 and c<=57) or c==43 or c==47):return malformed
	var bytes:=Marshalls.base64_to_raw(raw)
	if bytes.is_empty() or bytes.size()>MAX_BYTES or not Bounded.check(bytes):return malformed
	var content: String=bytes.get_string_from_utf8()
	if content.is_empty() or content.to_utf8_buffer()!=bytes:return malformed
	return _parse(content,true,draft)

## 仅记录本作的 user://sieges/。先验证新文件，替换中断时仍有上一次完整内容。
static func _read_file(path: String) -> Dictionary:
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>MAX_BYTES:return {}
	var bytes:=f.get_buffer(f.get_length())
	f.close()
	if not Bounded.check(bytes):return {}
	var parsed:=_parse(bytes.get_string_from_utf8().trim_prefix("\ufeff"),false,true)
	return parsed.config if parsed.ok else {}

static func list_saved() -> Array:
	var names: Array=[]
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(LOCAL_SIEGES)):
		for file in DirAccess.get_files_at(LOCAL_SIEGES):
			var candidate: String=file.trim_suffix(".bak")
			if not candidate.ends_with(".json"):continue
			var label: String=candidate.get_basename()
			if valid_name(label) and not names.has(label):names.append(label)
	names.sort()
	return names

static func existing_name(label: String) -> String:
	for saved in list_saved():
		if label.nocasecmp_to(saved)==0:return saved
	return ""

static func copy_name(label: String) -> String:
	var stem:=label.left(NAME_LIMIT-10).strip_edges()
	if not valid_name(stem):stem="我的据守"
	var index:=1
	var used:=list_saved().map(func(v):return String(v).to_lower())
	while true:
		var candidate:=stem+" · 副本"+(str(index) if index>1 else "")
		if not used.has(candidate.to_lower()):return candidate
		index+=1
	return ""

static func read_saved(key:String) -> Dictionary:
	var result:={"config":{},"backup":false}
	if not valid_name(key):return result
	var path:=LOCAL_SIEGES+key+".json"
	var loaded: Dictionary=_read_file(path) if FileAccess.file_exists(path) else {}
	if loaded.is_empty() and FileAccess.file_exists(path+".bak"):
		loaded=_read_file(path+".bak")
		result.backup=not loaded.is_empty()
	if not loaded.is_empty():
		loaded.name=key
		result.config=loaded
	return result

static func load_by_name(key: String) -> Dictionary:
	return read_saved(key).config

static func save(data: Dictionary) -> bool:
	var result:=prepare(data,true)
	if not result.ok:return false
	var cfg: Dictionary=result.config
	var title:=existing_name(cfg.name)
	if title!="":cfg.name=title
	var payload:=JSON.stringify(cfg)
	if payload.to_utf8_buffer().size()>MAX_BYTES:return false
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(LOCAL_SIEGES))!=OK:return false
	var dir:=DirAccess.open(LOCAL_SIEGES)
	if not dir:return false
	var path:=String(cfg.name)+".json"
	if not WriteGate.claim(LOCAL_SIEGES+path):return false
	var saved:=_write_locked(dir,path,payload)
	WriteGate.release(LOCAL_SIEGES+path)
	return saved

static func _write_locked(dir:DirAccess,path:String,payload:String)->bool:
	var pending:=path+".writing"
	var backup:=path+".bak"
	var f:=FileAccess.open(LOCAL_SIEGES+pending,FileAccess.WRITE)
	if not f:return false
	f.store_string(payload)
	f.flush()
	var ok:=f.get_error()==OK
	f.close()
	if not ok or FileAccess.get_file_as_string(LOCAL_SIEGES+pending)!=payload or _read_file(LOCAL_SIEGES+pending).is_empty():
		dir.remove(pending)
		return false
	var previous:=dir.file_exists(path)
	var rollback:=backup
	if previous:
		# Preserve unrecognized drafts, including 0.5 designs too large for
		# current groups. Never replace a valid backup with such a draft.
		if _read_file(LOCAL_SIEGES+path).is_empty():
			rollback=path+".bad-"+FileAccess.get_sha256(LOCAL_SIEGES+path).left(16)
		if dir.rename(path,rollback)!=OK:
			dir.remove(pending)
			return false
	if dir.rename(pending,path)!=OK:
		if previous and dir.file_exists(rollback):dir.rename(rollback,path)
		if dir.file_exists(pending):dir.remove(pending)
		return false
	return true
