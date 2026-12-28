extends RefCounted
const Peril=preload("res://chronicle/trials/peril.gd")
## 普通关由三段地形拼成，首领关单独布阵。中线 y=7.5 留给追击、绕行和敌方冲锋。
const Board=preload("res://chronicle/trials/level.gd")
const Warning=preload("res://chronicle/trials/telegraph.gd")
const Iron=preload("res://chronicle/trials/trap_iron.gd")
const SignalFire=preload("res://chronicle/terrain/signal_fire.gd")
const MIN_P := Vector2(-23, -11)
const MAX_P := Vector2(47, 26)
const BODY := 0.34
const WIDTH := 8.0
const SEAM := 7.5
const WINDUP := 54
const PERIOD := 126
# 首次发令的那一步刚好从零开始显示入口预警。远端机关比入口晚 22 步，三段之间差 42 步。
const FAR_DELAY := 22
const FIRE := 0
const CROSSBOW := 1
const SPEARS := 2
## 地火为圆形。排弩、地刺是长条，保留原预警。各段错开亮起，周期仍为 126 步。
static func windup_steps(kind:int)->int:
	return Defs.circle_steps(WINDUP) if kind==FIRE else WINDUP

static func entry_offset(kind:int)->int:
	return PERIOD-windup_steps(kind)-1

const FIRE_RADIUS:=2.92
const BURN:=57
# 每轮命中一次。火孔踏回、长排刺架、同一架连弩的多根箭均按一处机关计。
const DANGER:=[[.10,.10,.10],[.48,.36,.50],[.58,.44,.60]]
const RACK:=Vector2(Iron.END+Iron.RADIUS,Iron.RADIUS)
const DARTS:=Vector2(Iron.QUARREL,Iron.END+Iron.QUARREL)

# 夹石隘、错牙关、盘蛇径、锁喉口适合伏击。其余八段让出宽阔水道，两岸可以布炮、列阵。
# Rect2 是实际障碍范围，导航时另为人物留出半径。
const TILES := [
	{
		"name":"夹石隘", "walls":[Rect2(3,1.2,2,4.8), Rect2(3,9,2,4.8)],
		"bend":[], "trap":Vector2(4,7.5), "type":SPEARS
	},
	{
		"name":"回马台", "walls":[Rect2(2.8,1.1,2.4,3.6)],
		"bend":[Vector2(1.6,8.8), Vector2(6.4,8.8)],
		"trap":Vector2(4,11.45), "type":FIRE
	},
	{
		"name":"残垣坡", "walls":[Rect2(2.1,2.3,1.5,2.1), Rect2(4.2,10.2,1.7,3.4)],
		"bend":[Vector2(3.25,6.4), Vector2(5.5,6.4)],
		"trap":Vector2(5.0,3.32), "type":CROSSBOW
	},
	{
		"name":"马蹄坳", "walls":[Rect2(1.85,2.85,4.3,1.55)],
		"bend":[Vector2(1.85,9.25), Vector2(6.15,9.25)],
		"trap":Vector2(4,11.1), "type":SPEARS
	},
	{
		"name":"错牙关", "walls":[Rect2(2.1,1.2,1.25,5.15), Rect2(4.65,8.65,1.25,5.15)],
		"bend":[], "trap":Vector2(5.1,5.9), "type":FIRE
	},
	{
		"name":"四方垛",
		"walls":[Rect2(1.7,3.1,1.4,1.45), Rect2(4.9,3.1,1.4,1.45),
				Rect2(1.7,10.45,1.4,1.45), Rect2(4.9,10.45,1.4,1.45)],
		"bend":[], "trap":Vector2(4,3.32), "type":CROSSBOW
	},
	{
		"name":"藏锋渡", "walls":[Rect2(2,1.2,1.25,3.45), Rect2(4.65,1.2,1.15,2.2)],
		"bend":[Vector2(1.25,6.2), Vector2(6.75,6.2)],
		"trap":Vector2(4.6,11.4), "type":FIRE
	},
	{
		"name":"盘蛇径", "walls":[Rect2(2,1.2,1.1,5.0), Rect2(4.9,8.8,1.1,5.0)],
		"bend":[Vector2(1.55,9), Vector2(3.88,9), Vector2(4.12,6), Vector2(6.45,6)],
		"trap":Vector2(4.35,5.3), "type":CROSSBOW
	},
	{
		"name":"双梁寨", "walls":[Rect2(2.2,3.15,3.6,1.6), Rect2(2.2,10.25,3.6,1.6)],
		"bend":[], "trap":Vector2(4,13.38), "type":SPEARS
	},
	{
		"name":"落星谷", "walls":[Rect2(2.15,3,1.45,1.45), Rect2(4.7,1.1,1.45,1.4), Rect2(2.1,10.45,1.45,1.55)],
		"bend":[Vector2(2.4,5.7), Vector2(5.95,5.7)],
		"trap":Vector2(5.4,11.35), "type":FIRE
	},
	{
		"name":"锁喉口", "walls":[Rect2(1.8,2.3,4.2,1.45), Rect2(3.1,4.9,1.8,1.6), Rect2(1.8,8.7,4.2,1.55)],
		"bend":[Vector2(1.9,7.6), Vector2(6.1,7.6)],
		"trap":Vector2(4,11.64), "type":SPEARS
	},
	{
		"name":"断流滩", "walls":[Rect2(1.95,1.1,4.1,3), Rect2(2.95,10.75,2.1,3.15)],
		"bend":[Vector2(1.25,8.85), Vector2(6.75,8.85)],
		"trap":Vector2(1.68,11.66), "type":CROSSBOW
	}
]

