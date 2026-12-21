extends Node3D
## Close detail for real passenger slots. The hidden SagaUnit remains in its
## building. These actors have no simulation, collision, selection or targets.
const Actor=preload("res://scripts/actor.gd")
const Cast=preload("res://chronicle/ensemble/cast.gd")
const Hands=preload("res://chronicle/terrain/porter.gd")
# The tower floor is at 2.488. The drum occupies the middle of the platform.
# Keep all five slots inside the corner pillars and behind the parapet.
const TOWER:=[
	Vector4(.0,2.489,.818,.0),Vector4(-.637,2.489,.814,.0),Vector4(.637,2.489,.814,.0),
	Vector4(-.839,2.489,-.196,-PI*.5),Vector4(.839,2.489,-.196,PI*.5)
]
# The hall is furnished. Stay inside the central three front bays to avoid
# the tea benches, wine jars and potted shrubs. Six rear slots share five
# empty bays, with the closest pair on the two sides of the central doors.
const HALL:=[
	Vector4(-1.493,.68,2.299,-.053),Vector4(1.493,.68,2.299,.053),
	Vector4(-.328,.68,2.232,-.101),Vector4(.328,.68,2.232,.101),
	Vector4(-1.726,.668,-2.324,-PI+.093),Vector4(1.726,.668,-2.324,PI-.093),
	Vector4(-3.481,.668,-2.302,-PI+.173),Vector4(3.481,.668,-2.302,PI-.173),
	Vector4(-.327,.668,-2.321,-PI+.037),Vector4(.327,.668,-2.321,PI-.037)
]

class Sentry extends Node3D:
	var body
	var id:int
	var role:String
	var variant:String
	var drop:=.0
	var elapsed:=.0
	var phase:=.0
	var ahead:=.0
	var rank:=-1

var clouds:RefCounted
var sentries:Dictionary={}
var slots:=0
var lod:=-1
var seen:=0
var far_since:=-1.
var roster:Dictionary={}
var crouched:=false

func _model(u:SagaUnit) -> String:
	# An animal or a vehicle can hold a gameplay slot. It retains its tally.
	# Do not invent a miniature animal or crewman and put it on a roof.
	if u.key in ["siege_ram","siege_cata","treasure_cart"]:return ""
	if u.key=="war_elephant":return "man_rider"
	if u.key in ["tiger_summon","dragon_summon"]:
		if u.summon_kind in ["eidolon","skeleton","treant"]:return u.summon_kind
		return ""
	return u.key

func _raise(u:SagaUnit,role:String,variant:String,detail:int) -> Sentry:
	if not Cast.has_role(role,variant):return null
	var model:=Cast.model_id(role,variant,detail)
	if not ResourceLoader.exists("res://models/"+model+".glb"):return null
	var guard:=Sentry.new()
	guard.id=u.entity_id
	guard.role=role
	guard.variant=variant
	guard.rank=detail
	guard.name="守卫_%d"%guard.id
	guard.phase=fposmod(guard.id*.7180339,1.)
	add_child(guard)
	var person:=Actor.new()
	guard.body=person
	guard.add_child(person)
	person.setup(model,false)
	Cast.dress(person,role,variant,u.faction,detail)
	person.play("Idle",true,true)
	person.seek(person.duration*guard.phase)
	person.tempo=.817+.197*guard.phase
	var owner_scale:=maxf(.237,person.avatar.scale.y)
	var top:=1.827
	for part:MeshInstance3D in person.avatar.find_children("*","MeshInstance3D",true,false):
		if clouds:clouds.clothe(part)
		part.layers=5
		part.lod_bias=1.246 if detail==0 else .739
		part.extra_cull_margin=.427
		if part.mesh and part.visible:top=maxf(top,part.mesh.get_aabb().end.y)
	# Keep the cap under the eaves. Bend the knees to take weight on the
	# parapet instead of lowering both feet through the floor.
	guard.drop=.292 if crouched else .0
	var stature:=minf(1.049,owner_scale)
	if crouched:
		stature=minf(.961,1.538/(clampf(top,1.84,2.097)-guard.drop))
	person.scale=Vector3.ONE*(stature/owner_scale)
	person.position.y=-guard.drop*stature
	guard.elapsed=.127
	sentries[guard.id]=guard
	return guard

