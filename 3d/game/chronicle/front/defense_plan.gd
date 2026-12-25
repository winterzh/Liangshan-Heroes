extends RefCounted
## 只读战前推演。固定波次引用关卡规则，随机波次从不预抽敌将与来路。
const Beachheads = preload("res://chronicle/defense/beachheads.gd")
const Classic = preload("res://chronicle/core/levels/skirmish.gd")
const Design = preload("res://chronicle/core/custom_config.gd")
const Trials = preload("res://chronicle/core/trial_challenges.gd")
const Sortie = preload("res://chronicle/defense/sortie.gd")
const LANES := Classic.LANE_NAMES
const MODES := ["classic20","classic30","classic60","random","trial","custom"]
const TITLES := ["速战 · 20 波","经典 · 30 波","史诗 · 60 波","随机波次","双滩告急","自定义据守"]
const PRESETS := [20,30,60,0,-1,-2]
const OPTIONS := ["scale_on","enemy_mult","hero_mult","hero_mult_touched","ai_friendly","auto_camera","reveal_map"]
const CROWD_NOTE := "短时来敌密集，可能拖慢战斗。可延长间隔或减少人数。"
const CROWD_MARK := 250
const ESCORT_NOTE := "官军战船进泊掩护。陆兵已尽且掩护满 6 秒，或掩护满 42 秒后返航。返航不计歼敌，也无赏金。"

var rules := Classic.new()
var mode := ""
var heading := ""
var total := 0
var opening: Dictionary
var waves: Array
var scale := 1.
var hero_scale := 1.
var interval := 0.
var cumulative := PackedFloat64Array()
var shore:Dictionary={}
var crowded := false

static func name_for(key: String) -> String:
	var index:=MODES.find(key)
	return TITLES[index] if index>=0 else ""

static func key_for(preset: int) -> String:
	var index:=PRESETS.find(preset)
	return MODES[index] if index>=0 else ""

static func key_from(request: Dictionary) -> String:
	if request.get("id")=="custom_defense" and not request.get("custom_config") is Dictionary:return ""
	if request.get("id")=="skirmish":
		for k in ["defense_waves","defense_rand_waves","defense_interval"]:
			if not request.has(k):continue
			var value:Variant=request[k]
			if not (value is int or value is float) or not is_finite(float(value)):return ""
	var bracket:=Sortie.bracket(request)
	return bracket if bracket in MODES else ""

## 再战只带回开局参数。随机局重新抽签，不复制上局单位、存档标识或战斗进度。
static func replay_request(last: Variant) -> Dictionary:
	if not last is Dictionary or last.is_empty():return {}
	var kind:=key_from(last)
	if kind=="":return {}
	if kind.begins_with("classic") and not last.has("defense_waves"):return {}
	var request:={"id":last.id}
	for key in OPTIONS:
		if key in ["hero_mult","enemy_mult"]:
			var value: Variant=last.get(key,1.)
			if not (value is int or value is float) or not is_finite(float(value)):return {}
			request[key]=clampf(float(value),1.,3. if key=="hero_mult" else 5.)
		else:
			if last.has(key) and not last[key] is bool:return {}
			request[key]=bool(last.get(key,false))
	if last.has("auto_micro_level"):
		var level:Variant=last.auto_micro_level
		if not (level is int or level is float) or not is_finite(float(level)):return {}
		request.auto_micro_level=clampi(int(level),0,3 if request.ai_friendly else 2)
	request.auto_camera=request.auto_camera and (request.ai_friendly or int(request.get("auto_micro_level",0))>0)
	if kind=="trial":
		request.merge({"custom_config":Trials.twin_shoals_config(),"fixed_scale":true,"scale_on":false,
			"enemy_mult":1.,"hero_mult":1.},true)
	elif kind=="custom":
		var result:=Design.prepare(last.custom_config)
		if not result.ok:return {}
		request.custom_config=result.config
	else:
		var random:=kind=="random"
		if random and not last.has("defense_rand_waves") and not last.has("defense_waves"):return {}
		if last.has("defense_random") and not last.defense_random is bool:return {}
		var n:=clampi(int(last.get("defense_rand_waves",last.get("defense_waves",30))),1,999)
		request.defense_random=random
		if not random and last.has("defense_rotation"):
			if not last.defense_rotation is bool: return {}
			request.defense_rotation = last.defense_rotation
		request.defense_rand_waves=n
		request.defense_interval=clampf(float(last.get("defense_interval",25.)),1.,600.)
		request.defense_waves=n if random else int(last.get("defense_waves",30))
		request.defense_hero_cap=6 if random or request.defense_waves==60 else 4
	return request

static func seconds(value: float) -> String:
	return str(roundi(value)) if absf(value-roundf(value))<.00001 else String.num(value,3)

