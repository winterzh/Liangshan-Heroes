extends RefCounted

## 孟州徒手人形。+Z 向前，.R 在 -X。蒙皮的腕骨到指根约 86 mm，
## 右靴前缘在踝前 198 mm。命中取拳面和靴尖，不能直接拿腕、踝代替。
const TOE:=Vector3(.0,-.061,.198)
const SOLE:=Vector3(.0,-.111,.036)
const FIST:=.111
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK

var _rig:Skeleton3D
var _saved:={}
var _bones:={}
var _outgoing:={}
var _kick_tail:=PackedInt32Array()
var _mix:=.0
var _air:=.0
var _stride:=.0
var _ground

func restore()->void:
	if _saved.is_empty():return
	if is_instance_valid(_rig):
		for i:int in _saved:_rig.set_bone_pose(i,_saved[i])
	_saved.clear()

# 连招直接从上一招接触时的局部骨骼过渡，不能一帧从高腿弹回站姿。
func capture(kicking:bool)->void:
	_kick_tail.clear()
	if kicking:
		for name:String in ["Thigh.R","Calf.R","Foot.R","Skirt.R","RobeFront"]:
			_kick_tail.append(_idx(name))
	_outgoing.clear()
	for i:int in _saved:_outgoing[i]=_rig.get_bone_pose(i)

func carry(progress:float)->void:
	if progress>=.81:return
	# 踢后接直拳的右腿沿更长的弧回落。两端缓进，弧中近匀速，
	# 避免髋、膝、踝三关节同时在中点达到最大角速度。
	var t:=clampf(progress/.81,.0,1.)
	var leg:=1.-(t-.08)/.84
	if t<.16:leg=1.-t*t/.2688
	elif t>.84:leg=(1.-t)*(1.-t)/.2688
	var torso:=1.-smoothstep(.0,.65,progress)
	for i:int in _outgoing:
		var weight:=leg if i in _kick_tail else torso
		if weight<=.0001:continue
		var now:=_rig.get_bone_pose(i)
		if not _saved.has(i):_saved[i]=now
		_rig.set_bone_pose(i,now.interpolate_with(_outgoing[i],weight))

func _idx(name:String)->int:
	if not _bones.has(name):_bones[name]=_rig.find_bone(name)
	return _bones[name]

func _at(name:String)->Transform3D:
	return _rig.get_bone_global_pose(_idx(name))

func _rest(name:String)->Transform3D:
	return _rig.get_bone_global_rest(_idx(name))

func _bend_joint(name:String,basis:Basis,origin:Vector3=Vector3.INF)->void:
	var i:=_idx(name)
	if i<0:return
	if not _saved.has(i):_saved[i]=_rig.get_bone_pose(i)
	var now:=_rig.get_bone_global_pose(i)
	var rotation:=now.basis.orthonormalized().slerp(basis.orthonormalized(),_mix)
	var pivot:=now.origin if not origin.is_finite() else now.origin.lerp(origin,_mix)
	_rig.set_bone_global_pose(i,Transform3D(rotation,pivot))

func _swing(before:Vector3,after:Vector3)->Basis:
	if before.length_squared()<.000001 or after.length_squared()<.000001:return Basis.IDENTITY
	return Basis(Quaternion(before.normalized(),after.normalized()))

## 肩肘或髋膝的两段解算。仅旋转关节，距离过大时停在伸直前，无缩放。
func _limb(top:String,mid:String,end:String,goal:Vector3,pole:Vector3,extension:=.0)->void:
	var upper:=_at(top)
	var hinge:=_at(mid)
	var tip:=_at(end)
	var a:=hinge.origin-upper.origin
	var b:=tip.origin-hinge.origin
	# 拳面与前臂作为一条受力线求肘，extension 只参与三角形求解。
	if extension>.0:b+=b.normalized()*extension
	var delta:=goal-upper.origin
	if delta.length_squared()<.00001:return
	var line:=delta.normalized()
	var length:=clampf(delta.length(),absf(a.length()-b.length())+.004,a.length()+b.length()-.003)
	var along:=(a.length_squared()-b.length_squared()+length*length)*.5/length
	var side:=sqrt(maxf(.0,a.length_squared()-along*along))
	var aim:=pole.slide(line)
	if aim.length_squared()<.00001:aim=X.slide(line)
	var first:=line*along+aim.normalized()*side
	var last:=line*length-first
	_bend_joint(top,_swing(a,first)*upper.basis)
	_bend_joint(mid,_swing(b,last)*hinge.basis)

