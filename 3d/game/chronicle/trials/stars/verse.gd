extends RefCounted
## 持有一名出战者在本关内的符文状态。所有坐标均为战场逻辑坐标，每秒 30 步。
## 不持有房间或符文系统的强引用。切关由原有 jobs 与单位回收路径清空延时动作。
const M:=16.
const Q:=0
const W:=1
const E:=2
const R:=3
var h:Dictionary
var u:SagaUnit
var b:SagaBattle
var run:
	get:return u.encounter if u.encounter!=null else b.field_talents
var g:
	get:return u.encounter.glyphs if u.encounter!=null else b.field_talents
var now:int:
	get:return g.time
var p:Vector2:
	get:return u.position
var learned:={}
var gates:={}
var windows:={}
var counters:={}
var origins:={}
var times:={}
var last_pos:=Vector2.ZERO
var travelled:=.0
var icons:Dictionary={}
var skills:Array
var incoming_basic:=false
var critical:=false
var landed_at:=Vector2.INF
var previous_enemy:=-1
var last_basic:=-999
var hits:=[[],[],[],[]]
var last_cast:=[{},{},{},{}]
var ready_again:={}
var hold_slot:=-1
var holding_command:=false
var watch_slot:=-1
var aim_world:=Vector2.INF
var zones:=[]
var traces:=[]
var heading:=Vector2.ZERO
var from_pos:=Vector2.ZERO
var uid:=0

func bind_hero(hero:Dictionary,selection:Array)->void:
	h=hero
	u=h.unit
	b=u.battle
	last_pos=p
	skills=Defs.UNITS[h.key].abilities
	for i in selection:
		learned[u.encounter.arts.hero(h.key).runes[i].title]=i
	h.state.star_icons=icons
	start()

func has(title:String)->bool:
	return learned.has(title)

func live(unit)->bool:
	return is_instance_valid(unit) and unit.hp>0. and not unit.is_queued_for_deletion()

func infantry(unit)->bool:
	return live(unit) and not unit.uninterruptible and not unit.is_hero and not unit.has_meta(&"trial_giant")

func near(at:Vector2,radius:float,skip=null)->Array:
	return g._near(at,radius,skip) if u.encounter!=null else g._near(at,radius,skip,u.faction)

func closest(at:Vector2,radius:float,skip=null)->SagaUnit:
	for foe in near(at,radius,skip):
		if b.map._segment_open(at,foe.position):return foe
	return null

func forward()->Vector2:
	return h.face.normalized() if not h.face.is_zero_approx() else Vector2.LEFT if u.face_left else Vector2.RIGHT

func direction(a:Vector2,z:Vector2)->Vector2:
	return forward() if a.is_equal_approx(z) else a.direction_to(z)

func line(a:Vector2,z:Vector2,width:float)->Array:
	if a.is_equal_approx(z):return near(a,width)
	var result:=[]
	for foe:SagaUnit in near(a,a.distance_to(z)+width+36.):
		if Geometry2D.get_closest_point_to_segment(foe.position,a,z).distance_to(foe.position)<=width+foe.radius*.5:result.append(foe)
	return result

func later(frames:int,method:Callable)->void:
	if u.encounter!=null:g._after(maxi(frames,1),h,method)

func once(label:String,frames:int)->bool:
	if gates.get(label,-1)>now:return false
	gates[label]=now+frames
	return true

func count(label:String,limit:int)->bool:
	var n:int=counters.get(label,0)+1
	counters[label]=n%limit
	return n>=limit

func ready(label:String)->bool:
	return windows.get(label,-1)>now

func take(label:String)->bool:
	if not ready(label):return false
	windows.erase(label)
	icons.erase(label)
	return true

func arm(label:String,frames:int,amount:=0)->void:
	windows[label]=now+frames
	if learned.has(label):show(label,frames,amount)

func show(label:String,frames:int,amount:=0)->void:
	if not learned.has(label):return
	icons[label]=[learned[label],now+frames if frames>0 else -1,frames,amount]

