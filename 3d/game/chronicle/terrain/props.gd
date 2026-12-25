extends Node3D
## Dynamic campaign props. Read-only adapter for the battle ledger, no save fields or
## collision objects. sync() follows Figure.step so the skeleton pose is already sampled.
const Draft=preload("res://chronicle/terrain/defense_plan.gd")
const Appearance=preload("res://chronicle/scenarios/appearance.gd")
const ScenarioJoinery=preload("res://chronicle/terrain/scenario_joinery.gd")
const Labor=preload("res://chronicle/terrain/labor.gd")
const Transport=preload("res://chronicle/core/huangnigang_transport.gd")
const Goods=preload("res://chronicle/terrain/baggage.gd")
const Mark=preload("res://chronicle/terrain/standards.gd")
const Hands=preload("res://chronicle/terrain/porter.gd")
const Ink=preload("res://ui/ink.gd")
const CART_STEP:=1.468
const WAGON_WHEEL:=.418

class Piece extends Node3D:
	var frame:MeshInstance3D
	var cargo:MeshInstance3D
	var shoe:MeshInstance3D
	var wheels:Array[MeshInstance3D]=[]
	var hang:Array[MeshInstance3D]=[]
	var cords:Array[MeshInstance3D]=[]
	var seen:=-1
	var arrived:=false
	var id:=""
	var contents:=""
	var last:=Vector2.ZERO
	var angle:=.0
	var heading:=.0
	var wanted:=.0
	var before:=Vector2.ZERO
	var goal:=Vector2.ZERO
	var physics_tick:=-1
	var pitch:=.0
	var load:=.0
	var sway:=.0
	var anchor:=Vector3.ZERO
	var dist:=-1.
	var transfer:=.0
	var fade:=.0
	var from:=Transform3D.IDENTITY
	var borne:=false
	var at_hand:=false
	var roll:=.0

var labor:Labor
var stage
var b
var region
var pieces:={}
var geometry:={}
var bindings:={}
var held:={}
var tick:=0
var dt:=.0
var chapter1:=false
var _aliases:Dictionary={}
var _scenario:=false
var wood:ShaderMaterial

func setup(host) -> void:
	assert(is_inside_tree() and not stage)
	stage=host
	b=stage.battle
	_aliases=Appearance.table(b)
	_scenario=Appearance.active(b)
	region=stage.region
	chapter1=b.level.id()=="level1" and "jujube_carts" in b.level and "empty_cargo" in b.level
	# Shoulder props sit beside a designated character. They must not cut themselves
	# away when the canopy mask opens around that very same character.
	wood=region._material(region.WOOD,region.geo.sight)
	if region.field.defense:
		labor=Labor.new()
		labor.name="采办与木作"
		add_child(labor)
		labor.setup(stage)

func handles(u) -> bool:
	var skin:String=u.key if _aliases.is_empty() else Appearance.model(u,_aliases)
	return skin in ["treasure_cart","siege_ram","siege_cata"]

func dimensions(u) -> Vector2:
	match Appearance.model(u,_aliases):
		"siege_ram","siege_cata":
			return Vector2(1.063,2.73)
		"treasure_cart":
			var p:Piece=bindings.get(u.entity_id)
			if p and p.borne:return Vector2(.662,1.684)
			return Vector2(.772,1.131)
	return Vector2.ZERO

func anchor(u) -> Vector3:
	var p:Piece=bindings.get(u.entity_id)
	return p.anchor if p and p.visible else region.world(u.position)

func _mesh(key:String) -> Mesh:
	if key in geometry:
		return geometry[key]
	var k:=Mark.new()
	var result:Mesh
	match key:
		"PackedCart":result=ScenarioJoinery.new().cart()
		"Wheel":result=k.wheel()
		"Frame":result=k.carriage()
		"Stand":result=k.rest()
		"Dates":result=k.date_cart()
		"Discard":result=k.discarded()
		"Single":result=k.packed(false)
		"Pair":result=k.packed(true)
		"Yoke":result=k.yoke()
		"Hamper":result=k.pendant(false)
		"Cords":result=k.harness()
		"Pail":result=k.pendant(true)
		"A":result=k.wine(true)
		"B":result=k.wine(false)
		"Bowls":result=k.bowls()
		"Pennant":result=region.settlement._shape("Pennant")
		"WardStandard":result=preload("res://chronicle/effects/craft.gd").standard()
		"Tack":result=k.tack()
		_:
			if key.begins_with("siege_"):
				result=k.wagon(key.begins_with("siege_cata"),int(key.right(1)))
			elif key in Mark.INKS:
				if key.begins_with("trap_") and region.field.defense:
					result=region.settlement._shape(key)
				else:
					result=k.marker(key,key.begins_with("trap_"))
			else:
				push_error("Unknown prop mesh "+key)
	geometry[key]=result
	return result

