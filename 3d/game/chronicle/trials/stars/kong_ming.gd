extends "verse.gd"
var flying:=false
var arrows:=0
var cycle:={}
var ember:=false
var charged:=false
var saved:=false
var sun:={}
var swept:=[]

func event(key:String,data:Dictionary)->void:
	if key=="windup" and data.id==skills[E] and has("贯日长虹"):
		charged=false
		offer(E,"贯日长虹",ceili(data.duration*30.),"聚光")

func _prepare_sun(at:Vector2,r:float)->void:
	saved=has("残阳振翅") and u.hp<u.max_hp*.5
	if saved:
		for v in near(at,r):push(v,v.position-at,31.)
	if has("众星向日"):
		var seen=[]
		for z in fields(W).slice(0,3):
			if z.pos.distance_to(at)>r+z.r:continue
			beam(z.pos,at,13,"fire")
			for v in line(z.pos,at,21.):
				if v.entity_id not in seen:
					seen.append(v.entity_id)
					strike(v,.46)
			z.pos=at
			z.follow=null
			if is_instance_valid(z.get("art")):
				z.art.set_meta(&"moving_flame",true)
				z.art.position=at

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	var e=eff.duplicate()
	if slot==Q and has("金翎剪风"):e.width=98.
	if slot==W and has("灵火分盏"):
		e.spots=[at]
		var side=direction(p,at).orthogonal()*65.
		e.spots.append_array([at+side,at-side])
		e.rune_allow=ids(near(at,131.).filter(func(v):return e.spots.any(func(pt):return v.position.distance_to(pt)<r*.48)))
		r=132.
	if slot==E and charged:e.width*=.61
	if slot==R:
		if has("破壳先鸣"):e.delayed_strike=true
		else:
			_prepare_sun(p,r)
			if saved:e.rune_stun=ids(near(p,r*.57))
	return {"effect":e,"r":r}

func outgoing(v:SagaUnit,amount:float,id:String,_basic:bool,_crit:bool)->float:
	if id==skills[Q] and has("金翎剪风") and absf(u._charge_dir.cross(v.position-origins[Q]))<15.:return .0
	return amount

func cast(slot:int,data:Dictionary)->void:
	var ray=direction(p,data.target)
	if slot==Q:
		flying=true
		arrows=2 if has("赤羽拂矢") else 0
		ember=false
		swept=[]
	if slot==W:
		var dot=fields(W).back()
		var group=targets(W,data)
		if data.effect.has("spots"):
			dot.r=53.
			var ticks={}
			dot.burn_gate=ticks
			for spot in data.effect.spots:
				if spot==dot.pos:continue
				b._spawn_ground_fire_quiet(spot,dot.r,dot.per*8.,4.,u,1,skills[W])
				b._ground_dots.back().burn_gate=ticks
		if has("一灯照将") and group.size()==1:
			dot.follow=group.front()
			later(45,_leave.bind(dot))
		if has("留羽照路"):
			var at=data.target
			if cycle and cycle.until>now:at=Geometry2D.get_closest_point_to_segment(data.target,cycle.pos,cycle.end)
			later(13,echo.bind(at,42.,.63))
		if has("火巢惊敌") and inside(p,dot):dot.host=true
	if slot==E:
		var at=p+ray*data.effect.len
		if has("穿翼追光") and cycle and cycle.until>now and crosses(p,at,cycle.pos,cycle.end,19.):burn(cycle.end,39.,1.6)
		if has("三阳贯珠"):
			for z in fields(W):
				if distance(z.pos,p,at)>z.r:continue
				var others=fields(W).filter(func(row):return row.pos!=z.pos)
				if others:pierce(z.pos,pick(others,z.pos).pos,13.,.49,3,null,"fire")
				else:
					for v in near(z.pos,138.).slice(0,2):shoot(z.pos,v,.47)
				break
		if charged and not hits[E].is_empty():
			ink("orb",at,21.,35,"gold")
			burn(at,32.,1.)
		charged=false
		if has("灼痕护巢"):trail(at-ray*67.,at,"日痕",78,18.,"fire")
	if slot==R:
		if data.effect.get("delayed_strike",false):
			offer(R,"破壳先鸣",31,"提前爆")
			sun=zone("日核",p,31.,31,"gold","orb")
			sun.radius=data.radius
			later(30,_burst.bind(sun,true))
		else:_backlight(p)

func _leave(z:Dictionary)->void:z.follow=null

func _burst(z:Dictionary,full:bool)->void:
	if z.until<=now:return
	remove(z)
	take("破壳先鸣")
	_prepare_sun(z.pos,z.radius)
	var change={"radius":z.radius}
	if saved:change.rune_stun=ids(near(z.pos,z.radius*.57))
	variant(R,z.pos,change)
	if full:
		for v in near(z.pos,z.radius*1.24):
			if v.position.distance_to(z.pos)>z.radius:strike(v,.55)
		ink("ring",z.pos,z.radius*1.24,17,"fire")
	_backlight(z.pos)

func _backlight(at:Vector2)->void:
	if has("凤首易位") and cycle and cycle.until>now and cycle.end.distance_to(at)<48.:later(10,echo.bind(cycle.pos,89.,.72))

func recast(slot:int,_at:Vector2)->void:
	if slot==Q and take("凤还丹穴"):
		trail(p,origins[Q],"羽痕",73,14.,"gold")
		drift(origins[Q])
	if slot==R and ready("破壳先鸣"):_burst(sun,false)
	if slot==E and take("贯日长虹") and u._cast_t>0.:
		charged=true
		u._cast_t+=.5

func move(a:Vector2,d:float)->void:
	if not flying or d<.01:return
	for z in fields(W):
		if distance(z.pos,a,p)<z.r:ember=true
	if has("金翎剪风") and not swept:
		swept.append(p)
		for s in [1.,-1.]:ink("sweep",p,u._charge_dir.length()*113.,20,"gold",p+u._charge_dir.rotated(.53*s)*100.,23.)

func attack(_v:SagaUnit,_d:float)->void:
	if ember:
		gift()
		ember=false

func tick()->void:
	if flying and u._charge_t<=0. and u._charge_dash<=0.:
		flying=false
		cycle=trail(origins[Q],p,"羽痕",133,15.,"gold")
		if has("凤爪烙心") and u._charge_hit:mark(u._charge_hit.back(),"金羽",120)
		if has("凤还丹穴"):offer(Q,"凤还丹穴",60,"回巢")
	for z in fields(W):
		if z.get("host",false):
			var v=first_other(p,null,54.)
			if v and inside(v.position,z):
				z.host=false
				push(v,v.position-p,48.)
	for z in patches("日痕"):
		for v in line(z.pos,z.end,z.r):
			if enters(z,v):slow(v)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if flying and u._charge_t<=0. and arrows>0 and distance(p,shot.position,to)<59.:
		arrows-=1
		ink("stake",to,8.,18,"gold")
		return true
	return false
