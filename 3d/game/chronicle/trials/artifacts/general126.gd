extends Node3D
## 只从闯关读出招时刻、位置和范围。上招余势跨过回马、余震、追炮和三鼓的瞬时换招。
## arena 放置完人物后调用，在 cues.tick 之前写入本作的器物、绸带、火星合批。
const Move=preload("res://chronicle/trials/artifacts/general_move126.gd")
const Cannon=preload("res://chronicle/trials/artifacts/cannon126.gd")
const Charge=preload("res://chronicle/trials/artifacts/charge126.gd")
const Impact=preload("res://chronicle/trials/artifacts/impact126.gd")
const Drums=preload("res://chronicle/trials/artifacts/general_drums126.gd")
const Fallout=preload("res://chronicle/trials/artifacts/general_fallout126.gd")
const Blade=preload("res://chronicle/trials/artifacts/general_blade126.gd")
const Sweep=preload("res://chronicle/trials/artifacts/impact_cut126.gd")
const Blast=preload("res://chronicle/trials/artifacts/cannon_fire126.gd")
const Solid=preload("res://chronicle/trials/artifacts/general_solid126.gdshader")
var _host
var _controller
var _dust:=Fallout.new()
var _blade:=Blade.new()
var _cannon:=Cannon.new()
var _charge:=Charge.new()
var _impact:=Impact.new()
var _drums:=Drums.new()
var _move:Move
var _last:Move
var _serial:=-1
var _clock:=.0
var _mobile:=false
var _solid:ShaderMaterial
var _air_serial:=-1
var _air_step:=0
var _air_position:Vector2
var _air_stride:Vector2

func bind(host)->void:
	_host=host
	var parent=host.get_parent()
	if parent and "_step_credit" in parent:_controller=parent
	_mobile=OS.has_feature("mobile") or RenderingServer.get_current_rendering_method()=="mobile"
	_cannon.dust=_dust
	_charge.dust=_dust
	_impact.dust=_dust
	_drums.dust=_dust

func contact(victim:SagaUnit,source:String,basic:bool)->void:
	# 仅在实际扣除气血之后接收，不通过预警形状推断命中。
	if _host.released or not is_instance_valid(_host.giant) or not _host.expedition or not _host.expedition.boss:return
	_impact.contact(_host,victim,source,basic)

func _credit()->float:
	return clampf(_controller._step_credit,.0,.9999) if _controller else .0

static func _stride(done:int,span:int,credit:float,speed:float)->Vector2:
	# 物理回调不随变速设置改变。半速下同一个战斗步会被显示两遍，后半段须接着前半段走。
	var at:=float(done)+credit
	return Vector2(at,minf(span,at+speed))/span

func _airborne(figure,boss,step:int)->void:
	# 起跳时保留人物原来的一个逻辑步插值。变速下按战斗步记录实际位移，
	# 同一步的后半段不能清空步幅，也不能让地面的挡墙裁去空中轨迹。
	if _air_serial!=boss._counter:
		_air_serial=boss._counter
		_air_step=step-int(Move.FLIGHT_STEPS)+boss.left
		_air_position=_host.giant.position if _air_step==step else Move.Board.logic(boss._origin)
		_air_stride=Vector2.ZERO
	if step>_air_step:
		var current:Vector2=_host.giant.position
		_air_stride=(current-_air_position)/(step-_air_step)
		_air_position=current
		_air_step=step
	var ahead:=_credit()+Engine.get_physics_interpolation_fraction()*Engine.time_scale
	if ahead>1.:
		# 碰到守在落点的人后已开始减速，继续按上一段速度外推会先越过他，再倒退一帧。
		var t:float=1.-boss.left/Move.FLIGHT_STEPS
		var expected:=Move.Board.logic(boss._origin.lerp(boss._landing,t))
		if _air_position.distance_squared_to(expected)>.04:ahead=1.
	figure.previous=_air_position+_air_stride*(ahead-1.)
	figure.newest=figure.previous

func prime_motion()->void:
	var run=_host.expedition
	if not run or not run.boss or run.phase!=run.Phase.FIGHT:return
	var boss=run.boss
	if not is_instance_valid(_host.giant) or _host.giant.hp<=.0:return
	if boss.rush<=0:
		# 追踪瞄准会改朝向。Figure 自己按原本角速度转身，不能直接拧动骨架。
		if boss.left>0 and boss.kind in ["leap","mark","barrage"] and not boss._aim.is_zero_approx():
			var figure=_host.people.get(_host.giant.entity_id)
			if is_instance_valid(figure):
				figure.desired=atan2(boss._aim.x,boss._aim.y)
				if boss.kind=="leap" and boss.left<=Move.FLIGHT_STEPS:_airborne(figure,boss,run._step)
		return
	# 龙车判定按两端间的固定步长扫过。单位分离会把物理坐标短暂推向一侧，
	# 下步回到冲程时可能跨过角色模型的瞬移阈值。只替换本帧的显示插值端点。
	if boss.rush_span<=0:return
	var model=_host.people.get(_host.giant.entity_id)
	if not is_instance_valid(model):return
	var stride:=_stride(boss.rush_span-boss.rush,boss.rush_span,_credit(),Engine.time_scale)
	model.previous=Move.Board.logic(boss._origin.lerp(boss._landing,stride.x))
	model.newest=Move.Board.logic(boss._origin.lerp(boss._landing,stride.y))