func _attach(parent:Node3D,key:String,offset:=Vector3.ZERO,k:=1.,mat:Material=null) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=key
	part.mesh=_mesh(key)
	part.position=offset
	part.scale=Vector3.ONE*k
	part.material_override=mat if mat else wood
	part.layers=5
	parent.add_child(part)
	return part

func _text(parent:Node3D,text:String,center:Vector3,size:float,reverse:=false) -> void:
	var label:=Label3D.new()
	label.text=text
	label.font=Ink.face(1)
	label.font_size=72
	label.outline_size=2
	label.pixel_size=size/72.
	label.modulate=Color("edd7a1")
	label.double_sided=false
	label.position=center
	label.rotation.y=PI if reverse else .0
	label.visibility_range_end=22.
	label.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(label)

func _piece(key:String) -> Piece:
	var p:Piece=pieces.get(key)
	if not p:
		p=Piece.new()
		p.name=key
		p.id=key
		add_child(p)
		pieces[key]=p
	p.seen=tick
	return p

func _in_view(point:Vector2,faction:int) -> bool:
	return faction==0 or not b.fog or b.is_visible_world(point)

func _figure(actor):
	if is_instance_valid(actor):
		var f=stage.people.get(actor.entity_id)
		if f and f.visible and f.body and f.body.rig and f.body.rig.is_inside_tree():
			return f
	return null

func _yaw(actor) -> float:
	match actor.animation_direction:
		"ne":return PI
		"nw":return -PI*.5
		"sw":return .0
	return PI*.5

func _basis(point:Vector3,yaw:float) -> Basis:
	var up:Vector3=region.normal_at(Vector2(point.x,point.z))
	var across:=up.cross(Vector3(sin(yaw),.0,cos(yaw))).normalized()
	return Basis(across,up,across.cross(up))

func _place(p:Piece,where:Vector2,yaw:=.0,level:=false) -> void:
	p.anchor=region.world(where)
	p.position=p.anchor
	p.basis=Basis(Vector3.UP,yaw) if level else _basis(p.anchor,yaw)

func _step_cart(p:Piece,point:Vector3,yaw:float,radius:float,width:float) -> void:
	# Sample both contact patches instead of placing a level axle through a slope.
	var q:=Vector2(point.x,point.z)
	var right:=Vector2(cos(yaw),-sin(yaw))
	var port:float=region.ground(q-right*width)
	var starboard:float=region.ground(q+right*width)
	var roll:=clampf(atan2(starboard-port,2.*width),-.335,.335)
	p.anchor=Vector3(q.x,(port+starboard)*.5,q.y)
	p.basis=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,roll)
	p.position=p.anchor+Vector3.UP*radius
	var delta:=q-p.last
	if p.arrived and delta.length_squared()<9.:
		p.angle=wrapf(p.angle+delta.dot(Vector2(sin(yaw),cos(yaw)))/radius,-PI,PI)
	p.last=q
	p.arrived=true
	p.heading=yaw

func _grip_owner(person,one_hand:=false) -> void:
	if person.body.clip not in ["Idle","Rest","Walk","Run"]:
		return
	var rig:Skeleton3D=person.body.rig
	var slot:=rig.find_bone("Ritual")
	if slot<0:
		return
	var id:=rig.get_instance_id()
	if not held.has(id):
		var joints:={}
		# Snapshot only the driven joints for the short release back into locomotion.
		for suffix:String in ([".L"] if one_hand else [".L",".R"]):
			for part:String in ["UpperArm","Forearm","Hand","Fingers"]:
				var joint:=rig.find_bone(part+suffix)
				if joint>=0:
					joints[joint]=rig.get_bone_pose_rotation(joint)
		held[id]={"rig":weakref(rig),"body":weakref(person.body),"slot":slot,
				"scale":rig.get_bone_pose_scale(slot),"joints":joints,"taper":1.}
	held[id].tick=tick
	# The field models combine carried accessories with the body's single skinned
	# surface. Temporarily vacate the hand socket while it is holding a real prop.
	rig.set_bone_pose_scale(slot,Vector3.ONE*.001)

