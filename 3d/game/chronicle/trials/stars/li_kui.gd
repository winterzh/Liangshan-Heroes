extends "verse.gd"
## 向原生双斧提供两个独立的半径、中心与格箭空档。蛮力只在正常判定成功时发出通知。
var wheel:={}
var reach:=.0
var spare:={}
var gain:=.0
var rolling:=.0
var curve:=Vector2.ZERO
var pinned:SagaUnit
var rush:=false
var porter:={}
var furious:=false
var named:SagaUnit
var hurt_by:SagaUnit
var overflow:=.0

func cast(slot:int,data:Dictionary)->void:
	if slot==Q:
		var rows=fields(Q,b._orbit_zones)
		if rows:
			wheel=rows.back()
			reach=wheel.r
			gain=.0
			pinned=null
			if has("大小两轮") or has("黑铁开路") or has("飞刃格矢") or has("浴血磨刃") or has("斧随身后"):
				wheel.blades={"anchor":[Vector2.INF,Vector2.INF],"inner":reach*.53,"mute":[false,false],"spent":[false,false]}
				wheel.art.set_meta("blades",wheel.blades)
				if has("浴血磨刃") and u.hp<u.max_hp*.5:
					wheel.r=wheel.blades.inner
					wheel.blades.mute[1]=true
					for k in 3:later(1+k*15,_grind.bind(wheel))
	if slot==W:
		rush=true
		porter={}
		if has("斧随身后"):
			var a:Vector2=data.origin
			spare=zone("遗斧",a,54.,24,"steel","ring")
			if active_wheel() and wheel.has("blades"):wheel.blades.anchor[0]=a
			later(18,_fetch.bind(a))
	if slot==R:
		furious=true
		overflow=.0
		named=null
		if has("血手落名"):arm("血手落名",150)
		if has("护在身前"):arm("护在身前",60)

func _grind(z:Dictionary)->void:
	if z.t<=0.:return
	ink("sweep",p,z.r,9,"blood",p+forward()*z.r,165.)
	for v in near(p,z.r):strike(v,.37)

func active_wheel()->bool:return wheel and wheel.t>0.

func _fetch(a:Vector2)->void:
	if active_wheel() and wheel.has("blades"):wheel.blades.anchor[0]=Vector2.INF
	if p.distance_to(a)>3.:pierce(a,p,22.,.47,4)
	if spare:remove(spare)

func move(a:Vector2,d:float)->void:
	if d<.05 or d>21.:return
	if has("走马双投") and not rush:
		var dir=direction(a,p)
		if not curve.is_zero_approx() and absf(dir.angle_to(curve))>.05:rolling+=d
		elif rolling>0.:rolling+=d*.5
		curve=dir
		if rolling>=5.*M:
			rolling=.0
			arm("走马双投",240)
	if active_wheel() and has("大小两轮") and not wheel.blades.mute[1]:
		gain=minf(32.,gain+d*.29)
		wheel.r=reach+gain

func hit(slot:int,v:SagaUnit,_d:float)->void:
	if slot==Q and has("黑铁开路") and not live(pinned) and chief(v) and active_wheel():
		pinned=v
		wheel.blades.anchor[0]=v.position
		zone("压斧",v.position,38.,60,"blood","mark")
		arm("黑铁开路",60)
	if slot!=W or not infantry(v):return
	if has("破旗贯阵") and hits[W].filter(infantry).size()==2:offer(W,"破旗贯阵",22,"收步")
	if has("双肩刮阵"):
		var side=1 if u._charge_dir.cross(v.position-p)>=0. else -1
		if not porter.has(side):porter[side]=v

func attack(v:SagaUnit,_d:float)->void:
	if take("血手落名"):
		named=v
		mark(v,"血手",maxi(1,150-age(R)),"blood")

func hurt(v,_d:float,_id:String,_basic:bool)->void:
	if has("铁牛记仇") and live(v):
		hurt_by=v
		arm("铁牛记仇",120)
		if not marked(v,"斧记"):mark(v,"斧记",120,"blood")

func drain(_foe:SagaUnit,_amount:float,excess:float)->void:
	if not furious or not has("满饮成盾") or excess<=0.:return
	overflow=minf(u.max_hp*.125,maxf(.0,u._shield if u._shield_ability==skills[R] else .0)+excess)
	u.apply_shield(overflow,3.,skills[R])

