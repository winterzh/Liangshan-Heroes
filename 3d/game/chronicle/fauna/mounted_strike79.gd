extends RefCounted
## 鞍上普攻。只在 Seat.sit 已经确定鞍座和马镫后修正持械侧，马与骑手一起
## 侧让马首。保存每次求解前的姿势，下一次 Figure.step 还给动画播放器。
## 长度见 tools/mounted_contact79.py，使用实际导出武器在 Ritual 骨空间的端点。
const SHAFT := Vector3(.1436,1.1465,-.9197)
const SABRE := Vector3(.0589,.7834,-.4877)
const PAIR := Vector3(.0661,.667,-.3775)
const TWIN := Vector3(.0773,.7085,-.3227)
# 青龙刀尾鐏在 Ritual 骨空间的末端，取自刀身网格。
const GUAN_BUTT := Vector3(-.111,-.739,.543)
const TIPS := {
	"guan_qi":SHAFT,"liang_ma":SHAFT,"guan_jingqi":SHAFT,"zhu_qi":SHAFT,
	"lian_huan_ma":SHAFT,"camel_rider":SHAFT,"zhu_long":SHAFT,"han_tao":SHAFT,
	"gong_wang":SHAFT,"wang_wende":SHAFT,"duan_pengju":SHAFT,"zhu_tong":SHAFT,
	"hao_siwen":SHAFT,"lu_fang":SHAFT,"guo_sheng":SHAFT,"wang_ying":SHAFT,"zhou_tong":SHAFT,
	"shi_wengong":Vector3(.1435,1.1433,-.9237),"guan_sheng":Vector3(.1436,1.2063,-.8429),
	"zhu_hu":SABRE,"peng_qi":SABRE,"li_congji":SABRE,"huang_xin":SABRE,
	"xuan_zan":SABRE,"duan_jingzhu":SABRE,"hu_sanniang":TWIN,"dong_ping":TWIN,
	"hu_yanzhuo":Vector3(.0761,.6674,-.3746),"sun_li":PAIR,"sun_xin":PAIR,
	"gao_qiu":Vector3(.0058,.2844,-.1413)
}
const JOINTS := [&"Spine",&"Chest",&"Neck",&"UpperArm.R",&"Forearm.R",&"Hand.R",
	&"UpperArm.L",&"Forearm.L",&"Ritual"]
const WEAPON := 8
const DUAL := ["hu_sanniang","dong_ping","hu_yanzhuo","sun_li","sun_xin"]
var _bones := PackedInt32Array()
var _before := PackedVector4Array()
var _rig:Skeleton3D
var _body:Node3D
var _heading := .0
var _turned := false
var _saved := false
var _yaw := .0
var _hold := .0
var _mark := Vector3.ZERO
var _blend := .0
var _long := false
var _tip := Vector3.ZERO
var _relative := .0
var _protect := false
var _origin := Vector3.ZERO
var _dual := false
var _striking := false
var _loose := .0
var _tablet := false
var _club := false
var _twin_spears := false
var _wide_blade := false
var _steady_arm := false
var _steady_crossing := false
var _edge_roll := .0
var _wind := .0
var _draw := .0
var _sweeping := false
var _siege_contact := -1.
var _saddle_axes := Basis.IDENTITY
var _blade_draw := .0
var _mounted_target := false
var _end_sign := .0
var _pursuit := .0
var _model_id := ""
var _last_victim := -1
var _last_aim := Vector3.ZERO


static func should_prepare(u) -> bool:
	if u._lunge>.0:return TIPS.has(u.key)
	return u.key=="gao_qiu" and is_instance_valid(u._target) and u.position.distance_squared_to(u._target.position)<52.*52.


func restore() -> void:
	if _turned and is_instance_valid(_body):
		_body.rotation.y=_heading
	_turned=false
	if _saved and is_instance_valid(_rig):
		for i in _before.size():
			var q:=_before[i]
			_rig.set_bone_pose_rotation(_bones[i],Quaternion(q.x,q.y,q.z,q.w))
	_saved=false
	_blend=.0
	_protect=false
	_wind=.0
	_draw=.0


