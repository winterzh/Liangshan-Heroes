extends "verse.gd"
## 火径保留原火焰实例。每个被灼烧者有独立节拍，重叠火簇不会在一瞬结算数次。
var fly:={}
var flame_ticks:={}
var post:=Vector2.INF
var away:=false
var sparks:=0
var skip:=false
var pole:SagaUnit
var turn:=.0
var laid:=.0
var smoke:={}

func _flame(at:Vector2,r:=30.,life:=2.,dps:=14.)->void:
	if not b.map.is_open_world(at):return
	b._spawn_ground_fire_quiet(at,r,dps*life,life,u,1,skills[E])
	b._ground_dots.back().burn_gate=flame_ticks

func lay_trail(z:Dictionary)->void:
	if skip:
		skip=false
		return
	var ray=heading if heading!=Vector2.ZERO else forward()
	if has("双辙火轮"):
		for s in [-1.,1.]:_flame(free_at(p,p+ray.orthogonal()*36.*s),21.,z.dot_dur,z.dps)
	else:_flame(p,z.r,z.dot_dur,z.dps)
	for oil in fields(Q):
		if has("油烟隔箭") and inside(p,oil) and not oil.has("lit"):
			oil.lit=true
			smoke=zone("油烟",p,59.,30,"mist","mist")
			smoke.left=2

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==Q:
		var e=eff.duplicate()
		var group=near(at,r)
		if has("一瓢锁将") and group.size()==1 and chief(group[0]):
			e.oiled=group[0]
			return {"at":group[0].position,"effect":e,"r":r*.54}
		if has("长明油道"):
			var ray=direction(p,at)
			e.start=at-ray*91.
			e.end=at+ray*91.
			e.rune_allow=ids(line(e.start,e.end,32.))
			return {"effect":e,"r":134.}
	if slot==W and has("聚火弹丸"):return delayed(eff)
	if slot==R and has("掠阵回炉"):
		var target=pick(fields(Q),p+direction(p,at)*48.,103.)
		if target:
			var e=eff.duplicate()
			e.pull_to=free_at(p,p.move_toward(target.pos,48.))
			return {"effect":e}
	return {}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(p,at)
	if slot==Q:
		var oil=fields(Q).back()
		if data.effect.has("oiled"):
			oil.follow=data.effect.oiled
			later(60,_settle.bind(oil))
		elif data.effect.has("start"):
			oil.strip_a=data.effect.start
			oil.strip_b=data.effect.end
			oil.r=32.
			trail(oil.strip_a,oil.strip_b,"油",120,32.,"gold")
			if fly and fly.t>0.:_flame(oil.strip_b)
		if has("油衣未干"):
			oil.listed={}
			oil.left=3
	if slot==W:
		if data.effect.get("delayed_strike",false):
			ink("ring",at,data.radius,15,"fire")
			later(15,_ball.bind(at,data.radius,data.effect.push*.58))
		else:_blast(at,data.radius,targets(slot,data))
	if slot==E:
		fly=b._fire_trails.back()
		post=p
		away=false
		turn=.0
		laid=.0
		sparks=0
		skip=false
		pole=closest(p,142.)
		ink("mark",p,19.,ceili(fly.t*30.),"gold")
	if slot==R:
		var end=p+ray*data.effect.len
		if has("火索作环"):later(13,_lash.bind(end,p))
		if has("火绳勒甲"):
			for v in targets(R,data):
				if v.uninterruptible or chief(v):mark(v,"灼印",120,"fire")
		if has("收火让路"):
			var n=0
			for z in fields(E):
				if distance(z.pos,p,end)>z.r:continue
				z.t=.0
				if is_instance_valid(z.get("art")):z.art.queue_free()
				beam(z.pos,p,10,"fire")
				n+=1
				if n==3:break
			if n>0:
				for v in near(p,79.):push(v,v.position-p,13.*n)

func _settle(oil:Dictionary)->void:oil.follow=null

func _lash(a:Vector2,z:Vector2)->void:
	pierce(a,z,21.,.52,6,null,"fire")
	for i in 5:
		var pt=z.lerp(a,.12+.19*i)
		if b.map._segment_open(z,pt) and not in_fire(pt):
			_flame(pt,29.,1.6)
			break

func _ball(at:Vector2,r:float,d:float)->void:
	var group=near(at,r)
	variant(W,at,{"push":d})
	for v in group:
		if chief(v):
			shoot(at,v,.59)
			break
	_blast(at,r,group)

func _blast(at:Vector2,r:float,group:Array)->void:
	for oil in fields(Q):
		if has("逆风扇火") and at.distance_to(oil.pos)<r+oil.r:
			for z in fields(E):
				if absf(z.pos.distance_to(at)-r)>32.:continue
				var to=free_at(z.pos,z.pos+direction(at,z.pos)*48.)
				z.pos=to
				if is_instance_valid(z.get("art")):
					z.art.set_meta(&"moving_flame",true)
					z.art.position=to
	for v in group:
		if not live(v):continue
		if has("推入火坑") and fields(Q).any(func(z):return inside(v.position,z)):
			strike(v,.53)
			ink("orb",v.position,13.,12,"fire")
		if has("石岸迸火") and not b.map._segment_open(at,v.position+direction(at,v.position)*115.):
			var dir=direction(at,v.position)
			var edge=free_at(at,v.position+dir*109.)
			for s in [1.,-1.]:_flame(free_at(edge,edge+dir.orthogonal()*32.*s),26.,1.6)

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot==E and use_mark(v,"油衣"):_flame(v.position,29.,1.3)

func attack(v:SagaUnit,_amount:float)->void:
	if take("回营"):gift(240)
	if use_mark(v,"灼印"):_flame(landed_at,57.,2.)

func hurt(v,_damage:float,_id:String,basic:bool)->void:
	if basic and fly and fly.t>0. and live(v) and p.distance_to(v.position)<=58. and has("火萤护身") and once("扑火",90):
		shoot(p,v,.77)
		skip=true

func move(a:Vector2,d:float)->void:
	if not fly or fly.t<=0. or d<=.0:return
	if has("萤火绕营") and sparks<3:
		laid+=d
		if laid>=64.:
			sparks+=1
			laid-=64.
			zone("萤",p,7.,ceili(fly.t*30.),"gold","orb")
	if p.distance_to(post)>66. and not in_fire(p):away=true
	if away and p.distance_to(post)<37.:
		arm("回营",148)
		away=false
		for z in patches("萤"):
			_flame(z.pos,42.)
			remove(z)
		sparks=0
	if has("绕将藏锋") and live(pole) and absf(turn)<PI:
		turn+=(a-pole.position).angle_to(p-pole.position)
		if absf(turn)>=PI:
			var rows=fields(E)
			rows.sort_custom(func(x,y):return x.pos.distance_to(pole.position)<y.pos.distance_to(pole.position))
			for z in rows.slice(0,3):
				beam(z.pos,pole.position,10,"fire")
				strike(pole,.45)

func tick()->void:
	if now%3:return
	for z in fields(Q):
		if z.get("left",0)<=0:continue
		for v in near(z.pos,200.):
			if inside(v.position,z):z.listed[v.entity_id]=true
			elif z.listed.erase(v.entity_id):
				mark(v,"油衣",60,"gold")
				z.left-=1
				if z.left==0:break

func block(shot:SagaProjectile,to:Vector2)->bool:
	if smoke and smoke.until>now and smoke.left>0 and distance(smoke.pos,shot.position,to)<=smoke.r:
		smoke.left-=1
		return true
	return false