func _hand(side:String,palm:Vector3,pole:Vector3,press:=.0)->void:
	var hand:="Hand."+side
	var fingers:="Fingers."+side
	_limb("UpperArm."+side,"Forearm."+side,hand,palm,pole,FIST)
	var now:=_at(hand)
	var line:=now.origin-_at("Forearm."+side).origin
	_bend_joint(hand,_swing(_at(fingers).origin-now.origin,line)*now.basis)
	# 过渡中保留护手的弯度，出拳最后三分之一才让指腹扣紧手掌。
	# 以腕部实际旋转为基准。掌骨、拳面、拇指根始终跟随手腕，不改变肢长。
	var thumb:="Thumb."+side
	if _idx(thumb)<0:return
	var sign_x:=1. if side=="R" else -1.
	var frame:=_at(hand).basis*_rest(hand).basis.inverse()
	var force:=smoothstep(.23,.91,press)
	var flex:=lerpf(71.6,84.23,force)
	var joint:=Basis(Z,deg_to_rad(sign_x*flex))
	var turn:=Basis(Z,deg_to_rad(sign_x*lerpf(11.4,-7.7,force)))
	turn*=Basis(Y,deg_to_rad(sign_x*lerpf(24.,33.6,force)))*Basis(X,deg_to_rad(9.65))
	_bend_joint(fingers,frame*joint*_rest(fingers).basis)
	_bend_joint(thumb,frame*turn*_rest(thumb).basis)

func _plant(x:float,z:float)->Vector3:
	# 大步凌空时前腿屈膝，后脚发力，落地与回撤交换先后脚。
	var lead:=maxf(.0,_stride if x>.0 else -_stride)
	var push:=maxf(.0,-_stride if x>.0 else _stride)
	z+=signf(x)*(.103*lead+.059*push)
	var here:=_rig.to_global(Vector3(x,.0,z))
	var y:float=_ground.ground(Vector2(here.x,here.z))
	return _rig.to_local(Vector3(here.x,y+_air,here.z))+Y*(.112+.091*lead+.026*push)

func _leg(side:String,ankle:Vector3,bend:Vector3,pitch:float,yaw:float)->void:
	_limb("Thigh."+side,"Calf."+side,"Foot."+side,ankle,bend)
	_bend_joint("Foot."+side,Basis(Y,yaw)*Basis(X,pitch)*_rest("Foot."+side).basis)

## 起手和收势混合后，足踝即使在地面上，倾斜的鞋头也可能穿过石板。
## 以靴底的前掌、足弓、鞋跟作最后的抬脚修正，保留膝盖当前的弯曲方向。
func plant()->void:
	_mix=1.
	for side:String in ["L","R"]:
		var foot:="Foot."+side
		var frame:=_at(foot)
		var basis:=frame.basis*_rest(foot).basis.inverse()
		var ground_gap:=.0
		for z:float in [-.041,.036,.153]:
			var p:=_rig.to_global(frame.origin+basis*Vector3(.0,-.11,z))
			var y:float=_ground.ground(Vector2(p.x,p.z))
			ground_gap=maxf(ground_gap,y-p.y)
		if ground_gap<.0005:continue
		var delta:=Y*minf(.114,(.002+ground_gap)/maxf(.001,_rig.global_basis.y.length()))
		var thigh:="Thigh."+side
		var shin:="Calf."+side
		_limb(thigh,shin,foot,frame.origin+delta,_at(shin).origin-_at(thigh).origin)
		_bend_joint(foot,frame.basis)

