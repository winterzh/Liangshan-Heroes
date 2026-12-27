extends "chapter.gd"
## 武松与李逵。后卷按主招、酒步或冲锋、双刀或蛮力、大招排列。
const CARDS:={
	"wu_song":[
		["wu_tigers","群虎围猎","普攻号令群虎加速扑敌。\n三秒内两虎贴近，合咬一次。\n每三秒可号令一次。","驭虎合击"],
		["wu_wine","醉步穿林","醉中闪避，沿途小兵\n减速并致盲两秒。\n穿过三人，闪避冷却减半。","穿阵解围"],
		["wu_blades","回身双刀","双刀扫中敌人后四秒内，\n绕到另一侧普攻追斩，\n立即刷新双刀一次。","绕背追斩"],
		["wu_drunkgod","借力还刀","醉神挡下物理伤害后，\n闪避落地自动挥双刀。\n每次醉神至多还刀两次。","守中反击"]
	],
	"li_kui":[
		["li_axes","弃斧封路","主动施放双斧回旋后，\n三秒内首次闪避，原地留斧。\n割伤并拖慢追兵两秒。","留斧断后"],
		["li_charge","开山回斧","冲锋收势半秒后，\n飞斧从起点收回，最多伤八人。\n侧移可改变收斧路线。","折线收斧"],
		["li_brawn","双鬼拍门","两秒内换人普攻，\n若两敌仍在近处，各追一斧。\n每三秒可触发一次。","交替点杀"],
		["li_fury","血债血偿","暴走首刀点名。暴走结束前\n对他砍满三刀或亲手砍倒，\n立即刷新冲锋和闪避。","连斩追猎"]
	]
}

const TIMERS:={
	"wu_song":[[4,"hunt_till",90],[6,"turn_till",120],[7,"reply_till",360,"reply_left"]],
	"li_kui":[[4,"shed_till",90],[5,"recall_till",15],[6,"pair_till",60],[7,"debt_till",150,"debt_need"]]
}
const TRAP_RADIUS:=74.
const MAX_RETURN_HITS:=8

## 仅把原战场的飞斧弹道画在结算轨迹上。敌人是否命中由 tick 的实际经过段决定。
class ReturnAxe extends SagaBattle.BoltFx:
	var start:Vector2
	var finish:Vector2
	var span:float

	func _physics_process(delta:float)->void:
		super._physics_process(delta)
		position=start.lerp(finish,minf(1.,_t/span))
		if _t>=span:queue_free()

func _target(run,id:int):
	var row:Dictionary=run._by_id.get(id,{})
	var foe=row.get("unit")
	if not is_instance_valid(foe) or foe.hp<=0. or foe.is_queued_for_deletion():return null
	if foe.faction!=1 or foe.garrisoned or foe.story_outcome!="" or foe._invis_t>0.:return null
	return foe

func _soldier(foe:SagaUnit)->bool:
	return not (foe.is_hero or foe.uninterruptible or foe.has_meta(&"trial_giant"))

func _open(u:SagaUnit,a:Vector2,b:Vector2)->bool:
	return u.map._segment_open(a,b,u.movement_profile)

func _cut(g,u:SagaUnit,foe:SagaUnit,power:float)->void:
	if not g._living(foe) or power<=0.:return
	foe.take_damage(power,u,false,false,"rune")
	g.b.spawn_impact(foe.position,true,foe)

