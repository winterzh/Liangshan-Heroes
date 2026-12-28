extends "verse.gd"
## 火痕各自按地形落地，同一冲刺共享灼烧节拍，不改狂血的基础攻速。
var shoved:=[]
var focus
var thirst:=0
var low:=false
var shots:=0
var running:=false
var track:=Vector2.ZERO
var from:=Vector2.ZERO
var ray:=Vector2.RIGHT
var bow:=Vector2.ZERO
var shared:={}
var pair:=0
var scare:={}
var chase

func before(slot:int,_at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot!=Q:return {}
	var e=eff.duplicate()
	ray=forward()
	if has("虎吼双焰"):
		e.rune_allow=ids(cone(p,ray,r,59.)+cone(p,-ray,r,59.))
	if has("开喉分路"):
		e.rune_landings={}
		for v in near(p,r).filter(infantry):
			var off=v.position-p
			if absf(ray.cross(off))>18.:e.rune_landings[v.entity_id]=p+ray*off.dot(ray)
	return {"effect":e}

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		shoved=[]
		var gap=1.
		focus=null
		if has("虎吼双焰"):
			for side in [-1.,1.]:ink("sweep",p,data.radius,12,"fire",p+ray*side*data.radius,59.)
		for c in data.contacts:
			var v=c.unit
			if not live(v):continue
			var d=c.at.distance_to(c.origin)
			if chief(v):arm("喝退"+str(v.entity_id),163)
			if d<1.:continue
			shoved.append(v)
			arm("中喝"+str(v.entity_id),131)
			if d>gap or (is_equal_approx(d,gap) and (not focus or v.entity_id<focus.entity_id)):
				focus=v
				gap=d
		if live(focus) and has("喝令开路"):mark(focus,"烫伤",130,"fire")
		if take("中箭还声"):pierce(p,p+bow*162.,18.,.57,5,null,"fire")
	if slot==E:
		low=u.hp<u.max_hp*.5
		thirst=0
		shots=2 if low and has("背水狂胆") else 0
		arm("狂血",180)
		if shots:arm("背水狂胆",180,shots)
		if has("狂血寻路"):
			chase=null
			for v in shoved:
				if live(v) and marked(v,"中喝") and (not chase or p.distance_to(v.position)<p.distance_to(chase.position)):chase=v
			if chase:arm("狂血寻路",104)
		if has("断阵留虎"):
			scare=zone("虎影",p,52.,60,"fire","mist")
			scare.pet=tiger_image(p,2.)
	if slot==R:
		running=true
		shared={}
		track=p
		from=p
		ray=u._charge_dir

func block(shot:SagaProjectile,_to:Vector2)->bool:
	if shot.target!=u or shots<=0 or not ready("背水狂胆"):return false
	shots-=1
	if shots:show("背水狂胆",windows["背水狂胆"]-now,shots)
	else:take("背水狂胆")
	return true

func hurt(v,_d:float,_id:String,basic:bool)->void:
	if basic and has("中箭还声") and live(v) and v.is_ranged:
		bow=direction(p,v.position)
		arm("中箭还声",60)

func order(name:String,_arg)->void:
	if name in ["move","amove","stop"]:take("狂血寻路")

func attack(v:SagaUnit,_d:float)->void:
	take("狂血寻路")
	if ready("狂血"):
		thirst+=1
		if low and thirst==3:gift()
		if has("热血飞星") and thirst%3==0:shoot(v.position,closest(v.position,114.,v),.54,true)
	if has("赶标入背") and marked(v,"中喝"):pierce(v.position,v.position+direction(p,v.position)*80.,13.,.51,1,v,"fire")
	if has("双标刨火"):
		pair=(pair+1)%4
		beam(p+direction(p,v.position).orthogonal()*(12. if pair%2 else -12.),landed_at,8,"fire")
		if pair==0:echo(landed_at,51.,.48)
	if take("标头饮火"):soften(v,4.,1.)
	if has("标头饮火") and u.hp<u.max_hp*.5 and p.distance_to(landed_at)<65. and count("火标",3):arm("标头饮火",136)
	if has("过手换标") and v.hp<=0. and in_fire(landed_at):
		var other=first_other(landed_at,v,118.)
		shoot(landed_at+direction(p,landed_at)*12.,other,.49)

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot==R and has("舍身夺首") and chief(v) and use_mark(v,"喝退") and once("收步",28):
		u._charge_dash=.0
		arc(p,ray,63.,.56,63.)

func _flame(a:Vector2,z:Vector2)->void:
	var side=ray.orthogonal()
	for i in [-1.,1.]:
		var end=z+side*i*17.
		var start=a+side*i*17.
		burn(end,21.,2.)
		var dot=b._ground_dots.back()
		dot.strip_a=start
		dot.strip_b=end
		dot.burn_gate=shared
		trail(start,end,"交标",59,14.,"fire")

func _finish()->void:
	running=false
	if p.distance_to(track)>.5 and has("交标成径"):_flame(track,p)
	if ready("狂血") and has("挥身收势"):
		offer(E,"挥身收势",windows["狂血"]-now,"收势热浪")
	if has("回标穿阵"):
		var caught=hits[R].duplicate()
		for i in [-1.,1.]:
			var off=ray.orthogonal()*i*27.
			beam(p+off,from+off,15,"fire")
			for v in line(p+off,from+off,17.):
				if v in caught:continue
				caught.append(v)
				strike(v,.58)
				break

func recast(slot:int,_at:Vector2)->void:
	if slot==E and take("挥身收势") and take("狂血"):
		finish_fury(E)
		take("背水狂胆")
		take("狂血寻路")
		shots=0
		for v in near(p,104.):push(v,v.position-p,61.)
		ink("ring",p,104.,19,"fire")

func tick()->void:
	if ready("狂血寻路") and live(chase) and p.distance_to(chase.position)<=94. and not u.dashing():
		take("狂血寻路")
		drift(p.move_toward(chase.position,22.))
	if live(focus) and p.distance_to(focus.position)<68. and use_mark(focus,"烫伤"):burn(focus.position,43.,1.3)
	if scare and scare.until>now and live(scare.pet):
		var v=first_other(scare.pos,null,scare.r)
		if v:
			v.apply_taunt(scare.pet,1.25)
			remove(scare)
	if not running:return
	if p.distance_to(track)>=27. and has("交标成径"):
		_flame(track,p)
		track=p
	if u._charge_dash<=0. and u._charge_t<=0.:_finish()
