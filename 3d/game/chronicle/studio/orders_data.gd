extends RefCounted
## Private scenario draft. Accessors never materialize omitted defaults simply
## because the user inspected a different tab, group or condition.
const Schema=preload("res://chronicle/scenarios/schema.gd")
const Check=preload("res://chronicle/scenarios/checks.gd")
const TYPES:=["survive_waves","kill_all","no_army","ref_dead","ref_alive","timer"]
const TYPE_NAMES:=["守完全部波次","歼灭全部敌军","我军全灭","指定单位阵亡","指定单位存活","达到指定时间"]
const GATES:=["E","S","W","N","E2","S2"]
const MAX_WAVES:=1024
const MAX_LINES:=256
const MAX_CONDITIONS:=256
const MESSAGES:={"title":"标题","subtitle":"副题","deploy_hint":"部署提示","start_msg":"开战消息",
	"wave_gap_msg":"波间消息","top_status":"顶部状态","win_msg":"胜利消息","lose_msg":"失败消息"}
const STOCK:={"start_gold":"初始金钱","start_wood":"初始木材","pop_cap":"人口上限","hero_cap":"英雄上限"}
var value:Dictionary
var names:Dictionary={}
var combat:Array[String]=[]
var all:Array[String]=[]
var refs:Dictionary={}
var warning:Dictionary={}
var count:=0
var unfinished:Array[Dictionary]=[]

func _init(source:Dictionary)->void:
	value=source.duplicate(true)
	var custom:Dictionary=value.get("units",{})
	var keys:Array=Defs.UNITS.keys()
	for key in custom:
		if not Defs.UNITS.has(key):keys.append(key)
	keys.sort()
	for key:String in keys:
		var spec:Dictionary=Defs.UNITS.get(key,{}).merged(custom.get(key,{}),true)
		names[key]=str(spec.get("name",key))
		if spec.has("res_kind"):continue
		all.append(key)
		if not spec.get("building",false) and (float(spec.get("atk",0))>0. or spec.get("hero",false) or spec.get("cavalry",false) or spec.get("ranged",false)):
			combat.append(key)

func roster(key:String,owner:Dictionary)->Array:
	if not owner.has(key):owner[key]=[]
	return owner[key]

func waves()->Array:
	return value.get("waves",[])

func troops(wave:Dictionary)->Array:
	var contingent=wave.get("reinforce")
	return contingent.get("units",[]) if contingent is Dictionary else []

func strength(wave:Dictionary)->int:
	var total:=troops(wave).size()
	for group in wave.get("groups",[]):total+=int(group.get("n",1))
	return total

func delay(i:int)->float:
	return 5. if i==0 else float(value.get("wave_gap",8.))

func default_conditions(side:String)->Array:
	if side=="lose":return [{"type":"no_army","msg":"全军覆没……"}]
	if waves().is_empty():return [{"type":"kill_all","msg":"全歼敌军！"}]
	return [{"type":"survive_waves","msg":"守住了——敌军攻势尽数瓦解！"}]

func rules(side:String)->Array:
	return value.get(side,default_conditions(side))

func explicit(side:String)->Array:
	if not value.has(side):value[side]=default_conditions(side)
	return value[side]

func preset(code:String)->void:
	match code:
		"defend":
			value["win"]=[{"type":"survive_waves","msg":"守住了——敌军攻势尽数瓦解！"}]
			value["lose"]=[{"type":"ref_dead","ref":"hall","msg":"基地陷落……"},{"type":"no_army","msg":"全军覆没……"}]
		"destroy":
			value["win"]=[{"type":"kill_all","msg":"全歼敌军！"}]
			value["lose"]=default_conditions("lose")
		"hold":
			value["win"]=[{"type":"timer","t":60.,"msg":"坚守成功！"}]
			value["lose"]=default_conditions("lose")

func linked(unit:Dictionary)->Array:
	var result:=[]
	for entry in unfinished:
		if not is_same(entry.unit,unit):continue
		for item in entry.links:
			if item.get("ref","")==entry.previous:result.append(item)
		return result
	var key:String=unit.get("ref","")
	if key.is_empty() or not refs.has(key) or not is_same(refs[key].unit,unit):return result
	for side in ["win","lose"]:
		for condition in value.get(side,[]):
			if condition.get("ref","")==key:result.append(condition)
	return result