func gift(cooldown:=1)->void:
	if not live(u) or not once("gift",cooldown):return
	if u.encounter!=null:run.arts.talents._give(run,h)
	else:run.talents._give(run,h)
	if cooldown>30:icons["gift"]=[-1,now+cooldown,cooldown,0]

func shield(fraction:float,seconds:float,ally:SagaUnit=null)->void:
	if ally==null:ally=u
	if live(ally):ally.apply_shield(ally.max_hp*fraction,seconds,skills[0])

func reduce(slot:int,seconds:=100.)->void:
	if u.ability_slots[slot].get("passive",false) and not u.slot_has_active(slot):return
	g._reduce(u,slot,seconds)

func strike(enemy,mult:=.55)->void:
	if not live(u) or not live(enemy) or mult<=0.:return
	enemy.take_damage(u.atk*mult,u,false,false,"rune")
	if g.scene:b.spawn_impact(enemy.position,true,enemy)

func shoot(from:Vector2,enemy,mult:=.8,high:=false)->SagaProjectile:
	if not live(u) or not live(enemy):return null
	var shot:=SagaProjectile.new()
	b.fx_root.add_child(shot)
	shot.position=from
	shot.setup(u,enemy,u.atk*mult)
	if high:shot.launch_height=2.67
	shot.damage_ability_id="rune"
	shot.trait_slots_at_launch=0
	shot.hit_bonus=0.
	shot.hit_slow=0.
	return shot

func push(enemy,ray:Vector2,d:float)->void:
	if not infantry(enemy) or ray.is_zero_approx():return
	var a:Vector2=enemy.position
	enemy.position=b.map.limit_displacement(a,a+ray.normalized()*d,enemy.movement_profile,enemy.radius)

func pull(at:Vector2,d:float,enemy)->void:
	if infantry(enemy):
		push(enemy,at-enemy.position,minf(d,maxf(0.,at.distance_to(enemy.position)-enemy.radius)))

func echo(at:Vector2,radius:float,mult:float,stun:=.0,skin:="")->void:
	if live(u):g._echo(u,at,radius,u.atk*mult,stun,skin)

func step()->void:
	var delta:=p.distance_to(last_pos)
	if delta<1.2*M and not u.dashing():travelled+=delta
	if delta>.05:heading=last_pos.direction_to(p)
	_advance()
	move(last_pos,delta)
	last_pos=p
	tick()

func launch(slot:int,data:Dictionary)->void:
	times[slot]=now
	origins[slot]=data.origin
	last_cast[slot]=data
	cast(slot,data)

func start()->void:pass
func cast(_slot:int,_data:Dictionary)->void:pass
func tick()->void:pass
func move(_before:Vector2,_distance:float)->void:pass
func evade(_origin:Vector2)->void:pass
func attack(_foe:SagaUnit,_damage:float)->void:pass
func hit(_slot:int,_foe:SagaUnit,_damage:float)->void:pass
func defend(_from:SagaUnit,amount:float,_source:String)->float:return amount
func guard(_foe,_amount:float,_broken:bool,_id:String)->void:pass
func hurt(_from,_damage:float,_source:String,_basic:bool)->void:pass
func ally_hit(_actor:SagaUnit,_foe:SagaUnit,_source:String,_basic:bool)->void:pass

## 技能生效之前重置同招命中表。同步命中、延后弹道、持续伤害走同一记录。
func prepare(slot:int,at:Vector2,tgt,r:float,eff:Dictionary)->Dictionary:
	hits[slot]=[]
	origins[slot]=p
	times[slot]=now
	return before(slot,at,tgt,r,eff)

func contact(slot:int,foe:SagaUnit,damage:float)->void:
	if foe not in hits[slot]:hits[slot].append(foe)
	hit(slot,foe,damage)

func land(foe:SagaUnit,damage:float,crit:bool)->void:
	critical=crit
	landed_at=foe.position
	attack(foe,damage)
	previous_enemy=foe.entity_id
	last_basic=now