# 每关两路各取三段，左右两翼按种子换位、翻转。中段代表本路地形。
# 保留各路中段特征，侧翼从相同机关的地块里轮换，避免每局走同一条路。
const ROUTES := {
	1:  [[2,1,0],  [9,10,5]],
	2:  [[8,4,7],  [6,11,3]],
	4:  [[1,2,3],  [5,6,8]],
	5:  [[2,1,8],  [3,5,9]],
	7:  [[5,8,6],  [9,3,11]],
	8:  [[1,11,8], [9,2,3]],
	10: [[7,0,6],  [10,4,2]],
	11: [[5,3,9],  [11,8,1]],
	13: [[3,5,6],  [2,9,8]],
	14: [[6,3,2],  [9,8,11]]
}

# 每处首领战保留与其出招相配的活动区域。障碍由正常战场导航格管理。
const ARENAS := {
	3: {
		"name":"酒肆后院", # 四角酒坛，空出中庭绕背。
		"walls":[Rect2(3.6,2.35,2.4,1.5), Rect2(4,10.6,1.5,2),
				Rect2(17.7,2.4,2.8,1.4), Rect2(18.55,10.6,1.45,1.7)]
	},
	9: {
		"name":"炮台内湾", # 上岸三座炮垒与下岸缺口错开，靠近炮手后可往两边退。
		"walls":[Rect2(3.6,1.3,2.4,2.9), Rect2(6.3,11,1.1,2.3), Rect2(11,2,2,1.4),
				Rect2(16.6,11.35,2.2,1.3), Rect2(18.75,1.15,2,2.35)]
	},
	12: {
		"name":"连舟长堤", # 错列的货箱在两岸分别留出火索之外的退路。
		"walls":[Rect2(3.4,12,6.7,1), Rect2(7,1.6,7.6,1.05), Rect2(14.2,12,6.3,1)]
	},
	15: {
		"name":"中军楼船", # 四个缆桩间的整块甲板可纵横穿越。
		"walls":[Rect2(4.1,1.3,1.6,1.45), Rect2(18.3,1.3,1.6,1.45),
				Rect2(4.1,12.25,1.6,1.45), Rect2(18.3,12.25,1.6,1.45)]
	}
}