func _bind(actor) -> bool:
	if is_instance_valid(_body) and _body==actor.body and is_instance_valid(_rig) and _rig==actor.body.rig \
			and _model_id==actor.body.key and not _bones.is_empty():return true
	_body=actor.body
	var key:=String(actor.body.key).get_file().trim_suffix("_field").trim_suffix("_far")
	if not TIPS.has(key):return false
	_model_id=actor.body.key
	_tip=TIPS[key]
	_long=_tip.y>1.
	_dual=key in DUAL
	_tablet=key=="gao_qiu"
	_club=key=="hu_yanzhuo"
	_twin_spears=key=="dong_ping"
	_wide_blade=key=="guan_sheng"
	_steady_arm=key in ["guo_sheng","zhu_tong","hao_siwen"]
	_steady_crossing=key in ["dong_ping","duan_jingzhu","han_tao","huang_xin","lu_fang",
			"sun_xin","wang_ying","xuan_zan","zhou_tong"]
	_edge_roll=-1.045 if _wide_blade else .45 if _tip==SABRE else .605 if key=="hu_sanniang" else .0
	if not is_instance_valid(_rig) or _rig!=actor.body.rig or _bones.is_empty():
		_rig=actor.body.rig
		_bones.clear()
		if not is_instance_valid(_rig):return false
		for joint:StringName in JOINTS:
			var index:=_rig.find_bone(joint)
			if index<0:
				_bones.clear()
				return false
			_bones.append(index)
		_before.resize(JOINTS.size()-1)
	return true