func before(_slot:int,_at:Vector2,_tgt,_r:float,_eff:Dictionary)->Dictionary:return {}
func outgoing(_foe:SagaUnit,amount:float,_source:String,_basic:bool,_crit:bool)->float:return amount
func miss(_ally:SagaUnit,_from:SagaUnit,_reason:String)->void:pass
func block(_shot:SagaProjectile,_to:Vector2)->bool:return false
func order(_name:String,_arg)->void:pass
func recast(_slot:int,_at:Vector2)->void:pass
func again(slot:int)->String:
	var row=ready_again.get(slot)
	if row and ready(row[0]):return row[1]
	return ""

func offer(slot:int,title:String,frames:int,prompt:String)->void:
	arm(title,frames)
	ready_again[slot]=[title,prompt]

func age(slot:int)->int:
	return now-times.get(slot,-100000)

func at_slot(slot:int)->Vector2:
	return last_cast[slot].get("target",p)

func active(slot:int)->bool:
	return u.ability_slots[slot].cd_t>0.

func targets(slot:int,data:Dictionary)->Array:
	var out:Array=hits[slot].duplicate()
	for row in data.get("contacts",[]):
		var v=row.get("unit")
		if is_instance_valid(v) and v.faction!=u.faction and v not in out:out.append(v)
	return out

func allies(at:Vector2,radius:=1600.,skip=null)->Array:
	var out:=[]
	for row in run.heroes:
		if live(row.unit) and row.unit.faction==u.faction and row.unit!=skip and row.unit.position.distance_to(at)<=radius:out.append(row.unit)
	out.sort_custom(func(a,c):return at.distance_squared_to(a.position)<at.distance_squared_to(c.position))
	return out

func weak(at:Vector2,radius:=1600.)->SagaUnit:
	var group:=allies(at,radius)
	group.sort_custom(func(a,c):return a.hp/a.max_hp<c.hp/c.max_hp)
	return null if group.is_empty() else group[0]

func pets(kind:="")->Array:
	var team:=[]
	for v in b.units:
		if live(v) and v.faction==u.faction and v.summoner_entity==u.entity_id and (kind=="" or v.summon_kind==kind):team.append(v)
	return team

func row_for(v)->Dictionary:
	if u.encounter==null:return run.enemy(v,u.faction)
	return run._by_id.get(v.entity_id,{}) if is_instance_valid(v) else {}

func chief(v)->bool:
	var row:=row_for(v)
	return row.get("boss",false) or row.get("officer",false) or row.get("marked",false)

func bound(v)->bool:
	return live(v) and (v._root_t>0. or v._stun_t>0. or v._disarm_t>0. or v._silence_t>0.)

func wall(at:Vector2,r:=21.)->bool:
	for ray in [Vector2.LEFT,Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
		if not b.map.is_open_world(at+ray*r,u.movement_profile):return true
	return false

func free_at(a:Vector2,to:Vector2)->Vector2:
	return b.map.limit_displacement(a,to,u.movement_profile,u.radius)

func drift(to:Vector2)->void:
	if u._stun_t<=0. and u._root_t<=0. and not u.dashing():u.position=free_at(p,to)

func distance(at:Vector2,a:Vector2,z:Vector2)->float:
	if a.is_equal_approx(z):return a.distance_to(at)
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at,a,z))

func crosses(a:Vector2,z:Vector2,l:Vector2,r:Vector2,w:=3.)->bool:
	return Geometry2D.segment_intersects_segment(a,z,l,r)!=null or distance(a,l,r)<=w or distance(z,l,r)<=w or distance(l,a,z)<=w or distance(r,a,z)<=w

func pick(group:Array,at:Vector2,reach:=INF)->Dictionary:
	var selected:={}
	for entry in group:
		var gap:float=at.distance_to(entry.pos)
		if gap<=reach:
			reach=gap
			selected=entry
	return selected

func fields(slot:int,rows=[])->Array:
	var result:=[]
	for zone in (b._ground_dots if rows.is_empty() else rows):
		if zone.get("caster")==u and zone.get("ability_id","")==skills[slot] and zone.t>0.:result.append(zone)
	return result

