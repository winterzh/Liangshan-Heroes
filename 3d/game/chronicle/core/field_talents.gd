extends RefCounted
## 正常战场只观察出招、命中、位移和护盾。与闯关共用天赋条件，永不分配符文或改写招式。
## 每名好汉按实体号各持一份进度，阵亡重招不继承连击。时钟使用战场原有的 30 Hz 逻辑步。
const Traits=preload("res://chronicle/core/hero_traits.gd")
const More=Traits.Extra
const Gifts=preload("res://chronicle/trials/talents.gd")
const Stars=preload("res://chronicle/trials/stars/index.gd")
# 首批十人的基础判定在 Gifts 内，其他好汉的判定跟随各自的技能事件。
const DIRECT:=["wu_song","lu_zhishen","lin_chong","li_kui","hua_rong","wu_yong","gongsun_sheng","qin_ming","hu_sanniang","song_jiang"]
var battle:SagaBattle
var talents:=Gifts.new()
var heroes:=[]
var by_id:={}
var rules:={}
var time:int:
	get:return battle._ai_tick_frame
var scene=null

# 只记录触发天赋需要的进度，不保存技能表、符文、回调或视图。层数按实体独立存取。
const SHARED:="gates windows counters origins times last_pos previous_enemy last_basic hits heading travelled"
const PROGRESS:={
	"lu_junyi":"recent recovered","hu_yanzhuo":"broken guard_hits","chai_jin":"guards timer",
	"li_ying":"nick","zhu_tong":"tail","yang_zhi":"last series","xu_ning":"charging troops gain",
	"suo_chao":"protected absorbed","dai_zong":"runup running","liu_tang":"combo gained swings",
	"mu_hong":"grip","lei_heng":"trio","li_jun":"sweep","zhang_heng":"catches",
	"ruan_xiaowu":"attacking","zhang_shun":"sides spent hunt","ruan_xiaoqi":"mark_id focus_since",
	"yang_xiong":"first","shi_xiu":"joined wind","xie_bao":"pierced","yan_qing":"leaving cloak",
	"zhu_wu":"guard_at","xuan_zan":"gallop","han_tao":"last_line","peng_qi":"hooked captured",
	"wei_dingguo":"post away","deng_fei":"displaced plunging","yan_shun":"pride","ling_zhen":"rounds scored",
	"guo_sheng":"pushed tagged","an_daoquan":"sent","huangfu_duan":"pack tracked","wang_ying":"paid",
	"bao_xu":"contacts","kong_ming":"ember swept flying","ma_lin":"paid rolling","tong_meng":"restrained",
	"yue_he":"route start_pos","ding_desun":"low thirst","mu_chun":"pulled streak","xue_yong":"zones",
	"li_zhong":"roll rolling","tang_long":"hooks","zhu_fu":"covered","jiao_ting":"grappled",
	"sun_erniang":"absorbed","shi_qian":"ambush"
}
const AREA_LINKS:={"yang_xiong":["scorch",1,true],"xie_bao":["sand",1,true],"wang_ying":["pool",1,false]}

func progress_fields(key:String)->PackedStringArray:
	return (SHARED+" "+PROGRESS.get(key,"")).split(" ",false)

func snapshot(u:SagaUnit)->Dictionary:
	var row:Dictionary=by_id[u.entity_id]
	var state:Dictionary=row.state.duplicate()
	state.erase("star_icons")
	var rule=rules.get(u.entity_id)
	if not rule:return {"state":state}
	var progress:={}
	for prop in progress_fields(u.key):progress[prop]=rule.get(prop)
	return {"state":state,"progress":progress,"timer":rule.icons.get("gift",[])}