func _aim(actor, enemy, alpha:float) -> Vector3:
	var other=actor.stage.people.get(enemy.entity_id)
	if not is_instance_valid(other) and enemy._dying and "retired" in actor.stage:
		for j in range(actor.stage.retired.size()-1,-1,-1):
			var fallen=actor.stage.retired[j]
			if is_instance_valid(fallen) and fallen.u==enemy:
				other=fallen
				break
	var mount=null
	if enemy.is_cavalry and "beasts" in actor.stage and is_instance_valid(actor.stage.beasts):
		var herd=actor.stage.beasts
		mount=herd.herd.get(enemy.entity_id)
		if not mount and enemy._dying:
			for j in range(herd.fallen.size()-1,-1,-1):
				if herd.fallen[j].u==enemy:
					mount=herd.fallen[j]
					break
	if enemy._dying and _last_victim==enemy.entity_id and (not is_instance_valid(other) or (enemy.is_cavalry and not mount)):
		return _last_aim
	_blade_draw=.0
	var point:Vector3
	var direction:=Vector3(sin(actor.heading),.0,cos(actor.heading))
	var height:=1.
	var facing:=-direction
	if is_instance_valid(other) and other.visible and is_instance_valid(other.body) and is_instance_valid(other.body.rig):
		point=other.position
		var at:Vector2=other.previous.lerp(other.newest,alpha)/16.
		point.x=at.x
		point.z=at.y
		height=clampf(other.body.rig.global_basis.y.length()/.98,.89,1.138)
		if _tablet and not enemy.is_cavalry:
			# 高俅短笏击向对方的盔侧。实际头部会随待机动作晃动，
			# 斜坡两端又有高差，不能只按身高向上平移。
			var rig:Skeleton3D=other.body.rig
			var head:=rig.find_bone(&"Head")
			if head>=0:
				var cheek:=rig.to_global(rig.get_bone_global_pose(head)*Vector3(.0,.066,.016))
				cheek.x+=at.x-other.position.x
				cheek.z+=at.y-other.position.z
				return cheek-direction*.008
		var yaw:float=other.heading
		if enemy.is_cavalry and TIPS.has(enemy.key):
			if "mounted_strike" in other and other.mounted_strike:yaw+=other.mounted_strike._yaw
			elif enemy._lunge>.0 and is_instance_valid(enemy._pending_target) and enemy.has_method("saddle_angle"):
				yaw+=enemy.saddle_angle(enemy._pending_target)
		facing=Vector3(sin(yaw),.0,cos(yaw))
	else:
		point=actor.stage.region.world(enemy.position,false)
	var right:=Vector3(direction.z,.0,-direction.x)
	if enemy.is_cavalry:
		# 椭圆马身。迎击时取前胸，追击时取后胯，侧击落在鞍前或鞍后。
		# 起手一旦选好鞍的哪一侧，即使对方转过正横也不要瞬间换边。
		var front:=clampf(-facing.dot(direction),-1.,1.)
		_pursuit=smoothstep(.7,.975,-front)
		if _end_sign==.0:_end_sign=1. if front>=.0 else -1.
		var along:=maxf(.0,front*_end_sign)
		var extent:=.81 if _end_sign>.0 else .69
		var lead:=_end_sign*sqrt(lerpf(.341*.341,extent*extent,along*along))
		var x:=facing.dot(right)*lead
		if x>.0:
			# 骆驼的身长增加，腹宽却略小于战马。斜向鞍内挥铁鞭时
			# 取近肋，不让鞭柄为了够到另一侧而扫过自己的马具。
			if _club and enemy.key=="camel_rider":x*=.51
			else:x*=.45 if _dual and not _club else .69
		var z:=-lead*front-.085*(1.-along*along)
		var y:=lerpf(1.322,1.51 if _end_sign>.0 else 1.29,along*along)
		if _tablet:y-=.03*(1.-smoothstep(.0,.62,along))
		var size:=1.215 if enemy.key=="camel_rider" else 1.
		var mark:=point+(right*x+direction*z)*size+Vector3.UP*y
		# 青龙刀从马颈内侧斜着够向驼肩时，实际接触的是弯刃内沿。
		if _wide_blade and enemy.key=="camel_rider" and x>.0:
			mark+=direction*.072*smoothstep(.025,.23,x*size)*smoothstep(.47,.7,front)
		# 正横时截住外露的膝上位置。骑手落座后膝盖位于鞍侧，
		# 不要把短刃塞进腿与马腹之间。坐骑尚未入镜时沿用估计点。
		if absf(front)<.207 and is_instance_valid(other) and other.visible and is_instance_valid(other.body) \
				and is_instance_valid(other.body.rig):
			if mount and mount.sight and is_instance_valid(mount.model):
				var rig:Skeleton3D=other.body.rig
				var side:=".L" if rig.global_basis.x.dot(direction)<.0 else ".R"
				var hip:=rig.find_bone("Thigh"+side)
				var knee:=rig.find_bone("Calf"+side)
				if hip>=0 and knee>=0:
					var leg:=rig.get_bone_global_pose(hip).origin.lerp(rig.get_bone_global_pose(knee).origin,.72)
					var near:Vector3=point+(rig.to_global(leg)-other.position)
					mark=mark.lerp(near,1.-smoothstep(.083,.207,absf(front)))
		if enemy.key=="camel_rider" and along>.84 and mount and mount.sight \
				and is_instance_valid(mount.model) and mount.model.kind=="camel":
			# 双峰驼的颈根低而前伸，后胯则比马更高。分别取颈侧与臀肌，
			# 过于靠近自己马首的一侧仍走向鞍外收窄的路径。
			var anchor:Vector3
			if front>.0:
				var neck:Transform3D=mount.model.joint("Neck")
				# 双枪只有前端是钢刃，落在驼颈的近侧，避免整截枪头没入颈内。
				anchor=neck*Vector3(.0,.596,.026)
				if _twin_spears:
					var gap:float=(point-actor.position).dot(direction)
					# 两骑交错时收枪沿颈根擦出，避免短距猛折手腕，再次拉开才追向上颈。
					var line:=Vector3(-.094,.612,.035).lerp(Vector3(-.047,.83,-.145),smoothstep(1.77,2.15,gap))
					anchor=neck*line
				if _long:
					var span:float=(point-actor.position).dot(direction)
					anchor=anchor.lerp(neck*Vector3(.121,.285,.116),1.-smoothstep(1.86,2.26,span))
			else:anchor=mount.model.joint("Croup")*Vector3(-.202,.882,-.128)
			var inward:=maxf(.0,facing.dot(right)*lead)*.69*size
			var follow:=smoothstep(.84,.94,along)*(1.-smoothstep(.04,.153,inward))
			mark=mark.lerp(point+(anchor-mount.model.global_position),follow)
		# 迎面按真实骨位取头颊，挤近时转向胸前。避免坡道上马头
		# 随地形抬落后，枪尖跑到下颌与颈部之间的空处。
		if front>.74 and enemy.key!="camel_rider":
			if mount and mount.sight and is_instance_valid(mount.model) and mount.model.kind=="horse":
				var high:Vector3=mount.model.joint("Head")*Vector3(.0,.207,-.026)
				# 关胜的大刀有宽刃，斜迎时把刃面留在自家马首外。
				if _wide_blade:high-=right*clampf(facing.dot(right)+.064,.0,.155)
				var low:Vector3
				if _long:
					# 两骑已经交错时，枪尖只穿过颈侧。向胸腔中心递枪会把
					# 整个铁刃埋进马身，画面上只剩木杆碰到对方。
					low=mount.model.joint("Neck")*Vector3(.115,.282,.211)
				else:
					low=mount.model.joint("Chest")*Vector3(.0,.521,.065)
				var base:=2.11 if _long else (1.587 if _tablet else 1.958)
				var reach:float=(point-actor.position).dot(direction)
				if _wide_blade:
					# 马首交错时用刀腹抹颈侧，刀尖从上方带过，刀柄随之
					# 离开自己的马肩。两骑重新拉开距离后过渡到原来的刀尖。
					# 下坡时马鞍前移，低处的目标已给刀锋留够纵深，再递刀会
					# 把刃口整段送入对方胸腔。按实际落差连续收住这一段。
					var slope:float=(actor.position.y-point.y)/maxf(.6,reach)
					var cross_cut:=(1.-smoothstep(1.825,2.162,reach))*(1.-smoothstep(.03,.18,slope))
					low+=(direction*.211+Vector3.UP*.139-right*.04)*cross_cut
					# 下坡贴身时，马鞍前移，冲着刀尖递出去会把刀盘挤进马颈。
					# 由外侧刀腹接刃，握刀手收在颈外。斜迎、追击和远刺平滑切回。
					_blade_draw=smoothstep(.047,.17,slope)*(1.-smoothstep(1.86,2.043,reach))*smoothstep(.77,.95,front)
					low-=(right*.108+direction*.02)*_blade_draw
				if _tip==TWIN and not _twin_spears:
					# 两马交错时用弯刃擦过马颈近侧，避免护手探进对方的颈甲。
					low-=direction*.054
				var aim_high:=smoothstep(base-.115,base+.147,reach)
				if _tablet:
					# 交错时，笏尖够到的是高处的脸颊，避免够向马胸下方。
					mark+=(Vector3.UP*.066-right*.023)*aim_high*smoothstep(.82,.95,front)
				var live:Vector3=point+(low.lerp(high,aim_high)-mount.model.global_position)
				mark=mark.lerp(live,lerpf(smoothstep(.74,.95,front),smoothstep(.97,.999,front),aim_high))
				if _twin_spears:
					# 正迎时枪尖挑马颊，两马交错时收肘贴近颈侧。用对方真实颈骨
					# 计算枪尖落处，双刀更靠近刀柄的刃腹仍走原先的横扫路径。
					var joint:Transform3D=mount.model.joint("Neck")
					var neck_tip:=joint*Vector3(-.044,.537,.209)
					var pass_by:=smoothstep(.74,.92,front)*(1.-aim_high*smoothstep(.96,.995,front))
					mark=mark.lerp(point+(neck_tip-mount.model.global_position),pass_by)
		return mark
	var up:=(1.37 if _long else 1.408)*height
	if _tablet:up=1.59*height
	elif is_instance_valid(other) and other.visible and is_instance_valid(other.body) and is_instance_valid(other.body.rig):
		# 步卒对冲时会屈膝压肩。仍用原来的水平距离，垂直落点跟随上胸，
		# 避免刀刃从低头迎击的对手颈侧掠过。保持躯干的站立命中高度。
		var sk:Skeleton3D=other.body.rig
		var chest:=sk.find_bone(&"Chest")
		if chest>=0:
			var rest:=sk.get_bone_global_rest(chest).origin
			var now:=sk.get_bone_global_pose(chest).origin
			var drop:=(sk.global_basis*(rest-now)).y
			up-=clampf((drop-.012)*.54,.0,.076)
	# 短兵器尖端与实际可接触的刃口有偏移。攻击步卒时按各自刃形落在胸前，
	# 两式共用落点，不改变肩臂长度，也不改交马时的落点。
	var setback:=.073
	if _tip==TWIN:
		setback=.049
		up-=.022
	elif _tip==SABRE:
		setback=.057
		up-=.014
	elif _club:
		setback=.054
		up-=.012
	elif _tip==PAIR:
		setback=.062
		up-=.008
	return point+Vector3.UP*up-direction*setback-right*.025