func inside(point:Vector2,field:Dictionary)->bool:
	if field.is_empty() or field.get("t",1.)<=0.:return false
	if field.has("quiet") and point.distance_to(field.pos)<field.quiet:return false
	if field.has("strip_a"):return distance(point,field.strip_a,field.strip_b)<=field.r
	return point.distance_to(field.pos)<=field.r

func wards(mode:="")->Array:
	var result:=[]
	for ward in b._wards:
		if ward.caster==u and ward.t>0. and (mode=="" or mode==ward.mode):result.append(ward)
	return result

func plant(slot:int,at:Vector2)->Dictionary:
	var ad:Dictionary=b._abilities[skills[slot]]
	var eff:Dictionary=ad.effect.duplicate()
	eff._ability_id=skills[slot]
	b._do_ward(u,eff,u.ability_slots[slot].rank,at,0,1,ad,slot)
	return b._wards.back()

func pierce(a:Vector2,z:Vector2,w:=18.,power:=.65,limit:=6,skip=null,ink:="steel")->Array:
	var out:=[]
	beam(a,z,10,ink)
	for v in line(a,z,w):
		if v==skip:continue
		strike(v,power)
		out.append(v)
		if out.size()>=limit:break
	return out

func cone(a:Vector2,ray:Vector2,radius:float,half_angle:=45.)->Array:
	var enemies:=[]
	for v in near(a,radius):
		if absf(ray.angle_to(v.position-a))<=deg_to_rad(half_angle):enemies.append(v)
	return enemies

func arc(at:Vector2,ray:Vector2,radius:=68.,power:=.65,half_angle:=45.,skip=null)->Array:
	var group:=cone(at,ray,radius,half_angle)
	group.erase(skip)
	for v in group:strike(v,power)
	ink("sweep",at,radius,11,"steel",at+ray.normalized()*radius,half_angle)
	return group

func reload(slot:int,sec:=100.)->void:
	later(1,reduce.bind(slot,sec))

func repeat(slot:int,at:Vector2,target=null,origin:=Vector2.INF)->void:
	if live(u):g._repeat(u,slot,at,target,origin)

func zap(at:Vector2,power:=.65)->void:
	if live(u):g._bolt(u,at,power*u.atk)

func burn(at:Vector2,r:=48.,seconds:=2.)->void:
	if live(u):g._flame(u,at,r,seconds)

func slow(v,mult:=.65,sec:=1.2)->void:
	if infantry(v):v.apply_slow(mult,sec,"rune")

func trip(v,seconds:=.6)->void:
	if infantry(v):v.apply_root(seconds)

func daze(v,seconds:=.35)->void:
	if infantry(v):v.apply_stun(seconds)

func soften(v,value:=3.,seconds:=3.)->void:
	if live(v):v.apply_def_down(value,seconds)

func mark(v,label:String,frames:int,shade:="gold")->void:
	if live(v):
		arm(label+str(v.entity_id),frames)
		ink("mark",v.position,13.,frames,shade,Vector2.INF,.0,v)

func marked(v,label:String)->bool:
	return is_instance_valid(v) and ready(label+str(v.entity_id))

func use_mark(v,label:String)->bool:
	return is_instance_valid(v) and take(label+str(v.entity_id))

func beam(a:Vector2,z:Vector2,frames:=10,shade:="gold")->void:
	if not a.is_equal_approx(z):ink("stroke",a,1.,frames,shade,z)

func ink(kind:String,at:Vector2,r:float,frames:int,shade:="jade",end:=Vector2.INF,angle:=.0,follow=null):
	if g.scene and is_instance_valid(g.scene.star_art):
		return g.scene.star_art.draw_mark(kind,at,r,frames,shade,end,angle,follow,u)
	return null

func zone(label:String,at:Vector2,r:float,frames:int,shade:="jade",kind:="ring",end:=Vector2.INF)->Dictionary:
	var z:={"name":label,"pos":at,"r":r,"at":now,"until":now+frames,"seen":{},"end":end}
	z.view=ink(kind,at,r,frames,shade,end)
	zones.append(z)
	return z

func patches(label:String)->Array:
	var a:=[]
	for z in zones:
		if z.name==label and now<z.until:a.append(z)
	return a

