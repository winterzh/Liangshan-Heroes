extends RefCounted
const Peril=preload("res://chronicle/trials/peril.gd")
const Traits=preload("res://chronicle/core/hero_traits.gd")
const Sustain=Traits.Extra
## 五将共用预警和命中几何，独立招式循环、转阶段与反击窗口。
const Board=preload("res://chronicle/trials/level.gd")
const Warning=preload("res://chronicle/trials/telegraph.gd")
const Ink=preload("res://ui/ink.gd")
const Rooms=preload("res://chronicle/trials/rooms.gd")
const GUARD_SCALE:=2.
const FINAL_SCALE:=3.
const GUARDS:=[
	["jiang_menshen","蒋门神","等落点锁定再闪避，落地后反击","jiang_smash"],
	["shi_wengong","史文恭","侧移避开龙车，防备回马冲锋","shi_spear"],
	["ling_zhen","凌振","引开炮弹，不要把落点留在队友身边","ling_zhen_q"],
	["wei_dingguo","魏定国","绕到刀背，避开地面余火","wei_dingguo_r"],
	["tong_guan","童贯","听鼓看阵，先近身，再撤出，斜切入隙","tong_drums"]]
const LIFE:=[1320.,2100.,3420.,4880.,7260.]
# 依次对应上面的五位守将。原先统一为 4 倍，凌振保留 65%，其余保留一半。
const LIFE_SCALE:=[2.,2.,2.6,2.,2.]
const ANGER:=["leap","rush","barrage","cross","ring"]
const COUNTERS:=["落地后有一圈余震，切回近身","龙车停下后会回马再冲","看准三炮之间的空隙","别返回刀口，地上还有余火","第一鼓后追加追命炮，定点后再离开"]
const ROTATIONS:=[
	["leap","sweep","line","rush","mark"],
	["rush","line","sweep","rush","leap","mark"],
	["mark","line","barrage","rush","sweep"],
	["sweep","cross","mark","rush","line","leap"],
	["ring","rush","mark","cross","sweep","leap","line"]]
const NAMES:={"leap":"泰山压顶","sweep":"横扫千军","line":"破阵长锋","rush":"龙车冲阵",
	"mark":"追命点杀","cross":"十字焚营","ring":"合围军阵","barrage":"连环炮阵","return":"回马戟","burst":"中军震地","wings":"雁翼双斩"}
## 每对数是常态、狂暴的原始预警步数。先应用难度，再加速圆圈。追踪、弹道与腾空时长不变。
const WINDUP:={
	"leap":Vector2i(105,81), "sweep":Vector2i(88,67), "line":Vector2i(76,57),
	"rush":Vector2i(94,72), "mark":Vector2i(116,90), "cross":Vector2i(111,86),
	"ring":Vector2i(124,97), "barrage":Vector2i(105,81), "return":Vector2i(68,51),
	"burst":Vector2i(108,84), "wings":Vector2i(121,94)}