func resume(u:SagaUnit,data:Dictionary)->bool:
	var row:Dictionary=by_id[u.entity_id]
	if not data.get("state",{}) is Dictionary:return false
	row.state.merge(data.get("state",{}),true)
	var rule=rules.get(u.entity_id)
	if not rule:return true
	var progress=data.get("progress",{})
	if not progress is Dictionary:return false
	for prop in progress_fields(u.key):
		if not progress.has(prop):continue
		var value=progress[prop]
		var before=rule.get(prop)
		if typeof(value)!=typeof(before) and not (before==null and (value==null or value is SagaUnit)):return false
		if prop=="hits" and (value.size()!=4 or value.any(func(group):return not group is Array)):return false
		rule.set(prop,value)
	var timer=data.get("timer",[])
	if not timer is Array or not timer.size() in [0,4]:return false
	if timer.size()==4:rule.icons.gift=timer
	# 持续法术必须重新指向战场中的实例，否则读档后旧副本不会随时间过期。
	if AREA_LINKS.has(u.key):
		var link:Array=AREA_LINKS[u.key]
		var active:Array=rule.fields(link[1],battle._orbit_zones if link[2] else battle._ground_dots)
		if not active.is_empty():rule.set(link[0],active.back())
	if u.key=="wei_dingguo":
		for trail in battle._fire_trails:
			if trail.caster==u:rule.fly=trail
	return true

func _init(host:SagaBattle)->void:
	battle=host
	talents.setup(Traits.GIFTS.keys(),1)
	battle.play_effect.connect(_event)

func clear()->void:
	heroes.clear()
	by_id.clear()
	rules.clear()

func _active(u)->bool:
	return is_instance_valid(u) and u.encounter==null and u.uses_hero_traits() and u.hp>0. \
		and not u.garrisoned and u.story_outcome.is_empty() and not u.is_queued_for_deletion()

func attach(u:SagaUnit)->void:
	if not u.uses_hero_traits() or u.encounter!=null or by_id.has(u.entity_id):return
	var row:={"key":u.key,"unit":u,"id":u.entity_id,"state":{},"face":Vector2.ZERO,"directive":{"focus":{}}}
	var variant:=More.special(u.key,u.ability_slots)
	if not variant.is_empty() or not Traits.GIFTS.has(u.key):
		row.extra=variant if not variant.is_empty() else More.entry(u.key)
		if row.extra[2]==More.STRIDE:row.state.origin=u.position
	heroes.append(row)
	by_id[u.entity_id]=row
	if u.faction==SagaUnit.FACTION_GUAN and not u._hero_leveled and battle.level.id()=="custom_defense":
		fixed_guest(u)
	if row.has("extra") or u.key in DIRECT:return
	var rule=Stars.RULES[u.key].new()
	rules[u.entity_id]=rule
	rule.bind_hero(row,[])

# 自定义波次的来将不再学习。零级不能用招，其他等级也不开放被动槽。
# 只在波次装配完成或从存档恢复时选一次，不影响英雄升级、主动槽位或原有被动等级。
func fixed_guest(u:SagaUnit)->void:
	if not by_id.has(u.entity_id) or u.ability_slots.is_empty():return
	var row:Dictionary=by_id[u.entity_id]
	var replacement:=[]
	if u.key=="ruan_xiaowu" and u.evasion<=0.:
		replacement=[0,"刀隙还锋",More.ANSWER,1,3,6,"ruan_xiaowu_e"]
	elif not u.ability_slots.any(func(s):return s.rank>0):
		# 本来就能靠移动、普攻、受击达成的条件继续保留。
		if row.has("extra") and row.extra[2] not in [More.CAST,More.EVADE]:return
		if u.key in ["hua_rong","li_kui","yang_zhi","dai_zong"]:return
		var icon:String=row.extra[6] if row.has("extra") else Traits.GIFTS[u.key][3]
		replacement=[0,"久战回气",More.EVERY,5,3,8,icon]
	if replacement.is_empty():return
	rules.erase(u.entity_id)
	row.state={}
	row.extra=replacement

func living(rows:Array)->Array:
	return rows.filter(func(row):return _active(row.unit))

func enemy(v,side:int)->Dictionary:
	if not is_instance_valid(v) or v.faction==side:return {}
	var chief:bool=v.is_hero or v.uninterruptible
	return {"boss":chief,"officer":chief or v.setup_def.get("elite_guard",false),"id":v.entity_id,"unit":v}