# 第二式沿用实际命中游标。交锋前后让回原持械解算，收势在下一步前结束。
func _shape(actor,mount:Node3D,cursor:float,contact:float) -> void:
	_sweeping=actor.body.clip=="BasicStrike"
	var windup:=cursor/maxf(contact,.001)
	var release:=(cursor-contact)/maxf(1.-contact,.001)
	_wind=smoothstep(.017,.476,windup)*(1.-smoothstep(.476,.948,windup))
	_draw=smoothstep(.109,.509,release)*(1.-smoothstep(.509,.967,release))
	if mount:
		_origin=mount.global_position
		if _wide_blade:_saddle_axes=mount.global_basis.orthonormalized()


# 图鉴没有战斗单位，也不需要虚构目标。上次姿势在播放器采样前由调用者还原。
func preview(actor,t:float,contact:float=.53) -> void:
	if not _bind(actor):return
	var mount:Node3D=actor.mount if actor.display_mount else null
	_shape(actor,mount,t,contact)
	apply(mount!=null)


func prepare(actor,mount:Node3D,dt:float,alpha:float,alternate:bool=false) -> void:
	_blend=.0
	_protect=false
	_wind=.0
	_draw=.0
	_striking=false
	var u=actor.u
	if _yaw<=.0 and not should_prepare(u):return
	if not _bind(actor):return
	var enemy=u._pending_target
	var swinging:bool=u._lunge>.0 and is_instance_valid(enemy) and not u.is_ranged \
			and actor.body.clip in ["Attack","BasicStrike"] \
			and not actor.covered_swing and not actor.aboard and actor.special.is_empty() \
			and actor.cast_face<=.0 and actor.cast_clock<=.0 and actor.rush_left<=.0 and not u.dashing() \
			and u._charge_t<=.0 and u._cast_t<=.0 and u._channel_t<=.0 and u._stun_t<=.0
	var valid:bool=swinging and not enemy.is_building and not enemy.is_resource and not enemy.is_summon \
			and enemy.movement_profile=="land" and enemy.key!="war_elephant"
	var breaking:bool=u._charge_t>.0 or u.dashing() or actor.rush_left>.0 or actor.cast_face>.0 \
			or u._cast_t>.0 or u._channel_t>.0 or u._stun_t>.0
	if valid:
		_hold=.302
	elif breaking or actor.speed>10. or not is_instance_valid(u._target):
		_hold=.0
	else:
		_hold=maxf(.0,_hold-dt)
	# 脚步停稳后维持侧身，不在每次攻击冷却时反复把马摆回中央。
	var braced:bool=valid or _hold>.0 or (not breaking and u._combat_cool>4.5 and actor.speed<8. \
			and actor.body.clip=="Idle" and is_instance_valid(u._target) and not u._target.is_building \
			and u.position.distance_squared_to(u._target.position)<48.*48.)
	var target=enemy if valid else u._target
	var angle:float=u.saddle_angle(target) if is_instance_valid(target) and u.has_method("saddle_angle") else .0
	var approach:=.0
	if _tablet:
		if is_instance_valid(target) and not target.is_building and not target.is_resource \
				and not target.is_summon and target.movement_profile=="land" and target.key!="war_elephant":
			# 短笏要沿鞍侧贴近，趁最后几步先勒马让开正前方。
			if not valid and not breaking and actor.special.is_empty() and not actor.aboard:
				var stop:=31. if target.is_cavalry else 22.
				approach=1.-smoothstep(stop,stop+18.,u.position.distance_to(target.position))
	var goal:=angle if braced else angle*approach
	var rate:=4.75 if _tablet else 2.96
	# 离开普攻进入蓄势、冲刺时立即松开侧身约束，人和马同时转回行进方向。
	var recover:=7.8 if breaking else 1.96
	_yaw=move_toward(_yaw,goal,dt*(rate if goal>_yaw else recover))
	var contact:float=1.-u._hit_at
	var cursor:float=actor.body.elapsed/maxf(.00001,actor.body.duration)
	if valid:
		# 加速或挥击途中重新入镜时不能还在令枪尖指向马首。
		_yaw=maxf(_yaw,goal*smoothstep(.04,.89,cursor/maxf(.001,contact)))
	if _yaw>.00001:
		_heading=_body.rotation.y
		_turned=true
		_body.rotation.y=_heading+_yaw
		mount.basis=mount.basis*Basis(Vector3.UP,_yaw)
	if alternate and swinging and enemy.is_building:
		# 攻城沿用播放器时钟，首伤帧可能已经过了标准落点。按实际首伤帧
		# 再开始抽回，保证两式都不提前离开原姿势。
		var at:=minf(cursor,contact)
		if u._pending_done:
			if _siege_contact<.0:_siege_contact=cursor
			at=lerpf(contact,1.,clampf((cursor-_siege_contact)/maxf(.001,1.-_siege_contact),.0,1.))
		else:_siege_contact=-1.
		_shape(actor,mount,at,contact)
	else:
		_siege_contact=-1.
		if alternate and swinging:_shape(actor,mount,cursor,contact)
	if not valid:
		_end_sign=.0
		_last_victim=-1
		return
	_striking=true
	_mounted_target=enemy.is_cavalry
	_protect=_long
	if not alternate:
		_origin=mount.global_position
		if _wide_blade:_saddle_axes=mount.global_basis.orthonormalized()
	# Figure.step 已将本帧的伤害步映射到当前动画游标。直接沿用采样结果，
	# 避免再次消费 _contact_shown 而令同一帧二次推进。
	_relative=cursor-contact
	_blend=smoothstep(-.316,-.042,_relative)*(1.-smoothstep(.051,.348,_relative))
	if _twin_spears and _mounted_target:
		# 双枪先收肘再送枪，给转腕和上身前倾各留出时间。
		_blend=smoothstep(-.439,-.051,_relative)*(1.-smoothstep(.018,.357,_relative))
	if _blend<=.0001:
		_end_sign=.0
		return
	_mark=_aim(actor,enemy,alpha)
	_last_victim=enemy.entity_id
	_last_aim=_mark
	# 先从马颈外侧送出，再落向目标。长兵以刺为主，短兵有更大的斜劈幅度。
	var preparation:=1.-smoothstep(-.231,.0,_relative)
	var finish:=smoothstep(.0,.209,_relative)
	if _twin_spears and _mounted_target:preparation=1.-smoothstep(-.318,.0,_relative)
	var arc:=Vector3(-.111 if _long else -.285,.419 if _long else .498,-.296)
	var carry:=Vector3(.035 if _long else .143,-.163 if _long else -.287,.053)
	# 双刀斜击后向鞍外抽回，给交错的马颈和另一只持械手留出空间。
	if _mounted_target and _dual:carry.x=-.126
	if _wide_blade:carry.x=-.146
	_mark+=_body.global_basis.orthonormalized()*(arc*preparation+carry*finish)