const CORRAL := [
	{
		"name":"空旷马场",
		"walls":[Rect2(4.1,1.1,3.7,1.45), Rect2(16.5,12.4,3.6,1.4)]
	},
	{
		"name":"拒马长道", # 两侧各有三处可以引骑兵撞停的端点，端点外仍有绕后路线。
		"walls":[Rect2(4.45,2.8,1.25,3.3), Rect2(6,8.9,1.15,3.4),
				Rect2(10,3.6,1.2,2.9), Rect2(12.9,8.5,1.2,2.9),
				Rect2(17.05,2.75,1.2,3.2), Rect2(18.8,9,1.2,3.25)]
	},
	{
		"name":"破营残垒",
		"walls":[Rect2(3.5,2.3,3.25,1.5), Rect2(10.5,10.65,2.75,1.4), Rect2(17.5,3.55,3.7,1.15)]
	}
]

var title := ""
var theme := 0
var blocks: Array[Rect2] = []
var road: Array[Vector2] = []
var props: Array[Dictionary] = []
var traps: Array[Dictionary] = []
var tiles: Array[int] = []
var _ticks := 0
var turned:=0
func setup(run_seed: int, floor_no: int, boss: bool = false, branch: int = 0) -> void:
	blocks.clear()
	road.clear()
	props.clear()
	traps.clear()
	tiles.clear()
	_ticks = 0
	turned = 0
	var level := clampi(floor_no, 1, 15)
	theme = floori((level - 1) / 3.0)
	road.append(Vector2(0, SEAM))
	if level % 3 == 0:
		var arena: Dictionary = CORRAL[clampi(branch,0,2)] if level == 6 else ARENAS[level]
		title = arena.name
		blocks.assign(arena.walls)
		road.append(Vector2(WIDTH * 3, SEAM))
	else:
		_stitch(run_seed, level, branch, not boss)
		if level>1 and not boss:
			var side:=1. if hash([run_seed,level,branch,41])%2==0 else -1.
			var entrance_kind:int=(theme+branch)%3
			traps.append({"p":Vector2(-6.6,SEAM+side*2.1),"type":entrance_kind,"offset":entry_offset(entrance_kind)})
	_outworks(level)
	# 可见货物、寻路、闪避和小地图使用同一个外轮廓。窄于一格的桩也至少占一格。
	for i in blocks.size():blocks[i]=_footprint(blocks[i])
	props.assign([
		{"kind":"chapter", "p":Vector2.ZERO, "floor":level, "route":branch},
		{"kind":"gate", "p":Vector2(47.75, SEAM), "turn":PI / 2},
		{"kind":"flag", "p":Vector2(-23.6, 4.4)},
		{"kind":"flag", "p":Vector2(-23.6, 10.6)},
		{"kind":"lamp", "p":Vector2(47.6, 5.25)},
		{"kind":"lamp", "p":Vector2(47.6, 9.75)}
	])
	for trap in traps:
		props.append({"kind":["fire", "crossbow", "spears"][trap.type], "p":trap.p})


static func _footprint(source:Rect2)->Rect2:
	var step:=float(GameMap.CELL)/Board.SCALE
	var size:Vector2=(source.size/step).round().max(Vector2.ONE)*step
	var corner:=((source.get_center()-size*.5+Board.OFFSET)/step).round()*step-Board.OFFSET
	return Rect2(corner,size)