const AFTERSHOCK_WINDUP:=55 # 蒋门神的落地余震各档同速。
const CIRCLE_ACTIONS:=["leap","mark","barrage","ring","burst"]
const POWER:={"leap":.235,"sweep":.20,"line":.18,"rush":.24,"mark":.21,"cross":.23,"ring":.23,"barrage":.22,"return":.19,"burst":.249,"wings":.254}
# 普通档按五章等差。巨将的普攻直接取面板，弓炮巨将不套用杂兵的远程折扣。
const FIRST_ATTACK:=45.
const FINAL_ATTACK:=62.5
const FINAL_AREA:=Peril.GIANT_NORMAL
const NORMAL_VITALITY:=1.13
var model:String
var title:String
var hint:String
var index:int
var warnings:Array=[]
var move_name:=""
var kind:=""
var enraged:=false
var span:=0
var left:=0
var track:=0
var rest:=0
var rush:=0
var rush_span:=0
var _opening:=0
var _exposed:=0
var _reply_total:=0
var _challenged:=-1
var _clean_reply:=false
var _paid_reply:=-1
var _origin:=Vector2.ZERO
var _landing:=Vector2.ZERO
var _previous:=Vector2.ZERO
var _aim:=Vector2.RIGHT
var _caught:={}
var _victim:={}
var _next:=0
var _cycle:=[]
var _counter:=0
var _shots:Array=[]
var _rng:=RandomNumberGenerator.new()
var _history:=[]
var _giant:SagaUnit
var _gift:={}
const GIANT_SKILLS:={"ling_zhen":"giant_barrage","wei_dingguo":"giant_fire"}
var _fires:=[]
var _second:=false
var _tier:=1
var _debuff:=2
var _follow_up:=false
var _marks:=0
# 童贯在三档都会连擂三鼓，每鼓锁定一次方向。追命炮穿插其间，夺印可去掉追炮。
var drum:=0
const DRUM_OPENING:=83
var clean:=false
var reward:=false
var _pending_volley:=false
var _repeat_drums:=false
const CALLS:=["","一鼓 · 贴近中军","二鼓 · 撤出内圈","三鼓 · 斜切入隙"]

func callout()->String:
	if drum>0 and kind!="mark":return CALLS[drum]
	if track>0:
		if span-left<=track:return "追踪 · "+_victim.label
		return "落点已定 · 闪开"
	if kind=="return":return "回马戟 · 继续侧移"
	if kind=="ring" and hole_is_safe():return move_name+" · 靠近"
	if kind=="rush":return move_name+" · 横移"
	if kind=="sweep":return move_name+" · 绕后"
	if kind=="cross":return move_name+(" · 走两线之间" if warnings.size()>1 else " · 横移避火")
	return move_name

func hole_is_safe()->bool:
	return not warnings.is_empty() and warnings[0].hole>0.

func setup(i:int,value:int)->void:
	index=i
	model=GUARDS[i][0]
	title=GUARDS[i][1]
	hint=GUARDS[i][2]
	_rng.seed=hash([value,i,613])
	_cycle=ROTATIONS[i].duplicate()
	_shuffle()

func _shuffle()->void:
	# 保留辨识度最高的开场招。下次循环换顺序，不连续三次相同。
	for i in range(_cycle.size()-1,1,-1):
		var j:=_rng.randi_range(1,i)
		var tmp=_cycle[i]
		_cycle[i]=_cycle[j]
		_cycle[j]=tmp

func stature()->float:
	return FINAL_SCALE if index==GUARDS.size()-1 else GUARD_SCALE

func normal_attack()->float:
	return lerpf(FIRST_ATTACK,FINAL_ATTACK,float(index)/(GUARDS.size()-1))

static func life_at(i:int,pair:bool,tier:int)->float:
	return Peril.enemy_hp(roundf(LIFE[i]*(1.61 if pair else 1.)*NORMAL_VITALITY),tier,LIFE_SCALE[i])

func arrive(run,u:SagaUnit)->void:
	_giant=u
	_tier=run.challenge
	_debuff=run.route
	u.set_meta(&"trial_giant",stature())
	u.set_meta(&"giant_lift",.0)
	u.max_hp=life_at(index,run.heroes.size()==2,_tier)
	u.hp=roundf(u.max_hp*(.85 if index==0 and _debuff==1 else 1.))
	u.radius=10.5*stature()
	u.base_speed=68.+index*3.
	u.atk_range=21.*stature() if not u.is_ranged else 201.
	u.atk_cd=1.74
	u.atk=Peril.enemy_attack(normal_attack(),_tier)
	u.passive=true
	u.ability_slots.clear()
	u.ability=""
	u.is_cavalry=false
	u.display_name=title
	# 巨将清空原四个技能槽。凌振和魏定国用本关的炮阵、余火判命中，另三将沿用普通战场的普攻条件。
	var profile:=Sustain.entry(model)
	if GIANT_SKILLS.has(model):
		var gift:Array=Traits.GIFTS[model]
		profile=[0,gift[0],Sustain.EVERY,1,roundi(gift[1]*100.),8,gift[3]]
	_gift={"unit":u,"extra":profile,"state":{}}
	run.arena.giant=u
	_opening=36
	rest=36

