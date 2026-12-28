extends "verse.gd"
var scales:=0
var count_jaw:=0
var counter:SagaUnit
var suspended:=false
var prebroken:=[]
var sweep:=[]
var spring:=Vector2.INF
var retreat:=0

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.id==skills[E]:
		suspended=false
		if has("沉锚贯甲"):offer(E,"沉锚贯甲",ceili(data.duration*30.),"沉锚")

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==Q and has("回水成涡"):
		var e=eff.duplicate()
		e.rune_allow=ids(near(at,r).filter(func(v):return at.distance_to(v.position)>=r*.29))
		return {"effect":e}
	if slot==E:
		prebroken=ids(near(at,r+55.).filter(func(v):return v._def_down_t>0.))
		if suspended:return {"at":p+forward()*65.,"r":r*.61}
	if slot==R:
		var z=pick(patches("锚"),p,111.)
		var anchor=p.move_toward(z.pos,48.) if z and has("转舵入江") else p
		retreat=mini(2,floori(near(anchor,r).filter(func(v):return v._def_down_t>0.).size()/3.))
		return {"at":anchor}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(data.origin,at)
	var group=targets(slot,data)
	if slot==Q:
		if has("回水成涡") or has("踏浪生鳞"):
			zone("水眼",at,20.,120,"frost","mist").out=p.distance_to(at)>21.
		if has("泛白浪花"):zone("白沫",at,data.radius,120,"steel")
		for v in group:
			if not live(v):continue
			arm("涛"+str(v.entity_id),120)
			if has("泛白浪花"):mark(v,"白沫",120,"steel")
		if has("回水成涡"):
			for v in group.filter(infantry).slice(0,3):pull(at,33.,v)
		if has("一浪破舟") and group.size()==1:mark(group[0],"水枪",120,"jade")
		if has("倒卷江流"):later(30,_undertow.bind(at,data.radius,group))
	if slot==E:
		take("沉锚贯甲")
		sweep=group.filter(infantry)
		var back=[]
		for v in group:
			if not live(v):continue
			if take("涛"+str(v.entity_id)):gift(240)
			var dir=direction(p,v.position)
			if use_mark(v,"白沫") or (has("泛白浪花") and under(v.position,"白沫")):
				for s in [1.,-1.]:pierce(v.position,v.position+dir.orthogonal()*s*57.,14.,.41,2,v,"frost")
			if has("起锚扬浪") and v.entity_id in prebroken and back.size()<2:
				for other in cone(v.position,dir,98.,48.):
					if other==v or other in back:continue
					back.append(other)
					beam(v.position,other.position,12,"steel")
					strike(other,.53)
					if back.size()>=2:break
		if suspended:
			var central=closest(at,data.radius)
			if central:pierce(central.position,central.position+ray*32.,16.,.56,2,central)
		if live(counter) and take("咬钩见血"):pull(at,10.,counter)
		if has("横锚开道") and sweep:offer(E,"横锚开道",32,"侧甩")
		if has("铁锚定眼") or has("转舵入江"):
			var z=free_at(p,p+forward()*62.)
			zone("锚",z,11.,90,"steel","stake")
			if has("铁锚定眼"):zone("锚链",p,14.,90,"steel","rope",z)
		suspended=false
	if slot!=R:return
	if has("千甲成潮"):
		for i in retreat:later(9+i*10,pierce.bind(at+forward()*139.,at,41.,.62,6,null,"frost"))
	if has("怒拍石岸"):
		for i in 8:
			var dir=Vector2.from_angle(i*PI*.25)
			var end=free_at(at,at+dir*data.radius)
			if end.distance_to(at)<data.radius-4.:
				later(12,_bank.bind(end,ids(group)))
				break
	if has("独斗江龙") and group.size()==1 and chief(group[0]):
		for i in 3:later(9+i*9,echo.bind(group[0].position,51.,.52))

func _bank(at:Vector2,opponents:Array)->void:
	ink("ring",at,71.,18,"frost")
	for v in near(at,71.):
		if v.entity_id not in opponents:strike(v,.61)

func _undertow(at:Vector2,r:float,group:Array)->void:
	var n=0
	for v in group.filter(infantry):
		var d=v.position.distance_to(at)
		if d<=r:continue
		pull(at,minf(54.,d-r+4.),v)
		beam(v.position,at,11,"frost")
		n+=1
		if n==2:break

func recast(slot:int,at:Vector2)->void:
	if slot!=E:return
	if u._cast_t>0. and take("沉锚贯甲"):
		u._cast_t+=.5
		suspended=true
	elif take("横锚开道"):
		var ray=forward().orthogonal()
		if ray.dot(at-p)<0.:ray=-ray
		for v in sweep.filter(live):
			if p.distance_to(v.position)<125.:push(v,ray,43.)

func hurt(v,_d:float,_source:String,basic:bool)->void:
	if basic and live(v) and not v.is_ranged and has("咬钩见血"):
		counter=v
		arm("咬钩见血",154)

func _scale(v:SagaUnit)->void:
	if v._def_down_t>0. and has("鲨甲覆鳞"):
		scales=mini(3,scales+1)
		show("鲨甲覆鳞",0,scales)

func hit(_slot:int,v:SagaUnit,_d:float)->void:_scale(v)

func attack(v:SagaUnit,_d:float)->void:
	_scale(v)
	if take("踏浪生鳞"):pierce(spring,landed_at,16.,.56,1,null,"frost")
	if use_mark(v,"水枪"):soften(v,3.,v._def_down_t+1.5)
	if has("鲨齿成排"):
		count_jaw=count_jaw+1 if previous_enemy==v.entity_id else 1
		if count_jaw>=4:
			var behind=landed_at+direction(p,landed_at)*22.
			pierce(behind,landed_at,13.,.77,1)
			count_jaw=0

func tick()->void:
	for z in patches("锚链"):
		for v in line(z.pos,z.end,z.r):
			if enters(z,v):trip(v,.56)
	if has("踏浪生鳞"):
		for z in patches("水眼"):
			if not inside(p,z):z.out=true
			elif z.out and not z.seen:
				enters(z,u)
				spring=z.pos
				arm("踏浪生鳞",123)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if shot.target==u and scales==3 and to.distance_to(p)<=37.:
		scales=0
		icons.erase("鲨甲覆鳞")
		return true
	return false
