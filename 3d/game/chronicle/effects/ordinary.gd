extends RefCounted
## One ordinary arrow, from the last visible nock through confirmed impact.
## All flight arrows share a single indexed mesh, material and MultiMesh.
const MODEL=preload("res://models/effects/flight77.glb")
const SHADE=preload("res://chronicle/effects/flight77.gdshader")
const LENGTH:=.777
var source:Vector3
var offset:=Vector2.ZERO
var initial:=Vector3.ZERO
var shaft:=LENGTH
var heading:=Vector3.FORWARD
var tint:Color
var advance:=.0
var end:Vector2
var stop:Vector3
var victim:SagaUnit
var landed:int
var original_target:Vector2
var straight:=false
var balcony:=false

func release(host,p:SagaProjectile,start_y:float,color:Color)->void:
	tint=color
	original_target=p.target.position
	straight=p.position.distance_squared_to(p.launch_point)<.36
	source=Vector3(p.launch_point.x/16.,start_y,p.launch_point.y/16.)
	heading=Vector3(p._dir.x,.0,p._dir.y)
	# A restored projectile in mid-flight must never bind to the next
	# arrow on the shooter's bow. Fallbacks cover siege towers and fog.
	if p.position.distance_squared_to(p.launch_point)>.36 or not is_instance_valid(p.shooter):return
	if p.shooter.is_building:
		if is_instance_valid(host.stage.forts) and host.in_sight(p.shooter):
			var site=host.stage.forts.sites.get(p.shooter.entity_id)
			if is_instance_valid(site) and site.kind=="Tower" and is_instance_valid(site.house):
				_balcony(site.house)
		return
	var fig=host.stage.people.get(p.shooter.entity_id)
	if not is_instance_valid(fig) or not fig.is_visible_in_tree() or not fig.body or not fig._bow_draw:return
	if fig.body.clip not in ["BasicStrike","Attack"] or not host.stage.in_sight(p.shooter):return
	var rig:Skeleton3D=fig.body.rig
	var i:=rig.find_bone("Ritual")
	if i<0:return
	var grip:=rig.global_transform*rig.get_bone_global_pose(i)
	var shaft_axis:Vector3=(grip.basis*rig.get_bone_global_rest(i).basis.inverse()).z
	var size:=shaft_axis.length()
	if size<.67 or size>1.54 or shaft_axis.normalized().dot(heading)<.38:return
	var tip:=grip.origin+LENGTH*shaft_axis
	if tip.distance_squared_to(source)>4.:return
	shaft=LENGTH*size
	initial=shaft_axis/size
	offset=Vector2(tip.x-source.x,tip.z-source.z)*16.
	source=tip

# Stand inside a firing bay, clear of the corner posts and the central
# drum. The bow projects past the rail. Only the renderer uses this offset.
func _balcony(house:Node3D)->void:
	var aim:=house.global_basis.inverse()*heading
	var side:=Vector2(aim.x,aim.z)
	var span:=maxf(absf(side.x),absf(side.y))
	if span<.001:return
	side*=.64/span
	if absf(side.x)>=absf(side.y):side.x=signf(side.x)*1.56
	else:side.y=signf(side.y)*1.56
	var mouth:=house.to_global(Vector3(side.x,3.54,side.y))
	offset=Vector2(mouth.x-source.x,mouth.z-source.z)*16.
	source=mouth
	balcony=true

static func target_at(host,u:SagaUnit)->Vector3:
	var at:Vector3=host.region.world(u.position,u.movement_profile=="water")
	at.y+=1.19 if u.is_building else (1.67 if u.is_cavalry else 1.16)
	return at

static func contact_visible(host,u:SagaUnit)->bool:
	# The collision signal follows damage. A lethal hit has already removed
	# the figure from the stage, but must still respect unit concealment.
	if u.hp>.0 or not u.story_outcome.is_empty():return host.in_sight(u)
	if u.garrisoned or u.story_assistance_hidden():return false
	return u.faction!=SagaUnit.FACTION_GUAN or (u._invis_t<=.0 and not u.hidden_in_reeds)

static func chest(host,id:int,fallback:Vector3)->Vector3:
	var fig=host.stage.people.get(id)
	if is_instance_valid(fig) and fig.is_visible_in_tree() and fig.body:
		var spot:Vector3=fig.joint("Chest")
		if spot.distance_squared_to(fallback)<2.25:return spot
	return fallback

