extends "verse.gd"
## 变招读写的是战场中的真实旗与火。立旗落点是可行走格心，箭从对应旗杆离弦。
var arrows:=0
var cords:=[]
var saved:={}
var overflowing:=false
var ordered:=-1
var together:=-1
var blows:=0

func banners()->Array:
	return wards("banner")

func pole(flag:Dictionary)->Vector2:
	return flag.pos+(Vector2(-10,10) if flag.banner_kind=="loyalty" else Vector2(10,-10))

func before(slot:int,_at:Vector2,_tgt,r:float,eff:Dictionary)->Dictionary:
	if slot==Q and has("军粮济火"):
		overflowing=false
		var amount:float=eff.heal*(.6+.4*u.ability_slots[Q].rank)
		for friend in allies(p,r):
			if friend.hp+amount>friend.max_hp:overflowing=true
	return {}

func attack(foe:SagaUnit,_damage:float)->void:
	if has("旗鼓三通") and arrows<3:
		for flag in banners():
			if not inside(p,flag):continue
			arrows+=1
			show("旗鼓三通",0,arrows)
			break
	_signal(u,foe,true)

func hit(_slot:int,foe:SagaUnit,_damage:float)->void:
	_signal(u,foe,false)

func ally_hit(actor:SagaUnit,foe:SagaUnit,_source:String,basic:bool)->void:
	_signal(actor,foe,basic)

func _signal(actor:SagaUnit,foe:SagaUnit,basic:bool)->void:
	if foe.entity_id==ordered and take("义字当头"):
		ordered=-1
		var rear:=foe.position+direction(actor.position,foe.position)*94.
		var behind:=closest(rear,94.,foe)
		if behind:shoot(foe.position,behind,.9)
		else:beam(foe.position,rear)
	if actor.entity_id==together and basic and ready("好汉齐心"):
		blows+=1
		if blows>=(2 if actor==u else 1):
			take("好汉齐心")
			shoot(actor.position,foe if live(foe) else closest(foe.position,120.),.85)

func cast(slot:int,data:Dictionary)->void:
	match slot:
		Q:_rally(data.radius)
		W:
			if not b._wards.is_empty():_raise(b._wards.back())
		E:
			var fires:=fields(E)
			if fires:_blaze(fires.back())
		R:_lead()

func _raise(flag:Dictionary)->void:
	if flag.mode!="banner" or flag.caster!=u:return
	var older:=banners()
	older.erase(flag)
	var old:=pick(older,flag.pos,17.)
	if has("拔寨再起") and old:
		saved[old.banner_kind]=true
		old.t=0.
		flag.t=0.
		ink("ring",old.pos,34.,14,"gold")
		return
	if saved.erase(flag.banner_kind):
		for ally in allies(flag.pos,flag.r):shield(.07,2.2,ally)
		ink("ring",flag.pos,flag.r,22)
	if has("旗鼓三通") and arrows==3:
		arrows=0
		icons.erase("旗鼓三通")
		var target:=closest(flag.pos,flag.r)
		if target:shoot(pole(flag),target,1.,true)
	if has("两营相照"):
		for post in older:
			var length:float=post.pos.distance_to(flag.pos)
			if length<3.*M or length>8.*M:continue
			var cord:=zone("绳",pole(post),5.,ceili(30.*minf(post.t,flag.t)),"gold","rope",pole(flag))
			cord.a=post
			cord.z=flag
			cords.append(cord)
	if has("循烟立寨"):
		for field in fields(E):
			if absf(field.pos.distance_to(flag.pos)-field.r)<=M*1.6:
				later(30,_blow.bind(field,flag))

func _move_fire(field:Dictionary,to:Vector2)->void:
	var old:Vector2=field.pos
	var shift:=to-old
	if field.has("strip_a"):
		field.strip_a+=shift
		field.strip_b+=shift
	for art in field.get("flames",[]):
		if is_instance_valid(art):
			art.set_meta(&"moving_flame",true)
			art.position+=shift
	field.pos=to
	beam(old,to,13,"fire")

func _blow(field:Dictionary,flag:Dictionary)->void:
	if field.t<=0. or flag.t<=0.:return
	_move_fire(field,field.pos+direction(field.pos,flag.pos)*2.*M)