func _outworks(level: int) -> void:
	# 任务区和桥头不缩放。两翼留出纵向集结地，沿南北营墙有横向通路。
	var curve: float = [1.2, 0.0, -1.0, 0.6, -0.6][theme]
	road.push_front(Vector2(-12, SEAM + curve))
	road.push_front(Vector2(-24, SEAM))
	road.append(Vector2(35, SEAM - curve))
	road.append(Vector2(48, SEAM))
	# 马场门宽，炮垒和船舷门窄。进营后仍可从两侧绕过门墙。
	var gap: float = [3.1, 3.45, 2.8, 3.0, 3.2][theme]
	var flank := 5.1 - gap
	for side: int in [-1, 1]:
		var y := SEAM + side * (gap + flank * 0.5) - flank * 0.5
		blocks.append(Rect2(-20.8, y, 1.55, flank))
		blocks.append(Rect2(44.55, y, 1.45, flank))
		if level != 14:
			var inner_y := SEAM + side * (gap + 0.35) - 0.8
			blocks.append(Rect2(-17.9, inner_y, 2.15, 1.6))
	# 南北防线错开缺口，东西两座浮桥和村口保留贯穿的纵向道路。
	var span: float = [5.1, 3.8, 6.4, 5.8, 4.7][theme]
	for side: int in [-1, 1]:
		var y := -10.9 if side < 0 else 24.55
		var shift := side * 1.6
		for x: float in [-10.0, 1.0, 23.0, 35.0]:
			# 末战沿两舷各留一条纵向出口，避免被军鼓压在缆桩和舷侧货垛之间。
			if level==15 and (x<0. or x>30.):blocks.append(Rect2(x-1.,y,2.,1.35))
			else:blocks.append(Rect2(x-span*.5+shift,y,span,1.35))
		blocks.append(Rect2(10.1, y, 3.8, 1.35))

func _stitch(run_seed: int, level: int, branch: int, armed: bool) -> void:
	var route: Array = ROUTES[level][clampi(branch,0,1)]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run_seed, level, branch])
	var flip_sides := rng.randf() < 0.5
	for col in 3:
		var index: int = route[2 - col if flip_sides else col]
		if col!=1 and rng.randi_range(0,2)!=0:
			var pool:Array=[]
			for k in TILES.size():
				if k!=route[1] and k not in tiles and TILES[k].type==TILES[index].type:pool.append(k)
			if pool:index=pool[rng.randi_range(0,pool.size()-1)]
		tiles.append(index)
		var tile: Dictionary = TILES[index]
		var mirror := rng.randf() < 0.5
		for wall: Rect2 in tile.walls:
			var origin := _place(wall.position, col, mirror)
			if mirror:
				origin.y -= wall.size.y
			blocks.append(Rect2(origin, wall.size))
		for p: Vector2 in tile.bend:
			road.append(_place(p, col, mirror))
		road.append(Vector2(WIDTH * (col + 1), SEAM))
		# 初入快活林时左段留给玩家试招。其余陷阱每隔 42 拍轮流出手。
		if armed and (col > 0 or level >= 3):
			traps.append({"p":_place(tile.trap, col, mirror), "type":tile.type, "offset":entry_offset(tile.type) - FAR_DELAY - (2 - col) * 42})
	title = TILES[tiles[1]].name

func _place(p: Vector2, col: int, mirror: bool) -> Vector2:
	return Vector2(p.x + WIDTH * col, SEAM * 2.0 - p.y if mirror else p.y)

# 命令落点先避开场景硬物。实际移动与寻路由战场格网处理。
func clamp_point(p:Vector2)->Vector2:
	p=p.clamp(MIN_P+Vector2.ONE*.08,MAX_P-Vector2.ONE*.08)
	for block in blocks:
		var wall:=block.grow(BODY)
		if not wall.has_point(p):continue
		var lo:=wall.position-Vector2.ONE*.02
		var hi:=wall.end+Vector2.ONE*.02
		var near:=p
		var best:=INF
		for q:Vector2 in [Vector2(lo.x,p.y),Vector2(hi.x,p.y),Vector2(p.x,lo.y),Vector2(p.x,hi.y)]:
			if q==q.clamp(MIN_P,MAX_P) and q.distance_squared_to(p)<best:
				near=q
				best=q.distance_squared_to(p)
		p=near
	return p

# 火坑和巨将刀口使用战役已有的体积火。共用场景流场，生命周期随落点回收。
static func light_fire(stage,parent:Node3D,at:Vector3,phase:=.814)->SignalFire:
	var flame:=SignalFire.new()
	flame.small=true
	flame.texture=stage.region.settlement.flow()
	flame.phase=phase
	flame.position=at
	flame.hide()
	parent.add_child(flame)
	return flame

