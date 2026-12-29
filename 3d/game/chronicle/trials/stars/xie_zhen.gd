extends "verse.gd"
## 冰墙、火和余毒都保留战场本身的实例。折墙共用受击名单。
var ridge:=[]
var frozen:={}
var arrows:=0
var split:={}
var wall_count:=0

func segments(at:Vector2,eff:Dictionary)->Array:
	var info=b.ice_geometry(u,eff,u.ability_slots[W].rank,at)
	var ray=direction(p,at)
	var legs=[]
	for s in [-1.,1.]:
		var dir=(info.dir*s+ray*.48).normalized()
		var tip=info.center+info.dir*s*34.
		var half=info.half_len*.46
		legs.append({"center":tip+dir*half,"dir":dir,"half_len":half,"duration":info.duration})
	return legs

func before(slot:int,at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	var e=eff.duplicate()
	var ray=direction(p,at)
	if slot==Q and has("各顾一头"):
		e.rune_gap=deg_to_rad(5.)
		e.arc=88.
	if slot==W:
		wall_count=b._ice_walls.size()
		if has("二蛇开门"):e.split_ice=segments(at,eff)
	if slot==E and has("沿岸布毒"):
		e.rune_allow=ids(near(at,r).filter(func(v):return ray.dot(at-v.position)>=0. and at.distance_to(v.position)>=r*.48))
	if slot==R:
		split={}
		if has("双焰转弯"):
			var best=float(e.len)
			for z in ridge:
				if z.t<=0.:continue
				var a=z.center-z.dir*z.half
				var end=z.center+z.dir*z.half
				var meet=Geometry2D.segment_intersects_segment(p,p+ray*e.len,a,end)
				if meet!=null and p.distance_to(meet)<best:
					best=p.distance_to(meet)
					split={"point":meet,"angle":z.dir}
		if split:e.len=maxf(1.,p.distance_to(split.point))
		elif has("叉舌吐焰"):
			e.len*=.5
			split={"point":p+ray*e.len}
	return {"effect":e}

func _acid(v)->bool:
	if marked(v,"蛇毒"):return true
	for z in fields(E):
		if inside(v.position,z) and (not z.has("rune_arc") or (z.rune_arc.dot(v.position-z.pos)>=0. and z.pos.distance_to(v.position)>=z.r*.48)):return true
	return false

func _pool(at:Vector2,r:float,duration:float)->void:
	b._add_ground_dot(at,r,6.*duration,duration,u,1,null,1.,.0,skills[E])
	ink("mist",at,r,ceili(duration*30.),"poison")

func _flood(a:Vector2,ray:Vector2)->void:
	ink("mist",a+ray*88.,86.,26,"frost")
	for v in cone(a,ray,200.,48.):slow(v,.52,1.4)

func cast(slot:int,data:Dictionary)->void:
	var at:Vector2=data.target
	var ray=direction(p,at)
	if slot==Q:
		if targets(Q,data).any(_acid):gift()
		if has("融蛇出洞"):
			for z in ridge:
				if z.t>0. and absf(ray.angle_to(z.center-p))<=.79 and p.distance_to(z.center)<=data.effect.range:
					var pt=open_gap(z,z.center)
					_breach(pt,z.dir)
					ink("mist",pt+ray*19.,56.,23,"mist")
					for v in near(pt,74.):
						if ray.dot(v.position-pt)>0.:slow(v,.54,1.5)
					break
		if has("寒牙染毒"):zone("蛇牙",p+ray*86.,15.,90,"frost","stake")
		if has("寒气倒灌"):later(30,_flood.bind(p,ray))
	if slot==W:
		ridge=b._ice_walls.slice(wall_count)
		if not ridge:return
		arrows=2 if has("寒鳞挡矢") else 0
		if has("片冰自裂"):offer(W,"片冰自裂",ceili(ridge[0].life*30.),"裂冰")
		for z in ridge:
			if has("冻住蛇涎") and not frozen:
				for acid in fields(E):
					if distance(acid.pos,z.center-z.dir*z.half,z.center+z.dir*z.half)>acid.r:continue
					frozen={"at":z.center,"t":acid.t,"ice":z}
					acid.t=.0
					ink("stake",z.center,11.,ceili(z.life*30.),"poison")
					break
	if slot==E:
		var pools=fields(E)
		if not pools:return
		var pool=pools.back()
		if has("沿岸布毒"):
			pool.rune_arc=-ray
			ink("sweep",at,pool.r,120,"poison",at-ray*pool.r,90.)
		if has("毒沼陷足"):pool.drag=3
		if has("化冰成沼") and patches("破冰").is_empty():
			for wall_row in ridge:
				if wall_row.t>0. and inside(wall_row.center,pool) and not wall_row.get("seep",false):
					wall_row.seep=true
					_breach(wall_row.center,wall_row.dir)
					break
		for z in patches("破冰"):
			if has("化冰成沼") and inside(z.pos,pool):
				_pool(z.pos,21.,3.)
				var strip=fields(E).back()
				strip.strip_a=z.pos-z.dir*32.
				strip.strip_b=z.pos+z.dir*32.
				trail(strip.strip_a,strip.strip_b,"毒滩",90,21.,"poison")
				remove(z)
		if has("飞涎觅踪"):
			for v in side_pair(at,ray,143.):
				if not _acid(v):
					mark(v,"蛇毒",48,"poison")
					beam(at,v.position,10,"poison")
					venom(v,1.5,.43)
	if slot==R:
		if split:
			var fx=data.effect
			for s in [-1.,1.]:
				var dir=split.angle*s if split.has("angle") else ray.rotated(s*.46)
				var radius=fx.patch_r if split.has("angle") else fx.patch_r*.5
				for i in range(1,5):
					b._spawn_ground_fire_quiet(split.point+dir*42.5*i,radius,fx.dps*fx.dur,fx.dur,u,1,skills[R])
		if has("青火炼蛇"):
			for acid in fields(E):
				if fields(R).any(func(z):return z.pos.distance_to(acid.pos)<=z.r+acid.r):
					echo(acid.pos,57.,.42+acid.t*.11)
					acid.t=.0
		if has("焰中藏冰"):zone("寒雾",p,45.,95,"frost","mist")

func _breach(point:Vector2,dir:Vector2)->void:
	if has("化冰成沼"):zone("破冰",point,18.,110,"frost").dir=dir

func _crack(z:Dictionary,cell:Vector2i,seen:Dictionary)->void:
	if z.t<=0. or cell not in z.cells:return
	var at=open_gap(z,b.map.cell_to_world(cell))
	_breach(at,z.dir)
	ink("stone",at,15.,12,"frost")
	for v in near(at,53.):
		if not seen.has(v.entity_id):
			seen[v.entity_id]=true
			strike(v,.59)
	if not z.cells:z.t=.0

func recast(slot:int,_at:Vector2)->void:
	if slot!=W or not take("片冰自裂"):return
	var rows=[]
	var seen={}
	for z in ridge:
		for cell in z.cells:rows.append([p.distance_to(b.map.cell_to_world(cell)),z,cell])
	rows.sort_custom(func(a,c):return a[0]<c[0])
	for i in rows.size():later(i*2+1,_crack.bind(rows[i][1],rows[i][2],seen))

func tick()->void:
	if frozen and frozen.ice.t<=0.:
		_pool(frozen.at,48.,frozen.t)
		frozen={}
	if now%3!=0:return
	for pool in fields(E):
		for z in patches("蛇牙"):
			if inside(z.pos,pool):
				echo(z.pos,53.,.62)
				ink("mist",z.pos,53.,15,"poison")
				remove(z)
		if not pool.has("drag"):continue
		for v in near(pool.pos,pool.r+8.):
			if v.position.distance_to(pool.pos)<pool.r*.68 or (pool.has("rune_arc") and pool.rune_arc.dot(v.position-pool.pos)<0.):continue
			slow(v,.6,.42)
			if pool.drag>0 and infantry(v) and once("沼"+str(v.entity_id),120):
				pool.drag-=1
				pull(pool.pos,21.,v)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if arrows>0:
		for z in ridge:
			if z.t<=0.:continue
			for cell in z.cells:
				var at=b.map.cell_to_world(cell)
				if distance(at,shot.position,to)<18.:
					arrows-=1
					if arrows==0 and live(shot.shooter):shoot(at,shot.shooter,.55)
					return true
	for z in patches("寒雾"):
		if shot.target==u and inside(p,z) and inside(to,z):
			remove(z)
			return true
	return false