## 选中好汉时沿用战斗状态栏。层数与冷却直接读取判定状态，停战不走表。
func status(u:SagaUnit)->Dictionary:
	if not by_id.has(u.entity_id) or not _active(u):return {}
	var row:Dictionary=by_id[u.entity_id]
	if row.has("extra"):
		var present:=More.status(row,time)
		var state_text:="（"+str(present.label)+"）" if not present.label.is_empty() else ""
		return {"id":"hero_gift","kind":"heal","skill":row.extra[6],"positive":true,"stacks":present.stacks,
			"title":"天赋　"+row.extra[1]+state_text,"detail":More.describe(row.extra,battle._abilities.get(row.extra[6],{}).get("name","首招")),
			"seconds":present.seconds,"span":present.span}
	var gift:Array=Traits.GIFTS[u.key]
	var s:Dictionary=by_id[u.entity_id].state
	var stacks:=0
	var until:=-1
	var duration:=0
	var label:=""
	match u.key:
		"hua_rong":stacks=s.get("far_hits",0)
		"wu_song":stacks=s.get("wine_stacks",0)
		"lu_zhishen":
			until=s.get("meditation",-1)
			duration=180
			label="冷却中"
		"hu_sanniang":
			until=s.get("blade_return",-1)
			duration=120
			label="下次普攻可回复"
		"wu_yong":
			until=s.get("pearl_due",-1)
			duration=15
			label="即将回气"
			if until>time:stacks=s.get("pearl_hits",0)
	var rule=rules.get(u.entity_id)
	if rule:
		if u.key=="hu_yanzhuo" and u._shield>0. and u._shield_ability==rule.skills[2]:
			stacks=rule.guard_hits
		if rule.icons.has("gift"):
			until=rule.icons.gift[1]
			duration=rule.icons.gift[2]
			label="冷却中"
	var active:=until>time
	return {"id":"hero_gift","kind":"heal","skill":gift[3],"positive":true,"stacks":stacks,
		"title":"天赋　"+gift[0]+("（"+label+"）" if active else ""),"detail":Traits.field_text(u.key),
		"seconds":(until-time)/30. if active else -1.,"span":duration/30. if active else .0}

func _near(at:Vector2,radius:float,skip,side:int)->Array:
	var group:=[]
	for v in battle.units_near(at,radius):
		if not is_instance_valid(v) or v==skip or v.faction==side or v.hp<=0.:continue
		if v.is_resource or v.is_building or v.is_captive or v.is_noncombat or v.garrisoned or not v.story_outcome.is_empty():continue
		if at.distance_squared_to(v.position)<=radius*radius:group.append(v)
	group.sort_custom(func(a,c):return at.distance_squared_to(a.position)<at.distance_squared_to(c.position))
	return group

func step()->void:
	for i in range(heroes.size()-1,-1,-1):
		var h:Dictionary=heroes[i]
		var u=h.unit
		if not is_instance_valid(u) or u.hp<=0. or u.is_queued_for_deletion() or u.is_summon:
			rules.erase(h.id)
			by_id.erase(h.id)
			heroes.remove_at(i)
			continue
		if not _active(u):continue
		if h.has("extra"):
			More.move(h,time)
			continue
		var rule=rules.get(h.id)
		if rule==null:
			talents.tick(self,h)
			continue
		var target=u._target
		if is_instance_valid(target) and target.faction!=u.faction and target.hp>0.:
			h.directive.focus=enemy(target,u.faction)
			h.face=u.position.direction_to(target.position)
		else:
			h.directive.focus={}
			h.face=Vector2.ZERO
		# 李应的直击先于飞爪减速。等战场下一步读命中的真实减速状态。
		if h.state.has("slow_hits"):
			for foe in h.state.slow_hits:rule._record(foe)
			h.state.erase("slow_hits")
		rule.step()

func observe(u):
	if not is_instance_valid(u) or not rules.has(u.entity_id) or not _active(u):return null
	return rules[u.entity_id]

