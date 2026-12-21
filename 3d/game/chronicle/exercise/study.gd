extends Node3D
## 人物志演示只读骨架时间。所有弧线、弹体与召唤物都能随拖动、逐帧或反复播放复现。
## 舞台约三米宽，缩短射程、缩放召唤物，实战范围和伤害始终由战斗层负责。
const Studio = preload("res://chronicle/exercise/studio_arts78.gd")
const Gestures = preload("res://chronicle/ensemble/casting78.gd")
var studio := Studio.new()
var summons := preload("res://chronicle/exercise/studio_summons78.gd").new()
var shape := preload("res://chronicle/exercise/studio_shape78.gd").new()
const Craft=preload("res://chronicle/effects/craft.gd")
const Animal=preload("res://chronicle/fauna/body.gd")
const Glow=preload("res://chronicle/effects/willow.gdshader")
const Material3=preload("res://chronicle/effects/crest.gdshader")
const Gold=Color("eabd66")
const Cloud=Color("81e1ce")
const Snow=Color("9ad6ed")
const Fire=Color("fb8245")
const Ivory=Color("fff4cd")
const Wine=Color("c44a32")
const STOCK:={"gong_dragon":"dragon","wu_tigers":"tiger","gong_slow":"tiger","zhu_tong_r":"dragon","yan_shun_r":"tiger"}
const AURAS:=["shield","haste","atkspeed","invis","self_buff","rally","ward","drunk_buff","drunk_god","lin_guard","chrono","transform"]
const DARTS:=["bolt","line_nuke","hook","pull","fire_line","fire_trail","chain_nuke","heal_wave"]
const COLORS:={"water":Cloud,"ice":Snow,"fire":Fire,"thunder":Color("a0b5ff"),"shadow":Color("a49ecf"),
	"holy":Gold,"command":Gold,"hammer":Color("e6a766"),"poison":Color("95bb5a"),"beast":Color("efa960")}
var curves:Craft.Pool
var sparks:Craft.Pool
var strokes:Craft.Pool
var crystal:Craft.Pool
var light:OmniLight3D
var herd:Array[Animal]=[]
var casings:Dictionary={}
var shaft:Node3D
var lance_tip:=Vector3.ZERO
var lance_grip:=Vector3.ZERO
var active:=""
var action:=""
var shade:=Gold
var family:=""
var passive:=false
var preview_time:=.0
var moving:=false
var samples:=0
var amount:=0

func _ready()->void:
	studio.setup(self)
	curves=Craft.Pool.new(self,Craft.crescent(),Glow,22)
	sparks=Craft.Pool.new(self,Craft.bead(),Glow,52)
	strokes=Craft.Pool.new(self,Craft.streak(),Glow,196)
	crystal=Craft.Pool.new(self,Craft.shard(),Material3,46)
	light=OmniLight3D.new()
	add_child(light)
	light.omni_range=1.85
	light.omni_attenuation=1.32
	light.shadow_enabled=false
	light.light_specular=.41
	light.hide()
	hide()

func clear()->void:
	shape.reset()
	studio.clear()
	summons.clear()
	if light:light.hide()
	active=""
	amount=0
	moving=false
	hide()
	if shaft:shaft.hide()
	for beast in herd:
		beast.hide()
		beast.queue_free()
	herd.clear()

func begin(entry:Dictionary,who:String="")->void:
	if active==entry.id and studio.hero==who:return
	clear()
	studio.begin(entry,who)
	var data:Dictionary=entry.data
	active=entry.id
	passive=entry.passive
	var effect:Dictionary=data.get("effect",{})
	action=str(effect.get("kind",""))
	family=str(data.get("visual",{}).get("theme",""))
	shade=COLORS.get(family,data.get("color",Gold))
	if shade.v<.72:shade=shade.lightened(.35)
	match active:
		"hua_blade","hua_pin","hua_rain","hua_blink":shade=Gold
		"lin_thrust","lin_sweep","lin_chrono","lin_predator":shade=Cloud
		"gong_blackrain","gong_icewall":shade=Snow
		"lu_zhishen_q","lu_zhishen_e","lu_zhishen_r":shade=Color("eea058")
		"wu_tigers","gong_dragon":shade=Gold
	light.light_color=shade
	if active=="hua_blade" and not shaft:
		shaft=load("res://models/effects/farshot.glb").instantiate()
		add_child(shaft)
		for part in shaft.find_children("*","MeshInstance3D",true,false):
			part.layers=2
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	var kind:String=STOCK.get(active,effect.get("summon_kind",""))
	var total:=2 if active=="gong_slow" else 1
	if action=="summon" and kind!="dragon":
		total=clampi(int(effect.get("count",1)),1,8)
		summons.prepare(self,kind,total)
		if kind in summons.HUMANOID or kind in ["monkey","serpent","tiger","beast","spirit","familiar"]:
			studio.summon_points=summons.anchors
	if kind in ["beast","spirit"]:kind="tiger"
	if kind and kind in ["dragon","tiger","monkey","serpent","familiar"]:
		var stock:Dictionary={}
		for i in total:
			var pawn:=Animal.new()
			pawn.hero_shape = active in ["yan_shun_r", "zhu_tong_r"]
			pawn.summon_style(active,i)
			var asset:=pawn.mesh_key(kind)
			if not stock.has(asset):stock[asset]=load("res://models/fauna/"+asset+".glb")
			var source:PackedScene=stock[asset]
			if not source:
				pawn.free()
				continue
			add_child(pawn)
			pawn.setup(source.instantiate(),kind,0,0,false,.83 if summons.category=="spirit" else .19,casings)
			pawn.hide()
			herd.append(pawn)
	show()