func endpoint(id:String)->Vector3:
	if id=="mengzhou_kick":
		return _rig.to_global(_at("Foot.R")*(_rest("Foot.R").basis.inverse()*TOE))
	var hand:=_at("Hand.R").origin
	return _rig.to_global(hand+hand.direction_to(_at("Fingers.R").origin)*FIST)

func sole()->Vector3:
	return _rig.to_global(_at("Foot.L")*(_rest("Foot.L").basis.inverse()*SOLE))

func _trunk(hips:Vector3,turn:float,fold:float,lean:float,twist:float)->void:
	_bend_joint("Hips",Basis(Y,turn*.48)*Basis(X,fold*.55),hips)
	_bend_joint("Spine",Basis(X,fold*.88)*Basis(Y,turn*.76)*Basis(Z,lean*.65))
	_bend_joint("Chest",Basis(X,fold)*Basis(Z,lean)*Basis(Y,turn+twist))
	_bend_joint("Neck",Basis(X,fold*.57)*Basis(Y,turn*.46)*_rest("Neck").basis)
	_bend_joint("Head",Basis(X,fold*.29)*Basis(Y,turn*.12)*_rest("Head").basis)

func _punch(hit:Vector3,shot:float,lift:float)->void:
	# 右肩先收、髋部领着胸椎旋转，左拳始终贴近下颌。
	var flex:=lift*(1.-shot)
	_trunk(Vector3(.025*shot,.861-.053*flex,.037*shot),-.35*flex+.39*shot,
			.087-.018*shot,-.055*shot,.13*shot-.105*flex)
	_leg("L",_plant(.194,.234)+Y*(_air*.13),Vector3(.32,0,1),.0,.08)
	_leg("R",_plant(-.175,-.163)+Y*(.027*shot),Vector3(-.31,0,1),.147*shot,-.34)
	var front:=Vector3(-.223-.086*flex,1.202-.081*flex,.334-.186*flex)
	var wrist:=front.lerp(hit,shot)
	_hand("R",wrist,Vector3(-.52,-1.,.06),shot)
	_hand("L",Vector3(.222,1.405-.05*shot,.327-.081*shot),Vector3(.63,-1.,-.08))

func _kick(hit:Vector3,shot:float,lift:float,pressed:bool)->void:
	# 左靴支撑，收膝后从髋发力，足尖自下向上挑。收腿先屈膝再落地。
	var tuck:=lift*(1.-shot)
	var up:=clampf(tuck+shot,.0,1.)
	_trunk(Vector3(.096*up,.865+.039*shot-.057*tuck,.036+.069*shot),
			.27*up,-.094*up-.239*shot,-.19*up,-.53*shot)
	_leg("L",_plant(.161,.049),Vector3(.28,0,1),.0,.49*up)
	var curl:=-.31*tuck-(.289 if pressed else 1.03)*shot
	var ankle:=_plant(-.184,-.147).lerp(Vector3(-.105,.612,.226),lift)
	ankle=ankle.lerp(hit-Basis(X,curl)*TOE,shot)
	var bend:=Vector3(-.31,sin(1.83*up),cos(1.83*up))
	_leg("R",ankle,bend,curl,-.18*(1.-up))
	# 袖子随前臂，袍前襟和右侧下摆为膝让出空间，收脚时稍后垂落。
	_bend_joint("Skirt.R",Basis(X,-1.06*tuck-1.41*shot)*Basis(Z,-.25*up)*_rest("Skirt.R").basis)
	_bend_joint("RobeFront",Basis(X,-.43*tuck-.78*shot)*Basis(Z,.29*up)*_rest("RobeFront").basis)
	_hand("R",Vector3(-.283-.202*up,1.26-.29*shot,.322-.401*shot),Vector3(-.64,-1.,-.12))
	_hand("L",Vector3(.182+.047*shot,1.365+.091*shot,.289+.039*up),Vector3(.56,-1.,-.22))