func hero_contact(run,victim:SagaUnit,basic:bool,source:String)->void:
	if GIANT_SKILLS.has(model):
		if source!=GIANT_SKILLS[model]:return
	elif not basic:return
	var before:=_giant.hp
	Sustain.hit(_gift,victim,false,run._step,null)
	if _giant.hp>before:
		run.events.append(["note","%s · %s　回复 %d 气血"%[title,_gift.extra[1],roundi(_giant.hp-before)]])

func _bonus()->int:
	if reward:return 80
	if kind=="wings":return 0 if _tier==2 else 15
	if _challenged>=0:return 50 if _clean_reply else 10
	return 40

func opening_label()->String:
	if reward:return "破阵"
	if _challenged>=0:return "避招反击" if _clean_reply else "收招"
	return "破绽"

# 一整套招式只有一个反击窗口。队友可接应，连续命中、旧火场、召唤物和行装不能多领。
func reply(run)->void:
	if _exposed<=0 or not _clean_reply or _challenged<0 or _paid_reply==_counter:return
	_paid_reply=_counter
	var share:float=run.care.REPLY[_tier]
	if run.care.party(run,share,"giant_respite")>0.:
		run.events.append(["note","避招反击　·　全队回复 "+run.care.percent(share)])

func damage(_run,amount:float)->float:
	# 出阵倒数已给足准备时间。模型能被点选的第一步就要结算伤害。
	var d:=amount
	if _exposed>0:d*=1.+_bonus()*.01
	elif drum>0:d*=.5 if _tier==2 else .65
	if not enraged:d=minf(d,maxf(0.,_giant.hp-_giant.max_hp*.5))
	return d

func goal()->String:
	if _opening>0:return title+" · 趁他立足未稳，抢攻！"
	if _exposed>0:
		if _bonus()==0:return "未破阵　·　技能命中可解毒　%.1f 秒"%(ceili(_exposed/3.)/10.)
		return "%s　·　伤害 +%d%%　%.1f 秒"%[opening_label(),_bonus(),ceili(_exposed/3.)/10.]
	if drum>0:return "减伤 %d%%　·　%s"%[50 if _tier==2 else 35,"主将须全躲，护盾不算" if clean else "未破阵，收招时解毒"]
	if rush>0:
		if kind=="rush" and index==1 and enraged and _debuff!=0:return "回马在即　·　继续横移"
		return "继续横移　·　留远招追击"
	if left>0 and kind in ["mark","barrage"] and left<=15:return "炮弹在途　·　离开落点"
	if left>0 and kind=="leap" and left<=19:return "即将落地　·　让开"
	if move_name!="" and _challenged>=0 and _clean_reply:
		return "%s避开后反击 +50%%　·　不可打断"%_victim.label
	if move_name!="":return move_name+"　·　"+("狂暴" if enraged else "蓄势")+"，不可打断"
	return hint

func _area(run,a:Vector2,b:Vector2,r:float,dir:=Vector2.RIGHT,angle:=.0,hole:=.0)->void:
	var w:=Warning.new()
	w.setup(run.arena,a,b,r,dir,angle,hole)
	w.shader.set_shader_parameter("charge",kind in ["rush","return"])
	w.shader.set_shader_parameter("brand",kind=="cross")
	warnings.append(w)

func _clear()->void:
	for area in warnings:area.retire()
	warnings.clear()

func _point(v:Vector2)->Vector2:
	return v.clamp(Vector2(-21.7,-9.7),Vector2(45.7,24.7))