func _restore(all:=false) -> void:
	for id:int in held.keys():
		var state:Dictionary=held[id]
		var rig:Skeleton3D=state.rig.get_ref()
		var body=state.body.get_ref()
		if not rig or not body:
			held.erase(id)
			continue
		if not all and state.tick==tick:
			state.taper=1.
			for joint:int in state.joints:
				state.joints[joint]=rig.get_bone_pose_rotation(joint)
			continue
		if not all and body.clip in ["Idle","Rest","Walk","Run"]:
			state.taper=maxf(.0,state.taper-6.64*dt)
			var ease:=smoothstep(.0,1.,state.taper)
			for joint:int in state.joints:
				var fresh:=rig.get_bone_pose_rotation(joint)
				rig.set_bone_pose_rotation(joint,fresh.slerp(state.joints[joint],ease))
			if state.taper>.0:
				continue
		if rig.get_bone_pose_scale(state.slot).length_squared()<.0001:
			rig.set_bone_pose_scale(state.slot,state.scale)
		held.erase(id)

func _slope_angle(hand_height:float,axle:float) -> float:
	var grip:=Goods.GRIP
	var r:=Vector2(grip.y,grip.z).length()
	return clampf(asin(clampf((hand_height-axle)/r,-.98,.98))-atan2(grip.y,-grip.z),-.28,.422)

func _cart(index:int,loaded:bool,bundle,actor,body) -> void:
	if not is_instance_valid(body):
		return
	var pushing:bool=is_instance_valid(actor) and actor.hp>.0 and actor.story_outcome.is_empty()
	if pushing and not stage.in_sight(actor):
		return
	if not pushing and loaded and not stage.in_sight(bundle):
		return
	if not pushing and not loaded and not body.visible:
		return
	var p:=_piece("Cart"+str(index))
	if not p.frame:
		p.frame=_attach(p,"Frame")
		p.shoe=_attach(p.frame,"Stand")
		for s:float in Goods.SIDES:
			p.wheels.append(_attach(p,"Wheel",Vector3.RIGHT*Goods.TRACK*s))
		p.heading=PI+.24*sin(index*2.917)
		p.pitch=-.117
	var contents:="Dates"
	if loaded:
		contents="Pair" if Transport.weight(index)==2 else "Single"
		bindings[bundle.entity_id]=p
	if p.contents!=contents:
		if not p.cargo:
			p.cargo=_attach(p.frame,contents)
		else:
			p.cargo.mesh=_mesh(contents)
		p.contents=contents
	var f=_figure(actor) if pushing else null
	var center:Vector3=region.world(body.position)
	var yaw:=p.heading
	var contact:=false
	var hand_height:=center.y+1.02
	if pushing:
		yaw=f.heading if f else _yaw(actor)
		var basis0:=Basis(Vector3.UP,yaw)
		var start:Vector3=f.position if f else region.world(actor.position)
		# Keep a cart that is still following its approach route at the scene's own
		# position. Clamp the visual axle at impassable edges without moving the unit.
		if loaded or center.distance_to(start)<2.745:
			var span:=Hands.bone(f,"Neck").origin.y-start.y if f else 1.517
			hand_height=start.y+span*.687
			var reach:=CART_STEP
			# Recompute reach as the bed tips. On the downslope of Huangni Ridge
			# otherwise a level-length offset would leave wrists 20 cm off the grips.
			for attempt in 3:
				var projected:=start+basis0.z*reach
				var floor_y:float=region.ground(Vector2(projected.x,projected.z))
				var pitch:=_slope_angle(hand_height,floor_y+Goods.WHEEL)
				var handle:=Basis(Vector3.RIGHT,pitch)*Goods.GRIP
				reach=clampf(.325-handle.z,1.09,1.609)
			var proposed:=start+basis0.z*reach
			var logical:=Vector2(proposed.x,proposed.z)*16.
			if not b.map.is_open_world(logical,"land"):
				logical=b.map.limit_displacement(actor.position,logical,"land")
			center=region.world(logical)
			contact=Vector2(center.x-proposed.x,center.z-proposed.z).length()<.148
	_step_cart(p,center,yaw,Goods.WHEEL,Goods.TRACK)
	p.load=minf(1.,p.load+dt*7.83) if contact else .0
	p.at_hand=contact
	p.borne=pushing
	p.shoe.visible=not pushing
	var grip:=Goods.GRIP
	var angle:=-.117
	if pushing:
		angle=_slope_angle(hand_height,p.position.y)
	p.pitch=angle if contact else lerp_angle(p.pitch,angle,1.-exp(-dt*16.))
	p.frame.rotation.x=p.pitch
	if loaded:
		# Wheel phase belongs to the source vehicle and survives relay and delivery.
		p.angle=actor._tribute_wheel_angle if pushing else bundle._tribute_wheel_angle
	for wheel in p.wheels:
		wheel.rotation.x=p.angle
	p.dist=-1.
	if f and contact:
		_grip_owner(f)
		for s:float in Goods.SIDES:
			var target:=p.frame.to_global(grip*Vector3(s,1.,1.))
			p.dist=maxf(p.dist,Hands.place(f,s,target,false,smoothstep(.0,1.,p.load)))

