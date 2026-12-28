extends RefCounted
const Peril=preload("res://chronicle/trials/peril.gd")
## 先锋活着才会发令。临时火线、落炮、护阵全部走正常战场的粒子与护盾。
const Ink=preload("res://ui/ink.gd")
const Zone=preload("res://chronicle/trials/telegraph.gd")
const Board=preload("res://chronicle/trials/level.gd")
enum { MORTAR, LINE, BASTION, RING }
const TITLES:=["落炮","火矢","铁壁","震地"]
const TELLS:=["离开红圈","横移避箭","斩先锋破盾","进内圈或撤出"]
const SALVOS:=["连珠炮","交叉火","","回马阵"]
## 30 步一秒。这里保留原始步数，落炮和震地按场地圆圈速率换算，直线火矢不变。
const WINDUP:=[75,60,0,90]
const WINDUP_BONUS:=[3,0,-6]
const SALVO_WINDUP:=[69,66,61]
const WALL:="trial_bastion"
# 落炮、火矢、护盾、震地。连发每轮锁定一次，十字交叉处只认一次命中。
# 普通的先锋、旗官使用英雄最大气血的最终比例，不再套巨将与机关的增幅。
const DANGER:=[[.118,.118,0.,.118],[.30,.30,0.,.25],[.56,.44,0.,.54]]
# 绝境每波都能借阵。给守军留血和眩晕窗口，收尾仍需出手。普通保留旧威力。
const COUNTER:=[.42,1.,.60]
var caller:={}
var kind:=-1
var zones:=[]
var span:=0
var left:=0
var ready:=0
var launches:=0
var wall:=0
var _protected:=[]
var _posted:=0
var salvo:=false
var _center:=Vector2.ZERO
var _axis:=Vector2.RIGHT
var _cue:=""
var _approach:=[]
var _bait:={}
var turned:=0
var _turn_left:=0
var _struck:=0

func raise_flag(run,officer:Dictionary,style:int,triple:=false)->void:
	clear()
	kind=style
	caller=officer
	launches=0
	salvo=triple
	ready=[44,39,24][run.challenge]
	var u:SagaUnit=caller.unit
	caller.label=SALVOS[kind]+"旗官" if salvo else TITLES[kind]+"先锋"
	u.display_name=caller.label
	if salvo:
		run.flags+=1
		u.order_hold_position()
		ready=[47,43,35][run.challenge]
		run.events.append(["note",SALVOS[kind]+"第三击落地前斩旗，震晕守军并重置闪避"])
		return
	if kind==BASTION:ready=2
	# 猎骑之后的火力手在队伍后方架设一轮阵地。杀掉他可以在落弹前撤掉阵法。
	if kind in [MORTAR,LINE] and run.floor_no>=4:
		_posted=30*(13 if run.challenge==2 else 10)
		u.order_hold_position()

func holding(e:Dictionary)->bool:
	return (_posted>0 or salvo) and e==caller

func _lift()->void:
	for u in _protected:
		if not is_instance_valid(u) or u._shield_ability!=WALL:continue
		u._shield=.0
		u._shield_t=.0
		u._shield_peak=.0
		u._shield_ability=""
	_protected.clear()
	wall=0

func clear()->void:
	_retire()
	_bait={}
	_turn_left=0
	_lift()
	for shot in _approach:
		if is_instance_valid(shot) and not shot.is_queued_for_deletion():shot.queue_free()
	_approach.clear()
	if (_posted>0 or salvo) and is_instance_valid(caller.get("unit")) and caller.unit.hp>0.:caller.unit.order_stop()
	salvo=false
	_posted=0
	caller={}
	left=0
	ready=0

func fallen(run)->void:
	if salvo:
		run.routed+=1
		var banner:=SagaBattle.EchoSlamFx.new()
		banner.position=Board.logic(caller.p)
		banner.rad=Board.SCALE*4.2
		run.battle.fx_root.add_child(banner)
		for e in run.living(run.enemies):
			if not e.boss and e!=caller:e.unit.apply_stun(2.4)
		for h in run.living(run.heroes):h.dash=0
		run.events.append(["sound","horn"])
		run.events.append(["note","军旗已破！守军眩晕 2.4 秒，闪避已就绪"])
	clear()

