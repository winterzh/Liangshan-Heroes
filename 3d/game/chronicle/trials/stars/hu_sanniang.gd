extends "verse.gd"
var lined:SagaUnit
var foe:SagaUnit
var blade:={}
var last_dir:=Vector2.ZERO
var friend:SagaUnit

func before(slot:int,at:Vector2,_tgt,r:float,_eff:Dictionary)->Dictionary:
	if slot==Q and has("鸳鸯双结"):return {"at":at-direction(p,at)*22.,"r":r*.84}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(data.origin,at)
	var group=targets(slot,data)
	if slot==Q:
		var side=ray.orthogonal()*data.radius
		if has("锦帕打结"):
			for s in [-1.,1.]:zone("结",at+side*s,11.,90,"blood","orb")
			trail(at-side,at+side,"系",90,10.,"blood").already=ids(group)
		elif has("穿针走线"):
			zone("结",at-ray*data.radius*.62,11.,60,"blood","orb")
		if has("鸳鸯双结"):later(12,_second.bind(at+ray*46.,data.radius,ids(group)))
		if has("红袖挡关") and not group:
			snare_trace(at,ray.orthogonal(),49.,90,"袖","blood").left=2
		if has("单环缚首") and group.size()==1 and chief(group.front()):mark(group.front(),"领口",134,"blood")
	if slot==W and has("穿针走线"):
		for z in patches("结"):
			if distance(z.pos,data.origin,at)>32.:continue
			for shot in b._bolts:
				if shot.caster==u and shot.get("tgt")==data.target_unit and shot.mode=="bolt":
					shot.knot=z.pos
					beam(data.origin,z.pos,12,"blood")
					return
	if slot!=R:return
	var other=data.target_unit
	var original:Vector2=data.origin
	if not live(other):return
	if data.contacts and data.contacts.front().get("anchored",false):
		ink("ring",original,29.,21,"gold")
		ink("ring",other.position,29.,21,"gold")
		return
	if has("牵线收针"):later(7,pierce.bind(original,p,14.,.58,5,null,"blood"))
	if has("易位恩义"):
		if other.faction==u.faction:
			arm("义"+str(u.entity_id),109)
			arm("义"+str(other.entity_id),109)
		else:snare_trace(original,direction(original,p).orthogonal(),45.,70,"幕","blood")
	if has("翻身错马") and other.faction!=u.faction:
		blade={"victim":other,"start":original,"end":p}
		arm("翻身错马",119)
	if has("借影抽身"):
		fake(original,3.,2)
		later(89,_cut.bind(original))

func _second(at:Vector2,r:float,seen:Array)->void:
	var valid=near(at,r).filter(func(v):return v.entity_id not in seen)
	variant(Q,at,{"radius":r,"rune_allow":ids(valid)})

func _cut(at:Vector2)->void:
	for z in patches("绊索")+patches("系"):
		if distance(at,z.pos,z.end)<114.:
			beam(z.pos,z.end,10,"steel")
			for v in line(z.pos,z.end,32.):slow(v,.55,1.)
			remove(z)

func hit(slot:int,v:SagaUnit,_damage:float)->void:
	if slot!=W or not live(v):return
	var dir=direction(origins[W],v.position)
	if has("追索来箭") and marked(v,"来箭"):snare_trace(v.position-dir*32.,dir.orthogonal(),44.,87,"幕","blood")
	if has("剪带夺甲") and v==last_cast[W].get("target_unit"):
		lined=v
		offer(W,"剪带夺甲",ceili(v._def_down_t*30.),"剪带")
	if has("红锦截渡"):
		var z=snare_trace(v.position,dir.orthogonal(),32.,90,"绊索","blood","trail")
		z.first=ids(line(z.pos,z.end,12.))
		z.gone=false
		z.newcomer=false

func recast(slot:int,_at:Vector2)->void:
	if slot==W and take("剪带夺甲") and live(lined) and lined._def_down_t>0.:
		if lined._def_down<=float(b._abilities[skills[W]].effect.def_down):
			lined._def_down=.0
			lined._def_down_t=.0
		pierce(p,lined.position+direction(p,lined.position)*57.,17.,.64,5,null,"blood")

func assist(ally:SagaUnit,_from)->void:
	if has("应声赴援"):
		friend=ally
		arm("应声赴援",116)

func hurt(v,_amount:float,_source:String,basic:bool)->void:
	if not basic or not live(v):return
	if v.is_ranged and has("追索来箭"):mark(v,"来箭",125,"blood")
	if has("回眸双刃") and forward().dot(v.position-p)<0.:arm("回眸双刃",132)
	if run.heroes.size()==1 and has("应声赴援"):arm("应声赴援",89)

func attack(v:SagaUnit,_d:float)->void:
	var dir=direction(p,landed_at)
	if take("双刀绣纹"):pierce(landed_at,landed_at+dir.rotated(.53)*87.,16.,.65,1,v,"blood")
	if last_dir!=Vector2.ZERO and last_dir.dot(dir)<-.25:
		if has("双刀绣纹") and count("绣",2):arm("双刀绣纹",140)
		if v==foe and has("一红一青") and once("甲扣",120):soften(v,4.,3.)
	foe=v
	last_dir=dir
	if take("翻身错马") and v==blade.victim:arc(blade.start.lerp(blade.end,.5),dir,57.,.62,91.)
	if use_mark(v,"领口"):zone("刀口",landed_at+dir*27.,22.,80,"blood","stake")
	if take("回眸双刃"):arc(p,-dir,82.,.52,64.)
	if take("应声赴援"):
		if live(friend):arc(friend.position,-dir,68.,.5,97.)
		else:arc(p,-dir,73.,.48,73.)

func tick()->void:
	if now%2:return
	for z in patches("系"):
		for v in line(z.pos,z.end,z.r):
			if infantry(v) and v.entity_id not in z.already:
				trip(v)
				remove(z)
				break
	for z in patches("刀口"):
		var v=closest(z.pos,z.r)
		if v:
			strike(v,.59)
			remove(z)
	for z in patches("绊索"):
		for v in near(z.pos,137.).filter(infantry):
			var on=distance(v.position,z.pos,z.end)<15.
			if not z.gone and v.entity_id in z.first and not on:
				z.gone=true
				trip(v)
			elif not z.newcomer and v.entity_id not in z.first and on:
				z.newcomer=true
				trip(v)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if shot.target.position.distance_to(to)<44. and take("义"+str(shot.target.entity_id)):return true
	return shot_line(shot,to,"幕") or sweep_shot(shot,to,"袖")