func _retire()->void:
	if _serial<0 and _impact.strikes.is_empty():return
	_move=null
	_last=null
	_impact.strikes.clear()
	_drums.reset()
	_charge.reset()
	_serial=-1
	_air_serial=-1
	_clock=.0
	_dust.commit()
	_blade.commit()

func _sync(boss,step:int)->void:
	if _serial!=boss._counter and not boss.warnings.is_empty():
		_serial=boss._counter
		if _move and _move.due<=step:_last=_move
		_move=Move.new(_host,boss,step)
		_blade.carry(_move,_last)
		var v=_host.cues.rituals.company.v
		if _move.kind in ["barrage","mark"]:_cannon.prepare(v)
		if _move.drum>0:_drums.prepare(v)
		if _move.deck and _move.kind in ["leap","rush","return"]:_impact.prepare(v)
		if _mobile:
			# 手机透明队列会让鼓身背面穿过正面。仅将首领专用的实心器物放入同一个深度材质。
			if not _solid:
				_solid=ShaderMaterial.new()
				_solid.shader=Solid
			for key:String in ["trial_drum126",Drums.HEAD,Cannon.SHELL,Impact.CHIP]:
				if v.sources.has(key) and not v.parts.has(key):v._tray(key).group.material_override=_solid
	elif _move and (boss.left>0 or boss.rush>0):
		_move.observe(_host,boss)
	elif _move and (step<_move.due+roundi(_move.duration*30.) or (step-_move.due)/30.>_move.duration+1.04):
		_move=null
	if _last and (step-_last.due)/30.>_last.duration+1.04:_last=null

func _draw(v,cast:Move,actor,light:bool)->void:
	var age:=(_clock-cast.due)/30.
	match cast.kind:
		"mark","barrage":_cannon.draw(v,_host,cast,actor,age,light)
		"line":
			if cast.index==2:volley_fire(v,cast,actor,age,light)
		"leap":_impact.leap(v,cast,actor,age,light)
		"rush","return":_charge.draw(v,_host,cast,actor,age,light)
	_blade.draw(self,v,cast,actor,age,light)

func volley_fire(v,cast:Move,actor,age:float,light:bool)->void:
	Blast.draw(v,_dust,_host,cast,actor,age,light)

func sweep_cut(v,cast:Move,actor,light:bool)->void:
	Sweep.draw(v,cast,actor,(_clock-cast.due)/30.,_impact.strikes,light)

func tick(dt:float)->void:
	var run=_host.expedition
	if not run or run.phase!=run.Phase.FIGHT or not run.boss or not is_instance_valid(_host.giant) or _host.giant.hp<=.0:
		_retire()
		return
	var step:int=run._step
	_sync(run.boss,step)
	if not _move and not _last and _impact.strikes.is_empty():
		_dust.commit()
		_blade.commit()
		return
	# 可变帧率下只在当前 1/30 秒内插值，下一步确认之前不能先出现落地、爆炸或收鼓。
	var ahead:=_credit()+Engine.get_physics_interpolation_fraction()*Engine.time_scale
	if not _controller:ahead=maxf(ahead,_clock+dt*30.-step)
	_clock=step+clampf(ahead,.0,.9999)
	# 只用连续时刻取样骨架。快速播放时同一步内会渲染多次，绸结也要跟着当帧戟尖移动。
	if _move:_move.stamp=(step+ahead)/30.
	if _last:_last.stamp=(step+ahead)/30.
	var v=_host.cues.rituals.company.v
	var actor=_host.people.get(_host.giant.entity_id)
	if _move and _move.kind=="leap" and is_instance_valid(actor):
		var left:=_move.due-step
		if left>.0 and left<=Move.FLIGHT_STEPS:
			actor.position.y=Move.height(1.-maxf(.0001,left-ahead)/Move.FLIGHT_STEPS)
	var light:bool=_host.quality==0 or _mobile or _host.eye.radius>49.
	if _move or _last:_dust.prepare(self,_host,light)
	var mix_before:float=v.mix
	var lamp_before:bool=v.lamp_eligible
	v.lamp_eligible=false
	v.set_mix(.0)
	if _last:_draw(v,_last,actor if _last.kind=="leap" else null,light)
	if _move:_draw(v,_move,actor,light)
	_drums.draw(v,_host,_move,_last,actor,_clock,light)
	if not _impact.strikes.is_empty():_impact.contacts(v,_host,_clock,light)
	if _move and _move.kind=="sweep":sweep_cut(v,_move,actor,light)
	_dust.commit()
	_blade.commit()
	v.set_mix(mix_before)
	v.lamp_eligible=lamp_before
