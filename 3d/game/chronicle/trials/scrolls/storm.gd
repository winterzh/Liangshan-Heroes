extends "chapter.gd"
## 花荣用射线与落点选敌，秦明借移动和换靶引雷。编号接在原有四枚之后。
const CARDS:={
	"hua_rong":[
		["hua_blink","回身伏雨","凌空闪后半秒，\n在离开的地方落一阵箭雨。","诱敌追击"],
		["hua_rain","封弓钉足","箭雨后三秒，首次普攻雨中敌，\n至多五名小兵受制一秒半。\n远程缴械，近战定身。","分兵压制"],
		["hua_pin","断弦续雁","定身神箭的目标提前倒下，\n余下连珠箭改射附近敌人。\n主动撤销锁定则作罢。","转火收割"],
		["hua_blade","一线穿云","百步穿杨额外贯穿至多四敌。\n穿透至少三人，\n百步穿杨冷却缩短八秒。","穿阵狙击"]
	],
	"qin_ming":[
		["qin_ming_q","踏雷归阵","连枝末跳留下雷印。\n三秒内靠近，得护盾、\n重置闪避并再引三段雷。","走位接雷"],
		["qin_ming_w","引雷成堑","落雷后三秒内闪避，\n雷线从落脚处连向雷钉。\n最远二十八米，至多劈中六人。","牵线截阵"],
		["qin_ming_e","两极相引","普攻击中，存活敌人带电三秒。\n改射另一人，电弧贯通两人\n和中间至多三名敌人。","换靶放电"],
		["qin_ming_r","霹雳披挂","雷霆之怒后六秒减伤两成。\n近敌伤及气血，引连雷还击。\n至多三次，每次至多三敌。","迎击反雷"]
	]
}

const TIMERS:={
	"hua_rong":[[5,"hua_rain_until",90]],
	"qin_ming":[[4,"storm_seal_until",90],[5,"storm_gate_until",90],
		[6,"storm_pole_until",90],[7,"storm_mail_until",180,"storm_mail_left"]]
}

const MAIL_GUARD:=-729007
const SEAL_RADIUS:=64.
const ARC_LIMIT:=448.
const RETURN_REACH:=264.
const RELAY_RADIUS:=154.

static func _foe(g,v)->bool:
	return g._living(v) and v.faction==1 and not v.garrisoned and v.story_outcome.is_empty() \
		and not v.is_resource and not v.is_building and v._invis_t<=0. and not v.hidden_in_reeds

static func _clear(g,a:Vector2,z:Vector2)->bool:
	return g.b.map.body_open(a,z,"land",0.)

func cast(g,_run,h:Dictionary,data:Dictionary)->void:
	var u:SagaUnit=h.unit
	var s:Dictionary=h.state
	var at:Vector2=data.target
	match data.id:
		"hua_blink":
			if g._has(h,4):
				# 本体已落地。留在原点的伏雨不再发出一次主动施法事件。
				g._after(15,h,_ambush.bind(weakref(g),u,data.origin))
		"hua_rain":
			if g._has(h,5):s.hua_rain_until=g.time+90
		"hua_pin":
			if not g._has(h,6):return
			var target=data.target_unit
			if not is_instance_valid(target):return
			if target.hp<=0.:
				_relay(g,h,at,int(data.effect.get("lock_shots",5)))
			elif u.has_hua_locked_attack(target) and not target.died.is_connected(_pin_fall):
				target.died.connect(_pin_fall.bind(weakref(g),weakref(u)),CONNECT_ONE_SHOT)
		"hua_blade":
			if g._has(h,7):
				# 单体处决由原技能负责，只补沿箭道的普通伤害。沿用穿杨箭本身的飞行演出。
				if _line(g,u,data.origin,at,18.,4,u.atk*1.48,data.target_unit)>=3:
					# 本体出招回调结束后才进入冷却。
					g._after(1,h,_draw_again.bind(weakref(g),u))
		"qin_ming_q":
			if g._has(h,4) and not data.contacts.is_empty():
				_clear_seal(g,h)
				var last:Vector2=data.contacts.back().at
				s.storm_seal_at=last
				s.storm_seal_until=g.time+90
				if g.scene:
					g._place(h,last,SEAL_RADIUS,90,true)
					g.markers.back().storm_seal=true
		"qin_ming_w":
			if g._has(h,5):
				s.storm_gate_at=at
				s.storm_gate_until=g.time+90
				g._present("thunderpin","plant",u,at,34.,3.)
		"qin_ming_r":
			if g._has(h,7):
				s.storm_mail_until=g.time+180
				s.storm_mail_left=3
				s.storm_mail_ready=g.time
				u.apply_damage_reduction(.20,6.,MAIL_GUARD)

func _draw_again(owner:WeakRef,u:SagaUnit)->void:
	var g=owner.get_ref()
	if g:g._reduce(u,3,8.)

