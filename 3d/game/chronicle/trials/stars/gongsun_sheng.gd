extends "verse.gd"
## 雨、兽潮与冰墙均保留战场实例。所有同一波派生的兽群共享命中集合。
var ice:={}
var rain:={}
var ice_gap:={}
var pet
var carried:={}
var wet:=false
var running:=[]
var lead:={}
var road:={}
var renewed:={}
var sparks:=0
var upper:=Vector2.INF
var cloud
var wings:=false

func _ice()->bool:
	return ice and ice.t>0.

func _wet(point:Vector2)->bool:
	for dot in b._ground_dots:
		if dot.caster==u and (dot.ability_id==skills[Q] or dot.get("split_rain",false)) and inside(point,dot):return true
	return false

func _open(at:Vector2)->void:
	if not _ice():return
	var breach:=open_gap(ice,at)
	ice_gap=zone("门",breach,21.,ceili(ice.t*30.),"frost")

func _sluice()->void:
	if not _ice() or rain.is_empty() or rain.t<=0.:return
	var front:Vector2=ice.center-ice.dir*ice.half
	var rear:Vector2=ice.center+ice.dir*ice.half
	if distance(rain.pos,front,rear)>rain.r:return
	if has("冰闸分洪") and ice_gap.is_empty():_open(ice.center)
	if has("顺沟行雨") and not rain.has("strip_a"):
		rain.original=rain.r
		rain.r=45.
		var side:Vector2=ice.dir.orthogonal()
		if side.dot(rain.pos-ice.center)<0.:side=-side
		rain.pos=ice.center+side*35.
		rain.strip_a=front+side*35.
		rain.strip_b=rear+side*35.
		rain.follow=null
		cloud.follow=null
		cloud.position=rain.pos
		cloud.set_meta(&"rain_axis",ice.dir)
		cloud.set_meta(&"rain_ratio",Vector2((ice.half+rain.r)/rain.original,rain.r/rain.original))
		beam(rain.strip_a,rain.strip_b,ceili(minf(rain.t,ice.t)*30.),"frost")

func _round()->void:
	if not rain.has("strip_a"):return
	rain.r=rain.original
	rain.erase("strip_a")
	rain.erase("strip_b")
	if is_instance_valid(cloud) and cloud.has_meta(&"rain_axis"):
		cloud.remove_meta(&"rain_axis")
		cloud.remove_meta(&"rain_ratio")

func _head(z:Dictionary)->Vector2:
	return z.origin+z.dir*minf(z.traveled,z.length)

func _stamp(a:Vector2,z:Vector2,w:float,n:int,shared:Dictionary,phase:String)->Dictionary:
	var spec:Dictionary=last_cast[E].effect.duplicate()
	spec.len=maxf(1.,a.distance_to(z))
	spec.width=w
	spec.beast_count=n
	spec._ability_id=skills[E]
	b._do_beast_stampede(u,spec,1.,last_cast[E].rank,z,1,a)
	var line_row:Dictionary=b._gong_lines.back()
	line_row.hit=shared
	line_row.turn=phase
	running.append(line_row)
	return line_row

func _cease(z:Dictionary)->void:
	z.length=z.traveled
	if is_instance_valid(z.get("art")):z.art.queue_free()

func _herd(data:Dictionary)->void:
	if b._gong_lines.is_empty():return
	var pack:Dictionary=b._gong_lines.back()
	if pack.caster!=u:return
	var origin:Vector2=pack.origin
	running.clear()
	sparks=0
	if upper.is_finite() and take("点睛领路"):
		origin=upper
		upper=Vector2.INF
		pack.origin=origin
		if is_instance_valid(pack.art):pack.art.position=origin
	wings=has("两翼护龙") and live(pet)
	if wings:
		_cease(pack)
		var destination:Vector2=pet._target.position if live(pet._target) else data.target
		var flank:=direction(pet.position,destination).orthogonal()*58.
		var ref:Vector2=origin if origin!=p else pet.position
		for signum in [-1.,1.]:lead=_stamp(free_at(ref,ref+flank*signum),destination,66.,3,pack.hit,"wing")
	else:
		lead=pack
		running.append(pack)
	road={"pos":origin,"until":now+60}
	if has("万蹄鸣雷") and _wet(origin):sparks=2

func cast(slot:int,data:Dictionary)->void:
	match slot:
		Q:
			rain=h.state.rain.dot
			cloud=h.state.rain.art
			if has("追蹄落雨") and road and now<road.until and distance(data.target,road.pos,_head(lead))<=data.radius:
				rain.follow_herd=now+60
				rain.follow=null
				if is_instance_valid(cloud):cloud.follow=null
			else:_sluice()
			wet=inside(p,rain)
		W:
			for z in b._ice_walls:
				if z.get("caster")==u:ice=z
			if not _ice():return
			ice_gap={}
			if has("冰台引龙"):ink("stake",ice.center+ice.dir*ice.half,16.,ceili(ice.t*30.),"frost")
			_sluice()
		E:_herd(data)
		R:
			var pack:=pets("dragon")
			if pack:
				pet=pack.back()
				renewed={}
				if has("点睛领路"):
					upper=pet.position
					arm("点睛领路",450)
					ink("mark",upper,21.,450,"gold")