func _porter(p:Piece,point:Vector2,actor,wine:bool,yaw:float) -> void:
	if not p.frame:
		p.frame=_attach(p,"Yoke")
		for s:float in Goods.SIDES:
			var loop:=Goods.PENDANT*Vector3(1.,1.,s)
			p.hang.append(_attach(p.frame,"Pail" if wine else "Hamper",loop))
			if not wine:p.cords.append(_attach(p.frame,"Cords",loop))
	var f=_figure(actor)
	p.dist=-1.
	var opacity:=.0
	if is_instance_valid(actor):
		var base:Vector3=f.position if f else region.world(actor.position)
		var heading:float=f.heading if f else _yaw(actor)
		var axis:=Basis(Vector3.UP,heading)
		p.anchor=base
		p.borne=true
		p.position=Hands.shoulder(f) if f else base+axis*Vector3(.163,1.468,.0)
		var stride:float=clampf(f.speed/76.,.0,1.) if f else .0
		var phase:float=TAU*f.body.elapsed/maxf(f.body.duration,.1) if f else .0
		var turn:=clampf(angle_difference(p.heading,heading),-.31,.31) if p.arrived else .0
		p.heading=heading
		p.arrived=true
		p.sway=lerpf(p.sway,turn,1.-exp(-12.*dt))
		p.basis=axis*Basis(Vector3.RIGHT,.019+(.014+.059*stride)*sin(phase-.39))
		p.roll=(.012+.081*stride)*sin(phase-1.14)
		if f:
			_grip_owner(f,true)
			p.dist=Hands.place(f,1.,p.to_global(Vector3(0.,-.017,.376)),true)
	else:
		if p.borne:
			p.from=p.transform
			p.transfer=1.
		p.borne=false
		p.transfer=maxf(.0,p.transfer-dt*2.64)
		_place(p,point,yaw)
		p.position+=p.basis.y*(Goods.BOX_HEIGHT-Goods.PENDANT.y+.051)
		if p.transfer>.0:
			var k:=smoothstep(.0,1.,p.transfer)
			var gap:=(p.position-p.from.origin)*Vector3(1.,.0,1.)
			if gap.length_squared()>1.85*1.85:
				# Cargo and escort have separate destinations in the original map.
				# Lower the yoke in place and dissolve across that cut, never fly a
				# load at high speed through other characters to close the distance.
				opacity=1.-smoothstep(.034,.254,absf(p.transfer-.5))
				if p.transfer>.5:
					p.transform=p.from
					p.position.y-=.354*(1.-smoothstep(.5,1.,p.transfer))
				else:
					p.position.y+=.047*sin(k*PI)
			else:
				p.transform=p.transform.interpolate_with(p.from,k)
				p.position.y+=.128*sin(k*PI)
		p.sway*=p.transfer
		p.roll*=p.transfer
	if not is_equal_approx(opacity,p.fade):
		p.fade=opacity
		p.frame.transparency=opacity
		for part in p.hang:part.transparency=opacity
		for part in p.cords:part.transparency=opacity
	var slack:=.0 if p.borne or wine else 1.-smoothstep(.0,.463,p.transfer)
	var lift:=(Goods.DROP-Goods.BOX_HEIGHT-.035)*slack
	p.position+=p.basis.y*(Goods.DROP-Goods.BOX_HEIGHT-.035-lift)*(.0 if p.borne else 1.-smoothstep(.0,1.,p.transfer))
	for i in p.hang.size():
		var pitch:=-p.rotation.x+p.roll*(1.-.21*i)
		p.hang[i].rotation=Vector3(pitch,.0,(1.-2.*i)*p.sway*.49) if p.borne else Vector3.ZERO
		if not wine:
			p.hang[i].position.y=Goods.PENDANT.y+lift
			p.cords[i].rotation=p.hang[i].rotation
			p.cords[i].scale.y=1.-lift/(Goods.DROP-Goods.BOX_HEIGHT)

