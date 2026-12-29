extends RefCounted
## Stabilise rigid attachments *after* the animation mixer. The two palm
## trajectories are independent during a crossfade, so the blended weapon
## cannot be assumed to still meet the other hand. Never change the arms,
## playback clock, character transform or simulation.

const R:=Vector3(-.368,.85,.148)
const L:=Vector3(.368,.85,.148)
const POLE:=Vector3(-.107,-.58,.806)
const PINCH:=Vector3(-.346,.836,.184)
const SHELF:=Vector3(.401,.88066585,.19739404)
const NOCK:=Vector3(-.379,.871,.157)
const STRING:=Vector3(.395949,1.002519,.082655)
const BOW_GRIP:=Vector3(.378,.858,.144)
const PIKE:=Vector3(-.10589389453,-.61138739106,.78421421892)
const BACK:=Vector3(-.367,.845,.148)
const FRONT:=Vector3(.336,.854,.141)
const BAR:=Vector3(-.1259551,-.5438065,.8297046)
const BUTT:=Vector3(-.369525,.844052,.14387)
const GUN:=Vector3(-.1060629,-.5573307,.8234884)
const BREECH:=Vector3(-.366682,.8416701,.1425321)
var rig:Skeleton3D
var family:String
var locked:Dictionary={}
var reach:=1.235
var tail:=1.105
var bow:bool
var gallery:=false
var bare_grip:Vector3
var dressed_grip:Vector3
var turn:BowTurn
var right:int
var left:int
var weapon:int
var cord:int
var right_point:Vector3
var left_point:Vector3
var origin:Vector3
var direction:Vector3
var middle:Vector3
# One mixer sample only. During a cancelled Rest the left hand can
# still be reaching for the staff while the right already holds it.
var staff_regrip:=Vector3.ZERO

func _init(body:Skeleton3D,style:String,book:AnimationLibrary,role:String)->void:
	rig=body
	family=style
	bow=family=="bow"
	right=body.find_bone(&"Hand.R")
	left=body.find_bone(&"Hand.L")
	weapon=body.find_bone(&"Ritual")
	cord=body.find_bone(&"Hilt")
	var bind:=body.get_bone_global_rest(weapon).affine_inverse()
	var socket:=body.get_bone_global_rest(cord).affine_inverse()
	var x:=R
	var y:=L
	var point:=R
	var line:=POLE
	match style:
		"song_jiang":
			var knot:=Vector3(-.370,.854,.145)-Vector3(-.210,-.430,.826).normalized()*.087
			origin=bind*knot
			middle=socket*knot
		"bow":
			# Keep the socket constant across detail changes within a costume.
			bare_grip=body.get_bone_global_rest(left).affine_inverse()*BOW_GRIP
			dressed_grip=bind*BOW_GRIP
			x=PINCH if role=="hua_rong" else (Vector3(-.357,.841,.165) if role=="skeleton" else Vector3(-.351,.838,.178))
			y=SHELF
			line=Vector3.BACK
			point=NOCK
			middle=socket*STRING
		"lin_chong","lu_junyi","lance","hook","oar","mounted":
			x=BACK
			y=FRONT
			point=BACK
			line=PIKE
			reach=1.469
			tail=.931
		"cudgel":
			point=BUTT
			line=BAR
			reach=.931
			tail=.451
		"fire":
			point=BREECH
			line=GUN
			reach=.884
			tail=.414
	for label:String in book.get_animation_list():
		var anim:=book.get_animation(label)
		var external:bool=anim.get_meta(&"river155","80153")!="80153"
		if external and (label!="Fall" or style=="song_jiang"):
			locked[label]=true
		elif style=="lin_chong" and label not in ["Attack","Fall","Rest"]:
			locked[label]=true
		elif style=="lu_junyi" and label not in ["Fall","Rest"]:
			locked[label]=true
	if family=="song_jiang":return
	right_point=body.get_bone_global_rest(right).affine_inverse()*x
	left_point=body.get_bone_global_rest(left).affine_inverse()*y
	origin=bind*point
	direction=bind.basis*line.normalized()

func _place(index:int,pose:Transform3D)->void:
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(index))
	var local:=parent.affine_inverse()*pose
	rig.set_bone_pose_rotation(index,local.basis.orthonormalized().get_rotation_quaternion())
	rig.set_bone_pose_position(index,local.origin)

