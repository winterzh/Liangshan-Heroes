extends "verse.gd"
## 冰门只操作自己的实格；开口同时撤掉冰柱，不推倒关卡本身的遮挡。
var walls:=[]
var start_count:=0
var gate:={}
var rolling:=false
var packed:=false
var gather:=0
var prints:=0
var roll:=[]
var carried:=false
var sides:={}
var trapped:=[]
var chill:=0

func start()->void:
	if has("堆雪起行"):watch_slot=W

func segments(at:Vector2,eff:Dictionary)->Array:
	var info=b.ice_geometry(u,eff,u.ability_slots[Q].rank,at)
	if has("斜墙引车") and not heading.is_zero_approx():
		var side=heading if heading.dot(info.dir)>=0. else -heading
		info.dir=info.dir.lerp(side,.34).normalized()
	if not has("双扇冰门"):return [info]
	var legs=[]
	for sign_ in [-1.,1.]:
		var half=(info.half_len-M)*.5
		var arm_dir=info.dir*sign_
		legs.append({"center":info.center+arm_dir*(half+M),"dir":arm_dir,"half_len":half,"duration":info.duration})
	return legs

func windup_shape(e:Dictionary)->Dictionary:
	if not ready("堆雪起行"):return e
	var changed=e.duplicate()
	changed.width*=1.48
	changed.dist-=M
	return changed

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	var e=eff.duplicate()
	if slot==Q:
		start_count=b._ice_walls.size()
		if has("斜墙引车") or has("双扇冰门"):
			e.split_ice=segments(at,eff)
			if e.split_ice.size()==2:gate=b.ice_geometry(u,eff,u.ability_slots[Q].rank,at)
	if slot==W:
		e=windup_shape(e)
		packed=take("堆雪起行")
	if slot==R:
		if has("猛虎撞山"):e.push_to_wall=true
		_breach(at,57.)
	return {"effect":e}

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(p,at)
	if slot==Q:
		var added=b._ice_walls.slice(start_count)
		walls.append_array(added)
		if gate:
			for z in added:
				for c in z.cells.duplicate():
					if b.map.cell_to_world(c).distance_to(gate.center)<18.:open_gap(z,b.map.cell_to_world(c))
			for v in near(gate.center,58.).filter(infantry).slice(0,2):pull(gate.center,19.,v)
		if has("冰门藏身"):
			var end=Vector2.INF
			for z in walls:
				if z.t<=0.:continue
				for sign_ in [-1.,1.]:
					var pt=z.center+z.dir*z.half*sign_
					if not end.is_finite() or p.distance_to(pt)<p.distance_to(end):end=pt
			if end.is_finite():snare_trace(end,ray.orthogonal(),31.,119,"冰檐","frost").left=2
	if slot==W:
		rolling=true
		roll=[]
		carried=false
		chill=1
		prints=0
		if has("追身滚退") and heading.dot(ray)<-.51:
			for v in near(p,74.):push(v,v.position-p,25.)
	if slot==R:
		var group=targets(R,data)
		if roll.size()>=2 and group.any(func(v):return v.entity_id in roll):
			roll=[]
			gift()
		if has("猛虎撞山"):
			var touched=[]
			for c in data.contacts:
				if c.at.distance_to(c.origin)<1. or not infantry(c.unit) or not _near_ice(c.at,38.):continue
				ink("ring",c.at,47.,15,"frost")
				for v in near(c.at,47.):
					if v in touched or v in group:slow(v,.59,.83)
					else:
						touched.append(v)
						strike(v,.45)
		if has("打虎收梢"):
			var end=at-ray*131.
			beam(at,end,12,"frost")
			for v in line(at,end,14.):
				if v not in group:strike(v,.51)
		if has("隔山借拳"):
			var far=at+ray*data.radius
			ink("mark",far,18.,14,"frost")
			for v in near(far,63.).filter(infantry):
				if v not in group:
					pull(p,34.,v)
					break
		if has("一拳醒虎") and group.size()==1:
			var v=group.front()
			pierce(v.position,v.position+ray*95.,19.,.64,5,v,"frost")

