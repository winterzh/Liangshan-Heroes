extends "verse.gd"
## 枪线记录枪尖的落点，不持续拉扯被刺中的人。
var images:=[]
var fan:={}
var last_chase:=-1
var chase:=.0
var ridden:=.0
var triangle:=[]
var bloom:={}
var old_dir:=Vector2.ZERO
var deep:=false

func before(slot:int,at:Vector2,_tgt,_radius:float,_eff:Dictionary)->Dictionary:
	if slot==Q:
		deep=take("快马三探")
		if deep:return {"at":at+direction(p,at)*M}
	if slot==W:old_dir=forward()
	return {}

func cast(slot:int,data:Dictionary)->void:
	var ray=direction(data.origin,data.target)
	if slot==W:
		arm("闪身",90)
		if has("虚晃留身"):
			var shadow=clone(data.origin,2.,.1,.13)
			if shadow:
				shadow.order_stop()
				shadow.passive=true
				shadow.set_stance(SagaUnit.STANCE_PASSIVE)
				fan={"unit":shadow,"pos":data.origin,"until":now+60}
				later(13,_lunge.bind(shadow,old_dir))
		if has("影替挡箭"):
			for s in [-1.,1.]:snare_trace(data.origin+ray*s*9.,ray.orthogonal(),42.,90,"拒马","steel","pikes")
		if has("遁影折冲"):offer(W,"遁影折冲",30,"再闪")
		if has("枪花点将"):
			for v in near(p,101.):
				if absf(ray.dot(direction(v.position,p)))>.74:continue
				bloom[v.entity_id]=direction(v.position,p)
				mark(v,"花",124,"blood")
		return
	if slot==R:
		images=[]
		for row in data.contacts:
			if live(row.unit) and row.unit.faction==u.faction:images.append(row.unit)
		if has("真假难分"):arm("真假难分",540)
		if has("百枪合璧"):offer(R,"百枪合璧",539,"掷枪收影")
		if has("三才枪关") and images.size()>=3:
			triangle=[]
			for i in 3:
				var dest=free_at(p,p+forward().rotated(TAU*i/3.)*64.)
				images[i].position=dest
				images[i].order_stop()
				images[i].set_stance(SagaUnit.STANCE_HOLD)
				triangle.append(dest)
			for i in 3:zone("三才",triangle[i],10.,90,"jade","rope",triangle[(i+1)%3])
		if has("三面夺旗") or has("三才枪关"):
			if has("三面夺旗"):
				if has("三才枪关"):later(90,_assign)
				else:_assign()
			later(180 if has("三面夺旗") and has("三才枪关") else 90,_follow)
		return
	if slot!=Q:return
	var at:Vector2=data.target
	var group=targets(Q,data).filter(live)
	if take("闪身") and (hits[Q].size()>=3 or hits[Q].any(chief)):gift()
	var mirrors=images.filter(live)
	if fan and fan.until>now and live(fan.unit):mirrors.append(fan.unit)
	if has("夹枪穿喉"):
		mirrors.sort_custom(func(a,c):return at.distance_to(a.position)<at.distance_to(c.position))
		var side=ray.orthogonal()*16.
		for a in [p+side,mirrors.front().position if mirrors else p-side]:pierce(a,at,13.,.32,3)
	if has("枪挑连营") and group.size()>=2:
		group.sort_custom(func(a,c):return ray.cross(a.position-at)<ray.cross(c.position-at) if absf(ray.cross(a.position-c.position))>.01 else p.distance_to(a.position)<p.distance_to(c.position))
		zone("枪线",group.front().position,6.,90,"blood","rope",group.back().position)
	elif has("疾行踏线") and not group.is_empty():
		# 单独一枚只能从首个命中者铺横线，穿行不拆敌阵。
		var center:Vector2=group.front().position
		var width=ray.orthogonal()*24.
		zone("枪线",free_at(center,center-width),6.,60,"blood","rope",free_at(center,center+width))
	if has("八字截门"):
		var met=[]
		for angle in [-.53,.53]:
			var z=p+ray.rotated(angle)*maxf(108.,p.distance_to(at))
			beam(p,z,16,"steel")
			for v in line(p,z,17.):
				if v not in met:
					slow(v,.48,1.3)
					met.append(v)
	if has("双龙取珠"):
		for s in [1.,-1.]:beam(p+ray.orthogonal()*22.*s,at,12,"gold")
		for v in group:strike(v,1.1 if chief(v) and near(v.position,69.,v).is_empty() else .17)
	if take("疾行踏线"):pierce(at,at+ray*124.,18.,.64,2)
	if take("真假难分"):
		for v in images.filter(live).slice(0,3):later(15,_copy.bind(v,at,data.effect.dmg,data.radius))

