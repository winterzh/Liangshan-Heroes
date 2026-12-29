extends "verse.gd"
## 箭梢只在副箭真的命中时加入寻敌表。折返与飞鳞不使用原蛇的治疗回调。
var victim
var shoots:=[]
var twigs:=[]
var line_count:=0
var scales:=0
var rival
var poised:=false
var seen:=[]

func start()->void:
	if has("蛇眼偏照"):target_ground(R,200.,271.)

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	var e=eff.duplicate()
	if slot==W and has("蛇逐箭梢"):
		e.primed=twigs.filter(func(v):return live(v) and marked(v,"箭梢"))
		twigs=[]
		return {"effect":e}
	if slot!=R:return {}
	var ray=direction(p,at)
	var ext=r*1.29 if has("蛇眼偏照") else r
	if has("万蛇归洞"):
		var n=0
		var edges=near(p,ext+29.).filter(infantry)
		edges.reverse()
		for v in edges:
			if has("蛇眼偏照") and absf(ray.angle_to(v.position-p))>1.28:continue
			pull(p,30.,v)
			n+=1
			if n==2:break
	if has("蛇眼偏照"):e.rune_allow=ids(cone(p,ray,ext,73.))
	poised=has("贴面蛇瞳") and near(p,69.).size()>3
	if poised:e.rune_stun=ids(near(p,ext*.57))
	return {"at":p,"effect":e,"r":ext,"look":ray}

func cast(slot:int,data:Dictionary)->void:
	var group=targets(slot,data)
	if slot==E:
		if has("白鳞飞散"):offer(E,"白鳞飞散",149,"卸甲飞鳞")
		if has("蜕鳞张弓"):arm("待稳",16)
		if has("一鳞一矢"):arm("一鳞一矢",150)
	if slot==W:
		if group.size()<5 and has("护鳞作桥") and _shield():
			for v in near(p,95.):
				if v not in group:
					u._shield*=.9
					beam(p,v.position,13,"jade")
					strike(v,.7)
					group.append(v)
					break
		if group.size()>=3:arm("回春",172)
		if has("衔珠护鳞"):
			scales=mini(2,scales+floori(group.size()*.5))
			if scales>0:arm("衔珠护鳞",173,scales)
		if group.size()>=2 and has("穿珠折身"):
			var from=group.back().position
			for i in mini(2,group.size()-1):
				var v=group[group.size()-2-i]
				later(5+i*6,_return.bind(from,v))
				from=v.position
		if group.size()<5 and group and chief(group.back()) and has("灵珠归一"):
			shoot(p,group.back(),.4*mini(5-group.size(),2),true)
	if slot==R:
		if poised:
			for v in group:
				if v.position.distance_to(p)<=data.radius*.57:push(v,v.position-p,26.)
		if has("蛇目布哨"):
			var ray=group.front().position-p if group else forward()
			var z=zone("蛇眼",p,data.radius,119,"jade")
			z.members=group
			z.watch=[]
			for i in 3:
				var delta=ray.normalized().rotated((i-1)*(.89 if has("蛇眼偏照") else TAU/3.))
				z.watch.append(zone("石瞳",p+delta*data.radius,13.,119,"jade","orb"))

func _return(a:Vector2,v)->void:
	if live(v):
		beam(a,v.position,12,"jade")
		strike(v,.4)

func recast(slot:int,_at:Vector2)->void:
	if slot!=E or not take("白鳞飞散") or not _shield():return
	var power=clampf(u._shield/maxf(1.,u._shield_peak),.12,1.)*.78
	drop_shield(skills[E])
	take("一鳞一矢")
	var taken=[]
	for i in 3:
		var end=p+forward().rotated(i*TAU/3.)*145.
		beam(p,end,14,"jade")
		for v in line(p,end,17.):
			if v not in taken:
				strike(v,power)
				taken.append(v)

func _shield()->bool:
	return u._shield>0. and u._shield_ability==skills[E]

func block(shot:SagaProjectile,to:Vector2)->bool:
	if shot.target!=u and p.distance_to(to)>28.:return false
	if _shield() and take("一鳞一矢"):
		for s in shoots:
			if is_instance_valid(s) and not s.is_queued_for_deletion() and s.position.distance_to(shot.position)<67.:
				s.queue_free()
				break
		return true
	if scales>0 and ready("衔珠护鳞"):
		scales-=1
		if scales==0:take("衔珠护鳞")
		else:show("衔珠护鳞",windows["衔珠护鳞"]-now,scales)
		return true
	return false

func hurt(v,_amount:float,_id:String,basic:bool)->void:
	if basic and has("蛇信还弦") and live(v) and v.is_ranged:
		rival=v
		arm("蛇信还弦",120)

func _landed(v:SagaUnit)->void:
	if live(v) and has("蛇逐箭梢"):
		if v not in twigs:twigs.append(v)
		mark(v,"箭梢",96,"jade")

func attack(v:SagaUnit,_d:float)->void:
	if take("回春"):gift()
	if take("蛇信还弦") and live(rival):
		beam(p,rival.position,14,"poison")
		venom(rival)
	if take("蜕鳞张弓"):
		trip(v,.48)
		strike(v,.38)
	if has("白花指路"):
		if live(victim) and victim!=v and ready("花"):
			mark(victim,"旧花",90,"steel")
			strike(victim,.38)
		victim=v
		arm("花",90)
	var ray=direction(p,landed_at)
	if take("对眼封喉"):pierce(landed_at,landed_at+ray*104.,12.,.56,1,v)
	if has("对眼封喉"):
		line_count=(line_count+1 if previous_enemy==v.entity_id else 1) if p.distance_to(landed_at)>=4.*M else 0
		if line_count==3:
			arm("对眼封喉",142)
			line_count=0
	if has("三梢白羽"):
		seen.append(v.entity_id)
		if seen.size()<4:return
		shoots=[]
		var pool=near(p,227.,v)
		pool.sort_custom(func(x,y):return int(x.entity_id in seen)<int(y.entity_id in seen))
		for s in [-1.,1.]:
			var side=pool.filter(func(w):return ray.cross(w.position-p)*s>1.)
			if pool.is_empty():break
			var other=pool.front() if side.is_empty() else side.front()
			pool.erase(other)
			var shot=u.fire_followup(other,p,.49)
			if shot:
				shot.rune_landed.connect(_landed,CONNECT_ONE_SHOT)
				shoots.append(shot)
		seen=[]

func move(_a:Vector2,d:float)->void:
	if d>1.:take("待稳")

func tick()->void:
	if age(E)==15 and take("待稳") and _shield():arm("蜕鳞张弓",131)
	if not _shield():
		take("白鳞飞散")
		take("一鳞一矢")
	for z in patches("蛇眼"):
		for v in z.members:
			if not live(v) or v.position.distance_to(z.pos)<=z.r or not enters(z,v):continue
			var eye=pick(z.watch,v.position)
			if not eye:break
			shoot(eye.pos,v,.51)
			remove(eye)
			z.watch.erase(eye)
