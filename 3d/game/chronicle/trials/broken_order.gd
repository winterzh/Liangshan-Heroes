extends "res://chronicle/ensemble/mengzhou_pose79.gd"
## 攻势落空后的短暂失衡。只叠加显示姿势，脚、仇恨、命中和移动均不写回。
const Brush=preload("res://chronicle/effects/strokes.gd")
var beat:=-1
var weight:=.0

func _light(cues)->void:
	var normal:=(_rig.global_basis*Vector3(.31,.05,1.)).normalized()
	var face:=_rig.to_global(_at("Hand.L").origin)+normal*.11
	var ink:=Brush.new()
	cues.add_child(ink)
	ink.start(cues,Brush.CONTACT,face,Color("ffe49c"),.317,1.74,null,normal,1.39,10)

func _short_opening(boss)->void:
	# 重招扑空，先让原本挥砍、冲锋或落地的余势收住，再垂肩低头。手不脱离武器。
	if not boss._clean_reply or boss._challenged<0 or boss._reply_total<=0:return
	if _idx("Spine")<0 or _idx("Chest")<0 or _idx("Neck")<0:return
	var sub:=Engine.get_physics_interpolation_fraction()
	var time:float=(boss._reply_total-boss._exposed+sub)/30.
	var rise:=smoothstep(.0,.24,maxf(.0,(boss._exposed-sub)/30.))
	weight=smoothstep(.131,.33,time)*rise
	if weight<.001:return
	var dip:=smoothstep(.136,.31,time)*(1.-smoothstep(.35,.64,time))*rise
	var lean:=.211*weight+.087*dip
	var twist:=.064*weight if boss.kind in ["sweep","cross"] else -.035*weight
	_mix=1.
	_roll("Spine",Basis(X,lean*.56))
	_roll("Chest",Basis(Z,twist)*Basis(X,lean*.44))
	_roll("Neck",Basis(X,.13*weight+.077*dip))

func apply(actor,boss,cues)->void:
	weight=.0
	if not boss or boss._exposed<=0 or not actor.visible or not actor.body:return
	if not is_instance_valid(actor.body.rig):return
	_use(actor.body.rig)
	if not boss.reward:
		_short_opening(boss)
		return
	for bone in ["Spine","Chest","Neck","Head","Hilt","UpperArm.L","UpperArm.R","Forearm.L","Forearm.R","Hand.L","Hand.R"]:
		if _idx(bone)<0:return
	# 以结算的破阵窗口为时钟，切镜与暂停不重播起手。第一拍留出鼓面接触和余光。
	var t:float=(boss.DRUM_OPENING-boss._exposed+Engine.get_physics_interpolation_fraction())/30.
	if beat!=boss._counter:
		beat=boss._counter
		if t<.16:_light(cues)
	var opening:=smoothstep(.0,.202,t)
	var rise:=smoothstep(.0,.39,boss._exposed/30.)
	var swing:=smoothstep(.0,.153,t)*(1.-smoothstep(.171,.541,t))
	var dip:=smoothstep(.038,.265,t)*(1.-smoothstep(.265,.65,t))
	weight=opening*rise
	var lean:=weight*(.422+.034*sin(t*6.3))+.224*dip
	var turn:=.257*weight+.198*swing
	_mix=1.
	_roll("Spine",Basis(Y,turn*.51)*Basis(X,lean*.54))
	_roll("Chest",Basis(Z,.085*weight)*Basis(X,lean*.46)*Basis(Y,turn*.49))
	_roll("Neck",Basis(X,.231*weight+.083*dip))
	_roll("Head",Basis(X,.167*weight)*Basis(Y,.093*weight))
	# 一手垂令，一手脱鼓。腕部相对手肘转动，保持原来持笏与袖口的绑定。
	var lower:=smoothstep(.028,.274,t)*rise
	if lower<.001:return
	var recover:=.5+.5*cos(t*5.98)
	for side:String in ["R","L"]:
		var sign_x:=1. if side=="L" else -1.
		var wrist:="Hand."+side
		var at:=_at(wrist)
		var goal:=Vector3(sign_x*(.448+.122*swing),.768+.044*recover-.062*dip,.48+.075*dip)
		if side=="L":goal+=Vector3(.064,.031,.031)
		_mix=lower
		_limb("UpperArm."+side,"Forearm."+side,wrist,goal,Vector3(sign_x,-.427,-.826))
		# 右手执令向下翻，减掉前臂过冲；不改变鼓面绑定。
		if side=="R":_bend_joint(wrist,Basis(X,.754)*at.basis)