static func clock(value: float) -> String:
	var t:=ceili(value-.000001)
	if t>=3600:
		return "%d:%02d:%02d"%[floori(t/3600.),floori(t/60.)%60,t%60]
	return "%02d:%02d"%[floori(t/60.),t%60]

func _init(options: Dictionary) -> void:
	mode=key_from(options)
	if mode=="":return
	heading=name_for(mode)
	if mode in ["trial","custom"]:
		var cfg: Dictionary=options.custom_config
		if mode=="custom":heading=cfg.get("name",heading)
		waves=cfg.get("waves",[])
		total=waves.size()
		for field in Design.OPENING:
			opening[field]=int(cfg.get(field,Design.OPENING[field]))
	else:
		if options.get("id")=="skirmish":rules.expand_field(options.get("defense_rotation",false)==true and mode!="random")
		total=int(options.get("defense_rand_waves",30) if mode=="random" else options.get("defense_waves",30))
		opening={"start_gold":rules.start_gold(),"start_wood":rules.start_wood(),"pop_cap":rules.base_pop_cap(),
			"hero_cap":6 if mode=="random" or total==60 else 4}
		if mode=="random":
			interval=clampf(float(options.get("defense_interval",25.)),1.,600.)
		else:
			waves=rules._extended_waves(total) if total>Classic.WAVES.size() else Classic.WAVES.slice(0,total)
	if options.get("scale_on",false) and not options.get("fixed_scale",false) and mode!="trial":
		scale=clampf(float(options.get("enemy_mult",1.)),1.,5.)
		hero_scale=clampf(float(options.get("hero_mult",1.)),1.,3.)
	if mode=="custom":
		shore=Beachheads.report(options.custom_config,scale)
		crowded=int(shore.burst)>=CROWD_MARK
	elif mode=="random":
		# 只看末段十秒的基础兵力与倍率。敌将不加倍，实际编成开战后才抽取。
		var estimate:=0
		for i in range(maxi(0,total-1-floori(10./interval)),total):
			estimate+=floori(rules._rand_wave_count(i)*scale)
		crowded=estimate>=CROWD_MARK
	var t:=0.
	for i in total:
		t+=delay(i)
		cumulative.append(t)

func delay(i: int) -> float:
	if mode=="random":return 120. if i==0 else interval
	return float(waves[i].t)

func siege_count(i: int) -> int:
	return int(waves[i].get("cata",rules._cata_for(i))) if mode in ["trial","custom"] else rules._cata_for(i)

func forecast(index: int) -> Dictionary:
	if index<0 or index>=total:return {}
	var lanes:=[{},{},{}]
	var forces:=[0,0,0]
	var cata:=siege_count(index)
	var out:={"index":index,"delay":delay(index),"at":cumulative[index],"fixed":mode!="random",
		"groups":lanes,"lanes":forces,"total":0,"message":"","siege":cata,"ranks":{},"boats":0,"supports":0}
	if rules.three_roads:
		out.three_roads=true
		out.trails=Classic.Roads.TRAILS
		out.field_size=Classic.Roads.SIZE
		out.hall=Classic.HALL
	if mode=="random":
		out.unscaled=rules._rand_wave_count(index)
		out.commander=clampf(.15+index*.02,.15,.6) if index>=2 else 0.
		out.elephant=.25 if index>=6 else 0.
	else:
		out.message=rules.wave_message(waves[index],index) if rules.three_roads else waves[index].get("msg","")
		var groups:Array=waves[index].groups
		if rules.three_roads:groups=Classic.Roads.deploy_groups(rules,groups,scale,index)
		for group in groups:
			var id:=String(group[0])
			var lane:=int(group[2])
			var designed:=mode in ["custom","trial"]
			var count:=int(group[1])
			if not rules.three_roads:count=Beachheads.count_for(id,count,scale) if designed else rules._wave_group_count(id,count,scale)
			lanes[lane][id]=int(lanes[lane].get(id,0))+count
			forces[lane]+=count
			out.total+=count
			if id=="siege_cata":out.siege+=count
			if id=="guan_zhanchuan":out.boats+=count
			if Defs.UNITS.get(id,{}).get("building",false):out.supports+=count
			if (Beachheads.is_hero(id) if designed else rules._is_hero_key(id)):
				var key:=str(lane)+"/"+id
				var rank:=int(group[3]) if group.size()>=4 else 2
				if designed and not Beachheads.has_kit(id):rank=0
				var ranks: Dictionary=out.ranks.get(key,{})
				ranks[rank]=int(ranks.get(rank,0))+count
				out.ranks[key]=ranks
	if cata>0:
		var lane:=index%3
		lanes[lane].siege_cata=int(lanes[lane].get("siege_cata",0))+cata
		forces[lane]+=cata
		out.total+=cata
	return out