# 只有双持举刀时才松开左手缰绳。鞍前弓的位置取自马模型 Saddle 的上缘。
# 左手放低后略迟一拍重新握住，防止绳子跟随刀柄从骑手面前抽过。
func rein_anchor(mount,palm:Vector3,dt:float) -> Vector3:
	if not _dual or (not _striking and _loose<=.0):return palm
	var seat:Vector3=mount.joint("Saddle").origin
	var frame:Basis=mount.global_basis.orthonormalized()
	var lift:float=(palm-seat).dot(frame.y)
	var loose:=smoothstep(.412,.624,lift) if _striking else .0
	_loose=maxf(loose,_loose-7.2*dt)
	return palm.lerp(seat+frame*Vector3(.034,.133,.338),_loose)


func _bend(i:int,turn:Basis) -> void:
	var joint:=_bones[i]
	var base:=_rig.get_bone_global_pose(_rig.get_bone_parent(joint)).basis.orthonormalized()
	var local:=base.transposed()*turn*base
	_rig.set_bone_pose_rotation(joint,(local.get_rotation_quaternion()*_rig.get_bone_pose_rotation(joint)).normalized())


static func _direct(pose:Basis,initial:Vector3,goal:Vector3) -> Basis:
	return Basis(Quaternion(initial.normalized(),goal.normalized()))*pose.orthonormalized()