func _retire()->void:
	for zone in zones:zone.retire()
	zones.clear()

func goal()->String:
	if salvo:
		if left==0:return "%s　·　斩旗震敌　·　第 %d 轮将至"%[SALVOS[kind],launches+1]
		return "%s %d/3　·　%s　%.1f 秒"%[SALVOS[kind],launches,_cue,ceili(left/3.)*.1]
	if kind==BASTION:
		if launches==0:return "铁壁先锋　·　集火破盾"
		if wall>0:return "铁壁　%.1f 秒　·　斩先锋立即破盾"%(ceili(wall/3.)/10.)
		return "铁壁将起　%.1f 秒　·　先杀先锋"%(ceili(ready/3.)/10.)
	if _turn_left>0 and left==0:return "借阵伤敌 %d 人　·　趁乱追击"%_struck
	var timer:="　%.1f 秒"%(ceili(left/3.)/10.) if left>0 else ""
	return "%s　·　%s%s"%[caller.label,TELLS[kind],timer]

func _damage_ratio(tier:int,summon:bool)->float:
	var power:float=DANGER[tier][kind]
	if tier==1:
		# 回马阵的首尾两击是小圆，第二击才是广域震地。交叉火同轮只算一次。
		if salvo and kind==RING and launches!=2:power=.30
		if salvo and summon:power*=1.55
		return power
	if salvo:
		power+=(.027 if tier==0 else .01)*(launches-1)
		if summon:power*=1.55
	return Peril.field(tier,power)

func _place(run,p:Vector2,b:Vector2,r:float,hole:=.0)->void:
	var zone:=Zone.new()
	zone.setup(run.arena,p,b,r,Vector2.RIGHT,0.,hole)
	zones.append(zone)

static func windup_steps(order:int,tier:int,triple:bool)->int:
	var steps:int=SALVO_WINDUP[tier] if triple else WINDUP[order]+WINDUP_BONUS[tier]
	return Defs.circle_steps(steps) if order in [MORTAR,RING] else steps

func _salvo(run,at:Vector2)->void:
	# 每轮单独锁定。交叉火保持最初的纵横轴，回马阵第二击留出上一击的落点。
	span=windup_steps(kind,run.challenge,true)
	left=span
	if launches==1:
		_center=at
		_axis=caller.p.direction_to(at)
		if _axis.is_zero_approx():_axis=Vector2.RIGHT
	match kind:
		MORTAR:
			_cue=["引开落炮","避开两侧炮","避开整排炮火"][launches-1]
			var offset:=_axis.orthogonal()
			if launches==2:offset=_axis
			if launches!=2:_place(run,at,at,2.91)
			if launches>1:
				for side in [-1.,1.]:
					var target:Vector2=at+offset*side*(5.83 if launches==3 else 3.38)
					_place(run,target,target,2.31)
		LINE:
			_cue=["横移避箭","转向避箭","走两线之间"][launches-1]
			if launches!=2:_place(run,at-_axis*21.,at+_axis*21.,1.56)
			if launches!=1:
				var flank:=_axis.orthogonal()*18.
				_place(run,at-flank,at+flank,1.56)
			if launches==3:zones[0].cross_with(zones[1])
		RING:
			_cue=["离开红圈","回到内圈","再次撤出"][launches-1]
			if launches==2:_place(run,_center,_center,9.3,3.48)
			else:_place(run,at,at,3.6)
	run.events.append(["sound","drum"])