func _prepare(run,action:String,chained:=false)->void:
	_follow_up=chained
	_clear()
	kind=action
	if not chained:
		drum=0
		reward=false
		clean=false
		_pending_volley=false
		if index==4 and kind=="ring":
			drum=1
			clean=true
			_pending_volley=enraged and _debuff!=1
	if kind=="burst":drum=2
	if kind=="wings":drum=3
	move_name=NAMES[action]
	var timing:Vector2i=WINDUP[action]
	span=(timing.y if enraged else timing.x)-(4 if _tier==2 else 0)
	if action=="ring" and index==0:span=AFTERSHOCK_WINDUP
	if action in CIRCLE_ACTIONS:span=Defs.circle_steps(span)
	left=span
	track=0
	_caught.clear()
	_exposed=0
	var party:Array=run.living(run.heroes)
	if party.is_empty():
		end_attack()
		return
	_victim=party[_marks%party.size()] if action in ["mark","barrage"] else run.leader
	if not chained:
		# 点名时锁定受考验的人。换将、回马和落地余震都不能抹掉前一段的失手。
		_challenged=_victim.unit.entity_id if index<4 else -1
		_clean_reply=_challenged>=0
	if action in ["mark","barrage"]:_marks+=1
	_counter+=1
	_origin=Board.meters(_giant.position)
	var p:Vector2=_victim.p
	_aim=_origin.direction_to(p)
	if _aim.is_zero_approx():_aim=Vector2.LEFT
	_landing=run.ground(_point(p)) if kind=="leap" else _point(p)
	_giant.order_stop()
	_giant.begin_uninterruptible()
	match kind:
		"rush","return":
			if kind=="return":_aim=_origin.direction_to(_previous)
			var dist:=clampf(_origin.distance_to(p)+7.,13.,34.)
			_landing=_point(_origin+_aim*dist) if kind=="rush" else _previous
			_landing=run.ground(_landing)
			_aim=_origin.direction_to(_landing)
			var reach:=2.05 if enraged else 1.83
			if index==1 and _debuff==1:reach*=.62
			_area(run,_origin,_landing,reach)
			p=_landing
		"line":
			var edge:=_origin+_aim*49.
			_area(run,_origin,edge,2.16 if index==3 else 1.5)
			if index==2 and enraged and _debuff!=1:
				for side in [-1.,1.]:
					var off:Vector2=_aim.orthogonal()*5.4*side
					_area(run,_origin+off,edge+off,1.25)
		"sweep":
			if p.distance_to(_origin)>11.:
				kind="line"
				move_name=NAMES.line
				_area(run,_origin,_origin+_aim*48.,2.16 if index==3 else 1.5)
			else:
				_area(run,_origin,_origin,11.,_aim,deg_to_rad(65. if enraged else 54.))
		"mark","leap","barrage":
			track=16 if kind=="leap" else 23
			if index==2 and _debuff==0:track=0
			p=_landing
			var r:=3.65 if kind=="leap" else 3.25
			_area(run,p,p,r)
			if (kind=="barrage" or (enraged and index==2)) and (index!=2 or _debuff!=1):
				for side in [-1.,1.]:
					var off:Vector2=_aim.orthogonal()*6.9*side
					_area(run,p+off,p+off,2.8)
		"cross":
			var half:=2.16 if index==3 else 1.72
			_area(run,p-_aim*22.,p+_aim*22.,half)
			if index!=3 or _debuff!=1:
				var d:=_aim.orthogonal()
				_area(run,p-d*22.,p+d*22.,half)
				warnings[0].cross_with(warnings[1])
		"burst":
			# 上一拍安全区外沿和下一拍之间留一道能步行切换的窄带。
			_area(run,_origin,_origin,6.05)
		"wings":
			var arc:=deg_to_rad(41. if _tier==2 else 38.)
			# 远端两翼的半宽不超过一次横移。身后是船舷时也能靠步行侧让。
			arc=minf(arc,asin(minf(1.,5.92/maxf(.1,p.distance_to(_origin)))))
			for sign_side:float in [-1.,1.]:
				_area(run,_origin,_origin,15.2,_aim*sign_side,arc)
		"ring":
			if index==0:
				move_name="裂地余震"
				_area(run,_origin,_origin,10.8,Vector2.RIGHT,0.,4.5)
			else:
				_area(run,_origin,_origin,20.,Vector2.RIGHT,0.,9.9 if _debuff==0 else 6.6)
	_history.append(kind)
	_giant._face_dir(_aim,true)
	_giant.begin_cast_windup(span/30.,Color("ff752b"))
	run.battle.play_effect.emit("windup",_giant.position,{"caster":_giant,"id":GUARDS[index][3],"duration":span/30.,
		"target":Board.logic(p),"target_unit":null if kind in ["rush","return"] else _victim.unit,"color":Color("ffa147"),"serial":_giant._cast_serial,"slot":0})
	run.events.append(["sound","drum"])