func _place(i:int,base:Basis,next:Basis) -> void:
	var joint:=_bones[i]
	var local:=base.transposed()*next
	var q:=_rig.get_bone_pose_rotation(joint)
	var dest:=local.orthonormalized().get_rotation_quaternion()
	_rig.set_bone_pose_rotation(joint,q.slerp(dest,_blend).normalized())


func apply(seated:bool=true) -> void:
	var different:=_wind>.0001 or _draw>.0001
	if (_blend<=.0001 and not _protect and not different) or _saved or not is_instance_valid(_rig):return
	for i in _before.size():
		var q:=_rig.get_bone_pose_rotation(_bones[i])
		_before[i]=Vector4(q.x,q.y,q.z,q.w)
	_saved=true
	if _blend>.0001:
		_reach()
		if _edge_roll!=.0:
			# 沿腕到刀尖的轴送刃。击中部位不动，刀刃对准切入方向。
			var wrist:=_rig.get_bone_global_pose(_bones[5]).origin
			var tip:=_rig.get_bone_global_pose(_bones[WEAPON])*_tip
			var amount:=smoothstep(-.288,-.128,_relative)*(1.-smoothstep(.055,.289,_relative))
			_bend(5,Basis((tip-wrist).normalized(),_edge_roll*amount))
	if different:_second()
	if not seated:return
	# 攻城与图鉴没有贴身瞄点，随额外动作淡入避让，接触帧仍保留原姿势。
	var weight:=1. if _protect else maxf(_wind,_draw)
	if _wide_blade:_clear_saddle(weight)
	if _long:_clear_neck(weight)
	if _wide_blade and _striking:_clear_blade_arm()


# 青龙刀后半截很长。起手先抬肘让杆尾从肩甲外通过，再送刃。
# 两马交错时要向侧面架得更开，俯击步卒时则少抬一些。
func _clear_blade_arm() -> void:
	var lift:=smoothstep(-.492,-.221,_relative)*(1.-smoothstep(.203,.438,_relative))
	if lift<=.0001:return
	var shoulder:=_rig.get_bone_global_pose(_bones[3]).origin
	var wrist:=_rig.get_bone_global_pose(_bones[5]).origin
	# 绕肩腕连线摆肘，在腕部抵消这次旋转，手和兵器仍走原来的轨迹。
	var swivel:=Basis((wrist-shoulder).normalized(),-lift*(1.395 if _mounted_target else 1.18))
	_bend(3,swivel)
	_bend(5,swivel.transposed())
	# 蓄力时顺着腕至刀尖的轴转柄，刀尖不偏离。入刃前完全松开。
	var roll:=smoothstep(-.462,-.254,_relative)*(1.-smoothstep(-.229,-.10,_relative))
	if roll>.0001:
		var tip:=_rig.get_bone_global_pose(_bones[WEAPON])*_tip
		_bend(5,Basis((tip-wrist).normalized(),-roll*(1.195 if _mounted_target else .935)))


