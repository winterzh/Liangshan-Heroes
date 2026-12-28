extends "verse.gd"
## 潜形沿用原增益，不清除敌人的锁定。返浪使用最近四米的实际轨迹。
var rolling:=false
var knots:={}
var arrows:=[]
var wide:=false
var ink_count:=0
var sides:={}
var rays:={}
var trace:=[]
var prey:SagaUnit
var shadow:SagaUnit
var view:SagaUnit
var hauling:=[]
var moved:=.0
var hunt:=false
var spent:=false
var step_count:=0
var previous_dir:=Vector2.ZERO

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.id==skills[Q]:
		wide=false
		if has("长鞭画圆"):offer(Q,"长鞭画圆",ceili(data.duration*30.),"抽外圈")

func recast(slot:int,_at:Vector2)->void:
	if slot==Q and u._cast_t>0. and take("长鞭画圆"):
		u._cast_t+=.5
		wide=true

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot!=Q:return {}
	if ink_count>=3:
		r+=M
		ink_count=0
		icons.erase("滴水藏身")
	if wide:
		var e=eff.duplicate()
		e.rune_allow=ids(near(at,r*1.32).filter(func(v):return at.distance_to(v.position)>r*.51))
		return {"effect":e,"r":r*1.32}
	return {"r":r}

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		wide=false
		take("长鞭画圆")
		if has("契落墨潭") or has("借墨起跳"):
			var z=zone("墨潭",p,data.radius,90,"ink","mist")
			for v in near(p,z.r):enters(z,v)
		var group=targets(Q,data)
		if has("吞浪换手"):
			for v in group:mark(v,"墨迹",90,"ink")
		if has("封喉水契") and group.size()==1 and live(group[0]):
			var v:SagaUnit=group[0]
			knots={"foe":v,"dir":direction(v.position,p),"until":now+120}
			mark(v,"水结",120,"frost")
		if has("墨衣遮箭"):
			arrows=[1,-1]
			arm("墨衣遮箭",35,2)
	if slot==W:
		rolling=true
		hauling.clear()
		view=null
	if slot!=R:return
	trace=[p]
	sides.clear()
	rays.clear()
	step_count=0
	spent=false
	prey=null
	hunt=true
	if has("贴浪藏踪"):shadow=fake(p,1.82,2)

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot==W:
		if has("逐浪赶鱼") and infantry(v) and hauling.size()<2:hauling.append(v)
		if has("翻过船头") and chief(v) and not live(view):
			view=v
			var spot=v.position+facing(v)*31.
			ink("mark",spot,19.,26,"frost")
			later(11,home_attack.bind(v,spot,68.,.51))
	if hunt:_angle(v)

func _angle(v:SagaUnit)->void:
	if spent or v.position.is_equal_approx(p):return
	var dir=direction(v.position,p)
	if not sides.has(v.entity_id):sides[v.entity_id]=dir
	elif sides[v.entity_id].dot(dir)<.07:
		spent=true
		gift()

func attack(v:SagaUnit,_d:float)->void:
	if live(shadow):
		b.despawn_summon(shadow)
		shadow=null
	if take("浪下磨刃"):
		u.rune_reach=.0
		beam(p,landed_at,11,"steel")
	if take("吞浪换手"):strike(closest(landed_at,86.,v),.56)
	var dir=direction(p,landed_at)
	if has("凫水偷刀") and previous_enemy==v.entity_id and now-last_basic<=60 and dir.dot(previous_dir)<-.2:soften(v,3.,2.8)
	previous_dir=dir
	if hunt:
		_angle(v)
		step_count+=1
		if has("白浪缀身"):
			if step_count==1:prey=v
			elif prey!=v:prey=null
		if has("一线穿鳞") and step_count%3==0:links(landed_at,74.,2,.41,v,"frost")

func fallen(v:SagaUnit)->void:
	if v.faction!=u.faction and not v.is_hero and use_mark(v,"墨迹"):arm("吞浪换手",137)

func drain(_v:SagaUnit,_d:float,excess:float)->void:
	if has("滴水藏身") and excess>0.:
		ink_count=mini(3,ink_count+1)
		show("滴水藏身",0,ink_count)

func move(a:Vector2,d:float)->void:
	if d<=.04 or d>23.:return
	if hunt and has("浪回旧岸") and (not trace or trace.back().distance_to(p)>=3.):
		trace.append(p)
		var length=0.
		for i in range(trace.size()-1,0,-1):
			length+=trace[i].distance_to(trace[i-1])
			if length>=64.:
				trace=trace.slice(i-1)
				trace[0]=trace[0].move_toward(trace[1],length-64.)
				break
	if hunt and live(prey) and heading.dot(direction(p,prey.position))>.5 and now%6==0:
		trail(a-heading*30.,p,"白浪",18,11.,"frost")
	if not rolling and has("浪下磨刃") and not ready("浪下磨刃"):
		moved+=d
		if moved>=64.:
			u.rune_reach=M
			moved=.0
			arm("浪下磨刃",210)

func _land()->void:
	rolling=false
	var a:Vector2=origins[W]
	if has("浪底伏线"):trail(a,p,"水道",90,21.,"frost")
	if has("借墨起跳"):
		for z in patches("墨潭"):
			if distance(z.pos,a,p)>z.r:continue
			var mid=Geometry2D.get_closest_point_to_segment(z.pos,a,p) if not a.is_equal_approx(p) else p
			for sign in [1.,-1.]:pierce(mid,mid+u._charge_dir.orthogonal()*sign*74.,15.,.52,2,null,"ink")
			break
	hauling.clear()

func _wake()->void:
	hunt=false
	var seen=[]
	for i in range(trace.size()-1,0,-1):
		var a:Vector2=trace[i]
		var z:Vector2=trace[i-1]
		beam(a,z,10,"frost")
		for v in line(a,z,28.):
			if v not in seen:
				seen.append(v)
				strike(v,.67)
	trace.clear()

func tick()->void:
	if not ready("浪下磨刃"):u.rune_reach=.0
	if rolling:
		for i in hauling.size():
			var v=hauling[i]
			if infantry(v):push(v,p+u._charge_dir.orthogonal()*(24. if i else -24.)-v.position,19.)
		if u._charge_t<=0. and u._charge_dash<=0.:_land()
	if hunt and age(R)>=240:_wake()
	if knots and live(knots.foe) and now<knots.until and p.distance_to(knots.foe.position)<113. and knots.dir.dot(direction(knots.foe.position,p))<-.3:
		beam(p,knots.foe.position,13,"frost")
		strike(knots.foe,.7)
		knots={}
	if has("契落墨潭"):
		for z in patches("墨潭"):
			for v in near(z.pos,z.r+81.):
				if inside(v.position,z):enters(z,v)
				elif z.seen.erase(v.entity_id):
					beam(z.pos,v.position,11,"ink")
					strike(v,.6)
	for z in patches("水道"):
		for v in line(z.pos,z.end,z.r).filter(infantry):
			slow(v,.48,1.43)
			remove(z)
			break

func block(shot:SagaProjectile,to:Vector2)->bool:
	if shot.target!=u or p.distance_to(to)>56. or not ready("墨衣遮箭"):return false
	var side=1 if forward().cross(shot.launch_point-p)>=0. else -1
	if side not in arrows:return false
	arrows.erase(side)
	if not arrows:take("墨衣遮箭")
	else:show("墨衣遮箭",35-age(Q),1)
	return true