# Resolve links once when the editor opens a row, before text_changed can
# temporarily clear its identifier. Never silently erase a victory condition.
func rename(unit:Dictionary,links:Array,text:String)->void:
	if text.is_empty():unit.erase("ref")
	else:unit["ref"]=text
	if links.is_empty():return
	for index in range(unfinished.size()-1,-1,-1):
		if is_same(unfinished[index].unit,unit):unfinished.remove_at(index)
	if not Check.name_key(text) or (refs.has(text) and not is_same(refs[text].unit,unit)):
		# An invalid intermediate name must not transfer a mission goal to a
		# different person. Keep it bound even across an error jump or tab.
		unfinished.append({"unit":unit,"links":links,"previous":links.front().get("ref","")})
		return
	for condition in links:condition["ref"]=text

func copy_wave(i:int)->Dictionary:
	var result:Dictionary=waves()[i].duplicate(true)
	var taken:=refs.duplicate()
	for unit in result.get("groups",[])+troops(result):
		var key:String=unit.get("ref","")
		if key.is_empty():continue
		var counter:=2
		var candidate:=key.left(72)+"_"+str(counter)
		while taken.has(candidate):
			counter+=1
			candidate=key.left(72)+"_"+str(counter)
		unit["ref"]=candidate
		taken[candidate]=true
	return result

# Route by field ID. Human-readable text can be in any language and may
# contain player-created tags. Translate only the fixed format string.
func _problem(tab:String,index:int,part:String,row:int,source:String,block:=true,field:="",args:Array=[])->Dictionary:
	var message:=Localize.text(source)
	if not args.is_empty():message=message%args
	var result:={"tab":tab,"index":index,"part":part,"row":row,"text":message,"block":block,"field":field}
	if block or warning.is_empty():warning=result
	return result

func _position(wi:int,part:String,i:int)->String:
	if wi<0:return Localize.text("初始布兵 %d")%(i+1)
	return Localize.text("第 %d 波%s %d")%[wi+1,Localize.text("兵组" if part=="groups" else "增援"),i+1]

func _person(unit:Dictionary,wi:int,part:String,i:int)->bool:
	var tab:="general" if wi<0 else "waves"
	var ref:String=unit.get("ref","")
	if ref!="":
		var label:=_position(wi,part,i)
		if not Check.name_key(ref):
			_problem(tab,wi,part,i,"%s的标记请使用汉字、字母、数字、短横线或下划线",wi>=0,"UnitRef",[label])
			return wi<0
		if refs.has(ref):
			_problem(tab,wi,part,i,"%s与%s的标记重复　%s",wi>=0,"UnitRef",[label,refs[ref].label,ref])
			return wi<0
		refs[ref]={"unit":unit,"label":label}
	var key:String=unit.get("key","")
	if not names.has(key):_problem(tab,wi,part,i,"%s需要选择现有兵种",false,"ChooseUnit",[_position(wi,part,i)])
	if part=="groups":
		if not Check.number(unit.get("n",1),1.,Schema.MAX_GROUP,true):
			_problem(tab,wi,part,i,"%s的人数须为 1 至 200 的整数",true,"GroupCount",[_position(wi,part,i)])
			return false
		var gate=unit.get("gate")
		if gate is String and not value.get("gates",{}).has(gate):
			_problem(tab,wi,part,i,"%s的出兵口 %s 尚未在地图上放置",false,"Gate",[_position(wi,part,i),gate])
	count+=int(unit.get("n",1))
	return true

