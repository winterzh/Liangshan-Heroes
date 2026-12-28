extends RefCounted
## 闯关天赋不占技能槽，不调用施法，也不改伤害、攻速和招式冷却。
## 进阶只改一次能回多少。选将、夺印、战中查阅和结算读同一张表。
const Recovery=preload("res://chronicle/trials/recovery.gd")
const Board=preload("res://chronicle/trials/level.gd")
# 每阶增加初始回复量的四分之一，再乘原有的疗伤难度倍率。
const MILESTONES:=[3,6,9,12]
const STEPS:=[1.,1.25,1.5,1.75,2.]
const GIFTS:=preload("res://chronicle/core/hero_traits.gd").GIFTS
var tier:=1
var ranks:={}
var recovered:={}
var history:={}

func setup(team:Array,difficulty:int)->void:
	tier=difficulty
	ranks.clear()
	recovered.clear()
	history.clear()
	for key in team:
		ranks[key]=1
		recovered[key]=.0

static func rate(key:String,difficulty:int,rank:int)->float:
	return Recovery.scale(GIFTS[key][1]*STEPS[rank-1],difficulty)

static func text_for(key:String,difficulty:int,rank:=1)->String:
	return GIFTS[key][2]%Recovery.percent(rate(key,difficulty,rank))

func describe(key:String)->String:
	return text_for(key,tier,ranks[key])

# 只由胜利结算触发。按队伍名单升阶，倒下待复起的队友同样受益。
func after_boss(floor_num:int)->bool:
	if floor_num not in MILESTONES or history.has(floor_num) or ranks.is_empty():return false
	var rank:=history.size()+2
	for key in ranks:ranks[key]=rank
	history[floor_num]=rank
	return true

func multiplier(key:String)->String:
	return Recovery.percent(STEPS[ranks[key]-1])

func bonus_change(floor_num:int)->String:
	if not history.has(floor_num):return ""
	var rank:int=history[floor_num]
	return "回复倍率 %s → %s"%[Recovery.percent(STEPS[rank-2]),Recovery.percent(STEPS[rank-1])]

func notice(floor_num:int)->String:
	if not history.has(floor_num):return ""
	return "天赋升至 %d 阶   ·   %s"%[history[floor_num],bonus_change(floor_num)]

func change(key:String,floor_num:int)->String:
	if not history.has(floor_num):return ""
	var rank:int=history[floor_num]
	return "%s   %s → %s"%[GIFTS[key][0],Recovery.percent(rate(key,tier,rank-1)),Recovery.percent(rate(key,tier,rank))]

func _give(run,h:Dictionary,mult:=1.,all:=false)->void:
	var u:SagaUnit=h.unit
	if not is_instance_valid(u) or u.hp<=0. or mult<=0.:return
	var fraction:=rate(h.key,tier,ranks[h.key])*mult
	var total:=.0
	for ally in (run.living(run.heroes) if all else [h]):
		var recipient:SagaUnit=ally.unit
		if recipient.faction!=u.faction:continue
		var gain:=recipient.heal(recipient.max_hp*fraction,u,"trial_gift" if u.encounter!=null else "hero_gift")
		if gain<=0.:continue
		total+=gain
		# 高频吸血合并反馈，不能让每击的光芒遮住敌人前摇。
		if u.encounter!=null and run.glyphs.scene and ally.state.get("gift_glow",0)<=run.elapsed:
			ally.state.gift_glow=run.elapsed+30
			run.arena.manifest("supplies",recipient.position,{"caster":recipient})
	if total>0.:recovered[h.key]+=total

func wine(h:Dictionary)->void:
	h.state.wine_stacks=mini(5,h.state.get("wine_stacks",0)+1)

func hit(run,h:Dictionary,enemy:Dictionary,foe:SagaUnit,damage:float,source:String,basic:bool)->void:
	var u:SagaUnit=h.unit
	if not is_instance_valid(u) or u.hp<=0. or damage<=0.:return
	var s:Dictionary=h.state
	match h.key:
		"wu_song":
			if foe.hp<=0.:wine(h)
		"lin_chong":
			if foe.hp>0. or not enemy.get("officer",false):return
			if source=="lin_thrust" or run.battle._lin_duels.any(func(d):return d.caster==u and d.target==foe and d.t>0.):
				_give(run,h)
		"lu_zhishen":
			# 原版地裂和回音先施晕、扣血，再广播招式释放。多路地裂在核心按人去重。
			if source in ["lu_zhishen_q","lu_zhishen_r"] and (u.encounter==null or run.glyphs.echo_depth==0) and foe._stun_t>0.:
				s.stunned_count=s.get("stunned_count",0)+1
		"li_kui":
			if basic and u.hp<u.max_hp*.5:_give(run,h,damage/u.max_hp)
		"hua_rong":
			if not basic:return
			var far:=u.position.distance_squared_to(foe.position)>=pow(5.*Board.SCALE,2)
			s.far_hits=s.get("far_hits",0)+1 if far else 0
			if s.far_hits>=6:
				s.far_hits=0
				_give(run,h)
		"hu_sanniang":
			if basic and s.get("blade_return",0)>_now(run,h):
				s.blade_return=0
				_give(run,h)

func _now(run,h:Dictionary)->int:
	return run.glyphs.time if h.unit.encounter!=null else run.time

func cast(run,h:Dictionary,data:Dictionary)->void:
	var s:Dictionary=h.state
	var now:int=_now(run,h)
	match data.id:
		"lu_zhishen_q","lu_zhishen_r":
			var n:int=s.get("stunned_count",0)
			s.stunned_count=0
			if n>=4 and now>=s.get("meditation",0):
				s.meditation=now+180
				_give(run,h)
		"wu_wine":
			_give(run,h,s.get("wine_stacks",0))
			s.wine_stacks=0
		"qin_ming_q":
			if data.contacts.size()>=4:_give(run,h)
		"hu_sanniang_q":
			if data.contacts.size()>=3:s.blade_return=now+120
		"song_rally","song_lead":
			_give(run,h,1.,true)
		"wu_yong_q":
			# 回气随本次原招，半秒后的「倒卷」等变招不重复计人。
			if not data.contacts.is_empty():
				s.pearl_due=now+15
				s.pearl_hits=mini(5,data.contacts.size())

func tick(run,h:Dictionary)->void:
	var s:Dictionary=h.state
	match h.key:
		"wu_yong":
			if s.has("pearl_due") and s.pearl_due<=_now(run,h):
				_give(run,h,s.pearl_hits)
				s.erase("pearl_due")
		"gongsun_sheng":
			# 包括「翻云覆雨」在闪避落点分出的雨。两片雨重叠只记一拍。
			var wet:=false
			for dot in run.battle._ground_dots:
				if dot.caster!=h.unit or dot.t<=0.:continue
				if dot.ability_id!="gong_blackrain" and not dot.get("split_rain",false):continue
				if (Geometry2D.get_closest_point_to_segment(h.unit.position,dot.strip_a,dot.strip_b).distance_to(h.unit.position)<=dot.r if dot.has("strip_a") else h.unit.position.distance_squared_to(dot.pos)<=dot.r*dot.r):
					wet=true
					break
			if not wet:
				s.rain_steps=0
				return
			s.rain_steps=s.get("rain_steps",0)+1
			if s.rain_steps>=30:
				s.rain_steps=0
				_give(run,h)