func _hand(actor:Node3D,key:String)->Vector3:
	var skel:Skeleton3D=actor.get("rig")
	var idx:=skel.find_bone(key)
	return skel.to_global(skel.get_bone_global_pose(idx).origin) if idx>=0 else Vector3.UP

# 林冲的枪由 Ritual 骨骼独立控制。用建模时的握点和枪头位置随绑定矩阵变换，
# 不靠手掌连线估计枪轴，反挑与收枪阶段仍与实体枪尖重合。
func _lance(actor:Node3D,t:float,u:float,lit:float)->void:
	var skel:Skeleton3D=actor.get("rig")
	var idx:=skel.find_bone("Ritual")
	if idx<0:return
	var motion:=skel.global_transform*skel.get_bone_global_pose(idx)*skel.get_bone_global_rest(idx).affine_inverse()
	const GRIP:=Vector3(-.367,.845,.148)
	const SHAFT:=Vector3(-.106,-.612,.785)
	lance_grip=motion*GRIP
	lance_tip=motion*(GRIP+SHAFT.normalized()*1.469)
	var axis:=lance_grip.direction_to(lance_tip)
	var side:=axis.cross(Vector3.UP if absf(axis.y)<.96 else Vector3.LEFT).normalized()
	var up:=axis.cross(side)
	var flare:=smoothstep(.18,.43,t)*(1.-smoothstep(.54,.8,t))
	var start:=lance_grip.lerp(lance_tip,.42)
	for i in 2:
		var prev:=start
		for j in range(1,13):
			var k:=j/12.
			var angle:=k*4.34-t*6.+PI*i
			var f:=start.lerp(lance_tip,k)+(side*cos(angle)+up*sin(angle))*(.018+.033*flare)*sin(k*PI)
			_line(prev,f,.008+flare*.003,shade,lit*.78,1.1)
			prev=f
	_glint(lance_tip,.021+.02*flare,Ivory,lit,1.5)
	if flare>.01:
		var end:=lance_tip+axis*.29*flare
		_line(lance_tip,end,.014,shade,lit*flare,1.5)
		_motes(lance_tip,2.*u,.087,6,shade,flare)
	if active=="lin_chrono":_seal(Vector3.ZERO,t*2.,1.21,lit,Gold)

func _arc(point:Vector3,angle:float,r:float,tilt:float,pigment:Color,alpha:float,heat:=1.)->void:
	if r<.04 or alpha<.012:return
	var pose:=Basis(Vector3.UP,-angle)*Basis(Vector3.RIGHT,tilt)*Basis.from_scale(Vector3.ONE*r)
	curves.put(point,pose,Color(pigment,minf(alpha,1.)),.0,heat)

func _line(a:Vector3,b:Vector3,w:float,pigment:Color,alpha:float,heat:=1.)->void:
	var diff:=b-a
	var span:=diff.length()
	if span<.002 or w<.0003 or alpha<.011:return
	var z:=diff/span
	var x:=z.cross(Vector3.RIGHT if absf(z.y)>.96 else Vector3.UP).normalized()
	strokes.put(a,Basis(x*w,z.cross(x)*w,z*span),Color(pigment,minf(alpha,1.)),1.,heat)

func _glint(p:Vector3,r:float,pigment:Color,alpha:float,heat:=1.5)->void:
	if r<.001 or alpha<.014:return
	sparks.put(p,Basis.from_scale(Vector3.ONE*r),Color(pigment,alpha),2.,heat)