func draw(host,p:SagaProjectile,alpha:float,shots:MultiMesh,i:int,trails:MultiMesh,j:int)->bool:
	if not host.in_sight(p.target):return false
	# Interpolate the NEXT segment of a visible shaft, starting at the
	# last nocked frame. p still owns steering, range and the hit test.
	var left:=p.position.distance_to(p.target.position)
	var contact:=maxf(advance,p.target.radius+6.)
	var last:=left<=contact
	var there:=p.target.position if last else p.position+p._dir*advance
	var point:=p.position.lerp(there,alpha)
	var rest:float=point.distance_to(p.target.position)
	var whole:=p._dist0
	var phase:=clampf(1.-rest/whole,.0,1.)
	# Spread the shorter/longer final collision step over the whole flight
	# only for stationary, unobstructed targets. Abandon prediction for good
	# on a turn. In-flight restores do not have the shooter's last draw.
	if straight and (advance<=.01 or original_target.distance_squared_to(p.target.position)>.0001):
		straight=false
	if straight:
		var travelled:=maxf(.0,whole-left)
		var steps:=1+maxi(0,ceili((left-contact)/advance))
		phase=clampf((travelled+alpha*advance)/(travelled+steps*advance),.0,1.)
		point=(p.launch_point+offset).lerp(original_target,phase)
	elif not offset.is_zero_approx():
		# Use the actual path length for the fade when the target retreats.
		var moved:=point.distance_to(p.launch_point)
		phase=moved/maxf(moved+rest,.001)
		point+=offset*(1.-phase)
	var goal:=target_at(host,p.target)
	if phase>.48:
		var actual:=chest(host,p.target.entity_id,goal)
		goal=goal.lerp(actual,smoothstep(.48,.92,phase))
		point+=Vector2(goal.x*16.-p.target.position.x,goal.z*16.-p.target.position.y)*phase
	# The chest offset can put the final rendered tip in a different cell.
	if host.battle.fog and not host.seen(point):return false
	var rise:=minf(.68,whole*.0026)
	var tip:Vector3=host.region.world(point)
	tip.y=maxf(tip.y+.29,lerpf(source.y,goal.y,phase)+sin(PI*phase)*rise)
	var tangent:=p._dir*whole/16.
	if balcony and straight:
		# Align the shaft with the trajectory from the actual bay, not
		# with the parallel ray from the collision centre of the tower.
		tangent=Vector2(goal.x-source.x,goal.z-source.z)
	var vertical:=goal.y-source.y+PI*cos(PI*phase)*rise
	heading=Vector3(tangent.x,vertical,tangent.y).normalized()
	if phase<.23 and not initial.is_zero_approx():
		heading=initial.lerp(heading,smoothstep(0.,.23,phase)).normalized()
	return put(host,tip,phase*whole,shots,i,trails,j,false)

func impact(host,shots:MultiMesh,i:int,trails:MultiMesh,j:int)->bool:
	if not host.seen(end) or not host.stage.eye.contains(end,140.):return false
	var tip:=stop
	if is_instance_valid(victim):
		if not contact_visible(host,victim):return false
		tip=chest(host,victim.entity_id,stop)
	if host.battle.fog and not host.seen(Vector2(tip.x,tip.z)*16.):return false
	return put(host,tip,42.,shots,i,trails,j,true)

func put(host,tip:Vector3,distance:float,shots:MultiMesh,i:int,trails:MultiMesh,j:int,hit:bool)->bool:
	var right:=Vector3.UP.cross(heading).normalized()
	if right.is_zero_approx():return false
	var basis:=Basis(right,heading.cross(right),heading)
	var metres:float=host.stage.eye.global_position.distance_to(tip)
	var zoom:=smoothstep(6.,44.,metres)
	var free:=smoothstep(.0,24.,distance)
	var girth:=lerpf(shaft/LENGTH,1.+clampf(metres-4.,.0,65.)*.065,free)
	# 离弦后才加强杆身的可读性。弓弦接手位置与箭尖落点不动。
	girth*=1.+(.09+.08*zoom)*free
	var size:=shaft*(1.+.51*zoom*free)
	var body:=Transform3D(basis.scaled_local(Vector3(girth,girth,size/LENGTH)),tip-heading*size)
	shots.set_instance_transform(i,body)
	shots.set_instance_custom_data(i,Color(zoom,1. if hit else .0,free,1.))
	var length:=(.85+zoom*1.54)*free
	var width:=.025+.041*zoom
	var tail:=Transform3D(basis.scaled_local(Vector3(width,width,maxf(.01,length))),tip-heading*size*.4)
	trails.set_instance_transform(j,tail)
	trails.set_instance_color(j,tint)
	trails.set_instance_custom_data(j,Color(0.,.0,.19 if hit else .73+.19*zoom,1.))
	return true
