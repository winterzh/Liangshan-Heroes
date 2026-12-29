extends "verse.gd"
## 火雨的中心、缺口、收束轴和位移均用战斗场的同一个记录。
var rounds:=0
var firing:={}
var last
var focus
var hits_far:=0
var sights:=[]
var still:=0
var moved:=-99

func start()->void:
	if has("聚火封港"):watch_slot=R

func point_for(slot:int,at:Vector2)->Vector2:
	if slot==W and has("火铳报靶") and live(focus) and marked(focus,"瞄准"):return at.move_toward(focus.position,32.)
	return at

func before(slot:int,at:Vector2,_tgt,r:float,_eff:Dictionary)->Dictionary:
	if slot==W:return {"at":point_for(slot,at)}
	if slot==R and has("甲板火幕") and at.distance_to(p)<47.:return {"r":r+M}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	if slot==Q:
		rounds=0
		last=null
		firing=b._orbit_zones.back()
		if has("双舷开火"):
			firing.broadside=forward()
			firing.art.set_meta(&"broadside",firing.broadside)
		if has("迎头点炮"):
			for v in near(p,47.).filter(infantry).slice(0,2):u.fire_skill_attack(v,.46)
	elif slot==W:
		var group=targets(slot,data)
		if live(focus):use_mark(focus,"瞄准")
		if has("舷边护炮") and at.distance_to(p)<=data.radius:
			var shots=hostile_shots().filter(func(s):return s.position.distance_to(at)<=114.)
			shots.sort_custom(func(a,c):return a.position.distance_squared_to(at)<c.position.distance_squared_to(at))
			for s in shots.slice(0,2):
				beam(at,s.position,12,"fire")
				s.queue_free()
		if has("舷炮跳弹") and group:
			var ray=direction(p,at)
			var from=at
			for i in 2:
				var other=near(from,121.).filter(func(v):return v not in group and (i>0 or absf(ray.cross(v.position-at))>21.))
				if other.is_empty():break
				var v=other.front()
				beam(from,v.position,11,"fire")
				strike(v,.49 if i==0 else .33)
				group.append(v)
				from=v.position
		if has("临岸轰鸣") and wall(at,42.):
			for v in near(at,data.radius+59.):
				if v not in group and wall(v.position,45.):
					strike(v,.49)
					slow(v)
	elif slot==R and u.encounter!=null:
		var z=fields(R).back()
		var fx=z.storm_art
		var ray=direction(p,at)
		z.ignited=true
		var wide=z.r
		if take("聚火封港"):
			var side=ray.orthogonal()
			z.r=wide*.31
			z.strip_a=at-side*wide
			z.strip_b=at+side*wide
			fx.set_meta(&"rain_axis",side)
			fx.set_meta(&"rain_ratio",Vector2(1.31,.31))
		if has("甲板火幕") and at.distance_to(p)<47.:
			z.quiet=41.
			fx.set_meta(&"quiet_center",41./wide)
		if has("目送飞火"):
			for v in near(at,wide*1.5):
				if marked(v,"烟标") and absf(distance(v.position,z.get("strip_a",at),z.get("strip_b",at))-z.r)<29.:
					ink("ring",v.position,43.,17,"fire")
					later(17,echo.bind(v.position,43.,.72))
					break
		if has("逆风扬帆"):
			z.axes=ray
			z.step=0

func hit(slot:int,v:SagaUnit,_amount:float)->void:
	if slot==Q:last=v
	if slot==W:
		if p.distance_to(v.position)>4.*M:arm("远弹"+str(v.entity_id),90)
		if has("狼烟追命") or has("目送飞火"):mark(v,"烟标",120,"fire")

func attack(v:SagaUnit,_amount:float)->void:
	var ray=direction(p,landed_at)
	if use_mark(v,"远弹"):gift()
	if has("狼烟追命") and use_mark(v,"烟标"):
		ink("orb",v.position,18.,17,"fire")
		shoot(v.position,closest(v.position,118.,v),.58,true)
	if take("三发换膛"):arc(p,ray,3.*M,.49,55.)
	if has("三发换膛") and count("装膛",3):arm("三发换膛",152)
	if has("瞄远压舷"):
		if take("瞄远压舷"):pierce(landed_at,landed_at+ray*98.,14.,.61,1,v)
		hits_far=(hits_far+1 if previous_enemy==v.entity_id else 1) if p.distance_to(landed_at)>4.*M else 0
		if hits_far==3:
			arm("瞄远压舷",143)
			hits_far=0
	if has("桅顶散花"):
		sights.append(v.entity_id)
		if sights.size()==4:
			for x in near(p,210.).filter(func(w):return w.entity_id not in sights).slice(0,2):u.fire_followup(x,p,.41)
			sights=[]
	if has("顺水送客") and v.hp<=0. and in_fire(landed_at) and once("火星",90):
		shoot(landed_at,closest(landed_at,115.,v),.63,true)

func move(_from:Vector2,d:float)->void:
	if d>.05:moved=now

func tick()->void:
	if watch_slot==R:
		if aim_world.is_finite():
			still+=1
			if still>=15:arm("聚火封港",30)
		else:still=0
	if firing:
		if firing.t<=0.:
			if has("火铳报靶") and live(last):
				focus=last
				mark(last,"瞄准",144,"blood")
			firing={}
		elif has("火筒落水") and firing.tick_t<=.034 and firing.t<firing.tick*1.5 and now-moved<3 and rounds<2:
			rounds+=1
			var at=p-heading*38.
			zone("火斑",at,25.,48,"fire")
			burn(at,25.,1.6)
	for z in patches("火斑"):
		for v in near(z.pos,z.r):
			if enters(z,v):slow(v,.72,.8)
	if has("逆风扬帆"):
		for z in fields(R):
			if not z.has("axes") or z.step>=3 or (z.span-z.t)/z.span<(1.+z.step)*.24:continue
			var d=z.axes*(64./3.)
			z.step+=1
			z.pos+=d
			if is_instance_valid(z.get("storm_art")):z.storm_art.position=z.pos
			if z.has("strip_a"):
				z.strip_a+=d
				z.strip_b+=d