func heavy_fraction()->float:
	if _tier==0:
		var old:float=POWER[kind]+.008*index+(.018 if enraged else 0.)
		return old*(1.10 if index==4 else 1.)
	# 狂暴改变连招，普通裸接按本章攻击与童贯攻击之比结算。菇毒另在 incoming 计一次。
	var normal:=FINAL_AREA*normal_attack()/FINAL_ATTACK
	return normal+(.085 if _tier==2 else 0.)

func _hurt(run,unit:SagaUnit)->void:
	if unit.hp<=0. or _caught.has(unit.entity_id):return
	_caught[unit.entity_id]=true
	if unit.entity_id==_challenged and run._by_id.get(_challenged,{}).get("immune",0)==0:_clean_reply=false
	if drum>0 and unit==run.leader.unit and run.leader.immune==0:clean=false
	unit.take_damage(unit.max_hp*heavy_fraction(),_giant,false,false,"giant_"+kind)
	if unit.hp<=0.:return
	if kind=="leap" and unit.encounter and run._by_id.get(unit.entity_id,{}).get("immune",0)==0:
		unit.apply_stun(.72)
	run.battle.spawn_impact(unit.position,true,unit)

func _strike(run)->void:
	for u in run.battle.units.duplicate():
		if not is_instance_valid(u) or u.faction!=0 or u.hp<=0.:continue
		for area in warnings:
			if area.contains(Board.meters(u.position)):
				_hurt(run,u)
				break

func _blaze(run,p:Vector2,axis:=Vector2.RIGHT)->void:
	if p!=_point(p):return
	var hot:=Warning.new()
	hot.setup(run.arena,p,p,2.12)
	hot.progress(1,1)
	hot.shader.set_shader_parameter("dashed",true)
	# 圈内让出体积火的深度和颜色，圈缘标出伤害边界。火舌、灰烬和圈同生同灭。
	hot.shader.render_priority=-2
	var lifetime:=30 if _debuff==0 else 93
	var flame:=Rooms.light_fire(run.arena,hot.mesh,Vector3.UP*(.09-hot.mesh.position.y),.814+_fires.size()*2.37)
	flame.origin_time=run._step/30.-.58
	var ground=run.battle._add_ground_fire_visual(Board.logic(p),hot.radius*Board.SCALE,lifetime/30.)
	if ground:
		ground.set_meta(&"hazard_fuel","xie_zhen_r")
		ground.set_meta(&"fuel_axis",axis)
		# 真实火场已描出并集边界，去掉单个预警盘，保留下挂的体积火。
		hot.mesh.mesh=null
	_fires.append([hot,lifetime,flame,ground,run._step])
	_heat(run,_fires.back())

func _heat(run,fire:Array)->void:
	var flame=fire[2]
	var fade:=smoothstep(0.,10.,float(fire[1]))
	flame.visible=true
	flame.sync(run._step/30.,run.arena.wind,.60,.76+.16*sin(flame.phase+run._step*.12),fade,run.arena.quality)
	# 复用战斗地火的灯光预算，十字火线不能再开十六盏点光源。
	flame.lamp.visible=false
	flame.embers.visible=run.arena.quality>0 and fade>.2

func _quench(fire:Array)->void:
	fire[0].retire()
	if is_instance_valid(fire[3]):fire[3].queue_free()

