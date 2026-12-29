extends "verse.gd"
## 双桩只共享本拍的目标排除表；命中、搬动停射、采药间隔各按桩编号维护。
var rows:=[]
var clouds:=[]
var garden:=[]
var needle:=0
var tapped:=[]
var wounded
var pulses:=0
var picked:=0

func paths(at:Vector2,eff:Dictionary)->Array:
	var list=[]
	var ray=direction(p,at)
	for angle in ([-.23,.23] if has("分畦送风") else [.0]):
		var dir=ray.rotated(angle)
		var length=eff.len*(.71 if angle>0. else 1.)
		var half=15. if angle!=0. else eff.width*.5
		var end=_trace(p,dir,length,.0,[],{}) if has("贴垄飞叶") else {"pos":p+dir*length,"wall":false}
		var v=null
		if has("穿心毒风"):
			for x in line(p,end.pos,half):
				if marked(x,"叶印"):
					v=x
					end.pos=p.lerp(end.pos,minf(1.,(x.position.distance_to(p)+40.)/maxf(1.,end.pos.distance_to(p))))
					break
		list.append({"to":end.pos,"wall":end.wall,"dir":dir,"half":half,"v":v})
	return list

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==W:
		rows=paths(at,eff)
		if has("分畦送风") or has("贴垄飞叶") or has("穿心毒风"):
			var e=eff.duplicate()
			e.rune_line=[]
			for row in rows:e.rune_line.append_array(ids(line(p,row.to,row.half)))
			return {"effect":e}
	if slot==R and has("菜畦收拢"):
		var n=0
		for v in near(p,r+33.):
			if infantry(v) and p.distance_to(v.position)>r:
				pull(p,34.,v)
				n+=1
				if n>=3:break
	return {}

func attack(v:SagaUnit,_amount:float)->void:
	arm("毒箭"+str(v.entity_id),98)
	if has("头茬下种") and once("种"+str(v.entity_id),121):mark(v,"种",90,"poison")
	if has("三针一叶"):
		needle=needle+1 if previous_enemy==v.entity_id else 1
		if needle==4:
			mark(v,"叶印",165,"jade")
			needle=0
	if chief(v):wounded=v
	if has("青叶挡矢") and v.entity_id not in tapped:
		tapped.append(v.entity_id)
		if tapped.size()==3:
			arm("青叶挡矢",170)
			tapped=[]

func block(shot:SagaProjectile,_to:Vector2)->bool:
	return shot.target==u and take("青叶挡矢")

func _wind(group:Array)->void:
	var seen=ids(group)
	for row in rows:
		beam(p,row.to,14,"poison")
		if live(row.v) and row.v in group and use_mark(row.v,"叶印"):
			venom(row.v,2.,.66)
			b._ground_dots.back().garden_venom=true
		if row.wall:
			for s in [-1.,1.]:
				var z=row.to+row.dir.orthogonal()*s*32.
				beam(row.to,z,12,"jade")
				for v in line(row.to,z,12.):
					if v.entity_id not in seen and b.map._segment_open(row.to,v.position):
						seen.append(v.entity_id)
						strike(v,.44)
		if has("桩叶作帆"):
			for post in wards("poison"):
				if distance(post.pos,p,row.to)>row.half+16. or post.get("gust",-1)==now:continue
				post.gust=now
				var n=0
				for v in near(post.pos,post.r):
					if v.entity_id in seen:continue
					shoot(post.pos,v,.47)
					seen.append(v.entity_id)
					n+=1
					if n>=2:break
	if has("顺风飘瘴"):
		var z=pick(fields(R),p)
		if z:
			z.pos=free_at(z.pos,z.pos+direction(p,at_slot(W))*32.)
			if is_instance_valid(z.vapour):z.vapour.position=g.scene.region.world(z.pos)

func cast(slot:int,data:Dictionary)->void:
	if slot==W:_wind(targets(slot,data))
	if slot==E:
		var root=wards("poison").back()
		var team=[root]
		if has("一畦两桩"):
			var side=direction(p,root.pos).orthogonal()
			var origin=root.pos
			root.pos=free_at(origin,origin-side*48.)
			team.append(plant(E,free_at(origin,origin+side*48.)))
		var pair={"time":now}
		for z in team:
			z.garden=true
			if team.size()==2:
				z.pair=pair
				z.r*=.62
				z.dmg*=.5
				if is_instance_valid(z.get("art")):z.art.rad=z.r
		if has("拔苗再种"):offer(E,"拔苗再种",ceili(root.t*30.)-2,"移桩")
	if slot==R:
		var pack=targets(slot,data)
		if has("断根取药") and pack:
			var main=near(p,data.radius).front() if near(p,data.radius) else null
			for z in b._ground_dots:
				if live(main) and z.caster==u and z.get("garden_venom",false) and z.t>0. and z.get("follow")==main:
					var power=z.per*ceilf(z.t/z.tick)
					z.t=.0
					main.take_damage(power,u,false,false,"rune")
					break
		var z=fields(R).back()
		var pool=[z]
		if has("桩心起雾"):
			var post=pick(wards("poison"),z.pos)
			if post:
				z.per*=.5
				var half=z.duplicate()
				half.pos=post.pos
				b._ground_dots.append(half)
				pool.append(half)
		for cloud in pool:
			cloud.vapour=ink("mist",cloud.pos,cloud.r,ceili(cloud.t*30.),"poison")
			clouds.append(cloud)

func event(key:String,data:Dictionary)->void:
	if key!="garden" or data.ward.caster!=u:return
	var v=data.victim
	var post=data.ward
	post.last=v.entity_id
	pulses+=1
	if has("穿心毒风") and marked(v,"毒箭") and not marked(v,"叶印") and not post.get("leaf",false):
		post.leaf=true
		mark(v,"叶印",90,"jade")
	if marked(v,"毒箭") and once("采药"+str(post.aura_id),240):
		picked+=1
		gift()
	if use_mark(v,"种"):
		ink("stake",v.position,14.,14,"poison")
		strike(v,.46)

func recast(slot:int,_at:Vector2)->void:
	if slot==E and take("拔苗再种"):
		var post=pick(wards("poison"),p)
		if post:
			post.pos=free_at(p,p-forward()*19.)
			post.pulse_t=1.

func fallen(v:SagaUnit)->void:
	if has("落叶生根") and marked(v,"毒箭") and not v.is_hero and not marked(v,"传毒"):
		var next=closest(v.position,113.,v)
		if next:
			arm("传毒"+str(next.entity_id),55)
			venom(next,1.6,.51)
			b._ground_dots.back().garden_venom=true

func tick()->void:
	for z in wards("poison"):
		if z.has("pair"):z.pair.time=now
		if has("园丁指路"):
			if live(u._target) and chief(u._target):wounded=u._target
			z.rune_prefer=wounded.entity_id if live(wounded) else -1
	for z in clouds.duplicate():
		if z.t<=0.:
			clouds.erase(z)
			if has("回风归垄"):pierce(z.pos,z.pos.move_toward(p,48.),21.,.53,6,null,"poison")
