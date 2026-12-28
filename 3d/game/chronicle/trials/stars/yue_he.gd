extends "verse.gd"
## 霰弹以实际位移计击退。炮路只移原持续区，三段不能在同一帧多结算。
const Aim=preload("res://chronicle/defense/aim_geometry.gd")
var route:={}
var start_pos:={}
var whistles:=[]
var bell
var past:=-90
var rifle:=Vector2.ZERO
var task:={}
var turn:=0
var alternate:=false

func start()->void:
	if has("拉长哨声"):watch_slot=R

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==W:
		var landing=Aim.blink(b.map,p,at,eff,u.movement_profile)
		route={"a":p,"z":landing,"over":false,"hot":false}
		var ray=direction(p,landing)
		for v in line(p,landing,19.):
			if (v.position-p).dot(ray)>12. and (landing-v.position).dot(ray)>12.:route.over=true
		if has("落地归堆"):
			var n=0
			for v in near(landing,r+24.):
				if infantry(v) and v.position.distance_to(landing)>r*.72:
					pull(landing,26.,v)
					n+=1
					if n==2:break
		if has("火上翻花"):route.hot=fields(R).any(func(z):return inside(p,z) and not inside(landing,z))
	if slot==Q:
		var e=eff.duplicate()
		rifle=direction(p,at)
		start_pos={}
		for v in near(p,eff.push_range):start_pos[v.entity_id]=v.position
		if has("左右齐鸣"):
			e.arc=106.
			e.rune_gap=.115
		if has("抵肩开铳"):
			var pack=cone(p,rifle,2.*M,30.)
			if pack.size()==1:
				e.rune_slug=pack.front().entity_id
				e.rune_gap=.0
				e.dmg*=1.25
		return {"effect":e}
	if slot==R:
		alternate=take("拉长哨声")
		if alternate:return {"r":r*.48}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var group=targets(slot,data)
	if slot==W:
		route.z=p
		arm("跳点",176)
		if route.over:arm("越敌",90)
		else:take("越敌")
		if has("酥皮留香"):zone("酥饼",route.a,31.,93,"gold","coin")
		if has("饼屑挡箭"):arm("饼屑挡箭",38)
		if take("三声落雁"):
			var side=direction(route.a,p).orthogonal()
			pierce(p-side*75.,p+side*75.,22.,.57,9)
		if route.hot:burn(p,48.,1.)
	if slot==Q:
		var moved=group.filter(func(v):return start_pos.has(v.entity_id) and v.position.distance_to(start_pos[v.entity_id])>1.)
		if moved.size()>=2 and take("越敌"):gift()
		if has("哨催换膛") and moved:arm("哨催换膛",119)
		if has("回炉酥饼") and route and ready("跳点"):
			beam(p+rifle*150.,route.a,15,"fire")
			later(11,_return.bind(route.a))
		if has("烟火辨声") and group:
			group.sort_custom(func(a,c):return a.position.distance_to(p)>c.position.distance_to(p))
			bell=group.front()
			mark(bell,"响铃",138,"gold")
	if slot==R:
		task=fields(R).back()
		task.ignited=true
		task.center=task.pos
		task.ray=direction(p,task.pos)
		task.bands=alternate
		task.first=p
		task.path=route if has("两岸炮路") and ready("跳点") else {}
		task.at=now
		task.sung=false
		task.mark=bell.position if live(bell) and use_mark(bell,"响铃") else Vector2.INF
		_schedule()

func _return(at:Vector2)->void:
	var v=first_other(at,null,61.)
	if v:push(v,v.position-at,34.)

func _schedule()->void:
	var total=roundi(task.span/task.tick)
	var next=clampi(roundi((task.span-task.t+task.tick_t)/task.tick),1,total)
	var at=task.center
	if task.bands:
		var part=mini(2,floori((next-1)*3./total))
		at+=task.ray*(part-1)*109.
	if task.path:
		if next==1:at=task.path.a
		if next==total:at=task.path.z
	if next==1 and has("短哨催落"):at=task.first
	if next==2 and task.mark.is_finite():at=task.mark
	task.pos=at
	if is_instance_valid(task.get("storm_art")):task.storm_art.position=at

func block(shot:SagaProjectile,_to:Vector2)->bool:
	return shot.target==u and take("饼屑挡箭")

func move(_from:Vector2,d:float)->void:
	if d>.1:past=now

func _song(v:SagaUnit)->void:
	if not has("号炮齐吹") or not task or task.sung or not inside(v.position,task):return
	task.sung=true
	ink("ring",v.position,42.,13,"fire")
	later(13,echo.bind(v.position,42.,.52))

func ally_hit(_actor:SagaUnit,v:SagaUnit,_id:String,basic:bool)->void:
	if basic:_song(v)

func attack(v:SagaUnit,_amount:float)->void:
	_song(v)
	if take("哨催换膛"):pierce(landed_at,landed_at+rifle*90.,13.,.51,1,v,"fire")
	if has("三声落雁") and now-past<=15 and count("步哨",3):arm("三声落雁",167)
	if has("连环三叠"):
		if whistles:
			for z in whistles:
				if z.until>now:
					shoot(z.pos,v,.41)
					remove(z)
			whistles=[]
		if count("叠音",3):whistles.append(zone("铁哨",p,11.,132,"steel","orb"))
	if has("余音引线") and v.hp<=0. and in_fire(v.position):
		var other=closest(v.position,103.,v)
		if other:burn(other.position,17.,.5)

func tick()->void:
	if watch_slot==R:
		turn=turn+1 if aim_world.is_finite() else 0
		if turn>=15:arm("拉长哨声",33)
	if task and task.t>0.:_schedule()
	for z in patches("酥饼"):
		var v=first_other(z.pos,null,z.r)
		if v:
			echo(z.pos,z.r+12.,.52)
			remove(z)