func arm(stage)->void:
	for trap in traps:
		var p:Vector2=trap.p
		trap.caught={}
		trap.lured=false
		trap.escaped=false
		trap.felled={}
		var reach:=Vector2.ZERO
		var r:=FIRE_RADIUS
		if trap.type==FIRE:
			trap.flame=light_fire(stage,stage,stage.region.world(Board.logic(p))+Vector3.UP*.09,p.x*.184+p.y*1.076)
			trap.vents=[]
			for i in 2:
				var dir:=Vector2.from_angle(p.x+PI*i)
				var at:Vector3=stage.region.world(Board.logic(p+dir*1.64))
				trap.vents.append(light_fire(stage,stage,at+Vector3.UP*.02,1.21+i*2.05+p.y))
		if trap.type==CROSSBOW:
			reach=Vector2.DOWN*(DARTS.y-DARTS.x)
			r=DARTS.x
		if trap.type==SPEARS:
			trap.spikes=Iron.bank(stage,stage.region.world(Board.logic(p)))
			reach=Vector2.RIGHT*(RACK.x-RACK.y)
			r=RACK.y
		var mark:=Warning.new()
		mark.setup(stage,p-reach,p+reach,r)
		mark.mesh.position.y=.132
		mark.shader.set_shader_parameter("mechanism",int(trap.type)+1)
		mark.mesh.hide()
		trap.area=mark

func _volley(stage,p:Vector2)->void:
	for i in Iron.SHOT_COUNT:
		var arrow:=SagaBattle.ArrowShotFx.new()
		var spot:=Iron.socket(i/2,1. if i%2==0 else -1.)
		var at:=Board.logic(p+Vector2(spot.z,-spot.x))
		arrow.position=at+Vector2(-83.,-10.)
		arrow.end_w=at
		arrow.big=true
		arrow.set_meta(&"quarrel",i)
		stage.battle.fx_root.add_child(arrow)

func _flames(stage,p:Vector2)->void:
	var b:SagaBattle=stage.battle
	var at:=Board.logic(p)
	var field=b._add_ground_fire_visual(at,FIRE_RADIUS*Board.SCALE,BURN/30.)
	if field:field.set_meta(&"hazard_fuel","ling_cannon")
	var burst:=SagaBattle.FlameburstFx.new()
	burst.position=at
	burst.rad=FIRE_RADIUS*Board.SCALE
	b.fx_root.add_child(burst)

# 火坑爆燃后保留正常模式的地火和体积火焰。离开后再折回，同一轮只伤一次。
func _burn(run,trap:Dictionary,step:int)->void:
	var flame:SignalFire=trap.flame
	if step==0:
		trap.caught.clear()
		_flames(run.arena,trap.p)
		flame.origin_time=_ticks/30.-.55
	flame.visible=step<BURN and _ticks>=step
	for plume in trap.vents:plume.visible=false
	if not flame.visible:return
	var fade:=1.-smoothstep(BURN*.69,BURN,step)
	flame.sync(_ticks/30.,run.arena.wind,.45,.87,fade,run.arena.quality)
	flame.lamp.visible=false
	# 风从炉眼吹向两侧，边缘两股低焰错开上涌，沿用地火的灯光配额。
	for i in trap.vents.size():
		var jet:SignalFire=trap.vents[i]
		var age:int=step-2-4*i
		if age<0 or run.arena.quality==0:continue
		jet.origin_time=(_ticks-age)/30.-.62
		jet.visible=true
		jet.sync(_ticks/30.,run.arena.wind,.23,.49+.13*sin(age*.39+i*1.53),fade,run.arena.quality)
		jet.lamp.visible=false
		jet.embers.visible=false
	for h in run.living(run.heroes):
		if not trap.caught.has(h.id) and trap.area.contains(h.p):
			trap.caught[h.id]=true
			h.unit.take_damage(h.unit.max_hp*Peril.field(run.challenge,DANGER[run.challenge][trap.type]),null,false,false,"trap_fire")

