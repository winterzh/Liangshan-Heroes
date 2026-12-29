extends "verse.gd"
## 默认灵纹立即结算；多瞄半秒才落暗雷。每枚雷独立计时，复用原招实际爆发。
var charges:=[]
var aim_ticks:=0
var twin
var slices:=0
var touched:=[]
var origin:=Vector2.INF
var cut:=false
var detonated:=0

func start()->void:
	if has("延时揭符"):watch_slot=R

func point_for(slot:int,at:Vector2)->Vector2:
	if slot==R and has("移纹换位") and age(E)<=60 and origin.distance_to(at)<54.:return origin
	return at

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot!=R:return {}
	var e=eff.duplicate()
	at=point_for(slot,at)
	if take("蓄雷"):e.delayed_strike=true
	return {"at":at,"effect":e}

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		if has("脚边暗纹"):zone("暗纹",p,45.,90,"violet")
		if has("折光易形"):
			twin=fake(p,4.,0)
			arm("折光易形",120)
		if has("凝光磨刃"):arm("蓄棍",16)
		if has("棍身拨羽"):
			var shots=hostile_shots()
			if shots:
				var shot=shots.front()
				shoot(shot.position,shot.shooter,.51)
				shot.queue_free()
	if slot==E:
		origin=data.origin
		if has("藏身回影"):
			offer(E,"藏身回影",60,"返影")
			ink("mark",origin,16.,60,"jade")
		if has("踏烟掩路"):zone("烟",origin,45.,66,"mist","mist")
		if has("移纹换位"):ink("ring",origin,53.,60,"violet")
		var ray=direction(origin,p)
		if has("掠影压肩"):
			var pair=side_pair(p,ray,61.)
			if pair.size()==2:
				for v in pair:push(v,ray,22.)
		if under(p,"余纹") or under(p,"暗纹") or under(p,"灵纹"):arm("伏击",111)
		if has("轻点引纹"):
			for z in charges+patches("余纹"):
				if now<z.until and inside(p,z) and not z.cut:
					z.cut=true
					pierce(p-ray.rotated(.69)*62.,p+ray.rotated(.69)*62.,19.,.58)
					break
	if slot==R:
		var at:Vector2=data.target
		if data.effect.get("delayed_strike",false):
			if charges.size()>=2:_explode(charges.front())
			var z=zone("灵纹",at,data.radius,92,"violet")
			z.cut=false
			z.set_at=now
			charges.append(z)
			offer(R,"延时揭符",90,"引爆灵纹")
		else:_after_blast(at,data.radius)

func _after_blast(at:Vector2,r:float,used:=false)->void:
	detonated+=1
	zone("余纹",at,r,99,"violet").cut=used
	if has("砖缝断纹"):
		for ray in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			if b.map.is_open_world(at+ray*36.):continue
			var hit_ids=[]
			for sign_ in [-1.,1.]:
				var end=_trace(at,ray.orthogonal()*sign_,r+52.,.0,[],{}).pos
				beam(at,end,14,"violet")
				for v in line(at,end,19.):
					if v.entity_id not in hit_ids and b.map._segment_open(at,v.position):
						hit_ids.append(v.entity_id)
						strike(v,.41)
			break
	if has("伏棍成门"):
		var z=snare_trace(at,direction(p,at).orthogonal(),72.,60,"棍影","steel","rope")
		for v in line(z.pos,z.end,z.r):enters(z,v)

func _explode(z:Dictionary)->void:
	if z not in charges:return
	charges.erase(z)
	remove(z)
	if not charges:take("延时揭符")
	var at=z.pos
	var allowed=near(at,z.r).filter(func(v):return b.map._segment_open(at,v.position))
	variant(R,at,{"radius":z.r,"rune_allow":ids(allowed)})
	_after_blast(at,z.r,z.cut)

func recast(slot:int,at:Vector2)->void:
	if slot==E and take("藏身回影") and origin.is_finite():
		beam(p,origin,15,"jade")
		u.position=origin if b.map.is_open_world(origin,u.movement_profile) else free_at(p,origin)
	if slot==R and charges:_explode(pick(charges,at))

func attack(v:SagaUnit,_d:float)->void:
	var ray=direction(p,landed_at)
	if take("伏击"):gift()
	if take("折光易形") and live(twin):
		pierce(twin.position,landed_at+direction(twin.position,landed_at)*79.,18.,.58,1,v)
		twin._summon_ttl=.01
	if take("凝光磨刃"):pierce(p,p+ray*148.,12.,.54,5)
	if has("刃下刻线") and v.entity_id==previous_enemy and live(v) and not marked(v,"刃线"):
		mark(v,"刃线",121,"steel")
		touched.append(v)
		ink("rope",p,4.,16,"steel",v.position)
	if has("镜棱散刃") and v._def_down_t>0. and once("光棱",90):
		shoot(v.position,closest(v.position,119.,v),.63)
	if take("挑开甲页"):pierce(v.position,v.position+ray*87.,14.,.53,1,v)
	if has("挑开甲页"):
		slices=slices+1 if v.entity_id==previous_enemy else 1
		if slices==3:
			arm("挑开甲页",154)
			slices=0
	if has("击鼓传刃") and v.hp<=0. and p.distance_to(landed_at)<=69. and once("拨刀",120):
		var other=first_other(landed_at,v,84.)
		if other:arc(landed_at,direction(landed_at,other.position),84.,.66,37.)

func move(_a:Vector2,d:float)->void:
	if d>1.:take("蓄棍")

func block(shot:SagaProjectile,to:Vector2)->bool:
	for z in patches("烟"):
		if (live(shot.target) and inside(shot.target.position,z)) or distance(z.pos,shot.position,to)<=z.r:
			remove(z)
			return true
	return false

func tick()->void:
	if watch_slot==R:
		aim_ticks=aim_ticks+1 if aim_world.is_finite() else 0
		if aim_ticks>=15:
			arm("蓄雷",32)
			show("延时揭符",32)
	if age(Q)==15 and take("蓄棍"):arm("凝光磨刃",221)
	for v in touched.duplicate():
		if not live(v) or not marked(v,"刃线"):touched.erase(v)
		elif under(v.position,"暗纹") or under(v.position,"余纹") or under(v.position,"灵纹"):
			touched.erase(v)
			use_mark(v,"刃线")
			soften(v)
	for z in patches("暗纹"):
		var v=closest(z.pos,z.r)
		if v:
			slow(v)
			remove(z)
	for z in patches("棍影"):
		for v in line(z.pos,z.end,z.r).filter(infantry):
			if enters(z,v):
				trip(v,.7)
				remove(z)
				break
	for z in charges.duplicate():
		if now-z.set_at>=90 or closest(z.pos,z.r):_explode(z)