func _motes(p:Vector3,t:float,r:float,count:int,pigment:Color,alpha:float)->void:
	for i in count:
		var a:=2.39996*i+t*.47
		var f:=fposmod(t+i*.61803,1.)
		var direction:=Vector3(cos(a),.42+.61*cos(i),sin(a))
		var tip:=p+direction*r*(.17+.83*f)
		var strength:=alpha*sin(f*PI)
		_glint(tip,.012+.015*absf(sin(i*2.7)),pigment,strength)
		if i%2==0:_line(tip-direction*.074,tip,.006,Ivory,strength,1.34)

func _seal(center:Vector3,t:float,r:float,alpha:float,pigment:Color)->void:
	var at:=center+Vector3.UP*.017
	for i in 3:
		_arc(at,TAU*i/3.+t,r,.0,pigment,alpha*.76)
	for i in 16:
		var a:=t+TAU*i/16.
		var v:=Vector3(cos(a),0.,sin(a))
		_line(at+v*r*.89,at+v*r*(1.08 if i%4==0 else .97),.009,Ivory,alpha*.87)
		if i%2==0:_glint(at+v*r,.033,pigment,alpha*.82)

func _beasts(t:float,lit:float)->void:
	for i in herd.size():
		var model:=herd[i]
		var flying:=model.kind in ["dragon","familiar"]
		var sign_side:=1. if i==0 else -1.
		# 后入场的兽也在同一时间退尽，循环接缝处不残留第二只虎。
		var u:=clampf((t-.24-.047*i)/(.74-.047*i),.0,1.)
		var enter:=smoothstep(.0,.18,u)*(1.-smoothstep(.84,1.,u))
		model.visible=enter>.01
		if not model.visible:continue
		var k:=.493 if flying else .565
		model.scale=Vector3.ONE*k*maxf(.001,enter)
		if flying:
			model.position=Vector3(.73-.25*sin(u*PI*1.13),.87+.58*sin(u*PI),-.72+.93*u)
			model.rotation=Vector3(.23*cos(u*PI),-.65+.75*u,.15*sin(u*TAU))
		else:
			var path:=lerpf(-.58,.65,u)
			model.position=Vector3(sign_side*(.68+.12*sin(u*PI)),.009,path)
			model.rotation.y=.19*sign_side
		model.sample("Run" if active=="gong_slow" or flying else ("Walk" if u<.6 else "Attack"),u*(1.23 if u<.6 or flying or active=="gong_slow" else 1.36)-(.82 if u>=.6 and not flying and active!="gong_slow" else .0))
		_motes(model.position+Vector3.UP*.25,t*1.24,.37,8,Gold,lit)

func _arrow(start:Vector3,axis:Vector3,length:float,width:float,alpha:float)->void:
	var head:=start+axis*length
	var plane:=axis.cross(Vector3.RIGHT if absf(axis.y)>.94 else Vector3.UP).normalized()
	_line(start,head,width*.83,Gold,alpha,2.1)
	_line(head,head-(axis+plane*.37)*width*6.,width, Ivory,alpha)
	_line(head,head-(axis-plane*.37)*width*6.,width, Ivory,alpha)
	_glint(head,width*2.,Ivory,alpha,1.9)

func _archery(t:float,hand:Vector3,other:Vector3,lit:float)->void:
	var axis:=Vector3(.0,.025,1.).normalized()
	var strength:=smoothstep(.065,.33,t)*(1.-smoothstep(.82,.95,t))
	if active=="hua_blade":
		# 拉弓蓄势时金箭凝在弓前，沿弓口到杨枝的连线前行。箭头越枝后才让金羽消散。
		var run:=clampf((t-Studio.RELEASED)/(Studio.FAR_TIME-Studio.RELEASED),0.,1.)
		var size:=1.122*smoothstep(.036,.357,t)*(1.-smoothstep(.716,.929,t))
		axis=hand.direction_to(Studio.FAR_MARK)
		var pass_by:=maxf(t-Studio.FAR_TIME,.0)
		var reach:=lerpf(size+.042,hand.distance_to(Studio.FAR_MARK),run*run)
		var base:=hand+axis*(reach+2.71*pass_by-size)
		shaft.visible=size>.021
		if shaft.visible:
			var pose:=Basis.looking_at(axis,Vector3.UP,true)*Basis(Vector3.BACK,.31+.8*t)
			shaft.transform=Transform3D(pose.scaled(Vector3.ONE*size),base)
			var tip:=base+axis*size
			_line(other,hand,.011,Ivory,strength*(1.-smoothstep(.34,.424,t)))
			_glint(tip,.089,Gold,strength,2.65)
			_motes(tip,t*1.38,.21,13,Gold,strength)
			for i in 2:
				var side:=Vector3.RIGHT*(-1 if i==0 else 1)
				var last:=base
				for j in range(1,17):
					var p:=j/16.
					var offset:=(side*cos(p*TAU-4.*t)+Vector3.UP*sin(p*TAU-4.*t))*sin(p*PI)
					var point:=base.lerp(tip,p)+offset*.117
					_line(last,point,.013,Gold,strength*.8)
					last=point
	elif active=="hua_blink":
		var p:=clampf((t-.23)*3.3,0.,1.)
		_arrow(hand+axis*p*1.51,axis,.75,.019,sin(p*PI))
		_seal(Vector3.ZERO,t*6.,.53+.7*smoothstep(.5,.89,t),lit,Cloud)