func _order(run)->void:
	var p:Vector2=caller.p
	var at:Vector2=run.leader.p
	launches+=1
	if salvo:
		_salvo(run,at)
		return
	if kind==BASTION:
		_lift()
		for e in run.living(run.enemies):
			if e.get("officer",false) or e.boss or e.p.distance_to(p)>7.:continue
			if e.unit._shield>.0:continue
			e.unit.apply_shield(e.max_hp*.35,2.4,WALL)
			_protected.append(e.unit)
		wall=72 if _protected else 0
		ready=149
		return
	span=windup_steps(kind,run.challenge,false)
	left=span
	_bait=run.leader
	match kind:
		MORTAR:
			_place(run,at,at,2.48)
			if run.challenge==2:
				var off:=p.direction_to(at).orthogonal()*5.6
				_place(run,at+off,at+off,2.1)
				_place(run,at-off,at-off,2.1)
		LINE:
			var dir:=p.direction_to(at)
			if dir.is_zero_approx():dir=Vector2.RIGHT
			_place(run,p,at+dir*11.,1.22)
		RING:
			_place(run,at,at,7.,2.5)
	run.events.append(["sound","drum"])

func _crossbow(run,zone)->void:
	var count:=clampi(ceili(zone.length/2.14),4,19)
	for i in count:
		var arrow:=SagaBattle.ArrowShotFx.new()
		var t:float=(.47+i+.24*sin(i*37.77))/count
		var axis:Vector2=zone.dir
		var p:Vector2=zone.a.lerp(zone.b,t)+axis.orthogonal()*.56*sin(2.1*i)
		arrow.end_w=Board.logic(p)
		arrow.position=arrow.end_w-axis*91.+Vector2.UP*10.
		arrow.big=true
		arrow.set_meta(&"quarrel",i)
		run.battle.fx_root.add_child(arrow)
		_approach.append(arrow)

func _redirect(run)->void:
	# 斩旗连发、护盾和守将不在此列。号令锁定的英雄须走出全部红区，换将不重选。
	if salvo or _bait.is_empty() or not is_instance_valid(_bait.unit) or _bait.unit.hp<=0.:return
	for zone in zones:
		if zone.contains(_bait.p):return
	_struck=0
	for e in run.enemies.duplicate():
		if e.boss or e.get("officer",false) or e.hp<=0. or not is_instance_valid(e.unit):continue
		for zone in zones:
			if not zone.contains(e.p):continue
			var u:SagaUnit=e.unit
			u.take_damage(u.max_hp*float(COUNTER[run.challenge]),null,false,false,"formation_counter")
			if is_instance_valid(u) and u.hp>0.:
				u.apply_stun(.72)
				run.battle.spawn_impact(u.position,true,u)
			_struck+=1
			break
		if _struck>=(6 if run.challenge==0 else 10):break
	if _struck>0:
		turned+=_struck
		run.diverted+=_struck
		run.army.divert(run,_struck)
		_turn_left=47

func _fire(run)->void:
	_approach.clear()
	var b:SagaBattle=run.battle
	for zone in zones:
		if kind==LINE:
			var fx:=SagaBattle.FireLineFx.new()
			fx.position=Board.logic(zone.a)
			fx.length=zone.length*Board.SCALE
			fx.dir=zone.dir
			fx.set_meta(&"ignition",zone.radius)
			b.fx_root.add_child(fx)
		elif kind==MORTAR:
			var burst:=SagaBattle.FlameburstFx.new()
			burst.position=Board.logic(zone.a)
			burst.rad=zone.radius*Board.SCALE
			b.fx_root.add_child(burst)
		else:b._do_echo(caller.unit,{},1.,Board.logic(zone.a),zone.radius*Board.SCALE,0,[])
	var victims:Array=run.living(run.heroes)
	if salvo:victims.append_array(run.living(run.summons))
	for h in victims:
		for zone in zones:
			if zone.contains(h.p):
				var fraction:=_damage_ratio(run.challenge,not h.has("key"))
				h.unit.take_damage(h.unit.max_hp*fraction,caller.unit,false,false,"trial_formation")
				break
	run.events.append(["sound","cannon" if kind==MORTAR else "fire"])
	_redirect(run)
	_retire()
	if salvo:
		run.volleys+=1
		if launches<3:
			ready=[34,30,19][run.challenge]
		else:
			var u:SagaUnit=caller.unit
			clear()
			if run.ensure_leader():u.order_amove(run.leader.unit.position)
		return
	ready=[96,81,55][run.challenge]