func _convoy() -> void:
	var level=b.level
	var moving:bool=level.st==level.MARCH and not b.mission.has_event("convoy_rested")
	for i in level.bundles.size():
		var unit=level.bundles[i]
		var group:=Transport.cart_for_load(i)
		if not is_instance_valid(unit) or group in level.cargo_ready or not stage.in_sight(unit):
			continue
		var guard=level.convoy[i+1] if moving and i+1<level.convoy.size() else null
		if is_instance_valid(guard) and b.fog and not stage.in_sight(guard):
			continue
		if not is_instance_valid(guard) or guard.key!="jun_han" or guard.hp<=0.:
			guard=null
		var p:=_piece("Burden"+str(i))
		_porter(p,unit.position,guard,false,PI*.5+.13*sin(i*2.41))
		bindings[unit.entity_id]=p
	for i in mini(Transport.CART_COUNT,level.bundles.size()):
		var unit=level.bundles[i]
		var loaded:bool=level.cargo_ready.get(i,false)
		var actor=level.cargo.get(i) if loaded else level.empty_cargo.get(i)
		var dates=level.jujube_carts[i] if i<level.jujube_carts.size() else null
		_cart(i,loaded,unit,actor,unit if loaded else dates)
	var bai=b.find_unit("bai_sheng")
	if is_instance_valid(bai) and bai.get_meta("carrying_wine",false) and stage.in_sight(bai):
		_porter(_piece("WineYoke"),bai.position,bai,true,.0)

func _wagon(unit) -> void:
	if not stage.in_sight(unit) or unit._dying:
		return
	var source:=Appearance.model(unit,_aliases)
	var key:=source+str(unit.faction)
	var p:=_piece(key+"_"+str(unit.entity_id))
	bindings[unit.entity_id]=p
	if not p.frame:
		p.frame=_attach(p,key)
		for s:float in Goods.SIDES:
			for z:float in Goods.SIDES:
				p.wheels.append(_attach(p,"Wheel",Vector3(s*.838,WAGON_WHEEL,z*.781),WAGON_WHEEL/Goods.WHEEL))
		var pennon:=_attach(p.frame,"Pennant",Vector3(-.519,2.59,-.981),.628,region.cloth[1 if unit.faction==0 else 0])
		pennon.extra_cull_margin=.73
		for sign_z:float in Goods.SIDES:
			_text(p.frame,"石" if source=="siege_cata" else "冲",Vector3(.0,.877,1.221*sign_z),.232,sign_z<.0)
		p.heading=_yaw(unit)
		p.wanted=p.heading
		p.before=unit.position
		p.goal=unit.position
	var frame:=Engine.get_physics_frames()
	var slide=stage.stampede.active(unit)
	if frame!=p.physics_tick or p.goal!=unit.position:
		p.physics_tick=frame
		p.before=p.goal
		p.goal=unit.position
		var motion:=p.goal-p.before
		if motion.length_squared()>24.*24.:
			p.before=p.goal
			motion=Vector2.ZERO
		if slide:motion=unit.motion_step if unit.walking_route() else Vector2.ZERO
		if motion.length_squared()>.0001:
			p.wanted=atan2(motion.x,motion.y)
		elif is_instance_valid(unit._target) and (not slide or unit._lunge>.0):
			var direction:Vector2=unit._target.position-unit.position
			if direction.length_squared()>1.:
				p.wanted=atan2(direction.x,direction.y)
	var steering:float=slide.steer() if slide and unit._lunge<=.0 else 1.
	var yaw:=lerp_angle(p.heading,p.wanted,1.-exp(-dt*6.94*steering))
	var show:=p.before.lerp(p.goal,Engine.get_physics_interpolation_fraction())
	var point:Vector3=region.world(stage.stampede.position(unit,show))
	_step_cart(p,point,yaw,WAGON_WHEEL,.838)
	p.position=point
	p.basis=_basis(point,yaw)
	p.frame.rotation.x=clampf(unit._lunge,.0,1.)*.071
	for wheel in p.wheels:
		wheel.rotation.x=p.angle