func _leg(rig:Skeleton3D,sign_x:float,drop:float) -> void:
	var side:=".L" if sign_x>.0 else ".R"
	var thigh:=rig.find_bone("Thigh"+side)
	var shin:=rig.find_bone("Calf"+side)
	var boot:=rig.find_bone("Foot"+side)
	if mini(thigh,mini(shin,boot))<0:return
	var hip:=rig.get_bone_global_pose(thigh).origin
	var rest:=rig.get_bone_global_rest(boot)
	var goal:=rest.origin+Vector3(.017*sign_x,drop,.031*sign_x)
	var a:=rig.get_bone_rest(shin).origin.length()
	var b:=rig.get_bone_rest(boot).origin.length()
	var dir:=(goal-hip).normalized()
	var d:=clampf(goal.distance_to(hip),absf(a-b)+.011,a+b-.004)
	var pole:=Vector3(.232*sign_x,.0,1.)
	var sideward:=(pole-dir*dir.dot(pole)).normalized()
	var along:=(a*a+d*d-b*b)/maxf(.0002,2.*d)
	var knee:=hip+dir*along+sideward*sqrt(maxf(.0001,a*a-along*along))
	Hands._point(rig,thigh,knee-hip,1.)
	Hands._point(rig,shin,goal-knee,1.)
	var basis3:=rig.get_bone_global_pose(shin).basis.orthonormalized().get_rotation_quaternion()
	var ankle:=rest.basis.orthonormalized().get_rotation_quaternion()
	rig.set_bone_pose_rotation(boot,(basis3.inverse()*Quaternion(Vector3.UP,.123*sign_x)*ankle).normalized())

func _settle(guard:Sentry,t:float,dt:float,shot:float,detail:int) -> void:
	guard.elapsed+=dt
	var turn:=.0 if detail==0 else (1./31. if detail==1 else 1./15.)
	if guard.elapsed<turn:return
	var person:Actor=guard.body
	person.advance(guard.elapsed)
	guard.elapsed=.0
	var rig:=person.rig
	if not rig:return
	var phase:=guard.phase*TAU
	var scan:=sin(t*.671+phase)+.41*cos(t*.951-phase)
	var rise:=sin(t*1.392+.5*phase)
	var lean:=.216 if crouched else .016
	if crouched:
		for side:float in [-1.,1.]:
			_leg(rig,side,guard.drop)
			var hem:=".L" if side>.0 else ".R"
			Cast._turn(rig,"Skirt"+hem,Quaternion(Vector3.RIGHT,-.798)*Quaternion(Vector3.BACK,.147*side))
			Cast._turn(rig,"Hem"+hem,Quaternion(Vector3.RIGHT,1.408))
		Cast._turn(rig,"RobeFront",Quaternion(Vector3.RIGHT,-.712))
		Cast._turn(rig,"RobeFrontEnd",Quaternion(Vector3.RIGHT,1.193))
		Cast._turn(rig,"RobeBack",Quaternion(Vector3.RIGHT,.594))
		Cast._turn(rig,"RobeBackEnd",Quaternion(Vector3.RIGHT,-.368))
	var held:=rig.find_bone("Ritual")
	if held>=0:rig.set_bone_pose_scale(held,Vector3.ONE*.0001)
	Cast._turn(rig,"Spine",Quaternion(Vector3.RIGHT,lean+.019*rise-.052*shot))
	Cast._turn(rig,"Chest",Quaternion(Vector3.UP,scan*.062))
	Cast._turn(rig,"Head",Quaternion(Vector3.UP,.163*scan)*Quaternion(Vector3.RIGHT,(.082 if crouched else .03)+.026*rise))
	if crouched:
		var advance:=1.283-guard.ahead
		for side:float in [-1.,1.]:
			var hand:=guard.to_global(Vector3(.192*side,.664+.004*side,advance))
			Hands.place(guard,side,hand,false,.983)
	else:
		# Idle guards in the hall hold their arms a little closer to their
		# sides than field units. Shoulder motion leads the loose sleeves.
		for side:float in [-1.,1.]:
			var h:=".L" if side>.0 else ".R"
			var life:=1.411*t+phase
			var angle:=.21+sin(life+.384*side)*.031
			var rest:=smoothstep(.12,.91,sin(.57*t+phase)) if side<0. else .0
			var upper:=Quaternion(Vector3.RIGHT,-.062+.049*sin(life)-rest*.119)
			Cast._turn(rig,"UpperArm"+h,upper*Quaternion(Vector3.BACK,-angle*side))
			var flex:=-.305+.114*sin(life-.47-.167*side)-rest*.593
			Cast._turn(rig,"Forearm"+h,Quaternion(Vector3.RIGHT,flex)*Quaternion(Vector3.UP,-.622*rest*side))
			Cast._turn(rig,"Hand"+h,Quaternion(Vector3.RIGHT,.148+.129*sin(life-.84))*Quaternion(Vector3.UP,-.263*rest*side))