func _near_ice(at:Vector2,r:float)->bool:
	for z in walls:
		if z.t>0. and distance(at,z.center-z.dir*z.half,z.center+z.dir*z.half)<r:return true
	return false

func _breach(at:Vector2,r:float)->void:
	if not has("一拳开冰"):return
	for z in walls:
		if z.t<=0. or z.caster!=u or z.center.distance_to(at)>r+z.half*.48:continue
		var opened=false
		for cell in z.cells.duplicate():
			var pos=b.map.cell_to_world(cell)
			if absf((pos-z.center).dot(z.dir))<26. and pos.distance_to(at)<=r:
				open_gap(z,pos)
				opened=true
		if opened:
			slash_rays(z.center,direction(p,z.center),.51,94.,14.,.43,null,"frost")
			if not z.cells:z.t=.0

func block(shot:SagaProjectile,to:Vector2)->bool:
	return sweep_shot(shot,to,"冰檐")

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot==W:roll.append(v.entity_id)

func _pair(actor:SagaUnit,v:SagaUnit)->void:
	if not has("前后呼应"):return
	var prev=sides.get(v.entity_id,{})
	var ray=direction(v.position,actor.position)
	if prev and now-prev.t<=112 and (prev.who!=actor.entity_id or prev.ray.dot(ray)<-.38):
		sides.erase(v.entity_id)
		strike(v,.49)
		ink("ring",v.position,21.,11,"frost")
	else:sides[v.entity_id]={"t":now,"who":actor.entity_id,"ray":ray}

func ally_hit(actor:SagaUnit,v:SagaUnit,_id:String,basic:bool)->void:
	if basic and actor.is_hero:_pair(actor,v)

func attack(v:SagaUnit,_d:float)->void:
	_pair(u,v)
	if take("冻拳三合"):echo(landed_at,M,.6)
	if has("冻拳三合") and count("冻拳",3):arm("冻拳三合",148)
	if has("冷拳踏印") or has("同袍推雪"):zone("冰印",landed_at,17.,60,"frost")
	if has("霜拳记号") and infantry(v):
		mark(v,"霜拳",60,"frost")
		if v not in trapped:trapped.append(v)

func tick()->void:
	if watch_slot==W:
		gather=gather+1 if aim_world.is_finite() else 0
		if gather>=15:arm("堆雪起行",37)
	walls=walls.filter(func(z):return z.t>0.)
	for v in trapped.duplicate():
		if not live(v) or not marked(v,"霜拳"):
			trapped.erase(v)
			continue
		for z in walls:
			if z.get("tripped",false):continue
			if minf(v.position.distance_to(z.center+z.dir*z.half),v.position.distance_to(z.center-z.dir*z.half))<27.:
				trip(v,.7)
				z.tripped=true
				use_mark(v,"霜拳")
				trapped.erase(v)
				break
	if not rolling:return
	if u._charge_t>0.:return
	if u._charge_dash>0.:
		if u.encounter!=null and _near_ice(p,43.):chill=2
		_breach(p+u._charge_dir*14.,34.)
		for z in patches("冰印"):
			if p.distance_to(z.pos)>32.:continue
			carried=true
			if has("冷拳踏印") and prints<2:
				prints+=1
				u._charge_dash+=M/u.CHARGE_SPEED
			remove(z)
		if has("同袍推雪") and allies(p,43.,u):carried=true
		return
	rolling=false
	var ray=u._charge_dir
	if has("雪球采冰"):
		for i in chill:
			pierce(p,p+ray.orthogonal()*(92. if i else -92.),12.,.5,1,null,"frost")
	if carried and has("同袍推雪"):arc(p,ray,64.,.58,68.)