func _same_banner(fx,key:String,spot:Vector2)->bool:
	return is_instance_valid(fx) and fx is SagaBattle.WardFx and not fx.is_queued_for_deletion() \
		and fx.banner_kind==key and fx.position==spot

func _banner(record:Dictionary,key:String,id:String)->void:
	var blue:=key=="loyalty"
	var spot:Vector2=record.pos+(Vector2(-10.,10.) if blue else Vector2(10.,-10.))
	# Props syncs before Signals installs this frame's effects. Check both
	# queues so the original ward never acquires a second pole on insertion.
	var cues=stage.get("cues")
	if cues and cues.seen(record.pos):
		for fx in cues.pending:
			if _same_banner(fx,key,spot):return
		for area in cues.rituals.fields.values():
			if area.flag and _same_banner(area.source,key,spot):return
	# A restored ward can outlive its presentation event. Use the same cloth
	# and the original visual offset without moving the actual aura centre.
	var p:=_piece(id)
	if not p.frame:
		var cloth:=ShaderMaterial.new()
		cloth.shader=preload("res://chronicle/effects/vow.gdshader")
		cloth.set_shader_parameter("loyal",blue)
		cloth.set_shader_parameter("dye",Color("265796") if blue else Color("e6b235"))
		p.frame=_attach(p,"WardStandard",Vector3.ZERO,1.,cloth)
		p.frame.extra_cull_margin=.7
		_place(p,spot,.06,true)
	p.load+=dt
	p.frame.material_override.set_shader_parameter("age",p.load)
	p.frame.scale.y=maxf(.012,smoothstep(.0,.23,p.load)*smoothstep(.0,.21,record.t))

func _effect_mark(record:Dictionary,key:String,id:String,stake:bool,layout:=Vector3(.0,1.,.0)) -> void:
	if not _in_view(record.pos,int(record.get("ally",record.get("owner",1)))):
		return
	if key in ["loyalty","righteous"]:
		_banner(record,key,id)
		return
	var p:=_piece(id)
	if not p.frame:
		p.frame=_attach(p,key)
		var h:=.545 if stake else 1.516
		for s:float in Goods.SIDES:
			_text(p.frame,Mark.CHARS.get(key,""),Vector3(.0,h,.169*s),.19,s<.0)
	var pos:Vector2=record.pos+Vector2(layout.x,layout.z)*16.
	_place(p,pos,-.22,not (stake and region.field.defense))
	var growth:=.0
	if stake:
		growth=smoothstep(.0,1.,1.-clampf(record.arm_t,.0,1.))
		p.frame.position.y=-.335*(1.-growth)
	else:
		p.load=minf(1.,p.load+dt*5.46)
		growth=minf(smoothstep(.0,1.,p.load),smoothstep(.0,.32,record.t))
		p.frame.position.y=-.547*(1.-growth)
	var height:float=(.658+.342*growth)*(.683+.317*layout.y)
	p.frame.scale=Vector3(layout.y,height,layout.y)