# 先在原动作的肩、肘上加力，再由原来的避鞍避颈过程校正。手指、兵器
# 挂点和髋部以下都不动。双持左臂提前架开，单持的空手继续牵缰。
func _second() -> void:
	var turn:=.127*_wind-.096*_draw
	var rock:=.058*_wind-.076*_draw
	_bend(0,Basis(Vector3.UP,turn*.42)*Basis(Vector3.RIGHT,-rock*.55))
	_bend(1,Basis(Vector3.UP,turn*.58)*Basis(Vector3.RIGHT,-rock*.45))
	_bend(2,Basis(Vector3.UP,-turn*.83)*Basis(Vector3.RIGHT,rock*.65))
	if _wide_blade:
		# 青龙刀第二式沉肩横斩。抬肘的同时压低刃口，让刀鐏先绕过鞍后。
		_bend(3,Basis(Vector3.BACK,-.53*_wind)*Basis(Vector3.UP,.15*_wind-.119*_draw) \
				*Basis(Vector3.RIGHT,.45*_wind+.082*_draw))
		_bend(4,Basis(Vector3.BACK,.61*_wind)*Basis(Vector3.RIGHT,.19*_wind-.226*_draw))
	elif _long:
		# 长枪和戟由肩上斜刺而下。原横扫回摆较高，压低枪口从马颈外侧收回。
		var sweep:=.22 if _sweeping else .119
		var pitch:=.18 if _sweeping else .082
		var elbow:=.1 if _sweeping else -.226
		_bend(3,Basis(Vector3.UP,-.388*_wind-sweep*_draw)*Basis(Vector3.RIGHT,-.339*_wind+pitch*_draw))
		_bend(4,Basis(Vector3.RIGHT,-.108*_wind+elbow*_draw))
	elif _dual:
		_bend(3,Basis(Vector3.UP,-.384*_wind-.156*_draw)*Basis(Vector3.RIGHT,-.301*_wind))
		_bend(4,Basis(Vector3.RIGHT,-.149*_wind-.231*_draw))
		_bend(6,Basis(Vector3.UP,.203*_wind+.296*_draw)*Basis(Vector3.RIGHT,-.169*_wind-.258*_draw))
		_bend(7,Basis(Vector3.RIGHT,-.147*_wind-.099*_draw))
	else:
		var lift:=(.216 if _tablet else .442)*_wind
		_bend(3,Basis(Vector3.UP,-.345*_wind-.221*_draw)*Basis(Vector3.RIGHT,-lift))
		_bend(4,Basis(Vector3.RIGHT,-.149*_wind-.204*_draw))


# 起刀时刀尾先向后落，举过鞍桥后才向上翻。按随坡倾斜的坐骑坐标判断，
# 只把尚未越鞍的刀尾从腕部向外拨出，手掌、柄长与原动画的握法不变。
func _clear_saddle(weight:float) -> void:
	var local:=_saddle_axes.transposed()
	var tail:=local*(_rig.to_global(_rig.get_bone_global_pose(_bones[WEAPON])*GUAN_BUTT)-_origin)
	if tail.x<=-.505 or tail.y>=2.15:return
	var wrist:=local*(_rig.to_global(_rig.get_bone_global_pose(_bones[5]).origin)-_origin)
	var axis:=tail-wrist
	var yz:=Vector3(.0,axis.y,axis.z)
	if yz.length_squared()<.001:return
	var out:=axis.x-(tail.x+.505)*(1.-smoothstep(1.765,2.15,tail.y))
	var next:=Vector3.RIGHT*out+yz.normalized()*sqrt(maxf(.0,axis.length_squared()-out*out))
	var correction:=Quaternion(axis.normalized(),next.normalized())
	var turn:=Basis(Quaternion.IDENTITY.slerp(correction,weight) if weight<1. else correction)
	var frame:=_rig.global_basis.orthonormalized().transposed()*_saddle_axes
	_bend(5,frame*turn*frame.transposed())


# 步战横扫的起手及回摆有时会让长杆穿过马颈。用枪尖相对坐骑的位置，
# 在低于头顶时把整条持械臂收向外侧。抡到高处时不约束原来的圆弧。
func _clear_neck(weight:float) -> void:
	var inverse:=_rig.global_basis.orthonormalized().transposed()
	var blade:=_rig.get_bone_global_pose(_bones[WEAPON])*_tip
	var end:=inverse*(_rig.to_global(blade)-_origin)
	# 青龙刀的刃腹比枪头离中轴更远，回刀要让过马口与嚼子。
	var margin:=.481 if _wide_blade else .322
	if end.x<=-margin or end.y>=3.261:return
	var upper:=_rig.get_bone_global_pose(_bones[3]).origin
	var start:=inverse*(_rig.to_global(upper)-_origin)
	var path:=end-start
	var distance:=Vector2(path.x,path.z).length()
	if distance<.12:return
	var limit:=asin(clampf((-margin-start.x)/distance,-.891,.891))
	var turn:=clampf(atan2(path.x,path.z)-limit,.0,1.03)
	turn*=smoothstep(-margin,-.365 if _wide_blade else -.166,end.x)*(1.-smoothstep(2.354,3.261,end.y))
	if turn>.0001:_bend(3,Basis(Vector3.UP,-turn*weight))


