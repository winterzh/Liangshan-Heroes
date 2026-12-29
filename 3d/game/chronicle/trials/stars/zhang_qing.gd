extends "verse.gd"
## 神石仍由战斗层的直线弹更新和结算。预瞄与飞行共同寻找球面首次交点和实墙。
var moon:=[]
var first_at:=Vector2.INF

func _ricochet(at:Vector2,dir:Vector2,pool:Array,seen:Dictionary)->Vector2:
	var next=Vector2.ZERO
	if has("打墙惊羽"):
		var reach=295.
		for v in pool:
			if not live(v) or not v.is_ranged or seen.has(v.entity_id) or at.distance_to(v.position)>reach:continue
			if b.map._segment_open(at,v.position):
				next=direction(at,v.position)
				reach=at.distance_to(v.position)
	if next!=Vector2.ZERO:return next
	if not has("打墙惊羽") and not ready("月下回弹"):return Vector2.ZERO
	var normal=Vector2.RIGHT if not b.map.is_open_world(at+Vector2(dir.x,.0)) else Vector2.DOWN
	var bounce=dir.bounce(normal)
	if not b.map.is_open_world(at+bounce*2.):bounce=-dir
	return bounce

func preview(form:Dictionary,pool:Array)->Array:
	var legs=[]
	var dir:Vector2=form.dir
	var at:Vector2=form.start
	var reach:float=form.length
	var seen={}
	var bounced=false
	var passed=false
	for i in 3:
		if reach<.1:break
		var leg=_trace(at,dir,reach,form.half,pool,seen)
		var s=form.duplicate()
		s.merge({"start":at,"dir":dir,"length":leg.d,"end":leg.pos,"impact":leg.wall or leg.foe!=null,"bounced":bounced},true)
		if leg.d>.1:legs.append(s)
		reach-=leg.d
		at=leg.pos
		if leg.wall and not bounced:
			dir=_ricochet(at,dir,pool,seen)
			if dir==Vector2.ZERO:break
			bounced=true
		elif infantry(leg.foe) and not passed and has("没羽点将"):
			passed=true
			seen[leg.foe.entity_id]=true
		else:break
	return legs

func advance_stone(ball:Dictionary,delta:float)->SagaUnit:
	var from:Vector2=ball.pos
	var span=minf(ball.speed*delta,ball.len-ball.traveled)
	var leg=_trace(from,ball.dir,span,ball.width*.5,near(from,span+120.),ball.struck)
	ball.traveled+=leg.d
	ball.pos=leg.pos
	ball.pierced=false
	for z in patches("阵石"):
		if distance(z.pos,from,leg.pos)<33.:_throw(z,1.)
	var v:SagaUnit=leg.foe
	if leg.wall and not ball.bounced:
		var dir=_ricochet(leg.pos,ball.dir,near(leg.pos,295.),ball.struck)
		if dir!=Vector2.ZERO:
			ball.bounced=true
			ball.dir=dir
			take("月下回弹")
			ink("mark",leg.pos,18.,16,"frost")
			return null
	if v:
		var first=ball.struck.is_empty()
		ball.struck[v.entity_id]=true
		if first:
			first_at=leg.pos
			if ball.stone_origin.distance_to(v.position)>=8.*M:gift()
			if has("飞蝗过涧"):
				var chosen=[]
				for s in [-1.,1.]:
					for other in near(v.position,119.,v):
						if s*ball.dir.cross(other.position-v.position)<0. or other in chosen:continue
						if not b.map._segment_open(leg.pos,other.position):continue
						chosen.append(other)
						shoot(leg.pos,other,.44)
						break
		if has("没羽点将"):
			ball.sc=ball.initial*(1.+.14*maxi(0,mini(3,floori(ball.traveled/(4.*M)))-int(ball.passed)))
			if infantry(v) and not ball.passed:
				ball.passed=true
				ball.pierced=true
		_break(v)
	if leg.wall:ball.traveled=ball.len
	var chip=has("随手留砾") and (v or leg.wall or ball.traveled>=ball.len)
	if chip or (has("乱石归心") and not ball.pierced and v):
		zone("石屑",leg.pos,12.,180,"steel","stone")
	return v

func before(slot:int,at:Vector2,_tgt,r:float,_eff:Dictionary)->Dictionary:
	if slot==W:
		if has("乱石归心"):
			for z in gravel(at,137.).slice(0,3):
				var group=line(z.pos,at,15.).filter(infantry)
				if group:trip(group[0])
				beam(z.pos,at,13,"steel")
				remove(z)
		if has("定星一掷"):return {"r":r*.7}
	return {}

func gravel(at:Vector2,r:float)->Array:
	var entries=[]
	for z in patches("石屑")+patches("阵石"):
		if at.distance_to(z.pos)<=r and b.map._segment_open(at,z.pos):entries.append(z)
	entries.sort_custom(func(a,c):return a.pos.distance_to(at)<c.pos.distance_to(at))
	return entries

