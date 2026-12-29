extends "verse.gd"
var rope:={}
var guard_hits:=0
var broken:=false
var reserve:=.0
var cap:=.0
var stamp:={}
var runner:=.0
var strikes:=0
var in_row:=0
var cross_hits:=0
var fierce:=false

func before(slot:int,_at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot==E:
		var adjusted:=eff.duplicate()
		adjusted.heroes_only_shield=true
		return {"effect":adjusted}
	return {}

func cast(slot:int,data:Dictionary)->void:
	match slot:
		Q:
			var ray:=direction(data.origin,data.target)
			var victims:=targets(Q,data)
			for v in victims:mark(v,"缴",75,"steel")
			if has("鞭贯铁索"):
				if rope and rope.until>now:
					var crossed=pierce(rope.pos,rope.end,18.,.63,6,null,"gold")
					if crossed.any(chief):
						arm("铁索相连",90,1)
						remove(rope)
				else:pierce(p,p-ray*32.,19.,.61)
			if has("左右开弓"):later(15,_back.bind(data.target,ray,data.radius,victims))
			if has("团头双击"):
				var side:=ray.orthogonal()
				var limit:=0
				for v in near(data.target,data.radius*1.2):
					var d:=side.dot(v.position-data.target)
					if infantry(v) and absf(d)>36.:
						push(v,-signf(d)*side,minf(53.,absf(d)))
						limit+=1
						if limit>=3:break
				for s in [-1.,1.]:beam(data.target+side*data.radius*s,data.target,14,"gold")
			if has("反鞭断后"):later(8,_fling.bind(-ray))
		E:
			guard_hits=0
			broken=false
			var friends:=allies(p,250.,u)
			var endpoint:Vector2=friends[0].position if friends else p-forward()*68.
			if has("铁索相连"):
				if not friends:
					var twin:=clone(free_at(p,endpoint),data.effect.dur,.09,.16)
					if twin:
						twin.passive=true
						twin.order_stop()
						endpoint=twin.position
				rope=zone("铁索",p,10.,roundi(data.effect.dur*30.),"gold","rope",endpoint)
				rope.partner=friends[0] if friends else null
			if has("退马留甲"):zone("甲",p,29.,135,"steel","coin")
			if has("披甲出骑"):
				var a:Vector2=endpoint+forward()*24. if friends else p+forward().orthogonal()*46.
				var rider:=clone(a,.83,.08,.15)
				if rider:
					rider.base_speed=224.
					rider.order_move(free_at(a,a+forward()*137.))
				pierce(a,a+forward()*137.,29.,.52,5,null,"gold")
			if has("借盾回鞭"):later(roundi(data.effect.dur*30.),_expire)
		R:
			reserve=0.
			cap=.8*b._abilities[skills[E]].effect.shield*(.6+.4*u.ability_slots[E].rank)
			strikes=0
			cross_hits=0
			in_row=0
			counters["击破"]=0
			fierce=near(p,133.).size()>=3
			arm("神威",240)
			if has("人马俱甲"):later(240,_bank)

func _fling(ray:Vector2)->void:
	for v in cone(p,ray,116.,63.):slow(v,.6,1.)
	ink("sweep",p,116.,10,"gold",p+ray,63.)

func _back(at:Vector2,ray:Vector2,r:float,swept:Array)->void:
	var rear:=p-ray*minf(80.,p.distance_to(at))
	ink("sweep",p,r,14,"steel",rear,78.)
	for v in near(rear,r):
		if v not in swept:
			strike(v,.73)
			daze(v,.36)
		if infantry(v):v.apply_disarm(1.3)

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot.target==u and p.distance_to(to)<=38. and take("铁索相连")

func _expire()->void:
	if not broken:u.apply_move_boost(1.22,1.)

func _bank()->void:
	if reserve>0.:u.apply_shield(minf(reserve*.5,cap),4.,skills[R])

func siphon(amount:float,id:String)->void:
	if id==skills[R] and age(R)>=180 and age(R)<=240:reserve+=amount

func guard(_v,_amount:float,breach:bool,id:String)->void:
	if id!=skills[E] or broken:return
	if incoming_basic and guard_hits<3:
		guard_hits+=1
		if guard_hits==3:gift()
	if breach:
		broken=true
		if has("借盾回鞭"):
			var foe:=closest(p,175.)
			if foe:
				for s in [-1.,1.]:beam(p+forward().orthogonal()*s*32.,foe.position,12,"gold")
				strike(foe,1.05)

func _kill(v)->void:
	if has("一骑压阵") and fierce and ready("神威") and v.hp<=0. and cross_hits<2 and count("击破",2):
		cross_hits+=1
		var side:=forward().orthogonal()*76.
		pierce(p+side,p-side,25.,.76)

func hit(_slot:int,v:SagaUnit,_amount:float)->void:
	_kill(v)

func attack(foe:SagaUnit,_damage:float)->void:
	var ray:=direction(p,foe.position)
	if take("持缰并进"):
		arc(p,ray.orthogonal(),72.,.58,47.,foe)
		if u._shield>0.:arc(p,-ray.orthogonal(),72.,.58,47.,foe)
	if has("空手夺刃") and use_mark(foe,"缴"):
		var other:=closest(foe.position,68.,foe)
		if other:
			beam(foe.position,other.position,11,"steel")
			strike(other,.31 if chief(foe) else .76)
	if has("连环烙蹄"):
		if stamp and now<stamp.until and stamp.target!=foe.entity_id:
			beam(stamp.pos,foe.position,12,"gold")
			for v in line(stamp.pos,foe.position,16.):trip(v,.42)
			remove(stamp)
		else:
			stamp=zone("蹄",foe.position,14.,125,"gold","mark")
			stamp.target=foe.entity_id
	if has("挂鞭石隙") and (wall(p) or wall(foe.position)):
		for v in near(foe.position,86.,foe):
			if wall(v.position,38.):
				beam(foe.position,v.position,8)
				strike(v,.57)
				break
	if ready("神威"):
		_kill(foe)
		in_row=in_row+1 if previous_enemy==foe.entity_id else 1
		if has("鞭定中军") and chief(foe) and in_row==3:
			for v in near(foe.position,89.,foe).slice(0,4):push(v,v.position-foe.position,37.)
		if has("横阵齐驱") and strikes<3:
			strikes+=1
			for v in pierce(p,p+ray*85.,24.,.34):push(v,ray,28.)

func move(_before:Vector2,d:float)->void:
	if has("持缰并进") and d<20.:
		runner+=d
		if runner>=80.:
			runner=0.
			arm("持缰并进",180)

func tick()->void:
	if rope and now<rope.until:
		var dest:Vector2=rope.partner.position if live(rope.partner) else rope.end
		if p.distance_to(rope.pos)>8. or dest.distance_to(rope.end)>8.:
			if is_instance_valid(rope.view):rope.view.queue_free()
			rope.pos=p
			rope.end=dest
			rope.view=ink("rope",p,5.,rope.until-now,"gold",dest)
		for v in line(rope.pos,rope.end,8.):
			if enters(rope,v):trip(v,.65)
	for plate in patches("甲"):
		for v in near(plate.pos,plate.r):
			if infantry(v):
				trip(v,.76)
				remove(plate)
				break