func inspect()->Dictionary:
	warning={}
	refs={}
	count=0
	for k in MESSAGES:
		var limit:=128 if k=="title" else (512 if k=="subtitle" else 2048)
		if not Check.prose(value.get(k,""),limit):
			var page:="rules" if k in ["win_msg","lose_msg"] else "general"
			return _problem(page,0,k,0,"%s请勿包含路径或外部链接，最多 %d 字",true,k,[Localize.text(MESSAGES[k]),limit])
	for k in STOCK:
		if not Check.number(value.get(k,0),0.,99999.,true):
			return _problem("general",0,k,0,"%s须为 0 至 99999 的整数",true,k,[Localize.text(STOCK[k])])
	if not Check.number(value.get("wave_gap",8),0.,86400.):
		return _problem("waves",0,"gap",0,"默认间隔须在 0 至 86400 秒之间")
	var lines:Array=value.get("intro",[])
	for i in lines.size():
		var line:Dictionary=lines[i]
		var key:String=line.get("key","")
		if key!="" and not Check.name_key(key):return _problem("intro",i,"key",0,"第 %d 句头像键无效，请选择角色或输入有效的键",true,"",[i+1])
		if not Check.prose(line.get("who",""),64):return _problem("intro",i,"who",0,"第 %d 句说话人须在 64 字内，不含链接或路径",true,"",[i+1])
		if not Check.prose(line.get("text","")):return _problem("intro",i,"text",0,"第 %d 句台词须在 2048 字内，不含链接或路径",true,"",[i+1])
	var deploy:Array=value.get("deploy",[])
	for i in deploy.size():_person(deploy[i],-1,"deploy",i)
	for wi in waves().size():
		var wave:Dictionary=waves()[wi]
		var before:=count
		if not Check.number(wave.get("delay",5),0.,86400.):
			return _problem("waves",wi,"delay",0,"第 %d 波的延时须在 0 至 86400 秒之间",true,"Delay",[wi+1])
		if not Check.prose(wave.get("msg","")):
			return _problem("waves",wi,"groups",0,"第 %d 波的提示须在 2048 字内，不含链接或路径",true,"WaveMsg",[wi+1])
		var rf=wave.get("reinforce")
		if rf is Dictionary and not Check.prose(rf.get("msg","")):
			return _problem("waves",wi,"reinforce",0,"第 %d 波的增援提示须在 2048 字内，不含链接或路径",true,"ReinforceMsg",[wi+1])
		var groups:Array=wave.get("groups",[])
		for i in groups.size():
			if not _person(groups[i],wi,"groups",i):return warning
		var units:=troops(wave)
		for i in units.size():
			if not _person(units[i],wi,"reinforce",i):return warning
		if count-before>Schema.MAX_WAVE:
			return _problem("waves",wi,"groups",0,"第 %d 波含增援共 %d 人，单波最多 512 人",true,"GroupCount",[wi+1,count-before])
		if count>Schema.MAX_ROSTER:
			return _problem("waves",wi,"groups",0,"全关共 %d 人，含开局与各波增援上限 10000 人",true,"GroupCount",[count])
	for side in ["win","lose"]:
		var conditions:Array=rules(side)
		for i in conditions.size():
			var cond:Dictionary=conditions[i]
			var key:String=cond.get("ref","")
			var label:=Localize.text("%s条件 %d")%[Localize.text("获胜" if side=="win" else "失败"),i+1]
			if not Check.prose(cond.get("msg","")):
				return _problem("rules",0,side,i,"%s消息须在 2048 字内，不含链接或路径",true,"ConditionMsg",[label])
			if cond.has("t") and not Check.number(cond.t,0.,86400.):
				return _problem("rules",0,side,i,"%s的时限须在 0 至 86400 秒之间",true,"Time",[label])
			if cond.has("ref") or cond.get("type","") in ["ref_dead","ref_alive"]:
				if not Check.name_key(key):return _problem("rules",0,side,i,"%s需要有效的单位标记",true,"ConditionRef",[label])
				if not refs.has(key):_problem("rules",0,side,i,"%s等待绑定标记　%s",false,"ConditionRef",[label,key])
			if cond.get("type","")=="kill_all" and not waves().is_empty():
				_problem("rules",0,side,i,"有波次时，全歼可能在第一波抵达前触发",false)
	if deploy.is_empty():_problem("general",0,"deploy",0,"地图还没有初始布兵",false)
	return warning
