extends RefCounted
## 普通引雷和墨龙行雷共用真实跳击次序。雨心与首敌重合时从上方落雷，
## 后续雷枝始终接在结算快照上，不跟随尸体、受击动作或下一片雨。
const Forms=preload("res://chronicle/trials/artifacts/storm_forms126.gd")
const Serpent=preload("res://chronicle/trials/artifacts/storm_dragon126.gd")
const ARC=preload("res://chronicle/trials/artifacts/storm_arc126.gdshader")
const GOLD=preload("res://chronicle/trials/artifacts/storm_star126.gdshader")
const UP:=Vector3.UP
const LIMIT:=8
const REACH:=13
const DIPPER:=[Vector2(-2.43,1.15),Vector2(-1.64,1.09),Vector2(-.97,.66),Vector2(-.16,.79),
	Vector2(.94,1.09),Vector2(.76,.16),Vector2.ZERO]
const CLOUD_DYE:=Color(1.,1.,.0)
const STAR_DYE:=Color(1.,1.,.735)
const HAMMER_DYE:=Color(1.,1.,.36)

class Leap:
	var source:Vector3
	var perch:Vector3
	var muzzle:Vector3
	var stops:=PackedVector3Array()
	var face:Vector3
	var edge:=.0
	var zoom:=.0
	var height:=.0
	var age:=.0
	var seed:=.0
	var size:=1.
	var serpent:Serpent
	var stars:=false
	var hammer:=false
	var gear:=false
	var in_view:=false
	var sky:Vector3

var _owner:Node3D
var _host
var _low:bool
var _dragons:Array[Serpent]=[]
var _live:Array[Leap]=[]
var _lights:Array[OmniLight3D]=[]
var _lit:=0
var veins:Forms.Batch
var twigs:Forms.Batch
var vapour:Forms.Batch
var jewels:Forms.Batch

func _init(owner:Node3D,arena,low:bool)->void:
	_owner=owner
	_host=arena
	_low=low
	veins=Forms.batch(owner,"跳雷","bolt" if low else "storm",ARC,LIMIT*REACH)
	twigs=Forms.batch(owner,"游电","spark",ARC,LIMIT*REACH*(2 if low else 4))
	vapour=Forms.mist(owner,arena,"雨汽",LIMIT*(REACH+(3 if low else 6)))
	for pool in [veins,twigs]:
		pool.group.extra_cull_margin=1.48
		pool.group.material_override.render_priority=2
	if not low:
		for i in 2:
			var light:=OmniLight3D.new()
			light.name="雷光%d"%i
			light.hide()
			light.shadow_enabled=false
			light.light_indirect_energy=.0
			light.omni_attenuation=1.33
			light.omni_range=4.2
			owner.add_child(light)
			_lights.append(light)

func warm()->void:
	if _dragons.is_empty():_dragons.append(Serpent.new(_owner))