func end_attack()->void:
	_clear()
	for shot in _shots:
		if is_instance_valid(shot):shot.queue_free()
	_shots.clear()
	if is_instance_valid(_giant):
		_giant.uninterruptible=false
		_giant._cast_t=0.
		_giant.set_meta(&"giant_lift",.0)
	for fire in _fires:_quench(fire)
	_fires.clear()
	left=0
	rush=0
	drum=0
	reward=false
	move_name=""

func _burn(run)->void:
	for fire in _fires:
		fire[1]-=1
		if fire[1]==0:_quench(fire)
		else:_heat(run,fire)
	if _fires.is_empty():return
	_fires=_fires.filter(func(f):return f[1]>0)
	# 十字火阵相交的火眼共享伤害间隔。新档留半秒走出，整段 3.1 秒最多六跳。
	if _tier==0 and run._step%15:return
	for h in run.living(run.heroes):
		if _tier>0 and run._step<h.state.get("next_burn",0):continue
		for fire in _fires:
			if run._step-fire[4]>=(6 if _tier==0 else 15) and fire[0].contains(h.p):
				if _tier>0:h.state.next_burn=run._step+15
				h.unit.take_damage(h.unit.max_hp*Peril.field(_tier,[.038,.08,.10][_tier]),_giant,false,false,"giant_fire")
				break

func _impact(run)->void:
	var b:SagaBattle=run.battle
	_giant._cast_t=0.
	if run.arena.people.has(_giant.entity_id):run.arena.people[_giant.entity_id].impact(GUARDS[index][3])
	_giant._begin_cosmetic_swing(_aim)
	if kind in ["rush","return"]:
		rush_span=maxi(10,ceili(_origin.distance_to(_landing)*.87))
		rush=rush_span
		run.events.append(["sound","horn"])
		return
	if kind=="leap":
		_giant.position=Board.logic(_landing)
		_giant.set_meta(&"giant_lift",0.)
	_strike(run)
	for area in warnings:
		if area.length>.0:
			var fx:=SagaBattle.FireLineFx.new()
			fx.position=Board.logic(area.a)
			fx.length=area.length*Board.SCALE
			fx.dir=area.dir
			fx.set_meta(&"ignition",area.radius)
			if index==2 and kind=="line" and run.arena.generals_art and run.arena.generals_art.has_method("volley_fire"):
				fx.set_meta(&"_art_concealed",true)
			b.fx_root.add_child(fx)
			if index==3:
				# 火场相交而头尾留出口。交叉处不重复铺火或多次伤害。
				var count:=ceili(area.length/3.85)
				for i in range(1,count):
					var at:Vector2=area.a+area.dir*area.length*(float(i)/count)
					if not _fires.any(func(f):return f[0].a.distance_squared_to(at)<.64):_blaze(run,at,area.dir)
		elif kind in ["sweep","wings"]:
			var arc:=SagaBattle.SpearSweepFx.new()
			arc.position=_giant.position
			arc.rad=area.radius*Board.SCALE
			arc.set_meta(&"strike_sector",Vector2(area.dir.angle(),area.angle))
			if kind=="sweep" and run.arena.generals_art and run.arena.generals_art.has_method("sweep_cut"):
				arc.set_meta(&"_art_concealed",true)
			b.fx_root.add_child(arc)
			if index==3:
				# 五堆余火的整个伤害盘都必须落在刀口的预警扇面内。
				var separation:=maxf(.0,float(area.angle)-asin(2.12/6.1)-.01)*.5
				for i in range(-2,3):
					var ray:=_aim.rotated(i*separation)
					_blaze(run,_origin+ray*6.1,ray.orthogonal())
		else:
			if kind in ["barrage","mark"]:
				var fx:=SagaBattle.FlameburstFx.new()
				fx.position=Board.logic(area.a)
				fx.rad=area.radius*Board.SCALE
				b.fx_root.add_child(fx)
			else:b._do_echo(_giant,{},1.,Board.logic(area.a),area.radius*Board.SCALE,0,[])
			if index==3:_blaze(run,area.a)
	b.shake(6.,Board.logic(_landing))
	run.events.append(["sound","cannon" if index in [2,3] else "drum"])
	_finish(run)