func _blaze(field:Dictionary)->void:
	field.flames=[]
	if field.get("art")!=null:field.flames.append(field.art)
	if has("夹道烽烟"):
		var posts:=banners()
		for i in posts.size():
			for j in range(i+1,posts.size()):
				var a:Vector2=posts[i].pos
				var z:Vector2=posts[j].pos
				if a.distance_to(z)<M*1.5 or distance(field.pos,a,z)>M*1.65:continue
				var mid:Vector2=Geometry2D.get_closest_point_to_segment(field.pos,a,z)
				var length:=minf(a.distance_to(z),M*8.)
				var ray:=direction(a,z)
				field.strip_a=a+ray*clampf(a.distance_to(mid)-.5*length,.0,a.distance_to(z)-length)
				field.strip_b=field.strip_a+ray*length
				field.pos=field.strip_a.lerp(field.strip_b,.5)
				field.r=26.
				for art in field.flames:
					if is_instance_valid(art):art.queue_free()
				field.flames=[]
				var n:=ceili(length/32.)
				for k in n+1:
					field.flames.append(b._add_ground_fire_visual(field.strip_a.lerp(field.strip_b,float(k)/n),field.r,field.t))
					if is_instance_valid(field.flames.back()):field.flames.back().set_meta(&"ring_opacity",.23)
				break
			if field.has("strip_a"):break
	if has("火烧旗脚"):
		for flag in banners():
			if not inside(flag.pos,field):continue
			var amount:=3 if flag.erase("powder") else 1
			for v in near(flag.pos,157.).slice(0,amount):shoot(pole(flag),v,.65,true)
			break
	if has("点烽催阵"):
		for v in near(field.pos,field.r+64.):
			if not chief(v) or not inside(v.position,field) or not near(v.position,64.,v).is_empty():continue
			field.t*=.5
			for flame in field.flames:
				if is_instance_valid(flame):flame.t=field.t
			b._add_ground_dot(v.position,12.,field.per*field.t/field.tick,field.t,u,1,v,1.,0.,"rune")
			b._ground_dots.back().single_target=true
			mark(v,"燃",ceili(field.t*30.),"fire")
			break

func _rally(radius:float)->void:
	var flags:=banners()
	var post:=pick(flags,p)
	if has("军粮济火") and overflowing and post:
		post.powder=true
		ink("orb",post.pos,12.,ceili(post.t*30.),"fire")
	if has("军令如山"):
		var struck:={}
		for flag in flags:
			if flag.pos.distance_to(p)>radius:continue
			var ray:=forward()
			for cord in cords:
				if cord.until>now and flag in [cord.a,cord.z]:
					ray=direction(cord.a.pos,cord.z.pos)
					break
			for signum in [-1.,1.]:
				var end:Vector2=flag.pos+ray*signum*76.
				beam(flag.pos,end,11,"gold")
				for enemy in line(flag.pos,end,21.):
					if struck.size()>=6:break
					if struck.has(enemy.entity_id):continue
					struck[enemy.entity_id]=true
					strike(enemy,.74)
					push(enemy,end-flag.pos,16.)
	if has("举火为号"):
		for fire in fields(E):
			if p.distance_to(fire.pos)>radius+fire.r:continue
			for v in near(fire.pos,240.):
				if v.is_ranged:
					shoot(fire.pos+direction(fire.pos,v.position)*fire.r,v,.85)
					break
	if has("义字当头"):
		for v in near(p,960.):
			if chief(v):
				ordered=v.entity_id
				arm("义字当头",90)
				mark(v,"义",90)
				break

func _lead()->void:
	var flags:=banners()
	flags.sort_custom(func(a,c):return p.distance_squared_to(a.pos)>p.distance_squared_to(c.pos))
	if has("忠义并举"):
		for flag in flags.slice(0,2):flag.guard=true
	if has("义师开道"):
		var field:=pick(fields(E),p)
		if field:
			burn(field.pos,field.r,1.)
			_move_fire(field,free_at(p,p+forward()*84.))
	if has("舍旗救阵") and flags:
		var ally:=weak(p)
		var flag:Dictionary=flags.front()
		if ally:
			var old:Vector2=flag.pos
			flag.pos=ally.position
			beam(old,flag.pos)
			later(90,_restore.bind(flag,old))
	if has("好汉齐心"):
		var group:=allies(p,1400.,u)
		together=group.front().entity_id if group else u.entity_id
		blows=0
		arm("好汉齐心",300,1 if group else 2)

func _restore(flag:Dictionary,old:Vector2)->void:
	if flag.t>0.:flag.pos=old

func block(shot:SagaProjectile,to:Vector2)->bool:
	if not has("忠义并举") or to.distance_to(shot.target.position)>22.:return false
	for flag in banners():
		if flag.get("guard",false) and inside(shot.target.position,flag):
			flag.guard=false
			beam(pole(flag),to,8)
			return true
	return false

func move(_from:Vector2,_d:float)->void:
	if not has("借风移火"):return
	for field in fields(E):
		if field.get("trailed",false):continue
		if inside(p,field):
			if not field.has("entry"):field.entry=p
		elif field.has("entry"):
			var entry:Vector2=field.entry
			field.erase("entry")
			if (entry-field.pos).dot(p-field.pos)>=0.:continue
			field.trailed=true
			var ray:=direction(entry,p)
			for i in 3:burn(p+ray*((i+.5)*M),21.,minf(2.,field.t))

func tick()->void:
	for i in range(cords.size()-1,-1,-1):
		var cord:Dictionary=cords[i]
		if cord.until<=now or cord.a.t<=0. or cord.z.t<=0. or pole(cord.a)!=cord.pos or pole(cord.z)!=cord.end:
			remove(cord)
			cords.remove_at(i)
			continue
		for enemy in line(cord.pos,cord.end,5.):
			if infantry(enemy) and enters(cord,enemy):enemy.apply_disarm(1.)