func _orient(shot:Leap,dragon:bool)->void:
	var cam:Camera3D=_host.eye
	var radius:float=_host.eye.radius
	var x:=cam.global_basis.x
	x.y=.0
	x=x.normalized()
	var back:=x.cross(UP)
	var viewport:=cam.get_viewport().get_visible_rect().size
	var coord:=cam.unproject_position(shot.source)/viewport
	shot.edge=1.-smoothstep(.11,.31,coord.y)
	shot.zoom=smoothstep(26.,54.,radius)
	# 只在引雷时计算一次画面上沿的平面。雨心贴着题头时，从雨区近侧斜扑，
	# 旋转镜头后云和龙不会随画面平移，地面命中点也不做任何修正。
	var top:=x.cross(cam.project_ray_normal(viewport*Vector2(.5,.097))).normalized()
	var crest:=shot.source+UP*(3.49-.43*shot.edge)
	var sign_side:=1. if coord.x>.5 else -1.
	if shot.stars:
		if not jewels:jewels=Forms.batch(_owner,"七星","star",GOLD,LIMIT*7)
		shot.sky=(UP*.64-back*.78).normalized()
		shot.face=x*sign_side
		shot.size=lerpf(.77,1.23,smoothstep(13.,53.,radius))
		# 远景的伤害字并不随兵卒等比缩小。星斗升到字面上方，贴近题头才收回高度。
		shot.height=3.24+(.59+1.54*(1.-shot.edge))*shot.zoom-.94*shot.edge
		crest=shot.source+UP*(shot.height+.23)+shot.sky*(1.15*shot.size)
	elif not dragon:
		shot.height=3.61+1.96*shot.zoom-.89*shot.edge
		shot.size=1.+.29*shot.zoom
		crest=shot.source+UP*(shot.height+.74)
	var extra:=top.dot(crest-cam.global_position)/maxf(.19,-top.dot(back))
	shot.perch=shot.source+back*clampf(extra,.0,4.47 if dragon else 5.18)
	if not dragon:
		# 近景下七星、远景下云底都可能与敌人名牌重叠。向画面内侧偏出一小段作为雷弧的起点。
		var boundary:=smoothstep(.21,.35,absf(coord.x-.5))*(1.-smoothstep(17.5,29.,radius))
		shot.perch-=x*sign_side*(shot.edge*(.77+.32*shot.zoom)+boundary*.82)
		return
	# 首敌处在画面上缘时，让龙尾向镜头侧收，保留俯冲的侧影，不遮住后两段电枝。
	var reach:=shot.stops[-1]-shot.source
	if absf(reach.dot(x))>.48 and coord.x>.23 and coord.x<.77:sign_side=signf(reach.dot(x))
	var heading:Vector3=shot.stops[0]-shot.source
	heading.y=.0
	var branch:=x*sign_side+back*(.31-.96*shot.edge)
	shot.face=(branch.normalized()+heading.normalized()*smoothstep(1.3,6.8,heading.length())*.78).normalized()
	# 敌人站在雨心时从雨云侧边探首，给第一段落雷留出空间。命中坐标原样保留。
	var margin:=(.29+.53*smoothstep(17.5,27.,radius))*(1.+.4*shot.edge)
	shot.perch-=x*sign_side*margin*(1.-smoothstep(.49,2.16,heading.length()))
	shot.size=lerpf(1.04,1.55,smoothstep(13.,46.,radius))

func _summon(shot:Leap)->void:
	for dragon in _dragons:
		if not dragon.busy:
			shot.serpent=dragon
			break
	if not shot.serpent and _dragons.size()<2:
		shot.serpent=Serpent.new(_owner)
		_dragons.append(shot.serpent)
	if not shot.serpent:return
	var radius:float=_host.eye.radius
	var detail:=1 if _low or radius>=26. else 0
	if radius>57.:detail=2
	shot.serpent.enter(detail)

func strike(kind:String,point:Vector2,data:Dictionary)->void:
	if not _host.cues.seen(point):return
	var shot:=Leap.new()
	shot.source=_host.region.world(point)
	shot.hammer=data.get("hammer",false)
	shot.gear=data.get("gear",false)
	var visible:=false
	var prev:=shot.source
	for hit in data.get("contacts",[]):
		var p:Vector2=hit.at
		if not p.is_finite() or not _host.cues.seen(p):break
		var at:Vector3=_host.region.world(p)+UP*1.06
		shot.stops.append(at)
		if _host.eye.contains_effect(prev,at,1.91,8.,4.5):visible=true
		prev=at
		if shot.stops.size()==(REACH if shot.gear else (5 if shot.hammer else 3)):break
	if not visible:return
	if _live.size()>=LIMIT:
		var old:Leap=_live.pop_front()
		if old.serpent:old.serpent.leave()
	shot.stars=data.get("stars",false)
	# 第 21 击可使墨龙和七星同帧击中同一组敌人。给两道电枝独立相位，避免完全重合。
	shot.seed=posmod(hash([point,kind,shot.stars]),8191)/8191.
	shot.in_view=_host.eye.contains_effect(shot.source,shot.source,7.,12.,6.5)
	if shot.hammer:
		# 电锤只在箭落处迸电，首跳贴着受击者。与黑雨的云底、七星的星斗区分。
		shot.zoom=smoothstep(26.,54.,_host.eye.radius)
		shot.muzzle=shot.source+UP*.13
	elif shot.in_view:
		_orient(shot,kind=="dragon")
		if kind=="dragon":_summon(shot)
	_live.append(shot)