func _copy(image,at:Vector2,dmg:float,r:float)->void:
	if not live(image):return
	beam(image.position,at,12,"frost")
	for v in near(at,r):v.take_damage(dmg*.13,u,false,false,"rune")

func _lunge(shadow,ray:Vector2)->void:
	if live(shadow):pierce(shadow.position,shadow.position+ray*116.,18.,.55)

func _assign()->void:
	var priorities=[nearest_shooter(p,341.),leader_near(p,341.),closest(p,341.)]
	for i in mini(3,images.size()):
		if live(images[i]) and live(priorities[i]):
			images[i].set_stance(SagaUnit.STANCE_AGGRO)
			images[i].order_attack(priorities[i])

func _follow()->void:
	for v in images.filter(live):
		v.set_stance(SagaUnit.STANCE_AGGRO)
		v.order_amove(p)

func move(a:Vector2,d:float)->void:
	if has("疾行踏线") and d>.2:
		for z in patches("枪线"):
			if crosses(a,p,z.pos,z.end,4.) and not z.seen.has("马"):
				z.seen["马"]=true
				arm("疾行踏线",360)
	if d<=0. or d>=18.:return
	if has("追风易位") and not ready("追风易位"):
		ridden+=d
		if ridden>=8.*M:
			ridden=.0
			arm("追风易位",900)
	if has("快马三探"):
		var id=int(h.directive.focus.get("id",-1))
		if last_chase!=id:chase=.0
		last_chase=id
		if id<0:return
		chase+=d
		if chase>=6.*M:
			arm("快马三探",120)
			chase=.0

func attack(foe:SagaUnit,_damage:float)->void:
	if marked(foe,"花") and bloom[foe.entity_id].dot(direction(foe.position,p))<-.1:
		use_mark(foe,"花")
		echo(foe.position,43.,.72)
	if take("追风回架"):snare_trace(p-direction(p,landed_at)*22.,direction(p,landed_at).orthogonal(),49.,30,"拒马")
	var team=images.filter(live)
	if team and take("追风易位"):
		team.sort_custom(func(a,c):return landed_at.distance_to(a.position)<landed_at.distance_to(c.position))
		var at=free_at(landed_at,landed_at+direction(p,landed_at)*31.)
		beam(team[0].position,at,12,"jade")
		team[0].position=at

func hurt(v,_d:float,_id:String,basic:bool)->void:
	if basic and live(v) and v.is_ranged and has("追风回架") and once("架",150):arm("追风回架",150)

func block(shot:SagaProjectile,to:Vector2)->bool:return shot_line(shot,to,"拒马")

func tick()->void:
	for z in patches("三才"):
		for v in line(z.pos,z.end,9.):
			if enters(z,v) and once("阵"+str(v.entity_id),90):strike(v,.68)

func recast(slot:int,at:Vector2)->void:
	if slot==W and take("遁影折冲"):
		var a=p
		drift(p+(at-p).limit_length(130.))
		beam(a,p,10,"frost")
	if slot==R and take("百枪合璧"):
		var foe=closest(at,260.)
		if not foe:foe=closest(p,320.)
		for v in images.filter(live):
			if foe:shoot(v.position,foe,.47)
			b.despawn_summon(v)
		for z in patches("三才"):remove(z)
		images=[]
		take("真假难分")