func _reach() -> void:
	var lean:=_blend*(1. if _long else 1.41)
	var twist:=.18 if _club and _mounted_target else .109
	if _tablet:
		# 在两匹马之间从鞍侧俯身，以肩带肘，短笏保持原长。
		lean=(1.82+.225*_pursuit if _mounted_target else 1.64)*_blend
		twist=-.035 if _mounted_target else .0
	_bend(0,Basis(Vector3.BACK,.111*lean)*Basis(Vector3.RIGHT,.176*lean))
	_bend(1,Basis(Vector3.BACK,.084*lean)*Basis(Vector3.RIGHT,.117*lean)*Basis(Vector3.UP,twist*lean))
	_bend(2,Basis(Vector3.RIGHT,-.122*lean)*Basis(Vector3.BACK,-.091*lean))
	if _tablet:_bend(2,Basis(Vector3.UP,(-.41 if _mounted_target else -.28)*_blend))
	var shoulder:=_rig.get_bone_global_pose(_bones[3])
	var elbow:=_rig.get_bone_global_pose(_bones[4])
	var wrist:=_rig.get_bone_global_pose(_bones[5])
	var tip:=_rig.get_bone_global_pose(_bones[WEAPON])*_tip
	var goal:=_rig.to_local(_mark)
	var offset:=goal-shoulder.origin
	var dist:=offset.length()
	if dist<.153:return
	var path:=offset/dist
	var first:=elbow.origin-shoulder.origin
	var second:=wrist.origin-elbow.origin
	var blade:=tip-wrist.origin
	var a:=first.length()
	var b:=second.length()
	var reach:=blade.length()
	# 仅解算腕部时在弯刃上内移瞄点，武器的实际刀尖仍参与马首避让。
	if _wide_blade:reach*=1.-.30*_blade_draw
	# 两个球面分别约束肩到手、手到刃端。近身收肘，最远处仍留肘弯。
	# 解算只旋转原骨骼，保留武器相对手掌的姿态和原骨长。
	# 近距离交马时短刀从胸甲外侧递出，避免收肘过深让刀身穿过肩甲。
	var outside_armor:=_mounted_target and (_tip==SABRE or (_tip==TWIN and not _twin_spears))
	# 青龙刀近身时先沉腕，再从身体外侧架起长柄，不能让手腕缩回到肩后。
	var minimum:=.70 if _wide_blade else .76 if outside_armor else .457
	var pull:=clampf(dist-reach+.075,(a+b)*minimum,a+b-.009)
	var behind:=-pull*.53 if _wide_blade else -pull
	var along:=clampf((dist*dist+pull*pull-reach*reach)/(2.*dist),behind,pull)
	var outside:=Vector3(-1.,-.10 if _wide_blade else .229,.03)
	var lateral:=(outside-path*outside.dot(path)).normalized()
	var grip:=shoulder.origin+along*path+lateral*sqrt(maxf(.0,pull*pull-along*along))
	var extension:=(grip-shoulder.origin).normalized()
	var pole:=Vector3(-.981,-.757,-.64)+.233*first.normalized()
	var bend:=(pole-extension*pole.dot(extension)).normalized()
	var forward:=(pull*pull+a*a-b*b)/(2.*pull)
	var hinge:=shoulder.origin+forward*extension+sqrt(maxf(.000001,a*a-forward*forward))*bend
	var upper:=_direct(shoulder.basis,first,hinge-shoulder.origin)
	var lower:=_direct(elbow.basis,second,grip-hinge)
	var hand:=_direct(wrist.basis,blade,goal-grip)
	var parent:=_rig.get_bone_global_pose(_rig.get_bone_parent(_bones[3])).basis.orthonormalized()
	if _wide_blade or _steady_arm or (_mounted_target and _steady_crossing):
		# 近身侧刺时，肩和肘分别取最短弧会在半圈附近突然翻腕。用同一骨架
		# 坐标系插值三段，再换回父骨空间，换人、打断与换模型都不继承旧姿势。
		upper=shoulder.basis.orthonormalized().slerp(upper,_blend)
		lower=elbow.basis.orthonormalized().slerp(lower,_blend)
		hand=wrist.basis.orthonormalized().slerp(hand,_blend)
		_rig.set_bone_pose_rotation(_bones[3],(parent.transposed()*upper).orthonormalized().get_rotation_quaternion())
		_rig.set_bone_pose_rotation(_bones[4],(upper.transposed()*lower).orthonormalized().get_rotation_quaternion())
		_rig.set_bone_pose_rotation(_bones[5],(lower.transposed()*hand).orthonormalized().get_rotation_quaternion())
		return
	_place(3,parent,upper)
	_place(4,upper,lower)
	_place(5,lower,hand)