func _finish(run)->void:
	left=0
	_giant.uninterruptible=false
	_clear()
	if run.living(run.heroes).is_empty():
		end_attack()
		return
	move_name=""
	if drum>0:
		if drum==1 and _pending_volley:
			_pending_volley=false
			_prepare(run,"mark",true)
			return
		if drum<3:
			_prepare(run,"burst" if drum==1 else "wings",true)
			return
		drum=0
		run.drums+=1
		if clean:run.dodged+=1
		reward=clean
		_exposed=DRUM_OPENING if clean else 33
		rest=_exposed+26
		_giant.order_stop()
		if clean:
			var share:float=run.care.DRUMS[_tier]
			var message:="三鼓皆空！童贯阵脚大乱，趁现在反击"
			if run.care.party(run,share,"giant_respite")>0.:message="三鼓皆空！全队回复 "+run.care.percent(share)+"，趁现在反击"
			run.events.append(["note",message])
			run.events.append(["sound","horn"])
		return
	if enraged and not _follow_up:
		if index==0 and kind=="leap":
			_prepare(run,"ring",true)
			return
		if index==4 and kind=="cross" and _debuff!=1:
			_prepare(run,"mark",true)
			return
	if kind=="rush" and index==1 and enraged and _debuff!=0:
		_previous=_origin
		_prepare(run,"return",true)
		return
	var extended:bool=(index==0 and _debuff==0) or (index==1 and kind in ["rush","return"] and _debuff==1)
	var extra:int=(-11 if _tier==2 else 0)+(30 if extended else 0)
	rest=(55 if enraged else 70)+extra
	_exposed=(30 if enraged else 40)+extra
	_reply_total=_exposed
	# 破绽出现之前已经在场的持续招式可以继续伤敌、触发符文，不能冒充这次反击。
	# 与中了菇毒后标记旧火场的办法相同。同一种招式此时重放可以拿到奖励。
	if _clean_reply:
		for h in run.living(run.heroes):run.glyphs.old_attacks(h.unit)
	_giant.order_stop()

func _drive(run)->void:
	var before:=_origin.lerp(_landing,1.-float(rush)/rush_span)
	rush-=1
	var p:=_origin.lerp(_landing,1.-float(rush)/rush_span)
	_giant.position=Board.logic(p)
	_giant._face_dir(_aim,true)
	for u in run.battle.units.duplicate():
		if not is_instance_valid(u) or u.faction!=0 or u.hp<=0.:continue
		var q:=Board.meters(u.position)
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q,before,p))<=warnings[0].radius:_hurt(run,u)
	if rush>0:warnings[0].advance(p)
	if rush%4==0:run.battle.spawn_impact(_giant.position,true,_giant)
	if rush==0:
		run.battle.shake(5.,_giant.position)
		_finish(run)

func _wind(run)->void:
	left-=1
	var spent:=span-left
	if kind in ["rush","return"]:
		_giant.position=Board.logic(_origin)
		_giant._face_dir(_aim,true)
	if spent<=track and _victim.hp>0.:
		var p:=_point(_victim.p)
		if kind=="leap":p=run.ground(p)
		for area in warnings:area.place(area.a+p-_landing)
		_landing=p
		# 只追到锁定时刻。多枚炮弹的相对间距和朝向由出招时的落点决定，不随转身旋转。
		if _origin.distance_squared_to(p)>.0001:_aim=_origin.direction_to(p)
	if kind in ["leap","mark","barrage"]:_giant._face_dir(_aim,true)
	if kind=="leap" and left<=19:
		var t:=1.-left/19.
		_giant.position=Board.logic(_origin.lerp(_landing,t))
		_giant.set_meta(&"giant_lift",4.*t*(1.-t)*4.6)
	if left==15 and kind in ["barrage","mark"]:
		_shots.clear()
		for area in warnings:
			var shot:=SagaBattle.MeteorFx.new()
			shot.start_w=_giant.position
			shot.end_w=Board.logic(area.a)
			shot.rad=area.radius*Board.SCALE
			shot.life=.5
			if run.arena.generals_art:shot.set_meta(&"_art_concealed",true)
			run.battle.fx_root.add_child(shot)
			_shots.append(shot)
	for area in warnings:area.progress(spent,span,spent<=track)
	if left==0:_impact(run)