func event(key:String,data:Dictionary)->void:
	if key!="axes":return
	var axes=data.axes
	if live(hurt_by) and take("铁牛记仇") and hurt_by.position.distance_to(p)<170.:
		use_mark(hurt_by,"斧记")
		var idx=axes.hits.find_custom(func(z):return z.target==hurt_by)
		if idx>=0:axes.hits.push_front(axes.hits.pop_at(idx))
		else:axes.hits.push_front({"target":hurt_by,"dmg":u.secondary_basic_damage_against(hurt_by)})
	if axes.hits.size()==1 and has("独砍旗杆"):
		axes.hits[0].dmg*=1.32
		beam(p,axes.hits[0].target.position,13,"blood")
	if take("走马双投"):
		var outer=near(p,162.)
		if outer:shoot(p,outer.back(),.43)
	if has("斧背逐客"):
		var edges={}
		var ray=forward()
		for row in axes.hits:
			var v:SagaUnit=row.target
			var gap=ray.cross(v.position-p)
			if not infantry(v) or absf(gap)<27.:continue
			var side=signf(gap)
			if not edges.has(side) or absf(edges[side].dist)<absf(gap):edges[side]={"dist":gap,"id":v.entity_id}
		axes.blade_contact.connect(_push_side.bind(edges,ray))

func _push_side(v:SagaUnit,_i:int,edges:Dictionary,ray:Vector2)->void:
	for side in edges:
		if v.entity_id==edges[side].id:push(v,-ray.orthogonal()*side,38.)

func block(shot:SagaProjectile,to:Vector2)->bool:
	if ready("护在身前") and p.distance_to(to)<48.:
		if shot.target==u and allies(p).size()==1:return take("护在身前")
		if shot.target!=u and forward().dot(shot.target.position-p)<.0 and absf(forward().cross(shot.target.position-p))<34.:return take("护在身前")
	if active_wheel() and has("飞刃格矢"):
		for side in [1,0]:
			var blades:Dictionary=wheel.blades
			if blades.spent[side] or blades.mute[side]:continue
			var r=wheel.r if side else blades.inner
			if p.distance_to(to)>r+9.:continue
			blades.spent[side]=true
			blades.mute[side]=true
			later(11,_resume.bind(blades,side))
			return true
	return false

func _resume(blades:Dictionary,i:int)->void:blades.mute[i]=false

func recast(slot:int,_at:Vector2)->void:
	if slot!=W:return
	if rush and take("破旗贯阵"):
		u._charge_dash=.0
		pierce(p,p+u._charge_dir*132.,19.,.65,2)
		_land()
	elif active_wheel() and take("血路回头"):
		wheel.t=.0
		if is_instance_valid(wheel.art):wheel.art.t=.0
		drift(p-u._charge_dir*32.)

func _land()->void:
	rush=false
	take("破旗贯阵")
	for v in porter.values():daze(v,.43)
	porter.clear()
	if active_wheel() and has("血路回头"):offer(W,"血路回头",ceili(wheel.t*30.),"撤步")

func _scissors(at:Vector2,dir:Vector2)->void:
	for angle in [-.8,.8]:
		var side=dir.rotated(angle)*77.
		pierce(at-side,at+side,17.,.48,5,null,"blood")

func tick()->void:
	if active_wheel() and wheel.has("blades"):
		if is_instance_valid(wheel.art):wheel.art.rad=wheel.r
		if not ready("黑铁开路") and not patches("遗斧"):wheel.blades.anchor[0]=Vector2.INF
	for z in patches("压斧"):
		for v in near(z.pos,z.r):
			if enters(z,v):slow(v,.53,1.2)
	for z in patches("遗斧"):
		for v in near(z.pos,z.r):
			if enters(z,v):strike(v,.48)
	if rush:
		for side in porter:
			var v=porter[side]
			if not infantry(v):continue
			var aim=p-u._charge_dir.orthogonal()*side*28.
			push(v,aim-v.position,minf(21.,v.position.distance_to(aim)))
		if not u.dashing() and u._charge_t<=0.:_land()
	if furious and age(R)>=150:
		furious=false
		if live(named) and p.distance_to(named.position)<=6.*M:shoot(p,named,.79)
		if has("立地旋风"):
			for side in [1.,-1.]:
				var ray=forward().rotated(.78*side)*77.
				trail(p-ray,p+ray,"交剪",60,15.,"blood")
			later(60,_scissors.bind(p,forward()))
