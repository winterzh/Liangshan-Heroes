extends "verse.gd"
## 敌将只留下钩中记录，不允许借抛掷改变位置。拉力终点交给原生投掷结算。
var huge:=0
var loaded:=false
var grip:SagaUnit
var runup:=.0
var tip:=Vector2.INF

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.id==skills[Q]:
		loaded=false
		if has("压石成峰"):offer(Q,"压石成峰",ceili(data.duration*30.),"合石")

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==Q and loaded:
		var e=eff.duplicate()
		e.slow=.56
		e.slow_dur=3.
		return {"r":r*.68,"effect":e}
	if slot==W:
		var e=eff.duplicate()
		var z=p+direction(p,at)*e.len
		if has("隔众拿将"):
			var stop=free_at(p,z)
			var group=line(p,stop,e.width*.5).filter(func(v):return b.map._segment_open(p,v.position))
			e.rune_allow=ids(group.slice(-1))
			e.len=p.distance_to(stop)
		if has("围石收网"):
			var rock=pick(patches("石滩"),at,85.)
			if rock:
				e.pull_to=rock.pos
				if not e.has("rune_allow"):e.rune_allow=ids(line(p,z,e.width*.5).slice(0,4))
		return {"effect":e}
	if slot==E:
		var e=eff.duplicate()
		e.len+=huge*M
		huge=0
		icons.erase("巨步抡树")
		var end=p+direction(p,at)*e.len
		tip=free_at(p,end)
		if p.distance_to(tip)<e.len-2. and has("断木封喉"):
			e.len=p.distance_to(tip)
			e.shatter=true
		return {"effect":e}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(data.origin,at)
	var group=targets(slot,data)
	if slot==Q:
		take("压石成峰")
		if has("乱石成滩") or has("围石收网") or has("乱石飞根"):
			for i in (1 if loaded else 3):
				var spot=at if loaded else at+Vector2.RIGHT.rotated(TAU*i/3.)*32.
				zone("石滩",spot,32. if loaded else 20.,136,"gold","stone")
		if has("枝桠拦路"):
			for side in [-1.,1.]:
				var z=at+ray.orthogonal()*data.radius*1.06*side
				later(9,echo.bind(z,53.,.39))
		if has("头顶悬石"):
			var foe=closest(at,data.radius)
			if foe:
				mark(foe,"悬石",90)
				ink("stone",foe.position,11.,90,"gold",Vector2.INF,.0,foe)
		loaded=false
	if slot==W:
		var prey=group.filter(infantry)
		prey.sort_custom(func(a,c):return p.distance_to(a.position)<p.distance_to(c.position))
		for v in group:
			if live(v):arm("拉"+str(v.entity_id),84)
		for row in data.contacts:
			var v=row.unit
			if live(v) and (row.origin.distance_to(v.position)>1. or v.uninterruptible) and use_mark(v,"悬石"):
				echo(v.position,59.,.65)
				for other in near(v.position,59.,v):push(other,other.position-v.position,21.)
		if has("横拨拦腰"):
			for i in mini(2,prey.size()):push(prey[i],ray.orthogonal()*(1. if i else -1.),26.)
		if has("擒贼掷贼") and prey:
			grip=prey[0]
			offer(W,"擒贼掷贼",40,"背摔")
		if has("空手接石") and prey and p.distance_to(prey[0].position)<62.:arm("空手接石",121)
	if slot!=E:return
	var dragged=group.filter(func(v):return is_instance_valid(v) and ready("拉"+str(v.entity_id)))
	if dragged.size()>=3:gift()
	if has("接木打人") and dragged:later(6,echo.bind(tip,51.,.63))
	if has("连根倒拖"):later(12,_back.bind(p,tip,ids(group)))
	if data.effect.get("shatter",false):
		zone("木桩",tip,19.,90,"gold","stake")
		for v in near(tip,61.):push(v,v.position-tip,29.)
	if has("乱石飞根"):
		for z in patches("石滩"):
			if distance(z.pos,p,tip)>data.effect.width*.5+17.:continue
			var foe=nearest_shooter(z.pos,217.)
			if not foe:foe=closest(z.pos,152.)
			if not foe:continue
			shoot(z.pos,foe,.55)
			remove(z)

func _back(a:Vector2,z:Vector2,group:Array)->void:
	beam(z,a,15,"gold")
	if z.is_equal_approx(a):return
	for v in line(z,a,55.).filter(infantry):
		if v.entity_id not in group:pull(a,37.,v)

func move(_a:Vector2,d:float)->void:
	if not has("巨步抡树") or d>18. or huge>=2:return
	runup+=d
	if runup>=96.:
		runup-=96.
		huge+=1
		show("巨步抡树",0,huge)

func recast(slot:int,_at:Vector2)->void:
	if slot==Q and u._cast_t>0. and take("压石成峰"):
		u._cast_t+=.6
		loaded=true
	if slot==W and take("擒贼掷贼") and infantry(grip):
		var a=grip.position
		var z=free_at(p,p-match_start(W,at_slot(W))*32.)
		for v in line(a,z,15.):
			if v==grip:continue
			z=v.position
			strike(v,.69)
			break
		push(grip,z-a,a.distance_to(z))
		beam(a,grip.position,11,"gold")

func attack(v:SagaUnit,_d:float)->void:
	var ray=direction(p,landed_at)
	if has("踏石开径") and wall(p,43.) and once("绽石",90):arc(p,ray,86.,.58,60.)
	if take("空手接石"):pierce(landed_at,landed_at+ray*32.,19.,.58,3,v)
	if has("单掌擒龙") and near(p,75.).size()==1 and count("掌",3):
		if infantry(v):trip(v,1.)
		else:soften(v,4.,1.)

func tick()->void:
	if not has("乱石成滩"):return
	for z in patches("石滩"):
		for v in near(z.pos,z.r).filter(infantry):
			if not once("踏"+str(v.entity_id),18):continue
			slow(v,.41,1.3)
			remove(z)
			break