func _drop(id:int) -> void:
	var guard:Sentry=sentries[id]
	guard.hide()
	guard.queue_free()
	sentries.erase(id)

func clear() -> void:
	for id:int in sentries.keys():_drop(id)
	roster.clear()

func sync(unit:SagaUnit,camera:Camera3D,t:float,dt:float,quality:int,observed:bool) -> void:
	crouched=unit.key=="arrow_tower"
	var pads:Array=TOWER if crouched else HALL
	slots=mini(mini(unit.passengers.size(),unit.garrison_cap),pads.size())
	var dist:=camera.global_position.distance_to(global_position+Vector3.UP*(2.77 if crouched else 1.267))
	var reach:float=[.0,29.,43.][quality]
	if visible:reach+=1.126
	if not observed or slots==0 or quality==0 or dist>reach or camera.is_position_behind(global_position):
		hide()
		if far_since<.0:far_since=t
		if slots==0 or t-far_since>1.648:clear()
		return
	far_since=-1.
	show()
	seen+=1
	var limit:=19.131 if quality==2 else 13.746
	if lod==1:limit+=2.
	# Near inspection uses the same cloth, hands and skin as the corresponding
	# field actor. Keep the rich skin to the nearest camera range.
	var close:=10.283 if quality==2 else .0
	if lod==0:close*=1.115
	lod=0 if dist<close else (1 if dist<limit else 2)
	for index in slots:
		var passenger:SagaUnit=unit.passengers[index]
		if not is_instance_valid(passenger) or passenger.is_queued_for_deletion():continue
		if not passenger.garrisoned or passenger.garrison_holder!=unit or passenger.hp<=.0:continue
		var id:=passenger.entity_id
		var role:=_model(passenger)
		if role.is_empty():continue
		var skin:=passenger.visual_art_variant()
		if role in ["skeleton","eidolon","treant"]:skin=role
		var guard:Sentry=sentries.get(id)
		if guard and (guard.rank!=lod or guard.role!=role or guard.variant!=skin):
			_drop(id)
			guard=null
		if not guard:
			guard=_raise(passenger,role,skin,lod)
			if not guard:continue
		roster[id]=seen
		var point:Vector4=pads[index]
		guard.position=Vector3(point.x,point.y,point.z)
		guard.rotation.y=point.w
		guard.ahead=maxf(absf(point.x),absf(point.z))
		var shot:=clampf(unit._muzzle_t/.18,.0,1.) if passenger.is_ranged else .0
		_settle(guard,t,dt,shot,lod)
	for id:int in sentries.keys():
		if roster.get(id,-1)!=seen:
			_drop(id)
			roster.erase(id)