func cast(g,_run,h:Dictionary,data:Dictionary)->void:
	var s:Dictionary=h.state
	match data.id:
		"wu_blades":
			if not g._has(h,6):return
			# 以这次手动横扫为准。快活林的连斩不会改写绕背方向。
			s.turn_origin=data.origin
			s.turn_marks={}
			for contact in data.contacts:
				var foe=contact.unit
				if not g._living(foe) or not _open(h.unit,data.origin,contact.at):continue
				var side:Vector2=contact.at.direction_to(data.origin)
				if not side.is_zero_approx():s.turn_marks[foe.entity_id]=side
			s.turn_till=0 if s.turn_marks.is_empty() else g.time+120
		"wu_drunkgod":
			if g._has(h,7):
				s.reply_left=2
				s.reply_till=0
				s.reply_absorbed=.0
		"li_axes":
			if g._has(h,4):s.shed_till=g.time+roundi(data.effect.dur*30.)
		"li_charge":
			if g._has(h,5):
				# 血债可以立刻退还冲锋。第二次蓄力不能撤回已经离手的斧头。
				s.recall_charge={"origin":data.origin,"seen":false,"force":float(data.effect.dmg)*(.6+.4*data.rank)*.68}
		"li_fury":
			if g._has(h,7):
				s.debt_till=g.time+roundi(data.effect.dur*30.)
				s.debt_foe=0
				s.debt_need=3

func hit(g,run,h:Dictionary,foe:SagaUnit,damage:float,_id:String,basic:bool)->void:
	if not basic or damage<=0.:return
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	if h.key=="wu_song":
		if g._has(h,4) and g.time>=s.get("hunt_ready",0) and g._living(foe) and g.b._count_owned_summons(u,"tiger")>=1:
			s.hunt_foe=foe.entity_id
			s.hunt_ready=g.time+90
			s.hunt_till=s.hunt_ready
			s.hunt_runners={}
			_hunt(g,run,h)
		if g._has(h,6) and s.get("turn_till",0)>g.time and s.turn_marks.has(foe.entity_id):
			var side:Vector2=s.turn_marks[foe.entity_id]
			if s.turn_origin.distance_to(u.position)<24. or side.dot(foe.position.direction_to(u.position))>-.2:return
			if not _open(u,u.position,foe.position):return
			s.turn_till=0
			s.turn_marks.clear()
			g._reduce(u,2)
			g._present("counter","burst",u,foe.position,44.)
			if g._living(foe):
				# 先让主击结算完成，再独立补刀。不能在命中回调里再次杀死同一人。
				s.turn_cut=foe.entity_id
				s.turn_power=minf(96.,u.secondary_basic_damage_against(foe)*1.15)
	else:
		if g._has(h,6) and g._living(foe):_swap(g,run,h,foe)
		if g._has(h,7) and s.get("debt_till",0)>g.time:
			if s.debt_foe==0:
				s.debt_foe=foe.entity_id
				# 追命印按敌人编号归档。与吴用同行时用斧光点名，避免抢掉他的阵中印。
				s.debt_seal=foe.hp>0. and not run.heroes.any(func(hero):return hero.key=="wu_yong" and g._has(hero,2))
				if s.debt_seal:g._present("registry","plant",u,foe.position,.0,(s.debt_till-g.time)/30.,foe)
				elif foe.hp>0.:g._present("hatchets","burst",u,foe.position,32.)
			if s.debt_foe!=foe.entity_id:return
			s.debt_need-=1
			if s.debt_need<=0 or foe.hp<=0.:
				s.debt_till=0
				s.debt_need=0
				g._reduce(u,1)
				h.dash=0
				if g.scene and s.debt_seal:g.scene.manifest("summons",foe.position,{"caster":u,"id":foe.entity_id})
				g._present("hatchets","burst",u,foe.position,52.)

func _hunt(g,run,h:Dictionary)->void:
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	var foe=_target(run,s.hunt_foe)
	if not foe:
		s.hunt_till=0
		return
	var count:=0
	var near:=0
	for cat in g.b.units:
		if not g.b._same_summoner(cat,u,"tiger"):continue
		count+=1
		if cat._stun_t>0. or cat._disarm_t>0. or cat._taunt_t>0.:continue
		# 不改武松或同伴的命令，也不撤回猛虎已经挥出的爪击。
		if not s.hunt_runners.has(cat.entity_id):
			cat.apply_move_boost(1.6,2.)
			s.hunt_runners[cat.entity_id]=true
		if cat._target!=foe and cat._pending_done:cat.order_attack(foe,false,true)
		if cat.position.distance_to(foe.position)<=maxf(46.,cat.strike_reach(foe)) and _open(cat,cat.position,foe.position):near+=1
	if count==0:s.hunt_till=0
	if near<2:return
	s.hunt_till=0
	s.hunt_bite=foe.entity_id