# 玉环步接鸳鸯脚。高脚之后先收膝，脚跟向下兜转，再在肋下弹直。
# 以第一次接触的位置为锚，腿长照实限制，遇到移动指令不拖住重心。
func finish_kick(high:Vector3,low:Vector3,age:float,link:=false)->void:
	var k:=smoothstep(.0,.151,age)
	var arc:=sin(PI*k)
	# 屈腿沿弧线收回，不能对髋膝两次套用同一个缓动而在后半段加倍转速。
	# 已接直拳时，第二踢之后要抢回后脚支点，让髋先于右肩发力。
	# 未接拳的收势仍把完整弧线留给落脚。两种节奏共用上、下两个命中点。
	var travel:=clampf((age-.148)/.192 if link else (age-.157)/.239,.0,1.)
	var pull:=(travel-.08)/.84
	if travel<.16:pull=travel*travel/.2688
	elif travel>.84:pull=1.-(1.-travel)*(1.-travel)/.2688
	var local:=_rig.to_local(high.lerp(low,k))
	local-=Vector3(.095*arc,.016*arc,.24*arc)
	var pitch:=-1.03+.741*k+.069*arc
	var ankle:=local-Basis(X,pitch)*TOE
	# 追踪距离受限于两段骨骼。若出现新的位移命令，逐步交还操控。
	var margin:=maxf(absf(local.x)*.96,absf(local.z-.983))
	var handover:=smoothstep(.312,.352,age) if link else smoothstep(.347,.392,age)
	_mix=(1.-handover)*(1.-smoothstep(.19,.63,margin))
	if _mix<.0001:return
	var withdraw:=sin(PI*pull)
	ankle=ankle.lerp(_plant(-.175,-.163),pull)+Y*(.093 if link else .114)*withdraw
	var pole:=Vector3(-.31,1.,-.251+.411*k).lerp(Vector3(-.31,.0,1.),pull)
	_leg("R",ankle,pole,lerpf(pitch,.14,pull),-.32*pull)
	_mix*=1.-pull
	_bend_joint("Skirt.R",Basis(X,-1.41+.47*k+.074*arc)*Basis(Z,-.25)*_rest("Skirt.R").basis)
	_bend_joint("RobeFront",Basis(X,-.78+.317*k)*Basis(Z,.29)*_rest("RobeFront").basis)


func _heavy(hit:Vector3,slam:float,lift:float)->void:
	# 双腿屈曲蓄力，右臂高举。沉髋、折腰、下砸连成一拍，左臂外展配平。
	var load:=lift*(1.-slam)
	_trunk(Vector3(-.022*slam,.84-.083*load-.421*slam,.016+.09*slam),
			-.29*load+.232*slam,-.09*load+1.27*slam,.175*slam,.13*slam)
	_leg("L",_plant(.263,.227+.134*slam)+Y*.026*load,Vector3(.96,.0,.61),.0,.35)
	_leg("R",_plant(-.231,-.273-.191*slam)+Y*.132*slam,Vector3(-.48,-.23,1.),.72*slam,-.23)
	_bend_joint("RobeFront",Basis(X,-.43*slam)*_rest("RobeFront").basis)
	var high:=Vector3(-.254-.083*load,1.293+.638*load,.227-.183*load)
	var elbow:=Vector3(-.93+1.29*slam*slam,-.12+.30*slam,-.71+1.66*slam)
	# 由肩外画弧下砸。手腕走直线穿过肩关节时，肘会在相邻两帧急转。
	var arc:=sin(PI*slam)
	_hand("R",high.lerp(hit,slam)+Vector3(-.08,.0,.227)*arc,elbow,slam)
	# 支撑手回收时绕开胸肋，肘尖顺着外弧下沉，两端仍在相同位置。
	var brace:=Vector3(.21+.32*slam,1.229-.69*slam,.366-.144*slam)
	_hand("L",brace+Vector3(.03,.0,.095)*arc,Vector3(.17-.085*arc,-1.,.22-.15*arc))

func _use(rig:Skeleton3D)->void:
	if not is_instance_valid(_rig) or _rig!=rig:
		_outgoing.clear()
		_bones.clear()
		_rig=rig


func _roll(joint:String,r:Basis)->void:
	_bend_joint(joint,r*_at(joint).basis)