func remove(z:Dictionary)->void:
	z.until=now
	if is_instance_valid(z.get("view")):z.view.queue_free()

func enters(z:Dictionary,foe)->bool:
	if not live(foe) or z.seen.has(foe.entity_id):return false
	z.seen[foe.entity_id]=now
	return true

func _advance()->void:
	for i in range(zones.size()-1,-1,-1):
		var z:Dictionary=zones[i]
		if now>=z.until:
			remove(z)
			zones.remove_at(i)
		elif is_instance_valid(z.view):z.view.position=g.scene.region.world(z.pos)
	if now%90==0:
		for key in windows.keys():
			if windows[key]<=now:windows.erase(key)
		for key in gates.keys():
			if gates[key]<=now:gates.erase(key)
		for key in icons.keys():
			if icons[key][1]>=0 and icons[key][1]<=now:icons.erase(key)

func pet_defend(_v:SagaUnit,_from,amount:float,_source:String,_basic:bool)->float:return amount

func clone(at:Vector2,seconds:float,power:=.23,health:=.19)->SagaUnit:
	var made:=[]
	b._do_summon(u,{"copy_caster":true,"summon_kind":"phantom","copy_hp_mult":[health],"copy_atk_mult":[power],"dur":seconds,"_ability_id":"rune"},1,made)
	if made.is_empty():return null
	var fighter:SagaUnit=made.front().unit
	fighter.position=at if b.map.is_open_world(at) else free_at(p,at)
	return fighter

func hostile_shots()->Array:
	var arrows:=[]
	for shot in b.fx_root.get_children():
		if shot is SagaProjectile and not shot.is_queued_for_deletion() and shot.kind=="arrow" and shot.damage_ability_id.is_empty() and live(shot.target) and shot.target.faction==u.faction:arrows.append(shot)
	return arrows

func links(at:Vector2,reach:=92.,total:=3,power:=.62,skip=null,shade:="thunder")->Array:
	var out:=[]
	for i in total:
		for v in near(at,reach,skip):
			if v in out:continue
			out.append(v)
			beam(at,v.position,10,shade)
			at=v.position
			strike(v,power)
			power*=.85
			break
		if i>=out.size():break
	return out

func fired(_shot:SagaProjectile)->void:pass
func event(_key:String,_detail:Dictionary)->void:pass

func open_gap(ice:Dictionary,at:Vector2)->Vector2:
	var cell:Vector2i=b.map.world_to_cell(at)
	var best:=INF
	for c in ice.cells:
		var gap:float=b.map.cell_to_world(c).distance_to(at)
		if gap<best:
			cell=c
			best=gap
	if best<=38.:
		ice.cells.erase(cell)
		b.map.block_footprint(cell,0,false)
		if is_instance_valid(ice.get("art")):ice.art.cells.erase(cell)
	return b.map.cell_to_world(cell)

func under(at:Vector2,label:String)->bool:
	for z in patches(label):
		if inside(at,z):return true
	return false

func in_fire(at:Vector2)->bool:
	for z in b._ground_dots:
		if z.foe!=1 or not inside(at,z):continue
		if z.get("ground_fire",false) or z.ability_id.contains("fire") or z.get("ignited",false):return true
	return false

func variant(slot:int,at:Vector2,changes:Dictionary,origin:=Vector2.INF,target=null)->void:
	if not live(u):return
	g.echo_depth+=1
	b._do_ability(u,slot,at,target if live(target) else null,true,origin,0,null,changes)
	g.echo_depth-=1

func siphon(_amount:float,_source:String)->void:pass

func leader_near(at:Vector2,reach:=900.)->SagaUnit:
	for foe in near(at,reach):
		if chief(foe):return foe
	return null

func nearest_shooter(at:Vector2,reach:=310.,skip=null)->SagaUnit:
	for foe in near(at,reach,skip):
		if foe.is_ranged:return foe
	return null

func shot_line(shot:SagaProjectile,to:Vector2,label:String)->bool:
	for z in patches(label):
		if crosses(shot.position,to,z.pos,z.end,5.):
			remove(z)
			return true
	return false