func _swap(g,run,h:Dictionary,foe:SagaUnit)->void:
	var s:Dictionary=h.state
	if g.time<s.get("pair_ready",0):return
	var u:SagaUnit=h.unit
	var old=_target(run,s.pair_foe) if s.get("pair_till",0)>g.time else null
	if old and old!=foe and _open(u,u.position,old.position) and _open(u,u.position,foe.position):
		var r:=maxf(u.position.distance_to(old.position),u.position.distance_to(foe.position))
		if r<=176.:
			# 仍用蛮力的实体飞斧、护甲和着斧时机，只保留两个亲自砍中的目标。
			var axes=g.b.spawn_li_brawn_axes(u,r+1.)
			if axes:
				axes.hits=axes.hits.filter(func(x):return x.target==foe or x.target==old)
				if axes.hits.size()==2:
					s.pair_till=0
					s.pair_ready=g.time+90
					return
	s.pair_foe=foe.entity_id
	s.pair_till=g.time+60

func evade(g,_run,h:Dictionary,p:Vector2)->void:
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	if p.distance_squared_to(u.position)<1. or not _open(u,p,u.position):return
	if h.key=="wu_song":
		if g._has(h,5) and u._drunk_t>0.:
			var count:=0
			for foe in g._near(p.lerp(u.position,.5),p.distance_to(u.position)*.5+40.):
				if not _soldier(foe):continue
				var spot:=Geometry2D.get_closest_point_to_segment(foe.position,p,u.position)
				if spot.distance_to(foe.position)>15.+foe.radius or not _open(u,spot,foe.position):continue
				if foe.temp_speed>=.6:foe.apply_slow(.6,2.,"wu_wine")
				foe.apply_blind(2.)
				count+=1
			if count>0:g._present("wine","spill",u,p.lerp(u.position,.5),47.)
			if count>=3:h.dash=ceili(h.dash*.5)
		if g._has(h,7) and s.get("reply_left",0)>0 and u._phys_immune_t>0. and u._absorbed_phys>s.reply_absorbed:
			s.reply_left-=1
			s.reply_absorbed=u._absorbed_phys
			s.reply_till=0
			# 限此次反击使用战场的近身通路检查，原招与快活林追击的数据保持不变。
			var base:Dictionary=g.b._abilities.wu_blades
			var blow:=base.duplicate(true)
			blow.effect.needs_contact=true
			g.b._abilities.wu_blades=blow
			g._repeat_here(u,2)
			g.b._abilities.wu_blades=base
	elif g._has(h,4) and s.get("shed_till",0)>g.time:
		s.shed_till=0
		s.shed_at=p
		s.shed_end=g.time+60
		if g.scene:g._place(h,p,TRAP_RADIUS,60,true)

func _finish_charge(g,h:Dictionary)->void:
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	var charge:Dictionary=s.recall_charge
	if u.dashing():charge.seen=true
	if u._charge_dash>0. or u._charge_t>0.:return
	s.erase("recall_charge")
	if not charge.seen or charge.origin.distance_to(u.position)<16.:return
	s.recall_origin=charge.origin
	s.recall_force=charge.force
	s.recall_till=g.time+15
	g._present("hatchets","burst",u,s.recall_origin,30.)

