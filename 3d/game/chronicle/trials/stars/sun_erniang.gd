extends "verse.gd"
## 寒衾余量只在自然到期时结算。破盾、揭盾、换盾不会复制飞刀。
var frost:={}
var centered
var absorbed:=false
var saved:=.0
var knife:=0
var folded:=false
var aim_ticks:=0
var shooter
var cold:=0
var blanket:=false
var inside_once:=false
var bolt:=false
const CROSS:=.26

func frost_scale(compact:bool)->float:
	return (1.27 if has("十字冰窗") else 1.)*(.79 if compact else 1.)

func start()->void:
	if has("冰芯藏焰"):watch_slot=R

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==W and has("碎镖拢客") and p.distance_to(at)<87.:
		for v in side_pair(at,direction(p,at),r+33.):pull(at,26.,v)
	if slot==R:
		var e=eff.duplicate(true)
		folded=take("冰芯藏焰")
		for i in e.radius_ranks.size():
			e.radius_ranks[i]*=frost_scale(folded)
		return {"effect":e}
	return {}

func _covered()->bool:
	return u._shield>0. and u._shield_ability==skills[E]

func _within(at:Vector2)->bool:
	if not frost or frost.pos.distance_to(at)>frost.r:return false
	if not frost.has("cross_width"):return true
	var offset=(frost.pos-at).abs()
	return minf(offset.x,offset.y)<=frost.cross_width

func cast(slot:int,data:Dictionary)->void:
	var group=targets(slot,data)
	var at:Vector2=data.target
	if slot==W:
		if absorbed and group.size()>=2:
			absorbed=false
			gift()
		group.sort_custom(func(x,y):return x.position.distance_to(p)>y.position.distance_to(p))
		for v in group:
			if use_mark(v,"薄霜"):
				var side=direction(p,v.position).orthogonal()
				pierce(v.position,v.position+side*82.,15.,.47,1,v,"frost")
		if group and take("叠被藏刀") and _covered():
			var x=group.front()
			echo(x.position+direction(p,x.position)*37.,42.,.54)
		if has("单席留客") and group.size()==1:later(15,_chip.bind(group.front()))
		if has("冰花三折") and group:
			var n=0
			for v in near(at,data.radius+111.):
				if v in group:continue
				shoot(at,v,.46)
				n+=1
				if n==3:break
		if has("冻壁飞屑") and wall(at,39.):
			for s in [-1.,1.]:
				var end=_trace(at,direction(p,at).orthogonal()*s,91.,.0,[],{}).pos
				beam(at,end,13,"frost")
				for v in line(at,end,15.):
					if v not in group and b.map._segment_open(at,v.position):
						strike(v,.47)
						break
	if slot==E:
		absorbed=false
		blanket=_covered()
		saved=u._shield/maxf(1.,u._shield_peak)
		if has("寒衾留客"):
			var z=zone("冰人",p,31.,45,"frost","mist")
			z.dummy=fake(p,1.5,1,90.)
		if has("叠被藏刀"):arm("叠被藏刀",180)
		if has("掀衾却客"):offer(E,"掀衾却客",179,"揭衾")
	if slot==R:
		frost=b._chrono_zones.back()
		frost.frost_hits={}
		frost.closed=false
		inside_once=false
		bolt=false
		centered=closest(frost.pos,frost.r*.45) if folded else null
		if has("十字冰窗"):
			frost.cross_width=frost.r*CROSS
			frost.art.set_meta(&"ice_cross",CROSS)
			for ray in [Vector2.UP,Vector2.RIGHT]:
				trail(at-ray*frost.r,at+ray*frost.r,"冰梁",ceili(frost.t*30.),10.,"frost")

func _chip(v)->void:
	if live(v):shoot(v.position+direction(p,v.position)*34.,v,.61)

func recast(slot:int,_at:Vector2)->void:
	if slot==E and take("掀衾却客") and _covered():
		blanket=false
		var distance_out=21.+35.*u._shield/maxf(1.,u._shield_peak)
		drop_shield(skills[E])
		for v in near(p,86.):push(v,v.position-p,distance_out)
		ink("ring",p,86.,17,"frost")

func guard(_v,_d:float,broken:bool,id:String)->void:
	if id!=skills[E]:return
	absorbed=true
	if broken:blanket=false

func hurt(v,_d:float,_id:String,basic:bool)->void:
	if basic and live(v) and v.is_ranged and has("冷刃还席") and once("回掷",150):
		shooter=v
		arm("冷刃还席",140)

func attack(v:SagaUnit,_d:float)->void:
	if has("薄霜记号") and not marked(v,"薄霜"):mark(v,"薄霜",134,"frost")
	if take("冷刃还席") and live(shooter):shoot(p,shooter,.55)
	if knife>0:
		knife-=1
		shoot(p,v,.44)
		if knife:show("封刀入酒",0,knife)
		else:icons.erase("封刀入酒")
	if has("冷热交攻"):
		cold=cold+1 if previous_enemy==v.entity_id else 1
		if cold>=4:
			cold=0
			shoot(v.position,closest(v.position,104.,v),.48)
	if has("寒锋铺霜"):
		var z=trail(v.position,v.position+direction(p,v.position)*63.,"霜径",60,11.,"frost")
		z.avoid=v

func block(shot:SagaProjectile,_to:Vector2)->bool:
	if bolt and shot.target==u and frost and frost.t>0. and _within(p):
		bolt=false
		return true
	return false

func tick()->void:
	if watch_slot==R:
		aim_ticks=aim_ticks+1 if aim_world.is_finite() else 0
		if aim_ticks>=15:arm("冰芯藏焰",31)
	if blanket:
		if _covered():saved=u._shield/maxf(1.,u._shield_peak)
		else:
			blanket=false
			if has("封刀入酒") and age(E)>=177 and saved>0.:
				knife=2 if saved>.5 else 1
				show("封刀入酒",0,knife)
	if not _covered():take("掀衾却客")
	for z in patches("霜径"):
		for v in line(z.pos,z.end,z.r):
			if v!=z.avoid and infantry(v):
				slow(v)
				remove(z)
				break
	for z in patches("冰人"):
		if not live(z.dummy):
			for v in near(z.pos,43.).filter(infantry):slow(v)
			remove(z)
	if not frost or frost.closed:return
	if has("冷帐遮身"):
		if not _within(p):bolt=false
		elif not inside_once:
			inside_once=true
			bolt=true
	if frost.t>0.:return
	frost.closed=true
	if live(centered):later(7,echo.bind(centered.position,46.,.65))
	if has("开窖收冰"):
		if knife>0:
			for v in near(frost.pos,frost.r):
				if not _within(v.position):continue
				for s in range(knife):
					var origin=frost.pos+Vector2.RIGHT*frost.r*(-1. if s==0 else 1.)
					shoot(origin,v,.44)
				knife=0
				icons.erase("封刀入酒")
				break
		for v in near(frost.pos,frost.r+31.):
			if not frost.frost_hits.has(v.entity_id):
				beam(v.position,frost.pos,15,"frost")
				strike(v,.53)