# 接触瞬间不让受力面后退。随后胸椎、颈项、肩肘分拍吸收推力。
# 只偏转已有 Hurt 的父子关节，不动人物坐标、下肢或兵器接触姿势。
func recoil(rig:Skeleton3D,kind:String,incoming:Vector3,t:float,counter:bool,force:=1.)->void:
	if t<=0. or t>=.49:return
	_use(rig)
	_mix=1.
	var from:=rig.global_basis.inverse()*incoming
	from.y=.0
	if from.is_zero_approx():from=Z
	var away:=from.normalized().cross(Y)
	var kick:=kind=="mengzhou_kick"
	var slam:=kind=="heavy"
	var scale:=force*(1.18 if counter else 1.)*(1.06 if kick else .89 if slam else .84)
	var impulse:=smoothstep(.0,.097,t)*(1.-smoothstep(.102,.327,t))
	var after:=smoothstep(.135,.278,t)*(1.-smoothstep(.28,.48,t))
	var follow:=smoothstep(.016,.135,t)*(1.-smoothstep(.14,.36,t))
	var travel:=(impulse-.42*after)*scale
	var head:=(follow-.31*after)*scale
	var turn:=-1. if slam or kick else 1.
	_roll("Spine",Basis(away,.064*travel)*Basis(Y,turn*.047*travel))
	_roll("Chest",Basis(away,.084*travel)*Basis(Y,turn*.086*travel))
	_roll("Neck",Basis(away,.068*head)*Basis(Y,turn*.091*head))
	_roll("Head",Basis(away,(.077 if kick else .019)*head))
	for side:String in ["L","R"]:
		var sign_side:=1. if side=="L" else -1.
		var lag:=(follow-.76*impulse-.33*after)*scale
		_roll("UpperArm."+side,Basis(away,-.074*travel)*Basis(Z,sign_side*.14*lag))
		_roll("Forearm."+side,Basis(X,-.106*lag)*Basis(Y,sign_side*.084*lag))


func draw(rig:Skeleton3D,region,action:String,progress:float,recovery:float,weight:float,hit:Vector3,air:float,linked:=false)->void:
	_use(rig)
	_mix=weight
	_air=air
	_stride=clampf(air/.26,.0,1.)*(-1. if recovery>=.0 else 1.)
	_ground=region
	# 出招与卸力分别计时。后撤时重拳直接收至胸口，避免原路倒放再举过头。
	var lift:=smoothstep(.0,.58,progress)
	var goal:=rig.to_local(hit)
	goal.x=clampf(goal.x,-.4,.13) if action=="heavy" else clampf(goal.x,-.13,.13)
	goal.y=clampf(goal.y,-.032,.14) if action=="heavy" else clampf(goal.y,1.04,1.52)
	goal.z=clampf(goal.z,.59,.86) if action=="heavy" else clampf(goal.z,.46,1.008)
	match action:
		"mengzhou_punch":
			var shot:=smoothstep(.39,.999,progress)*(1.-smoothstep(.0,.54,recovery))
			_punch(goal,shot,lift*(1.-smoothstep(.0,.42,recovery)))
		"mengzhou_kick":
			# 脚跟先回，膝盖稍停后落下，避免绷直的腿整段扫回。
			var shot:=smoothstep(.49,.997,progress)*(1.-smoothstep(.0,.52,recovery))
			var pressed:=linked and recovery>=.0
			# 已下压到腹部时从腹前直接收膝，切回基础姿态时不能再回到面门高度。
			if pressed:
				goal.y=1.004-.216*smoothstep(.03,.31,recovery)
				shot=1.-smoothstep(.0,.535,recovery)
			_kick(goal,shot,lift*(1.-smoothstep(.29 if pressed else .40,.895 if pressed else .94,recovery)),pressed)
		"heavy":
			var slam:=smoothstep(.51,.998,progress)*(1.-smoothstep(.0,.68,recovery))
			_heavy(goal,slam,smoothstep(.0,.51,progress)*(1.-smoothstep(.0,.32,recovery)))