func _marks() -> void:
	for item:Dictionary in b._wards:
		var which:String=item.banner_kind if item.mode=="banner" else item.mode
		if item.t>.0 and which in Mark.INKS:
			_effect_mark(item,which,"Token"+str(item.aura_id)+which,false)
	var tiles:Dictionary={}
	for i in b._traps.size():
		var entry:Dictionary=b._traps[i]
		if entry.key not in Mark.INKS:continue
		var mark=entry.get("fx")
		var serial:int=mark.get_instance_id() if is_instance_valid(mark) else i
		if not region.field.defense or entry.owner!=SagaUnit.FACTION_LIANG:
			_effect_mark(entry,entry.key,entry.key+str(serial),true)
			continue
		var pos:Vector2=entry.pos
		if not tiles.has(pos):tiles[pos]=[]
		tiles[pos].append([entry,serial])
	for group:Array in tiles.values():
		for i in group.size():
			var entry:Dictionary=group[i][0]
			_effect_mark(entry,entry.key,entry.key+str(group[i][1]),true,Draft.cluster(group.size(),i))

func _wine_pair(id:String,center:Vector2) -> void:
	for i in 2:
		var key:="A" if not i else "B"
		var p:=_piece(id+key)
		var point:=center+Vector2(64.*i-32.,.0)
		if chapter1:
			point=b.map.cell_to_world(b.level.GOOD_WINE if not i else b.level.SALE_WINE)
		if not p.frame:
			p.frame=_attach(p,key)
			_text(p.frame,"甲" if not i else "乙",Vector3(.0,.277,.219),.157)
		_place(p,point,-.053,true)

func _story() -> void:
	for i in b.props.size():
		var art:Dictionary=b.props[i]
		var age:float=b.effect_clock-art.start
		if art.duration>=.0 and age>=art.duration:
			continue
		if b.fog and not b.is_visible_world(art.position):
			continue
		var name_key:String=art.key+str(i)
		if art.key=="wine_buckets":
			_wine_pair(name_key,art.position)
			continue
		var shape:String={"wine_bowls":"Bowls","broken_cavalry":"Tack","jujube_load":"Discard"}.get(art.key,"")
		if shape.is_empty():
			continue
		var p:=_piece(name_key)
		if not p.frame:
			p.frame=_attach(p,shape)
		_place(p,art.position,.461*sin(i*4.57))
		if shape=="Tack":
			var f:=clampf(age/maxf(.01,art.duration),.0,1.)
			p.frame.position.y=.121*absf(sin(13.*f))*exp(-9.*f)-.286*smoothstep(.68,1.,f)
			p.frame.rotation.z=.443*sin(16.*f)*exp(-6.*f)

func sync(delta:float) -> void:
	if not stage or not region.active:
		return
	dt=clampf(delta,.0,.133)
	tick+=1
	bindings.clear()
	wood.set_shader_parameter("night",maxf(.0,region.last_air.w))
	wood.set_shader_parameter("rain",maxf(.0,region.last_air.z))
	if chapter1:
		_convoy()
	if labor:labor.begin(stage.clock)
	for unit in b.units:
		if not is_instance_valid(unit) or unit.is_queued_for_deletion():continue
		if labor and unit.is_worker:labor.visit(unit)
		if not handles(unit):continue
		if Appearance.model(unit,_aliases)!="treasure_cart":
			_wagon(unit)
		elif _scenario and stage.in_sight(unit):
			var cart:=_piece("Cart"+str(unit.entity_id))
			if not cart.frame:cart.frame=_attach(cart,"PackedCart")
			_place(cart,stage.stampede.position(unit,unit.position),_yaw(unit))
			bindings[unit.entity_id]=cart
		elif not chapter1 and stage.in_sight(unit):
			var p:=_piece("Bundle"+str(unit.entity_id))
			_porter(p,stage.stampede.position(unit,unit.position),null,false,.0)
			bindings[unit.entity_id]=p
	if labor:labor.finish()
	_story()
	_marks()
	_restore()
	for key:String in pieces.keys():
		var p:Piece=pieces[key]
		if p.seen!=tick:
			p.hide()
			p.queue_free()
			pieces.erase(key)

func release() -> void:
	_restore(true)
	if labor:
		labor.release()
		labor.free()
		labor=null
	for p:Piece in pieces.values():
		p.hide()
		p.queue_free()
	pieces.clear()
	bindings.clear()
	geometry.clear()
	wood=null
	stage=null
	b=null
	region=null