func _ambush(owner:WeakRef,u:SagaUnit,origin:Vector2)->void:
	var g=owner.get_ref()
	if not g or not g._living(u):return
	g._repeat(u,1,origin)
	var h:Dictionary=u.encounter._by_id.get(u.entity_id,{})
	if h and g._has(h,5):h.state.hua_rain_until=g.time+90

func hit(g,run,h:Dictionary,foe:SagaUnit,damage:float,_id:String,basic:bool)->void:
	if not basic or damage<=0.:return
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	if h.key=="hua_rong":
		# 前卷的追雨和原地的伏雨均有真实地面伤害实例。只消费一次压制。
		if s.get("hua_rain_until",0)>g.time:
			for field in g.b._ground_dots:
				if field.caster!=u or field.get("ability_id","")!="hua_rain" or field.t<=0.:continue
				if foe.position.distance_squared_to(field.pos)>field.r*field.r:continue
				s.hua_rain_until=0
				_bind_rain(g,run,field.pos,field.r,foe.position)
				break
		return
	if not g._has(h,6):return
	var old:Dictionary=run._by_id.get(s.get("storm_pole_id",-1),{})
	var prior=old.get("unit")
	if s.get("storm_pole_until",0)>g.time and _foe(g,prior) and prior!=foe:
		# 等本次普通命中完整结算再放电，避免重入同一目标的死伤回调。
		g._after(1,h,_bridge.bind(weakref(g),u,prior,foe,prior.position,foe.position))
	s.storm_pole_id=foe.entity_id
	s.storm_pole_until=g.time+90 if foe.hp>0. else 0

func _bind_rain(g,run,center:Vector2,radius:float,hit_at:Vector2)->void:
	var left:=5
	for v in g._near(hit_at,radius*2.):
		if not _foe(g,v) or v.is_hero or v.uninterruptible or v.has_meta(&"trial_giant"):continue
		var row:Dictionary=run._by_id.get(v.entity_id,{})
		if row.get("boss",false) or row.get("officer",false):continue
		if v.position.distance_squared_to(center)>radius*radius or not _clear(g,hit_at,v.position):continue
		if v.is_ranged:v.apply_disarm(1.5)
		else:v.apply_root(1.5)
		g.b.spawn_impact(v.position,false,v)
		left-=1
		if left==0:break

func _bridge(owner:WeakRef,u:SagaUnit,first,last,a:Vector2,z:Vector2)->void:
	# 取当次命中位置。第二人被这一箭射倒时，电弧仍能击中其余敌人。
	var g=owner.get_ref()
	if not g or a.distance_squared_to(z)>ARC_LIMIT*ARC_LIMIT or not _clear(g,a,z):return
	var power:=u.atk*.84
	_zap(g,u,a,z)
	_line(g,u,a,z,14.,3,power,first,last)
	_strike(g,u,first,power)
	_strike(g,u,last,power)

func evade(g,_run,h:Dictionary,p:Vector2)->void:
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	if s.get("storm_gate_until",0)<=g.time or u.position.distance_squared_to(p)<1.:return
	s.storm_gate_until=0
	var pin:Vector2=s.storm_gate_at
	g._present("thunderpin","burst",u,pin,34.)
	var end:Vector2=u.map.limit_displacement(u.position,u.position.move_toward(pin,ARC_LIMIT),"land")
	if end.distance_squared_to(u.position)<1.:return
	_zap(g,u,end,u.position)
	_line(g,u,end,u.position,22.,6,u.atk*1.5)

func wounded(g,_run,h:Dictionary,attacker)->void:
	var s:Dictionary=h.state
	if s.get("storm_mail_until",0)<=g.time or s.storm_mail_left<=0 or s.storm_mail_ready>g.time:return
	var u:SagaUnit=h.unit
	if not _foe(g,attacker) or not _reachable(g,u,attacker):return
	s.storm_mail_left-=1
	if s.storm_mail_left==0:s.storm_mail_until=0
	s.storm_mail_ready=g.time+12
	g._after(1,h,_retort.bind(weakref(g),u,attacker))

func _reachable(g,u:SagaUnit,v:SagaUnit)->bool:
	return u.position.distance_squared_to(v.position)<=RETURN_REACH*RETURN_REACH and _clear(g,u.position,v.position)

func _retort(owner:WeakRef,u:SagaUnit,attacker)->void:
	var g=owner.get_ref()
	if g and _foe(g,attacker) and _reachable(g,u,attacker):
		_leap(g,u,u.position,attacker)