func delayed(eff:Dictionary)->Dictionary:
	var changed:=eff.duplicate()
	changed.delayed_strike=true
	return {"effect":changed}

func slide(at:Vector2,z:Vector2,r:float,frames:int,shade:="jade",kind:="trail")->Dictionary:
	var patch:=zone("滑行",at,r,frames,shade,kind,z)
	patch.half=at.lerp(z,.5)
	return patch

func match_start(slot:int,at:Vector2)->Vector2:
	return direction(origins.get(slot,p),at)

func fallen(_v:SagaUnit)->void:pass

func drain(_foe:SagaUnit,_amount:float,_excess:float)->void:pass

func drop_shield(id:String)->void:
	if u._shield_ability!=id:return
	u._shield=.0
	u._shield_t=.0
	u._shield_peak=.0
	u._shield_ability=""

func snare_trace(at:Vector2,dir:Vector2,half:float,frames:int,title:String,shade:="steel",kind:="wall")->Dictionary:
	return zone(title,at-dir*half,8.,frames,shade,kind,at+dir*half)

func haste(seconds:=1.4,mult:=1.2)->void:
	u.apply_move_boost(mult,seconds)

func home_attack(v,origin:Vector2,radius:float,power:float,skip=null)->void:
	var goal=v if live(v) and v.position.distance_to(origin)<=radius else closest(origin,radius,skip)
	if goal:shoot(origin,goal,power)

func ids(group:Array)->Array:
	var values:=[]
	for v in group:
		if is_instance_valid(v):values.append(v.entity_id)
	return values

func sweep_shot(shot:SagaProjectile,to:Vector2,label:String)->bool:
	for z in patches(label):
		if crosses(shot.position,to,z.pos,z.end,z.r):
			z.left=z.get("left",1)-1
			if z.left<=0:remove(z)
			return true
	return false

func first_other(origin:Vector2,skip=null,radius:=150.)->SagaUnit:
	for v in near(origin,radius,skip):
		if infantry(v):return v
	return null

func approach(at:Vector2,v,d:=26.)->void:
	if infantry(v):pull(at,d,v)

func trail(a:Vector2,z:Vector2,title:String,frames:=30,width:=14.,shade:="steel")->Dictionary:
	return zone(title,a,width,frames,shade,"trail",z)

func ability_zone(slot:int,at:Vector2,reach:float)->Dictionary:
	var found:={}
	for z in fields(slot):
		if at.distance_to(z.pos)<=reach:
			reach=at.distance_to(z.pos)
			found=z
	return found

## 将随身召唤改为选点时，战斗命令与闯关短说明同步更新，只改本次出战副本。
func target_ground(slot:int,radius:float,max_dist:float)->void:
	var id:String=skills[slot]
	var ad:Dictionary=b._abilities[id].duplicate(true)
	ad.targeted=true
	ad.radius=radius
	ad.effect.cast_range=max_dist
	ad.effect.scale_cast_range=false
	b._abilities[id]=ad
	var row:Dictionary=h.info.skills[slot]
	row.target="point"
	row.reach=max_dist/M
	row.desc="指定位置"

func troupe(data:Dictionary)->Array:
	var team:=[]
	for row in data.get("contacts",[]):
		if live(row.get("unit")) and row.unit.summoner_entity==u.entity_id:team.append(row.unit)
	return team

func wait_at(actor:SagaUnit,at:Vector2,hold:=true)->void:
	if not live(actor):return
	actor.position=at if b.map.is_open_world(at) else free_at(p,at)
	if hold:
		actor.order_stop()
		actor.set_stance(SagaUnit.STANCE_HOLD)

func release_pet(actor,at:=Vector2.INF)->void:
	if live(actor):
		actor.set_stance(SagaUnit.STANCE_AGGRO)
		actor.order_amove(p if not at.is_finite() else at)

func facing(v:SagaUnit)->Vector2:
	if live(v._target) and v.position.distance_squared_to(v._target.position)>1.:return v.position.direction_to(v._target.position)
	var dir:Vector2=row_for(v).get("face",v._lunge_dir)
	return dir.normalized() if dir!=Vector2.ZERO else (Vector2.LEFT if v.face_left else Vector2.RIGHT)

