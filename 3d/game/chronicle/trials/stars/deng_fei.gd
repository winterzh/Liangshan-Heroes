extends "verse.gd"
var band:={}
var rattles:=0
var front:={}
var displaced:=[]
var plunging:=[]
var bolt:SagaUnit
var directed:=Vector2.ZERO

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot==W:
		var e=eff.duplicate()
		directed=direction(p,at)
		if has("偏心齿圈"):e.rune_push=directed
		if has("烟中见齿"):
			for v in near(at,129.):
				if use_mark(v,"信烟"):
					at=at.move_toward(v.position,16.)
					break
		if has("合齿断弦"):e.delayed_strike=true
		return {"effect":e,"at":at}
	if slot==R and (has("左右双钩") or has("钩头脱手")):
		var e=eff.duplicate()
		if has("左右双钩"):e.rune_allow=[]
		if has("钩头脱手"):
			e.stun=.0
			e.pull_dist=.0
		return {"effect":e}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var group=targets(slot,data)
	if slot==Q:
		band=b._orbit_zones.back()
		rattles=2
		if has("挡刀铁胆"):arm("挡刀铁胆",150)
		if has("火星归心"):later(149,_last)
	if slot==W:
		front=zone("齿",at,data.radius,90,"steel","sweep",at+directed*data.radius)
		front.dir=directed
		if data.effect.get("delayed_strike",false):later(15,_close.bind(front,data.effect))
		else:_guard(at,data.radius,group)
		if has("空齿护身") and at.distance_to(p)<27.:
			var v=closest(p,206.)
			var toward=direction(p,v.position) if v else forward()
			for s in [1.,-1.]:zone("拦齿",p+toward.rotated(s*.5)*39.,23.,105,"steel","orb")
	if slot==E:
		if has("楔钉落轮") and front and front.until>now and group.any(func(v):return is_instance_valid(v) and inside(v.position,front)):
			arc(front.pos,front.dir,front.r,.56,170.)
		var rows=group.filter(func(v):return is_instance_valid(v))
		rows.sort_custom(func(a,c):return a.position.distance_to(p)<c.position.distance_to(p))
		var marked_count=0
		var nails=0
		for v in rows:
			if has("信炮散钉") and not v.is_hero and v.hp<=0. and nails<2:
				zone("钉",v.position,27.,90,"steel","stake")
				nails+=1
			if not live(v):continue
			if has("烟中见齿") and v.is_ranged and marked_count<2:
				mark(v,"信烟",182,"gold")
				marked_count+=1
			if has("号炮找将") and chief(v) and live(v._pending_target):
				mark(v,"信烟",92,"fire")
				ink("ring",v.position,45.,29,"gold")
				later(28,echo.bind(v.position,45.,.64))
	if slot==R:_grapple(data,group)

func _close(z:Dictionary,e:Dictionary)->void:
	var pack=near(z.pos,z.r)
	for v in pack:
		if infantry(v) and z.pos.distance_to(v.position)<z.r*.5:mark(v,"断弦",121,"steel")
	var change={"delayed_strike":false}
	if e.has("rune_push"):change.rune_push=e.rune_push
	variant(W,z.pos,change)
	_guard(z.pos,z.r,pack)

func _guard(at:Vector2,r:float,group:Array)->void:
	displaced=ids(group)
	if has("半朵牙轮"):ink("sweep",at,r,48,"steel",at+front.dir*r,90.)

func _last()->void:
	var people=near(p,101.).filter(infantry)
	for v in people.slice(0,2):pull(p+forward()*25.,51.,v)

func _grapple(data:Dictionary,group:Array)->void:
	var ray=direction(p,data.target)
	var end=p+ray*data.effect.len
	if has("左右双钩"):
		for s in [-1.,1.]:
			var edge=p+ray.rotated(s*.25)*205.
			beam(p,edge,17,"steel")
			for v in line(p,edge,18.):
				if not infantry(v) or v in group or not b.map._segment_open(p,v.position):continue
				variant(R,v.position,{"len":216.,"rune_allow":[v.entity_id],"pull_dist":data.effect.pull_dist,"stun":data.effect.stun})
				group.append(v)
				break
	if has("铁钩扣壁") and not b.map._segment_open(p,end):
		var stop=free_at(p,end)
		for v in near(stop,89.):
			if not infantry(v) or v in group or not b.map._segment_open(stop,v.position):continue
			beam(stop,v.position,16,"steel")
			pull(stop,63.,v)
			strike(v,.52)
			group.append(v)
			break
	plunging=[]
	var sparked=false
	for v in group:
		if not live(v):continue
		if has("钩头脱手") and not v.uninterruptible:plunging.append(v)
		elif v.entity_id in displaced:
			displaced.clear()
			gift()
		if has("见烟回钩"):
			if use_mark(v,"信烟"):later(14,home_attack.bind(v,p,221.,.5))
			elif not sparked:
				sparked=true
				mark(v,"信烟",121,"fire")
	if not plunging.is_empty():offer(R,"钩头脱手",18,"脱钩")

func recast(slot:int,_at:Vector2)->void:
	if slot==R and take("钩头脱手"):
		for v in plunging:
			if live(v):pierce(v.position,p,17.,.49,2,v)
		plunging.clear()

func tick()->void:
	if plunging:
		for v in plunging.duplicate():
			if not live(v):
				plunging.erase(v)
				continue
			var dest=v.position.move_toward(p,minf(22.,maxf(.0,p.distance_to(v.position)-v.radius-u.radius)))
			v.position=b.map.limit_displacement(v.position,dest,v.movement_profile,v.radius)
			if v.entity_id in displaced:
				displaced.clear()
				gift()
			if p.distance_to(v.position)<=u.radius+v.radius+1. or not ready("钩头脱手"):
				v.apply_stun(1.5)
				plunging.erase(v)
		if not plunging:take("钩头脱手")
	if band and band.t>0. and band.tick_t<=.038 and once("弹",6):
		var people=near(p,band.r)
		if has("铁丸跳齿") and rattles>0 and front and front.until>now and p.distance_to(front.pos)<front.r+band.r:
			for v in near(front.pos,193.):
				if not inside(v.position,front):
					shoot(front.pos,v,.57)
					rattles-=1
					break
		if has("火眼连打") and people.size()==1 and once("连",58):
			for i in 3:later(i*3+1,home_attack.bind(people[0],p,band.r+24.,.32))
		if live(bolt):
			shoot(p,bolt,.61)
			bolt=null
	if now%3:return
	if front and front.until>now and has("半朵牙轮"):
		for v in near(front.pos,front.r+10.):
			if absf(front.pos.distance_to(v.position)-front.r)<=13. and front.dir.dot(v.position-front.pos)>0. and enters(front,v):slow(v)
	for z in patches("钉"):
		var v=first_other(z.pos,null,z.r)
		if v:
			trip(v)
			remove(z)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if live(shot.shooter) and use_mark(shot.shooter,"断弦"):return true
	for z in patches("拦齿"):
		if distance(z.pos,shot.position,to)<z.r:
			remove(z)
			return true
	if shot.target==u and to.distance_to(p)<55. and take("挡刀铁胆"):
		bolt=shot.shooter if live(shot.shooter) else null
		return true
	return false