func tick(g,run,h:Dictionary)->void:
	var s:Dictionary=h.state
	var u:SagaUnit=h.unit
	if h.key=="hua_rong":return
	if s.get("storm_pole_until",0)>g.time and not _foe(g,run._by_id.get(s.storm_pole_id,{}).get("unit")):s.storm_pole_until=0
	if s.get("storm_mail_left",0)>0 and s.storm_mail_until<=g.time:
		s.storm_mail_left=0
		s.storm_mail_until=0
	if s.get("storm_seal_until",0)<=g.time:return
	var at:Vector2=s.storm_seal_at
	if u.position.distance_squared_to(at)>SEAL_RADIUS*SEAL_RADIUS or not _clear(g,at,u.position):return
	s.storm_seal_until=0
	_clear_seal(g,h)
	h.dash=0
	u.apply_shield(u.max_hp*.12,3.,"qin_ming_q")
	_leap(g,u,at)

# 死亡信号先于清理锁定。此时读本体箭数能区分同帧的发箭、主动改令和队友补刀。
func _pin_fall(t:SagaUnit,owner:WeakRef,archer:WeakRef)->void:
	var g=owner.get_ref()
	var u=archer.get_ref()
	if not g or not g._living(u) or u._hua_lock_target!=t or not u.encounter:return
	var h:Dictionary=u.encounter._by_id.get(u.entity_id,{})
	if h and g._has(h,6):_relay(g,h,t.position,u._hua_lock_shots)

func _relay(g,h:Dictionary,p:Vector2,n:int)->void:
	for i in mini(n,5):
		g._after(1+i*5,h,_spare.bind(weakref(g),h.unit,p))

func _spare(owner:WeakRef,u:SagaUnit,p:Vector2)->void:
	var g=owner.get_ref()
	if not g:return
	var incoming:={}
	for arrow in g.b.fx_root.get_children():
		if arrow is SagaProjectile and arrow.shooter==u and not arrow.is_queued_for_deletion() and g._living(arrow.target):
			var id:int=arrow.target.entity_id
			incoming[id]=incoming.get(id,.0)+arrow.dmg
	for t in g._near(p,RELAY_RADIUS):
		if not _foe(g,t) or not _clear(g,p,t.position) or not _clear(g,u.position,t.position):continue
		if incoming.get(t.entity_id,.0)>=t.hp+t._shield:continue
		g._shot(u,t)
		return

func _clear_seal(g,h:Dictionary)->void:
	for i in range(g.markers.size()-1,-1,-1):
		var mark:Dictionary=g.markers[i]
		if mark.get("storm_seal",false) and mark.owner==h:
			mark.ring.retire()
			g.markers.remove_at(i)

func _leap(g,u:SagaUnit,p:Vector2,attacker=null)->void:
	# 限制首跳距离并逐段检查墙体，再交回原本的弹射结算和电弧演出。
	var chain:=[]
	var prev:=p
	var power:=u.atk*(1.65 if attacker else 1.14)
	var contacts:=[]
	for i in 3:
		var choices:Array=[attacker] if i==0 and attacker else g._near(prev,148.)
		for t in choices:
			if t.entity_id in chain or not _foe(g,t) or not _clear(g,prev,t.position):continue
			chain.append(t.entity_id)
			var next:Vector2=t.position
			var eff:={"dmg":power,"jumps":1,"jump":148.,"_ability_id":"rune","_art_replaced":g.scene!=null}
			g.b._do_chain_nuke(u,eff,1.,prev,1,[t],g.b._abilities.qin_ming_q,contacts)
			prev=next
			power*=.85
			break
		if chain.size()<=i:break
	if g.scene and contacts:g.scene.manifest("bolt",p,{"caster":u,"contacts":contacts,"hammer":attacker!=null})

func _zap(g,u:SagaUnit,a:Vector2,z:Vector2)->void:
	if g.scene:g.scene.manifest("bolt",a,{"caster":u,"contacts":[{"at":a},{"at":z}],"hammer":true})

func _line(g,u:SagaUnit,a:Vector2,z:Vector2,width:float,limit:int,power:float,skip=null,other=null)->int:
	var span:=a.distance_to(z)
	if span<1.:return 0
	var dir:=a.direction_to(z)
	var list:=[]
	for t in g._near((a+z)*.5,span*.5+width+40.):
		if t==skip or t==other or not _foe(g,t):continue
		var along:=dir.dot(t.position-a)
		if along<.0 or along>span or not g.b._in_capsule(a,dir,span,width+t.radius,t.position):continue
		if not _clear(g,a,t.position):continue
		list.append(t)
	list.sort_custom(func(x,y):return dir.dot(x.position-a)<dir.dot(y.position-a))
	var count:=mini(limit,list.size())
	for i in count:_strike(g,u,list[i],power)
	return count

func _strike(g,u:SagaUnit,v:SagaUnit,power:float)->void:
	if not _foe(g,v):return
	v.take_damage(power,u,false,false,"rune")
	if is_instance_valid(v):g.b.spawn_impact(v.position,true,v)