func tick(run)->void:
	if not is_instance_valid(_giant) or _giant.hp<=0.:return
	if _opening>0:_opening-=1
	if not enraged and _giant.hp<=_giant.max_hp*.5:
		enraged=true
		var clue:String=COUNTERS[index]
		if (index==1 and _debuff==0) or (index in [2,4] and _debuff==1):clue="军令已截，连招被破"
		run.events.append(["note",title+" · 狂暴！"+clue])
		run.events.append(["sound","horn"])
		_second=kind!=ANGER[index] and drum==0
		# 若半血恰逢鼓阵，先出一招其他攻势再返回狂暴鼓阵。
		_repeat_drums=drum>0
	_burn(run)
	if not run.living(run.heroes):return
	if left>0:_wind(run)
	elif rush>0:_drive(run)
	elif rest>0:
		rest-=1
		if _exposed>0:_exposed-=1
		elif _opening==0 and _giant._state==SagaUnit.ST_IDLE and is_instance_valid(run.leader.unit):
			_giant.order_attack(run.leader.unit)
	else:
		# 转阶段不从头播放开场招。避开前一招及远距离时会变为直线的横扫。
		var next:String=""
		if _second:
			next=ANGER[index]
			_second=false
		else:
			for tries in _cycle.size()+1:
				if _next>=_cycle.size():
					_shuffle()
					_next=0
				next=_cycle[_next]
				_next+=1
				if next=="sweep" and Board.meters(_giant.position).distance_to(run.leader.p)>11.:next="line"
				if _repeat_drums and next=="ring":continue
				# 龙车接回马算同一组，回马后不要紧接第二组相同冲锋。
				if next!=kind and not (kind=="return" and next=="rush"):break
			if _repeat_drums:
				_second=true
				_repeat_drums=false
		_prepare(run,next)

func paint(c:Control,host)->void:
	if not is_instance_valid(_giant) or _giant.hp<=0.:return
	if warnings.is_empty():return
	var box:Rect2=host.hud.cast_bar()
	var signal_text:=callout()
	var progress:=1.-float(left)/maxi(1,span)
	if left>0:signal_text+="   %.1f 秒"%(ceili(left/3.)/10.)
	Ink.wash(c,box,Color("301419f5"),Color("4a1918f2"),13.)
	Ink.outline(c,box,Color("e59c60e8"),13.)
	var base:=box.position+Vector2(15,40)
	var width:=box.size.x-30.
	c.draw_line(base,base+Vector2(width,0),Color("241316"),5.)
	if progress>.0:c.draw_line(base,base+Vector2(width*progress,0),Color("ff8355").lerp(Color("ffd595"),progress),4.)
	Ink.diamond(c,base+Vector2(width*progress,0),4.,Color("ffe5a9"))
	if track>0:
		var lock:=base+Vector2(width*track/span,0.)
		c.draw_line(lock-Vector2(0,4),lock+Vector2(0,4),Color("fff8dd"),2.)
	if drum>0:
		for sign_x:float in [-1.,1.]:
			for i in 3:
				var point:=box.get_center()+Vector2(sign_x*(172.-13.*i),-3.)
				Ink.diamond(c,point,4.6 if i+1==drum else 3.3,Color("ffe2a1") if i<drum else Color("85544d"))
	Ink.type_in(c,signal_text,box.grow_individual(-13,1,-13,-7),21,Color("fff0cd"),0)