func _return(g,h:Dictionary)->void:
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	if s.has("recall_origin"):
		if g.time<s.recall_till:return
		var origin:Vector2=s.recall_origin
		s.erase("recall_origin")
		s.recall_till=0
		# 收势时才定线，允许玩家侧移。取实际冲锋与地形裁出的终点，不穿墙补足射程。
		var end:Vector2=u.map.limit_displacement(origin,u.position,u.movement_profile,1.)
		if origin.distance_to(end)<8.:return
		var n:=maxi(4,ceili(origin.distance_to(end)/18.))
		s.recall_path={"a":origin,"b":end,"n":n,"i":0,"hit":{},"force":s.recall_force}
		if g.scene:
			var blade:=ReturnAxe.new()
			blade.art="axe"
			blade.col=Color("ffad5d")
			blade.position=origin
			blade.start=origin
			blade.finish=end
			blade.span=n/30.
			g.b.fx_root.add_child(blade)
			s.recall_path.display=weakref(blade)
		return
	if not s.has("recall_path"):return
	var flight:Dictionary=s.recall_path
	var start:Vector2=flight.a.lerp(flight.b,float(flight.i)/flight.n)
	flight.i+=1
	var end:Vector2=flight.a.lerp(flight.b,float(flight.i)/flight.n)
	if not _open(u,start,end):
		if flight.has("display"):
			var blade=flight.display.get_ref()
			if is_instance_valid(blade):blade.queue_free()
		s.erase("recall_path")
		return
	for foe in g._near(end,84.):
		if flight.hit.size()>=MAX_RETURN_HITS:break
		if flight.hit.has(foe.entity_id):continue
		var spot:=Geometry2D.get_closest_point_to_segment(foe.position,start,end)
		if spot.distance_to(foe.position)>19.+foe.radius or not _open(u,spot,foe.position):continue
		flight.hit[foe.entity_id]=true
		_cut(g,u,foe,flight.force)
	if flight.i>=flight.n:
		g._present("hatchets","burst",u,end,30.)
		s.erase("recall_path")

func tick(g,run,h:Dictionary)->void:
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	if h.key=="wu_song":
		if s.get("hunt_till",0)>g.time and g.time%3==0:_hunt(g,run,h)
		if s.get("turn_till",0)>0 and g.time%3==0:
			if g.time>=s.turn_till or not s.turn_marks.keys().any(func(id):return _target(run,id)!=null):
				s.turn_till=0
				s.turn_marks.clear()
		if s.has("hunt_bite"):
			var prey=_target(run,s.hunt_bite)
			s.erase("hunt_bite")
			if prey:
				g._present("counter","burst",u,prey.position,53.)
				_cut(g,u,prey,minf(105.,u.secondary_basic_damage_against(prey)*1.45))
		if s.has("turn_cut"):
			var prey=_target(run,s.turn_cut)
			s.erase("turn_cut")
			if prey and _open(u,u.position,prey.position):_cut(g,u,prey,s.turn_power)
		if s.get("reply_left",0)>0:
			if u._phys_immune_t<=0.:
				s.reply_left=0
				s.reply_till=0
			elif u._absorbed_phys>s.reply_absorbed and s.reply_till<=g.time:
				s.reply_till=g.time+ceili(u._phys_immune_t*30.)
	else:
		if s.get("shed_end",0)>g.time and (s.shed_end-g.time)%15==14:
			g._present("hatchets","burst",u,s.shed_at,TRAP_RADIUS)
			var struck:=0
			for foe in g._near(s.shed_at,TRAP_RADIUS):
				if not _open(u,s.shed_at,foe.position):continue
				if _soldier(foe) and foe.temp_speed>=.55:foe.apply_slow(.55,.8,"li_axes")
				_cut(g,u,foe,4.+2.*u.ability_slots[0].rank)
				struck+=1
				if struck>=6:break
		if s.has("recall_charge"):_finish_charge(g,h)
		if s.has("recall_origin") or s.has("recall_path"):_return(g,h)
		if s.get("pair_till",0)>g.time and not _target(run,s.pair_foe):s.pair_till=0
		if s.get("debt_till",0)>g.time and s.debt_foe and not _target(run,s.debt_foe):
			s.debt_till=0
			s.debt_need=0