func fake(at:Vector2,seconds:=1.,count_targets:=1,reach:=93.)->SagaUnit:
	var decoy=clone(at,seconds,.0,.17)
	if live(decoy):
		wait_at(decoy,decoy.position)
		decoy.passive=true
		decoy.set_stance(SagaUnit.STANCE_PASSIVE)
		for v in near(decoy.position,reach).filter(infantry).slice(0,count_targets):
			v.apply_taunt(decoy,seconds)
	return decoy

func side_pair(a:Vector2,ray:Vector2,r:float,skip=null)->Array:
	var team:=[]
	for s in [-1.,1.]:
		for v in near(a,r,skip):
			if infantry(v) and ray.cross(v.position-a)*s>3.:
				team.append(v)
				break
	return team

## 只挂在一个单位身上，目标早死就清掉，与普通攻击、叠层和装备触发分离。
func venom(v,seconds:=1.5,mult:=.42)->void:
	if not live(v):return
	b._add_ground_dot(v.position,.0,u.atk*mult,seconds,u,1,v,1.,.0,"rune")
	b._ground_dots.back().single_target=true

func finish_haste(slot:int)->void:
	if u._temp_speed_source==skills[slot] and u.temp_speed>1.:
		u.temp_speed=1.
		u._temp_speed_t=.0
		u._temp_speed_source=""
	if u._parallel_haste_source==skills[slot]:u._clear_parallel_haste()

func slash_rays(a:Vector2,dir:Vector2,angle:float,reach:float,width:=13.,power:=.47,skip=null,shade:="steel")->void:
	var seen:=[]
	for s in [1.,-1.]:
		var end=a+dir.rotated(s*angle)*reach
		beam(a,end,12,shade)
		for v in line(a,end,width):
			if v==skip or v in seen:continue
			seen.append(v)
			strike(v,power)

func _trace(a:Vector2,dir:Vector2,reach:float,r:float,pool:Array,seen:Dictionary)->Dictionary:
	var dist=reach
	var block_at=false
	if not b.map._segment_open(a,a+dir*reach):
		var lo=.0
		for i in 15:
			var mid=(lo+dist)*.5
			if b.map._segment_open(a,a+dir*mid):lo=mid
			else:dist=mid
		dist=lo
		block_at=true
	var hit_unit:SagaUnit=null
	for v in pool:
		if not live(v) or seen.has(v.entity_id) or v.faction==u.faction:continue
		var off:Vector2=v.position-a
		var d=off.dot(dir)
		var width=r+v.radius
		var side=width*width-(off.length_squared()-d*d)
		if side<0. or d+sqrt(side)<0.:continue
		var enter=maxf(.0,d-sqrt(side))
		if enter>dist or not b.map._segment_open(a,v.position):continue
		if enter==dist and hit_unit and v.entity_id>hit_unit.entity_id:continue
		hit_unit=v
		dist=enter
		block_at=false
	return {"pos":a+dir*dist,"d":dist,"wall":block_at,"foe":hit_unit}

## 结束自己的加速，不动原普攻计时、装备和其他来源的加速。
func finish_fury(slot:int)->void:
	if u._atkspeed_source==skills[slot]:
		u._temp_atkspeed_t=.0
		u._atkspeed_source=""
		u.temp_atkspeed=1.
	if u._temp_atk_source==skills[slot]:
		u._temp_atk_t=.0
		u._temp_atk_source=""
		u.temp_atk=1.
	finish_haste(slot)

func tiger_image(at:Vector2,seconds:float)->SagaUnit:
	var pack:=[]
	b._do_summon(u,{"unit":"tiger_summon","count":1,"hp":[u.max_hp*.16],"atk":[.0],"dur":seconds,"summon_kind":"beast","_ability_id":"rune"},1,pack)
	if not pack:return null
	var pet:SagaUnit=pack.front().unit
	wait_at(pet,at)
	pet.passive=true
	pet.set_stance(SagaUnit.STANCE_PASSIVE)
	return pet