## The rest mesh moves the bow from Hand.L to the arrow joint. Translate
## the captured outgoing prop to its new meaning before blending. An
## ordinary crossfade would shrink the bow or reveal a second arrow.
func change_bow(actor,next:String)->void:
	var entering:=next=="Rest"
	if entering and turn:
		turn=null
		return
	var pose:=rig.get_bone_global_pose(left)*rig.get_bone_global_rest(left).affine_inverse()
	if not entering:
		var held:=rig.get_bone_global_pose(weapon)*rig.get_bone_global_rest(weapon).affine_inverse()
		var pull:=rig.get_bone_global_pose(cord)*middle-held*STRING
		turn=BowTurn.new(actor)
		turn.rotation=(pose.basis.inverse()*held.basis).orthonormalized().get_rotation_quaternion()
		turn.draw=pull
	rig.set_bone_pose_scale(weapon,Vector3.ONE if entering else Vector3.ONE*.0001)
	if entering:_place(weapon,pose*rig.get_bone_global_rest(weapon))
	_place(cord,pose*rig.get_bone_global_rest(cord))

## The relaxed bow is rotated independently of the left wrist. Keep the
## existing rest mesh only until the two grips agree, before nocking.
class BowTurn:
	var actor:Node
	var rotation:Quaternion
	var draw:Vector3
	var fade:=-1.
	var span:=.106

	func _init(body:Node,source:BowTurn=null)->void:
		actor=body
		if source:
			rotation=source.rotation
			draw=source.draw
			fade=source.fade
			span=source.span

func _return_bow(label:String)->bool:
	var actor:=turn.actor
	# A seek into an attack changes its launch clock but consumes no fade.
	# Keep the first image continuous, then finish before the shot appears.
	if turn.fade<.0:turn.fade=actor.blending
	var age:=maxf(.0,turn.fade-actor.blending)
	var start:=.066 if label=="FarShot" else .106
	turn.span=minf(turn.span,maxf(turn.fade*.13,start-(actor.elapsed-age)))
	if age>=turn.span or actor.blending<=.0001:
		actor.rest_dress.show(false)
		turn=null
		return false
	var ease:=smoothstep(.0,turn.span,age)
	var hand:=rig.get_bone_global_pose(left)
	var pose:=hand*rig.get_bone_global_rest(left).affine_inverse()
	pose.basis*=Basis(turn.rotation.slerp(Quaternion.IDENTITY,ease))
	pose.origin=hand*bare_grip-pose.basis*BOW_GRIP
	rig.set_bone_pose_scale(weapon,Vector3.ONE)
	_place(weapon,pose*rig.get_bone_global_rest(weapon))
	pose.origin+=turn.draw*(1.-ease)
	_place(cord,pose*rig.get_bone_global_rest(cord))
	return true

func fit(label:String)->void:
	var reaching:=staff_regrip
	staff_regrip=Vector3.ZERO
	if bow:
		if gallery and label=="Idle":return
		if label=="Rest":
			# Ritual is a child of Hand.R. Interpolating the separate arms
			# cannot preserve the left grip between the two endpoint poses.
			var frame:=rig.get_bone_global_pose(weapon)
			var delta:=rig.get_bone_global_pose(left)*bare_grip-frame*dressed_grip
			if delta.length_squared()>.000001:
				frame.origin+=delta
				_place(weapon,frame)
			return
		if turn and _return_bow(label):return
		# An interrupted shot can remain visible for the first two frames
		# of movement. The actual arrow scale is the authority here.
		if rig.get_bone_pose_scale(weapon).x<.15:return
	elif label not in locked:return
	elif family=="song_jiang":
		if rig.get_bone_pose_scale(cord).x<.15:return
		var tassel:=rig.get_bone_global_pose(cord)
		var shift:Vector3=rig.get_bone_global_pose(weapon)*origin-tassel*middle
		if shift.length_squared()>.00000001:
			tassel.origin+=shift
			_place(cord,tassel)
		return
	var first:=rig.get_bone_global_pose(right)*right_point
	var second:=rig.get_bone_global_pose(left)*left_point
	var item:=rig.get_bone_global_pose(weapon)
	var along:=(item.basis*direction).normalized()
	if bow:
		var string:=rig.get_bone_global_pose(cord)
		var offset:=first-string*middle
		if offset.length_squared()>.00000001:
			string.origin+=offset
			_place(cord,string)
	var span:=second-first
	var toward:=span.normalized()
	if reaching!=Vector3.ZERO and family=="ritual" and label in ["Earthstrike","MountainSlam"]:
		toward=reaching
	elif span.length_squared()<.012 or along.dot(toward)<.48:
		if not bow:return
		# At the beginning of a blend the axis can still be non-shooting.
		# Move the nock with the string even while the shaft is fading out.
		toward=along
	var pivot:=item*origin
	if bow:
		pivot=first
	else:
		pivot=first+toward*(pivot-first).dot(along)
	item.basis=Basis(Quaternion(along,toward))*item.basis
	item.origin=pivot-item.basis*origin
	if not bow:
		# Keep both ends above the courtyard during an interrupted slam.
		var front:=(item.basis*direction).normalized()
		var required:=maxf(-reach*front.y,tail*front.y)
		if pivot.y<required and absf(front.y)>.25:
			item.origin+=front*((required-pivot.y)/front.y)
	_place(weapon,item)