func fired(shot:SagaProjectile)->void:
	if not live(pet) or shot.shooter!=pet or not live(shot.target):return
	var to:Vector2=shot.target.position
	var at:Vector2=shot.position
	if _ice():
		var a:Vector2=ice.center-ice.dir*ice.half
		var end:Vector2=ice.center+ice.dir*ice.half
		var x=Geometry2D.segment_intersects_segment(at,to,a,end)
		if x!=null:
			var normal:Vector2=ice.dir.orthogonal()
			if normal.dot(to-x)<0.:normal=-normal
			if has("龙焰凿门") and not renewed.has("gate"):
				renewed.gate=true
				_open(x)
				ink("mist",x+normal*28.,44.,24,"mist")
				for v in near(x,68.):
					if normal.dot(v.position-x)>0.:strike(v,.51)
			if has("琉璃折焰") and not ice.has("reflected"):
				ice.reflected=true
				for v in near(x,150.,shot.target):
					if normal.dot(v.position-x)<0. and v.position.distance_to(to)>shot.splash:
						shoot(x,v,.7)
						break
	if has("龙衔雨脚") and not renewed.has("rain"):
		renewed.rain=true
		b._spawn_black_rain(to,56.,9.,3.,u,1,null,.88,.12,"rune")
		b._ground_dots.back().split_rain=true
	if has("云上独龙") and chief(shot.target) and near(to,108.).size()==1:
		shot.splash=0.
		shot.dmg*=1.18
		if _wet(to):links(to,149.,2,.44,shot.target)

func hit(slot:int,foe:SagaUnit,_amount:float)->void:
	match slot:
		W:
			if has("薄冰导雷"):mark(foe,"霜",120,"frost")
		Q:
			if use_mark(foe,"霜"):
				var ray:Vector2=ice.dir if ice else forward().orthogonal()
				for side in [-1.,1.]:pierce(foe.position,foe.position+ray*62.*side,16.,.46,3,foe,"thunder")
		E:
			if sparks>0:
				sparks-=1
				zap(foe.position,.38)

func miss(_ally:SagaUnit,foe:SagaUnit,_reason:String)->void:
	if has("空弦生电") and _wet(foe.position) and count("空弦",2) and once("电",30):
		g._present("thunderpin","burst",u,foe.position,26.)
		strike(foe,.75)

func attack(foe:SagaUnit,_damage:float)->void:
	if take("云梯上天") and carried and carried.t>0.:
		_round()
		carried.follow=null
		carried.pos=foe.position
		if is_instance_valid(cloud):cloud.position=foe.position
		beam(p,foe.position,12,"mist")

func _bend(z:Dictionary)->void:
	var head:=_head(z)
	if has("万蹄鸣雷") and not z.hit.has("thunder") and _wet(head):
		z.hit.thunder=true
		sparks=2
		beam(z.origin,head,12,"thunder")
	if has("借道伏兽") and _ice() and z.get("turn","")!="ice" and distance(head,ice.center-ice.dir*ice.half,ice.center+ice.dir*ice.half)<=21.:
		_cease(z)
		for signum in [-1.,1.]:lead=_stamp(head,head+ice.dir*signum*64.,54.,3,z.hit,"ice")
	elif has("兽逐龙首") and not z.has("turn") and live(pet) and live(pet._target) and z.traveled>=z.length*.66:
		var dest:=free_at(head,head.move_toward(pet._target.position,z.length-z.traveled))
		if dest.distance_to(head)>15.:
			_cease(z)
			lead=_stamp(head,dest,z.half_width*2.,6,z.hit,"dragon")

func tick()->void:
	if _ice():
		if ice_gap and ice_gap.until>now:
			for v in near(ice_gap.pos,ice_gap.r):
				if infantry(v) and enters(ice_gap,v):push(v,p-ice_gap.pos,32.)
		if has("冰台引龙") and live(pet) and now%15==0:
			var tip:Vector2=ice.center+ice.dir*ice.half
			for v in near(tip,236.):
				if v.is_ranged and ice.dir.dot(v.position-tip)>=0.:
					if pet._target!=v:pet.order_attack(v)
					break
	elif rain.has("strip_a"):_round()
	for z in running.duplicate():
		if z.traveled>=z.length:running.erase(z)
		else:_bend(z)
	if rain.is_empty() or rain.t<=0.:return
	if rain.get("follow_herd",0)>now and lead:
		rain.pos=_head(lead)
		if is_instance_valid(cloud):cloud.position=rain.pos
	if has("云梯上天"):
		var present:=inside(p,rain)
		if wet and not present:
			carried=rain
			arm("云梯上天",90)
		wet=present