func prepare(u:SagaUnit,id:String,point:Vector2,target,radius:float,effect:Dictionary)->void:
	var rule=observe(u)
	if not rule:return
	var slot:int=rule.skills.find(id)
	if slot>=0:rule.prepare(slot,point,target,radius,effect.duplicate())

func _event(kind:String,_at:Vector2,data:Dictionary)->void:
	var u=data.get("caster")
	if not u is SagaUnit or not is_instance_valid(u) or not by_id.has(u.entity_id) or not _active(u):return
	var rule=rules.get(u.entity_id)
	if kind!="ability":
		if rule:rule.event(kind,data)
		return
	if data.get("repeat",false):return
	var h:Dictionary=by_id[u.entity_id]
	if h.has("extra"):
		More.cast(h,time,data.id)
		return
	if rule:
		var slot:int=rule.skills.find(data.id)
		if slot>=0:rule.launch(slot,data)
	else:
		talents.cast(self,h,data)

func guard(u:SagaUnit,attacker,basic:bool,amount:float,broken:bool,id:String)->void:
	var rule=observe(u)
	if rule:
		rule.incoming_basic=basic
		rule.guard(attacker,amount,broken,id)

func hook_contact(caster:SagaUnit,target:SagaUnit)->void:
	var rule=observe(caster)
	if not rule:return
	# 只记原生钩索的第一次接触位置。拖拽的移动、阻挡和伤害仍由战场自行更新。
	if caster.key=="peng_qi":rule.captured[target.entity_id]=target.position
	if caster.key=="tang_long":rule.hooks[target.entity_id]=target.position

func missed(target:SagaUnit,attacker:SagaUnit,kind:String)->void:
	if target.faction==attacker.faction:return
	var h:Dictionary=by_id.get(target.entity_id,{})
	if kind=="evade" and h.has("extra") and _active(target):More.evaded(h,time)
	for rule in rules.values():
		if _active(rule.u) and rule.u.faction==target.faction:rule.miss(target,attacker,kind)

func fallen(v:SagaUnit)->void:
	for rule in rules.values():
		if _active(rule.u) and rule.u.faction!=v.faction:rule.fallen(v)

# 同一次命中既可能是甲方的进攻条件，也是乙方的受击条件，二者必须各结算一次。
func dealt(v:SagaUnit,attacker,amount:float,id:String,basic:bool,crit:bool)->void:
	if amount<=0. or not is_instance_valid(attacker) or v.faction==attacker.faction or v.is_resource or v.is_building or v.is_captive or v.is_noncombat:return
	if v.is_summon:
		var keeper=rules.get(v.summoner_entity)
		if keeper and keeper.u.key=="huangfu_duan" and _active(keeper.u) and keeper.u.faction==v.faction:
			keeper.pet_defend(v,attacker,amount,id,basic)
	elif by_id.has(v.entity_id) and _active(v):
		var wounded:Dictionary=by_id[v.entity_id]
		if basic and wounded.has("extra"):More.struck(wounded,attacker,time)
		var injured=rules.get(v.entity_id)
		if injured:injured.hurt(attacker,amount,id,basic)
	var h:Dictionary=by_id.get(attacker.entity_id,{})
	if not h.is_empty() and _active(attacker):
		if h.has("extra"):
			if basic:More.hit(h,v,crit,time,self)
			return
		var rule=rules.get(attacker.entity_id)
		if rule:
			if basic:rule.land(v,amount,crit)
			elif id in rule.skills:rule.contact(rule.skills.find(id),v,amount)
		else:
			talents.hit(self,h,enemy(v,attacker.faction),v,amount,id,basic)
	elif attacker.summoner_entity>0:
		var owner:Dictionary=by_id.get(attacker.summoner_entity,{})
		if owner.is_empty() or not _active(owner.unit) or owner.unit.faction!=attacker.faction:return
		if owner.has("extra"):return
		if owner.key=="wu_song" and attacker.summon_kind=="tiger" and v.hp<=0.:talents.wine(owner)
		if owner.key=="zheng_tianshou" and rules.has(owner.id):rules[owner.id].ally_hit(attacker,v,id,basic)
