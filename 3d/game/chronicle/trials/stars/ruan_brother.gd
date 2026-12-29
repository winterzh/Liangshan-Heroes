extends "verse.gd"
var ride:=false
var dive:=false
var from_river:=Vector2.ZERO
var shadow:SagaUnit
var tide:=0
var strokes:=0
var last_dir:=Vector2.ZERO
var first:={}
var volley:SagaUnit
var body:=false

func before(slot:int,at:Vector2,_tgt,r:float,_eff:Dictionary)->Dictionary:
	if slot==W and has("两桨并拢"):
		var dir=direction(p,at)
		var group=near(at,r+41.).filter(infantry)
		for side in [-1.,1.]:
			for v in group:
				if dir.cross(v.position-at)*side>0.:
					pull(at,47.,v)
					break
	return {}

func cast(slot:int,data:Dictionary)->void:
	var ray=direction(data.origin,data.target)
	var at:Vector2=data.target
	if slot==Q:
		from_river=p
		ride=true
		dive=false
		if has("江底潜锋"):offer(Q,"江底潜锋",maxi(1,ceili(u._charge_t*30.)),"蓄浪")
	if slot==W:
		if has("顺舷借力"):
			for z in patches("水迹"):
				if crosses(p,at,z.pos,z.end,12.):
					pierce(at,at+ray*32.,18.,.62,3,null,"frost")
					break
		if has("推舟撞岸") and wall(at,42.):
			for s in [-1.,1.]:pierce(at,at+ray.orthogonal()*s*32.,18.,.54,2,null,"frost")
		if has("拍翻追舸") and forward().dot(ray)<0.:
			var enemy=first_other(at,null,72.)
			if enemy:push(enemy,ray,32.)
	if slot==E:
		body=true
		tide=0
		strokes=0
		if has("水形分劲"):arm("水形分劲",300)
		if has("水形护航"):arm("水形护航",300)
	if slot!=R:return
	var group=troupe(data)
	if not group:return
	shadow=group.front()
	first={}
	if has("隔江对渡"):
		var foe=closest(p,209.)
		if foe:shadow.position=free_at(foe.position,foe.position+direction(p,foe.position)*36.)
		arm("隔江对渡",900)
	if has("故布疑舟"):
		wait_at(shadow,shadow.position)
		for v in near(shadow.position,105.).filter(infantry).slice(0,3):v.apply_taunt(shadow,2.)
		later(60,release_pet.bind(shadow))
	if has("真身换渡"):arm("真身换渡",900)
	if has("散影归潮"):arm("散影归潮",900)

func _land()->void:
	ride=false
	take("江底潜锋")
	if hits[Q].size()>=3:arm("分水",60)
	if has("分波双刃"):
		zone("水刃",from_river,11.,60,"frost","stake")
		later(60,pierce.bind(from_river,p,23.,.61,7,null,"frost"))
	if has("逆浪回寨"):offer(Q,"逆浪回寨",60,"沿浪退")
	if has("踏波留路") or has("顺舷借力"):trail(from_river,p,"水迹",90,21.,"frost")
	elif has("水形分劲"):trail(from_river,p,"水迹",60,16.,"frost")
	if dive:echo(p,67.,.69)

func again(slot:int)->String:
	if slot==R and live(shadow):
		if ready("真身换渡") and p.distance_to(shadow.position)<=128.:return "换渡"
		if ready("散影归潮"):return "收影"
	return super.again(slot)

func recast(slot:int,at:Vector2)->void:
	if slot==Q:
		if ride and u._charge_t>0. and take("江底潜锋"):
			u._charge_t+=.5
			u._charge_dash=maxf(.01,u._charge_dash-M/u.CHARGE_SPEED)
			dive=true
		elif take("逆浪回寨"):
			var old=p
			drift(from_river)
			beam(old,p,14,"frost")
			for v in line(old,p,21.):slow(v,.5,1.4)
	if slot!=R or not live(shadow):return
	if again(R)=="换渡" and take("真身换渡"):
		var a=p
		u.position=shadow.position
		shadow.position=a
		for end in [p,a]:zone("短浪",end,48.,45,"frost","mist")
	elif take("散影归潮"):
		var n=clampi(ceili(shadow._summon_ttl/10.),1,3)
		var a=shadow.position
		var ray=direction(a,at)
		for i in n:later(3+7*i,pierce.bind(a,a+ray*115.,24.,.41,4,null,"frost"))
		b.despawn_summon(shadow)
		take("真身换渡")
		shadow=null

func _pair(actor:SagaUnit,v:SagaUnit)->void:
	if not ready("隔江对渡") or not live(shadow):return
	if first.get(v.entity_id,actor.entity_id)!=actor.entity_id:
		take("隔江对渡")
		pierce(p,shadow.position,22.,.62,5,null,"frost")
	else:first[v.entity_id]=actor.entity_id

func ally_hit(actor:SagaUnit,v:SagaUnit,_id:String,basic:bool)->void:
	if basic and actor==shadow:_pair(actor,v)

func attack(v:SagaUnit,_d:float)->void:
	if take("分水"):gift()
	_pair(u,v)
	last_dir=direction(p,landed_at)
	if ready("水形分劲"):
		if live(shadow):
			take("水形分劲")
			arc(shadow.position,last_dir,81.,.5,53.)
		else:
			for river in patches("水迹"):
				var foot=Geometry2D.get_closest_point_to_segment(landed_at,river.pos,river.end)
				if foot.distance_to(landed_at)>81. or not b.map._segment_open(foot,landed_at):continue
				take("水形分劲")
				remove(river)
				var source=foot-direction(river.pos,river.end)*14.
				arc(source,direction(source,landed_at),95.,.5,53.)
				break
	if take("水形护航") and v.is_ranged:
		volley=v
		mark(v,"引箭",141,"frost")
	if has("三潮合刃") and body:
		strokes+=1
		if strokes%3==0:
			tide+=1
			show("三潮合刃",maxi(1,300-age(E)),tide)

func drain(_foe:SagaUnit,_amount:float,excess:float)->void:
	if body and has("滴水为甲") and excess>0.:arm("滴水为甲",148)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if shot.target!=u:return false
	if live(shadow) and shot.shooter==volley and use_mark(volley,"引箭"):
		shot.target=shadow
		return false
	return to.distance_to(p)<36. and take("滴水为甲")

func tick()->void:
	if ride and u._charge_t<=0. and u._charge_dash<=0.:_land()
	if has("踏波留路"):
		for z in patches("水迹"):
			for v in line(z.pos,z.end,z.r):
				if enters(z,v):slow(v,.54,1.1)
	for z in patches("短浪"):
		for v in near(z.pos,z.r):
			if enters(z,v):slow(v,.56,1.)
	if body and age(E)>=300:
		body=false
		icons.erase("三潮合刃")
		for i in tide:later(1+i*6,pierce.bind(p,p+last_dir*115.,19.,.5,4,null,"frost"))
