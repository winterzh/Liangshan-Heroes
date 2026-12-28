extends "verse.gd"
## 第一接触仍交给原钩的往返弹道，免疫拖拽者只结算伤害。
var focus:SagaUnit
var aimed:=0
var chains:=[]
var captured:={}
var hooked:={}
var fog:={}
var doses:={}
var efforts:=.0
var join:=Vector2.ZERO
var caught:=false

func start()->void:
	if has("天目定睛"):watch_slot=Q

func before(slot:int,at:Vector2,_tgt,_r:float,eff:Dictionary)->Dictionary:
	if slot!=Q:return {}
	var e=eff.duplicate()
	if has("短链双扣") and p.distance_to(at)<79.:
		e.len*=.5
		e.double=true
		at=p+direction(p,at).rotated(-.25)*e.len
	elif aimed>=15 and live(focus) and focus.position.distance_to(at)<=39.:e.thread=true
	return {"at":at,"effect":e}

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		aimed=0
		chains.clear()
		captured={}
		hooked={}
		caught=false
		join=direction(p,data.target)
		if data.effect.get("double",false):
			join=join.rotated(.25)
			var other=data.effect.duplicate()
			b._spawn_hook(u,p+join.rotated(.25)*other.len,b._abilities[skills[Q]],other,b._bolts.back().sc,data.rank)
		for shot in b._bolts:
			if shot.caster==u and shot.mode=="hook_out":
				chains.append(shot)
				shot.skip={}
				shot.slid=false
	if slot==W:
		fog=b._orbit_zones.back()
		fog.full=fog.dmg
		doses={}
	if slot==R:
		var group=targets(R,data)
		var at:Vector2=data.target
		if has("擒后分筋") and ready("钩回") and group.any(func(v):return v.entity_id in hooked):
			pierce(at,at+join*86.,23.,.64)
		if has("分毒断脉"):
			var n=0
			for v in group:
				if not is_instance_valid(v) or n>=3:continue
				if use_mark(v,"瘴") or marked(v,"链毒"):
					n+=1
					take("链毒"+str(v.entity_id))
					for z in b._ground_dots:
						if z.get("chain_poison",false) and z.caster==u and z.follow==v:z.t=.0
			if n>0:echo(at,73.,n*.36)
		if has("长镰回剪") and not group.any(chief):
			beam(at,p,16,"jade")
			for v in line(at,p,21.):
				if v not in group and infantry(v):
					strike(v,.66)
					break
		if has("断链开路"):offer(R,"断链开路",55,"松链")

func hook_step(shot:Dictionary,dt:float)->SagaUnit:
	var a:Vector2=shot.pos
	var length=minf(shot.len-shot.traveled,shot.speed*dt)
	var pool=near(a,length+67.)
	if shot.eff.get("double",false):pool=pool.filter(infantry)
	var excluded=shot.get("skip",{})
	excluded.merge(captured)
	var row=_trace(a,shot.dir,length,shot.width*.5,pool,excluded)
	var end=row.pos
	if row.foe and shot.eff.get("thread",false) and infantry(row.foe):
		excluded[row.foe.entity_id]=true
		shot.eff.thread=false
		row=_trace(a,shot.dir,length,shot.width*.5,pool,excluded)
		end=row.pos
	shot.pos=end
	shot.traveled+=row.d
	if row.wall:
		if has("挂岩荡钩") and not shot.get("slid",false):
			shot.dir=shot.dir.orthogonal()
			if shot.dir.dot(at_slot(Q)-end)<0.:shot.dir=-shot.dir
			shot.len=shot.traveled+32.
			shot.slid=true
			ink("stake",end,11.,21,"steel")
		else:shot.traveled=shot.len
	if row.foe:
		captured[row.foe.entity_id]=row.foe.position
		if has("链上生瘴"):trail(end,p,"毒线",60,14.,"poison")
	return row.foe