func _rupture(t:float,release:float,ring:bool)->void:
	var burn:=smoothstep(.0,.13,release)*(1.-smoothstep(.7,1.,release))
	if burn<.001:return
	var impact:=Vector3(.0,.018,.12 if ring else .39)
	var arms:=11 if ring else 6
	for i in arms:
		var a:=TAU*i/arms if ring else .32*i-.81
		var axis:=Vector3(sin(a),.0,cos(a))
		var orth:=axis.cross(Vector3.UP)
		var tail:=impact
		for j in range(1,8):
			var u:=float(j)/7.
			var k:=smoothstep(u*.46-.06,u*.46+.03,release)*burn
			var end:=impact+axis*u*(1.12 if ring else .91)+orth*sin(i*9.17+j*3.93)*.079
			_line(tail,end,.044*(1.14-u*.68),Color("301713"),k,.0)
			_line(tail+Vector3.UP*.009,end+Vector3.UP*.009,.015,Gold,k,2.7)
			if j%2 and k>.04:
				var spin:=Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,.28)
				var h:=(.12+.23*absf(cos(i*3.+j*8.)))*k
				crystal.put(end,spin*Basis.from_scale(Vector3(.076,h,.097)),Color("82533b"),1.,.0)
			tail=end
		var lift:=sin(PI*release)
		var chip:=impact+axis*(.14+.81*release)+Vector3.UP*lift*(.17+.49*absf(cos(i*1.7)))
		crystal.put(chip,Basis(Vector3.RIGHT,t*11.+i)*Basis.from_scale(Vector3.ONE*.053*burn),Color("a68160"),1.,.0)
	_motes(impact+Vector3.UP*.25,release,.67,26,Fire,burn)
	_seal(impact,t,.24+.71*release,burn*.7,Gold)

func _hail(t:float,u:float,lit:float)->void:
	if action=="ice_wall":
		for i in range(-5,6):
			var f:=smoothstep(.0,.26,u-.025*absf(i))*(1.-smoothstep(.68,.99,u))
			if f<.008:continue
			var p:=Vector3(.21*i,.0,.63-.04*absf(i))
			var s:=Vector3(.145,(.21+.53*absf(cos(i*3.7)))*f,.155)
			var axis:=Basis(Vector3.UP,i*2.1)*Basis(Vector3.FORWARD,.083*i)
			crystal.put(p,axis*Basis.from_scale(s),Snow,0.,lit)
			_glint(p+Vector3.UP*s.y,.044,Ivory,lit)
	else:
		for i in 53:
			var x:=sin(i*12.7)*1.25
			var v:=fposmod(i*.61+t*2.,1.)
			var drop:=Vector3(x,.07+2.42*(1.-v),cos(i*4.5)*.67+.12)
			_line(drop+Vector3(-.036,.31,.0),drop,.007,Color("354761"),lit,.25)
			if v>.92:_glint(drop,.023,Snow,lit)
		var branch:=Vector3(-1.09,2.8,.29)
		for i in 10:
			var point:=Vector3(-.88+.22*sin(i*42.5),2.8-.265*(i+1),.34)
			_line(branch,point,.021,Snow,lit*pow(sin(PI*u),9.),2.7)
			branch=point