func _lure(run,trap:Dictionary,step:int)->void:
	var mark=trap.area
	var start:=PERIOD-windup_steps(trap.type)
	if step==start:
		trap.felled.clear()
		trap.lured=false
		mark.shader.set_shader_parameter("lured",false)
	if not trap.lured and step>=start:
		for h in run.heroes:
			if h.hp<=0.:continue
			var q:=Geometry2D.get_closest_point_to_segment(h.p,mark.a,mark.b)
			if q.distance_to(h.p)>mark.radius+1.8:continue
			trap.lured=true
			mark.shader.set_shader_parameter("lured",true)
			break
	if not trap.lured or trap.felled.size()>=6:return
	if step>0 and not (trap.type==FIRE and step<BURN or trap.type==SPEARS and step<Iron.STRIKE):return
	# 踩在机关里硬吃也能伤敌，但不会立刻发粮抵销损失。借阵要在生效前全队出圈。
	if step==0:trap.escaped=true
	if trap.escaped and run.challenge>0:
		for hero in run.heroes:
			if hero.hp>0. and mark.contains(hero.p):
				trap.escaped=false
				break
	# 不用站在机关上。沿预告边沿绕行就能借势，敌我命中边界完全相同。
	for e in run.enemies:
		if e.boss or e.get("officer",false) or e.hp<=0. or trap.felled.has(e.id):continue
		if not is_instance_valid(e.unit) or not mark.contains(e.p):continue
		trap.felled[e.id]=true
		var v:SagaUnit=e.unit
		var portion:float=[.74,1.,.56][trap.type] if run.challenge==0 else 1.
		v.take_damage(v.max_hp*portion,null,false,false,"trap_counter")
		if is_instance_valid(v) and v.hp>0.:
			v.apply_stun(1.1 if trap.type==SPEARS else .48)
			run.battle.spawn_impact(v.position,true,v)
		turned+=1
		run.outplayed+=1
		if trap.escaped:run.army.divert(run,1)
		if trap.escaped and turned==1 and not run.army._officer:run.events.append(["note","借势得手！沿预警边缘绕行，可把追兵引入机关"])
		if trap.felled.size()>=6:break

func trap_step(trap:Dictionary)->int:
	# 首次亮圈之前保持空闲，不能把负偏移绕到上一轮的燃烧、出刀或落箭阶段。
	# 机关、自动追击和撤离保护必须读同一时钟。
	return maxi(entry_offset(trap.type),_ticks+trap.offset)%PERIOD

func tick(run)->void:
	_ticks+=1
	for trap in traps:
		var step:=trap_step(trap)
		var mark=trap.area
		_lure(run,trap,step)
		if step==0 or step==PERIOD-7 and trap.type==CROSSBOW:
			var sound:String=["sk_fire","atk_bow","strike_iron"][trap.type]
			if step==0 and trap.type==CROSSBOW:sound="strike_shaft"
			if Sfx.enabled and run.arena.eye.contains(Board.logic(trap.p),22.):
				Sfx.play_at(sound,run.battle.view_point(Board.logic(trap.p),.32),-7.,.065,120)
		var span:=windup_steps(trap.type)
		mark.mesh.visible=step>=PERIOD-span
		if mark.mesh.visible:mark.progress(step-PERIOD+span,span)
		if trap.type==FIRE:
			_burn(run,trap,step)
			continue
		if trap.type==CROSSBOW and step==PERIOD-7:_volley(run.arena,trap.p)
		if trap.type==SPEARS:
			Iron.lift(trap.spikes,step if _ticks>=step else Iron.RETRACT)
		if step==0:
			trap.caught.clear()
			run.battle.spawn_impact(Board.logic(trap.p),true)
		elif trap.type!=SPEARS or step>=Iron.STRIKE or _ticks<step:continue
		for h in run.living(run.heroes):
			if not trap.caught.has(h.id) and mark.contains(h.p):
				trap.caught[h.id]=true
				h.unit.take_damage(h.unit.max_hp*Peril.field(run.challenge,DANGER[run.challenge][trap.type]),null,false,false,"trap")