func _poison(v)->void:
	if not live(v):return
	mark(v,"链毒",60,"poison")
	venom(v,2.,.63)
	b._ground_dots.back().chain_poison=true

func hit(slot:int,v:SagaUnit,_damage:float)->void:
	if slot!=Q or not v.entity_id in captured:return
	var from:Vector2=captured[v.entity_id]
	hooked[v.entity_id]=from
	arm("钩回",60)
	if origins[Q].distance_to(from)>=80. and (v.uninterruptible or from.distance_to(v.position)>1.):arm("得生",60)
	if has("拽索练臂"):
		efforts+=from.distance_to(v.position)
		if efforts>=48.:
			u.rune_reach=minf(24.,floorf(efforts/48.)*8.)
			show("拽索练臂",0,int(efforts/48.))
	if has("瘴瘢示踪") and use_mark(v,"瘴"):_poison(v)
	caught=true

func attack(v:SagaUnit,_amount:float)->void:
	if v.entity_id in hooked and take("得生"):gift()
	if u.rune_reach>0.:
		efforts=fmod(efforts,48.)
		u.rune_reach=.0
		icons.erase("拽索练臂")

func recast(slot:int,_at:Vector2)->void:
	if slot==R and take("断链开路"):
		for v in side_pair(p,join,83.):push(v,v.position-p,43.)

func hurt(v,_amount:float,_id:String,basic:bool)->void:
	if basic and live(v) and not v.is_ranged and has("厚甲护腹") and count("腹",3) and once("甲",150):arm("厚甲护腹",178)

func fallen(v:SagaUnit)->void:
	if has("毒囊留客") and p.distance_to(v.position)<91. and (marked(v,"瘴") or marked(v,"链毒") or (fog and fog.t>0. and p.distance_to(v.position)<fog.r)):
		var next=first_other(v.position,v,89.)
		if next:
			beam(v.position,next.position,14,"poison")
			venom(next)

func tick()->void:
	if watch_slot==Q and aim_world.is_finite():
		var target=leader_near(aim_world,37.)
		if focus!=target:aimed=0
		focus=target
		if focus:
			aimed+=1
			if aimed==15:
				arm("天目定睛",32)
				ink("mark",focus.position,15.,27,"blood",Vector2.INF,.0,focus)
	elif not ready("天目定睛"):aimed=0
	if chains:
		chains=chains.filter(func(shot):return shot in b._bolts)
		if not chains and not caught and has("空手横拦") and once("翻甲",180):arm("空手横拦",125)
	if fog and fog.t>0.:
		if has("烟朝钩起"):
			fog.shift=join*32. if chains and chains[0].mode=="hook_out" else Vector2.ZERO
			if is_instance_valid(fog.art):fog.art.set_meta(&"orbit_offset",fog.shift)
		var center=p+fog.get("shift",Vector2.ZERO)
		var people=near(center,fog.r)
		if has("贴面滚毒"):
			fog.focused=people.filter(func(v):return center.distance_to(v.position)<fog.r*.55).size()==1
			fog.dmg=fog.full*(1.43 if fog.focused else 1.)
		if has("瘴瘢示踪"):
			for v in people:
				var t=doses.get(v.entity_id,0)+1
				doses[v.entity_id]=t
				if t==30:mark(v,"瘴",90,"poison")
			for id in doses.keys():
				if id not in ids(people):doses.erase(id)
		if has("瘴门收口") and fog.t<1. and not fog.has("late"):
			fog.late=true
			people.reverse()
			for v in people.filter(infantry).slice(0,3):pull(p,31.,v)
	for z in patches("毒线"):
		for v in line(z.pos,z.end,z.r):
			if enters(z,v) and not marked(v,"链毒"):_poison(v)

func block(shot:SagaProjectile,to:Vector2)->bool:
	return shot.target==u and p.distance_to(to)<52. and (take("空手横拦") or take("厚甲护腹"))