func _stroke(pool:Forms.Batch,a:Vector3,b:Vector3,power:float,radius:float,seed:float,tone:Color)->void:
	if power<.014:return
	var span:=a.distance_to(b)
	if span<.001:return
	var f:=(b-a)/span
	var x:=UP.cross(f) if absf(f.y)<.97 else Vector3.BACK.cross(f)
	x=x.normalized().rotated(f,(seed-.5)*.93)
	var basis:=Basis(x,f.cross(x),b-a)
	var bend:=clampf(span*.141,.134,.724)
	if span<.63:radius*=.29+.71*smoothstep(.0,.63,span)
	pool.stamp(a,basis,tone,Color(power,radius,bend,seed))

func _flash(at:Vector3,energy:float,dye:Color)->void:
	if _lit>=_lights.size() or energy<.04:return
	var light:=_lights[_lit]
	_lit+=1
	light.position=at+UP*.42
	light.light_color=dye
	light.light_energy=energy*1.69
	light.show()

func _discharge(shot:Leap)->void:
	var dragon:=shot.serpent!=null
	var dye:=STAR_DYE if shot.stars else (Color.WHITE if dragon else CLOUD_DYE)
	var glow:=Color("ffe2a5") if shot.stars else (Color("88e9ff") if dragon else Color("b4b3ff"))
	if shot.hammer:
		dye=HAMMER_DYE
		glow=Color("81ceff")
	var elapsed:=shot.age
	var source:=shot.muzzle
	# 整条连雷在 0.19 秒内走完，留足每个接触点的亮峰和淡出时间。
	var last:=maxi(1,shot.stops.size()-1)
	var gap:=minf(.046,.19/last) if shot.gear else (.019 if shot.hammer else .026)
	for i in shot.stops.size():
		var p:=shot.stops[i]
		var t:=elapsed-i*gap
		# 引雷锤按本次接触点依次走亮。结算与命中坐标仍取原攻击帧。
		if shot.gear and t<.0:break
		# 首帧所有触点都迸出细雷，行雷的亮峰稍后依次通过。
		var heat:=1.-smoothstep(.117,.349,t)
		var surge:=.39+.61*smoothstep(-.028,.023,t)
		var amplitude:=heat*surge*(.83+.17*cos(t*51.3))
		if shot.hammer:amplitude*=.88
		var lead:=source
		if lead.distance_squared_to(p)<.000001:lead=p+UP*1.55
		var phase:=fposmod(shot.seed+floor(elapsed*21.)*.127+i*.37,1.)
		var gauge:=(.233-.029*i)*(.51+.49*heat)*(1.+.31*shot.zoom)
		if shot.gear:
			var pulse:=1.-smoothstep(.028,.153,t)
			amplitude=(.74+.47*pulse)*(1.-smoothstep(.084,.232,t))
			gauge=lerpf(.264,.172,float(i)/maxi(4,last))*(.82+.34*pulse)*(1.+.31*shot.zoom)
			phase=fposmod(shot.seed+i*.37+.14*t,1.)
		_stroke(veins,lead,p,amplitude,gauge,phase,dye)
		source=p
		if shot.gear:
			if t<.078:_flash(p,amplitude,glow)
		elif i==0 or (not _low and i==shot.stops.size()-1):_flash(p,amplitude,glow)
		# 反跳分叉接回目标周围的地面，雨汽只在实际受击处升起。
		var remaining:=1.-smoothstep(.055,.208,t) if shot.gear else 1.-smoothstep(.09,.31,elapsed)
		var count:=2 if _low else 3
		for j in count:
			var d:=Vector3.RIGHT.rotated(UP,TAU*(float(j)/count+shot.seed)+i)
			var tip:=p+d*(.48+.57*minf(1.,elapsed*6.))-UP*(.46 if j==1 else .95)
			_stroke(twigs,p,tip,remaining*.77,.091,fposmod(phase+j*.18,1.),dye)
		var fade:=1.-smoothstep(.13,.423,elapsed)
		if fade>.01:
			var radius:=.69+elapsed*2.
			var tint:=Color("e6b974") if shot.stars else (Color("4aa0ad") if dragon else Color("b8b5d6"))
			vapour.stamp(p+UP*(elapsed-.28),Basis.IDENTITY*radius,tint,Color(.33*fade,elapsed,shot.seed,.0))