func sync(actor:Node3D)->void:
	if active.is_empty():return
	var t:=clampf(actor.elapsed/maxf(.01,actor.duration),0.,1.)
	var contact:=.37
	if actor.clip in actor.ROUTINES:
		contact=clampf(.3333/actor.duration,.25,.54)
	elif actor.clip == "Cast":
		contact = clampf(Gestures.CONTACT / maxf(.01, actor.duration), .22, .62)
	var u:=clampf((t-contact)/(1.-contact),0.,1.)
	var lit:=smoothstep(.04,contact,t)*(1.-smoothstep(.64,.985,t))
	var hand:=_hand(actor,"Hand.L" if active.begins_with("hua_") else "Hand.R")
	var other:=_hand(actor,"Hand.R" if active.begins_with("hua_") else "Hand.L")
	var aura:=hand
	var side:=Vector3.RIGHT
	var front:=Vector3.BACK
	var glow:=lit
	preview_time=actor.elapsed
	samples+=1
	var made := 0
	var group:=action=="summon" and (not summons.company.is_empty() or (not herd.is_empty() and active!="gong_dragon"))
	if group:
		summons.sample(herd,t,contact)
	if not studio.id.is_empty():
		var archery := active.begins_with("hua_")
		made = studio.sample(actor, t, contact, other if archery else hand, hand if archery else other)
		if group:
			made += summons.shown
		elif not herd.is_empty():
			if action == "transform":
				made += shape.sync(actor, active, u, herd[0])
			else:
				_beasts(t,lit)
		elif active in ["lin_thrust","lin_predator","lin_chrono"]:
			_lance(actor,t,u,lit)
		elif active=="hua_blade":
			_archery(t,hand,other,lit)
		elif active in ["lu_zhishen_q","lu_zhishen_e"]:
			_rupture(t,u,active=="lu_zhishen_e")
		elif active == "gong_blackrain":
			_hail(t,u,lit)
		var energy := studio.brushes.v.lamp_power
		if made > 0 and energy > .18:
			aura = studio.brushes.v.lamp_point * studio.brushes.scale.x
			light.light_color = studio.brushes.v.lamp_hue
			glow = clampf(energy, .13, 1.09) * (1.-smoothstep(.79,.99,t))
		else:
			light.light_color = shade
			glow = lit * .39
	elif group:
		made += summons.shown
		_seal(Vector3.ZERO,2.1*t,1.09,lit,shade)
	elif not herd.is_empty():
		if action == "transform":
			made += shape.sync(actor, active, u, herd[0])
		else:
			_beasts(t,lit)
		_seal(Vector3.ZERO,2.1*t,1.09,lit,shade)
	elif active in ["hua_blade","hua_rain","hua_pin","hua_blink"]:
		_archery(t,hand,other,lit)
	elif action in ["fissure","echo"] or active=="lu_zhishen_e":
		_rupture(t,u,action!="fissure")
		aura=Vector3(.0,.36,.5)
		glow=sin(u*PI)
	elif action in ["black_rain","ice_wall"]:
		_hail(t,u,lit)
	elif active in ["lin_thrust","lin_predator","lin_chrono"]:
		_lance(actor,t,u,lit)
	elif action in AURAS:
		var r:=.62+.17*sin(t*PI)
		_seal(Vector3.ZERO,t*2.,r+.24,lit,shade)
		for i in 3:
			var center:=Vector3.UP*(.29+.78*t+.18*i)
			_arc(center,TAU*t+i*2.11,r,.28+i*.18,shade,lit*.82)
		if action=="lin_guard":
			_line(hand,other,.036,Ivory,lit)
			_arc(Vector3(.0,1.,.28),TAU*t,1.03,1.02,shade,lit*.82)
	elif action in DARTS:
		var last:=hand
		for i in range(1,15):
			var phase:=i/14.
			var hit:=hand+front*(.41+u*1.95)*phase+side*.064*sin(phase*21.+t*17.)
			if action in ["hook","pull"]:hit.y-=sin(PI*phase)*.29
			_line(last,hit,.02 if action in ["hook","pull"] else .035,shade,lit,1.62)
			last=hit
		_motes(last,t,.29,12,shade,lit)
	else:
		var angle:=t*5.27+.94
		_arc(Vector3(.0,.99,.17),angle,.97+.42*u,.32,shade,lit)
		_arc(Vector3(.0,.92,.15),angle-.16,.87+.32*u,.42,Ivory,lit*.51)
		if action in ["orbit_axes","sector_nuke","knockback","smite"]:
			_arc(Vector3(.0,.77,.1),angle+PI,1.01+.23*u,-.39,shade,lit)
		if not passive:_seal(Vector3.ZERO,t*2.1,.42+.67*u,lit*.81,shade)
	if studio.id.is_empty():
		_motes(hand,t*1.16,.29,10,shade,lit)
		_glint(hand,.079,shade,lit,1.93)
	light.position=aura+Vector3.UP*.19
	light.light_energy=glow*(.48 if passive else 1.08)
	light.visible=light.light_energy>.025
	amount=made+curves.count+strokes.count+sparks.count+crystal.count
	for pool in [curves,sparks,strokes,crystal]:
		pool.commit()
	moving=amount>0 or (shaft and shaft.visible) or (not herd.is_empty() and herd[0].visible)