func _throw(z:Dictionary,power:float)->void:
	if z.until<=now:return
	var foe=nearest_shooter(z.pos,225.)
	if not live(foe) or not b.map._segment_open(z.pos,foe.position):foe=closest(z.pos,174.)
	if foe:
		shoot(z.pos,foe,power)
		remove(z)

func _tangent(at:Vector2,ray:Vector2)->Vector2:
	for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		if not b.map.is_open_world(at+dir*39.):
			return dir.orthogonal()*(1. if ray.dot(dir.orthogonal())>=0. else -1.)
	return Vector2.ZERO

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	if slot==Q:
		for ball in b._bolts:
			if ball.caster==u and ball.mode=="bolt_line" and not ball.has("stone_origin"):
				ball.merge({"stone_origin":p,"struck":{},"bounced":false,"passed":false,"initial":ball.sc})
	if slot in [Q,W]:
		for z in patches("悬石"):
			pierce(z.pos,free_at(z.pos,at),15.,.46,1,null,"frost")
			remove(z)
	if slot==W:
		if has("铺石成阵"):
			for z in patches("阵石"):remove(z)
			for i in 3:zone("阵石",free_at(at,at+Vector2.RIGHT.rotated(TAU*i/3.)*18.),13.,228,"gold","stone")
		if has("定星一掷"):
			var foe=closest(at,data.radius)
			if foe:mark(foe,"定星",120,"frost")
		var side=_tangent(at,direction(p,at))
		if has("山崖飞砾") and side!=Vector2.ZERO:
			for s in [-1.,1.]:pierce(at,free_at(at,at+side*s*92.),16.,.47,2)
	if slot==E:
		var a:Vector2=data.origin
		if has("斜跃换角"):zone("悬石",a,14.,90,"frost","stone")
		if has("归燕拾星"):
			var chips=gravel(a,59.)
			if not chips:zone("石屑",a,10.,150,"steel","stone")
			for z in chips:
				pierce(z.pos,free_at(z.pos,p),12.,.42,1)
				remove(z)
		if has("燕掠长堤"):
			var side=_tangent(p,direction(a,p))
			if side!=Vector2.ZERO and b.map._segment_open(p,p+side*32.):drift(p+side*32.)
		if has("踏石翻身"):
			var stones=gravel(p,54.)
			if not stones:stones.append(zone("石屑",p,11.,90,"frost","stone"))
			for z in stones:later(3,_throw.bind(z,.47))
	if slot!=R:return
	var span=int(data.effect.dur*30.)
	if has("月下回弹"):arm("月下回弹",span)
	if has("月下布斗"):
		offer(R,"月下布斗",span,"三石齐射")
		counters["月石"]=0
	if has("月光石盾"):
		for z in moon:remove(z)
		moon=[]
		for i in 2:moon.append(zone("环石",p,9.,span,"frost","stone"))
	if has("月照孤军"):
		var officers=near(p,630.).filter(chief)
		var select=null
		var best=-1.
		for v in officers:
			var other=near(v.position,710.,v)
			var gap=710. if other.is_empty() else v.position.distance_to(other.front().position)
			if gap>best:
				best=gap
				select=v
		if select:mark(select,"孤军",150,"steel")

func _break(v:SagaUnit)->void:
	if use_mark(v,"定星"):echo(v.position,54.,.68)
	if use_mark(v,"孤军"):
		for other in near(v.position,92.,v):push(other,other.position-v.position,39.)

func attack(v:SagaUnit,_amount:float)->void:
	_break(v)
	if not ready("月下布斗") or counters.get("月石",0)>=3 or p.distance_to(landed_at)<5.*M:return
	var stored=gravel(p,68.).size()
	if stored>=3:return
	var stone=free_at(p,p+Vector2.RIGHT.rotated(TAU*stored/3.)*19.)
	zone("石屑",stone,12.,mini(180,windows["月下布斗"]-now),"steel","stone")
	counters["月石"]+=1

func hit(slot:int,v:SagaUnit,_amount:float)->void:
	if slot!=Q:_break(v)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if moon and moon.front().until>now and shot.target==u and p.distance_to(to)<40.:
		var z=moon.pop_front()
		zone("石屑",z.pos,13.,90,"steel","stone")
		remove(z)
		return true
	return false

func tick()->void:
	if ready("月下布斗") and now%3==0 and icons.has("月下布斗"):
		icons["月下布斗"][3]=mini(3,gravel(p,68.).size())
	if moon and moon.front().until<=now:moon=[]
	for i in moon.size():moon[i].pos=p+Vector2.from_angle(age(R)*.109+i*PI)*34.

func again(slot:int)->String:
	if slot==R and gravel(p,68.).size()<3:return ""
	return super.again(slot)

func recast(slot:int,_at:Vector2)->void:
	if slot!=R or again(R).is_empty() or not take("月下布斗"):return
	var team=gravel(p,68.).slice(0,3)
	for i in 3:
		var origin=p+Vector2.from_angle(TAU*i/3.)*31.
		beam(team[i].pos,origin)
		remove(team[i])
		var target=closest(origin,248.)
		if target:u.fire_skill_attack(target,.63,origin)
