extends "res://chronicle/terrain/garrison.gd"
## 官军战船船首的一名瞭望水军。只使用舰体的模型树、身份与阵营，
## 不加入 units、passengers 或 selector，不取一枚战役随机数。
## +Z 朝船头。缆绳两端、甲板拱度对应 harbour.py::vessel 的 ImperialBoat。
const TOP:=Vector3(.0,3.912,.319)
const BASE:=Vector3(.471,.894,2.31984)
const FOOTING:=Vector3(0.,.633,1.211)
const REACH:=[21.,31.,44.]
const PERIOD:=[.0,.05556,.12]
var lookout:Sentry
var hand:=.0
var knot:=Vector3.ZERO
var pose_count:=0
var side:=.0

func stow() -> void:
	hide()
	if not lookout:return
	clear()
	lookout=null
	lod=-1

func _within(camera:Camera3D,quality:int)->float:
	var p:=to_global(FOOTING+Vector3.UP*.833)
	var d:=camera.global_position.distance_squared_to(p)
	var limit:float=REACH[quality]+(1.67 if visible else .0)
	if d>limit*limit or camera.is_position_behind(p):return -1.
	# Pad the perimeter so crossing the screen edge doesn't lose a head or
	# outstretched hand when the deck centre itself is outside the frustum.
	var rect:=camera.get_viewport().get_visible_rect()
	var dist:=sqrt(d)
	if not rect.grow(minf(.58,1.74/maxf(1.,dist))*rect.size.y).has_point(camera.unproject_position(p)):return -1.
	return dist

func at_sea(u:SagaUnit,camera:Camera3D,t:float,dt:float,quality:int,motion:float,can_change:bool)->bool:
	var dist:=_within(camera,quality)
	if dist<.0:
		hide()
		if far_since<.0:far_since=t
		elif t-far_since>1.12:stow()
		return false
	far_since=-1.
	var near:=9.283 if quality==2 else .0
	var mid:float=[.0,13.3,19.3][quality]
	var wanted:=0 if dist<near*(1.13 if lod==0 else 1.) else (1 if dist<mid*(1.1 if lod==1 else 1.) else 2)
	var changed:bool=can_change and (not lookout or lod!=wanted)
	if changed:
		if lookout:_drop(lookout.id)
		lod=wanted
		# Wrap, satchel and riding coat come from the existing troop kit. The
		# stationary observer uses the deck lines in place of field props.
		var role:="guan_bomber" if u.entity_id%3!=1 else "guan_qi"
		lookout=_raise(u,role,"",lod)
		if not lookout:return false
		lookout.name="前哨_%d"%u.entity_id
		side=1. if u.entity_id%2 else -1.
		lookout.position=FOOTING
		lookout.position.x=.051*side
		lookout.rotation.y=.089*side
		var brace:=Vector3(BASE.x*side,BASE.y,BASE.z)
		knot=brace.lerp(TOP,.379+.032*lookout.phase)
		var actor:Actor=lookout.body
		actor.seek(fposmod(actor.duration*lookout.phase+t*actor.tempo,actor.duration))
		lookout.elapsed=.0
	if not lookout:return false
	show()
	lookout.elapsed+=dt
	if changed or lookout.elapsed>=PERIOD[lod]:
		_balance(t,motion,clampf(u._muzzle_t/.18,.0,1.))
	return changed

func _balance(t:float,motion:float,pulse:float)->void:
	var actor:Actor=lookout.body
	actor.advance(lookout.elapsed)
	lookout.elapsed=.0
	var rig:=actor.rig
	if not rig:return
	pose_count+=1
	var phase:=lookout.phase*TAU
	var sway:=1.354*t+phase
	var deck:=get_parent() as Node3D
	var list:=deck.rotation.z
	var pitch:=deck.rotation.x
	var shock:=.055*pulse
	var drop:=.052+.024*motion+.011*sin(1.182*sway)+shock
	var scan:=sin(.762*t+phase)*.796+cos(.561*t-1.21*phase)*.367
	lookout.drop=drop
	actor.position.y=-drop*actor.scale.y*actor.avatar.scale.y
	for part in ["Ritual","Hilt"]:
		var index:=rig.find_bone(part)
		if index>=0:rig.set_bone_pose_scale(index,Vector3.ONE*.0001)
	for heel:float in [-1.,1.]:
		_leg(rig,heel,drop)
		var hem:=".L" if heel>.0 else ".R"
		Cast._turn(rig,"Skirt"+hem,Quaternion(Vector3.RIGHT,-.191-1.29*drop)*Quaternion(Vector3.BACK,.059*heel))
		Cast._turn(rig,"Hem"+hem,Quaternion(Vector3.RIGHT,.326+1.4*drop))
	Cast._turn(rig,"RobeFront",Quaternion(Vector3.RIGHT,-.24-1.06*drop))
	Cast._turn(rig,"RobeFrontEnd",Quaternion(Vector3.RIGHT,.287+1.41*drop))
	Cast._turn(rig,"RobeBack",Quaternion(Vector3.RIGHT,.191+1.27*drop))
	Cast._turn(rig,"RobeBackEnd",Quaternion(Vector3.RIGHT,-.147))
	# Roll compensation begins in the trunk, followed by the eyes and
	# the loose arm. The other hand stays planted on the same taut line.
	var tilt:=.062+.019*sin(sway)-.718*pitch+.027*motion+.7*shock
	Cast._turn(rig,"Spine",Quaternion(Vector3.RIGHT,tilt)*Quaternion(Vector3.BACK,-.632*list))
	Cast._turn(rig,"Chest",Quaternion(Vector3.UP,scan*.111))
	Cast._turn(rig,"Head",Quaternion(Vector3.UP,scan*.324)*Quaternion(Vector3.RIGHT,.023+.034*cos(sway-.348)))
	var loose:=".R" if side>.0 else ".L"
	var roll:=.161+.061*cos(sway-.241)-side*.68*list
	var arm:=Quaternion(Vector3.RIGHT,-.09+.099*sin(sway)-shock)
	Cast._turn(rig,"UpperArm"+loose,arm*Quaternion(Vector3.BACK,-side*roll))
	var bend:=-.397+.142*sin(sway-.563)-.084*motion-.98*shock
	Cast._turn(rig,"Forearm"+loose,Quaternion(Vector3.RIGHT,bend)*Quaternion(Vector3.UP,.118*side))
	Cast._turn(rig,"Hand"+loose,Quaternion(Vector3.RIGHT,.174+.128*sin(sway-.923)))
	hand=Hands.place(lookout,side,to_global(knot),false)