func _wake(shot:Leap)->void:
	var t:=shot.age
	var sway:=UP.cross(shot.face)
	var ebb:=smoothstep(.297,.596,t)
	var strength:=(.31+.42*ebb)*(1.-smoothstep(.475,.657,t))
	for j in (3 if _low else 6):
		var joint:=j*2 if _low else j
		var u:=float(joint)*.71+t*5.13
		var at:=shot.serpent.backbone(joint)+sway*(.36*sin(u*1.97))
		at+=UP*(.27*cos(u*1.62)-.61+.89*ebb)-shot.face*(.11+.14*sin(t*3.+joint))
		var basis:=Basis(UP,u*.21).scaled_local(Vector3(1.57,1.29,1.8)*(1.09+t*.88))
		var dye:=Color("1b3447") if j%2==0 else Color("387084")
		vapour.stamp(at,basis,dye,Color(strength,t,shot.seed+j*.11,.0))

func _nimbus(shot:Leap)->void:
	var t:=shot.age
	var bloom:=smoothstep(.0,.16,t)
	var force:=1.-smoothstep(.11,.423,t)
	# 云底先受回光，两翼随风散开。借真实雨心定位，雷枝从最下方的云隙导出。
	var u:=shot.seed*TAU
	shot.muzzle=shot.perch+UP*(shot.height+.39*bloom)
	var count:=3 if _low else 5
	for i in count:
		var side:=Vector3.RIGHT.rotated(UP,u+2.38*i+t*.73)
		var reach:=sqrt(float(i))*(.6+.19*bloom)*shot.size
		var at:=shot.muzzle+side*reach+UP*(.21+.19*sin(1.7*i)+reach*.23)
		var frame:=Basis(UP,u+i*.72).scaled_local(Vector3(2.09,1.49,2.51)*(.91+.42*bloom)*shot.size)
		var tone:=Color("172037").lerp(Color("776fa0"),(.34+.28*cos(i*1.56))*force)
		vapour.stamp(at,frame,tone,Color(.91*force,t,shot.seed+i*.19,1. if i==0 else .32))

func _dipper(shot:Leap)->void:
	var t:=shot.age
	var axis:=shot.sky.cross(shot.face)
	var basis:=Basis(shot.face,axis,shot.sky)
	shot.muzzle=shot.perch+UP*(shot.height+.23*sin(14.6*t))
	# 七星各有实体，不用连线。自斗柄逐颗翻亮，再向斗口收束。
	for i in DIPPER.size():
		var v:Vector2=DIPPER[i]
		var phase:=t-.014*i
		var rise:=smoothstep(-.043,.048,t)
		var ebb:=smoothstep(.166,.337,phase)
		var cast:=.81+.19*rise-.76*ebb
		var at:=shot.muzzle+(v.x*shot.face+v.y*shot.sky)*(shot.size*cast)
		var pulse:=1.-smoothstep(.0,.107,absf(phase-.051))
		var scale:=shot.size*(.43+.14*pulse)*(.59+.41*rise)*(1.-ebb)
		if scale<.012:continue
		var frame:=basis.rotated(axis,.43+phase*2.63).rotated(shot.face,.33*sin(i+t*19.))
		jewels.put(at,frame*scale,Color.WHITE,pulse,.0)

func tick(dt:float)->void:
	if _live.is_empty():return
	_lit=0
	for i in range(_live.size()-1,-1,-1):
		var shot:=_live[i]
		shot.age+=dt
		if shot.age>=(Serpent.SPAN if shot.serpent else .43):
			if shot.serpent:shot.serpent.leave()
			_live.remove_at(i)
			continue
		if shot.hammer:
			_discharge(shot)
			continue
		if not shot.in_view:
			shot.muzzle=shot.source+UP*3.41
		elif shot.serpent:
			shot.muzzle=shot.serpent.bite(shot.perch,shot.face,shot.size,shot.edge,shot.age)
			_wake(shot)
		elif shot.stars:
			_dipper(shot)
		else:
			_nimbus(shot)
		if shot.age<.428:_discharge(shot)
	for i in range(_lit,_lights.size()):_lights[i].hide()
	for batch in [veins,twigs,vapour]:batch.commit()
	if jewels:jewels.commit()