func tick(run)->void:
	if not caller:return
	if _turn_left>0:_turn_left-=1
	if not is_instance_valid(caller.unit) or caller.unit.hp<=0.:
		clear()
		return
	if _posted>0:
		_posted-=1
		if _posted==0:caller.unit.order_amove(run.leader.unit.position)
	if wall>0:
		wall-=1
		if not _protected.any(func(u):return is_instance_valid(u) and u._shield_ability==WALL):wall=0
		if wall==0:_lift()
	if left>0:
		left-=1
		for zone in zones:
			zone.progress(span-left,span)
			if kind==LINE and left==7:_crossbow(run,zone)
			if kind==MORTAR and left==14:
				var shot:=SagaBattle.MeteorFx.new()
				shot.start_w=caller.unit.position
				shot.end_w=Board.logic(zone.a)
				shot.rad=zone.radius*Board.SCALE
				shot.life=14./30.
				run.battle.fx_root.add_child(shot)
				_approach.append(shot)
		if left==0:_fire(run)
	elif ready>0:ready-=1
	elif caller.unit._stun_t<=0. and caller.unit._silence_t<=0.:_order(run)

func paint(c:Control,host)->void:
	if not caller or caller.hp<=0.:return
	# 蓄力条和瞄准提示各占一处。旗手已出画时仍显示倒数。
	if left>0 and (not host.run.run.boss or host.run.run.boss.warnings.is_empty()):
		var box:Rect2=host.hud.cast_bar()
		var title:String=SALVOS[kind]+" %d/3"%launches if salvo else TITLES[kind]
		var message:="%s　·　%s　%.1f 秒"%[title,_cue if salvo else TELLS[kind],ceili(left/3.)*.1]
		var x:=1.-float(left)/maxi(1,span)
		Ink.wash(c,box,Color("29181aeb"),Color("401c1bf2"),13.)
		Ink.outline(c,box,Color("bc714faa"),13.)
		var a:=box.position+Vector2(16,39)
		var width:=box.size.x-32.
		c.draw_line(a,a+Vector2(width,0),Color("170e11"),4.)
		c.draw_line(a,a+Vector2(width*x,0),Color("ec6b3c").lerp(Color("ffe1a2"),x),2.4,true)
		Ink.diamond(c,a+Vector2(width*x,0),3.5,Color("fff5cc"))
		Ink.type_in(c,message,box.grow_individual(-12,0,-12,-7),20,Color("fff0cd"),0)
	var u:SagaUnit=caller.unit
	if not is_instance_valid(u):return
	var base:Vector3=host.eye.display_anchor(u)
	if host.eye.is_position_behind(base):return
	var origin:Vector2=(host.eye.display_pixel(u,.36)-host.hud.position)/host.hud.scale
	if not Rect2(Vector2.ZERO,c.size).grow(40.).has_point(origin):return
	var width:=clampf(host.eye.meters_to_pixels(.76,base)/host.hud.scale.x,11.,27.)
	var hover=host.arena.battle.overlay.hover_unit
	var clarity:=.42 if is_instance_valid(hover) and hover!=u and not host.arena.battle._ability_armed.is_empty() else 1.
	var ink:=Color("ffe394",clarity)
	var dark:=Color("2b1009",.87*clarity)
	# 两片虎符随先锋的实际插值脚点缩放。让出正面，避免贴着货架时看成目标圈。
	for s:float in [-1.,1.]:
		var middle:=origin+Vector2(s*width,.0)
		var flank:=Vector2(s*3.5,.0)
		var tip:=middle+flank
		var bow:=PackedVector2Array([middle-flank+Vector2.UP*8.,tip+Vector2.UP*4.,tip+Vector2.DOWN*3.,middle-flank+Vector2.DOWN*7.])
		c.draw_polyline(bow,dark,4.2,true)
		c.draw_polyline(bow,ink,1.8,true)
		Ink.diamond(c,middle+flank,2.48,ink)
