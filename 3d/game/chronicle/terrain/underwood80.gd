extends "res://chronicle/terrain/thicket79.gd"
## 八幕林下群落。在主树、村寨和岩石定位后取样一次。沿用湖边的枝叶模型、
## 双层网格与地表投影，只读地图。林下种子与关卡、树木、战斗随机数隔离。

# 依次为积叶厚度、灌木出现率、草丛连片程度和枯黄程度。
const HABITAT:={
	"level1":Vector4(.73,.12,.37,.96), # 黄泥冈，松荫外是干草与石缝
	"level2":Vector4(.39,.08,.66,.0),  # 江州，街心只留庭树脚下几片落叶
	"level3":Vector4(.87,.39,.72,.23), # 祝家庄，村落间的林带
	"level4":Vector4(.66,.25,.58,.51), # 连环马，荆棘和湿滩并存
	"level5":Vector4(.93,.47,.84,.0),  # 高太尉，水寨外林岸
	"level6":Vector4(1.18,.59,1.,.0),  # 野猪林，林下厚叶与侧坡蕨丛
	"level7":Vector4(.88,.35,.72,.29), # 快活林，避开店面和酒肆间的街道
	"level8":Vector4(.64,.23,.56,.17), # 大名府，外墙与田畴之间的林缘
}
const ROAD_SETBACK:=[1.68,1.18,.73,.52,.79,1.63]
# 高低模顶点的最大平面半径，计入最大横向伸展与纵深比例。
const SHOULDER:=[.89,.82,.57,.41,.42,.67]
var climate:=Vector4.ZERO
var town_trees:Dictionary={}
var overhang:Dictionary={}
var deep_forest:=false
var dry_hill:=false


# 战役建造不走驻守战的营造预览。只在地块占用版本变化时复核本层有植株的格，
# 合并同一批的变换后一次上传。没有任何游戏对象挂在这棵节点树下。
class Occupancy:
	extends Node
	var chart
	var beds:Plots
	var covered:Dictionary={}
	var revision:=-1

	func index_edges(edges:Dictionary)->void:
		# 合批后再按根的位置找实例，同一株可能同时跨越两座建筑的地基。
		# 原索引已经包含根所在的格，只需补相邻格。
		for slot in beds.originals.size():
			var poses:Array=beds.originals[slot]
			for index in poses.size():
				var root:Vector3=poses[index].origin
				var point:=Vector2(root.x,root.z)
				if not edges.has(point):continue
				var span:Rect2i=edges[point]
				var home:=Vector2i((point*.5).floor())
				for y in range(span.position.y,span.end.y):
					for x in range(span.position.x,span.end.x):
						var cell:=Vector2i(x,y)
						if cell==home:continue
						if not beds.stems.has(cell):beds.stems[cell]=[]
						beds.stems[cell].append(Vector2i(slot,index))

	func _queue(pair:Vector2i,hidden:bool)->void:
		if not beds.edits.has(pair.x):beds.edits[pair.x]={}
		beds.edits[pair.x][pair.y]=hidden

	func _process(_delta:float)->void:
		if not is_instance_valid(chart):
			set_process(false)
			return
		var current:int=chart.navigation_revision()
		if current==revision:return
		revision=current
		var occupied_now:Dictionary={}
		for cell:Vector2i in beds.stems:
			if not chart.is_dynamic_blocked(cell):continue
			for pair:Vector2i in beds.stems[cell]:occupied_now[pair]=true
		for pair:Vector2i in covered:
			if not occupied_now.has(pair):_queue(pair,false)
		for pair:Vector2i in occupied_now:
			if not covered.has(pair):_queue(pair,true)
		covered=occupied_now
		beds._publish()


static func dress(region,chart)->void:
	var field:Land=region.field
	if field.defense or field.exercise_shore or field.level not in HABITAT or field.theme=="snow":return
	var wood:=new()
	wood.land=field
	wood.reserved=region.settlement.keep_clear
	wood.climate=HABITAT[field.level]
	wood.deep_forest=field.level=="level6"
	wood.dry_hill=field.level=="level1"
	wood._weave(region.geo)
	if wood.patches.is_empty():return
	var beds:=Plots.new()
	wood._bind(region.geo,beds,"Underwood80",wood.climate.w)
	if field.level in ["level3","level4","level5","level8"] and chart.has_method("navigation_revision") \
			and chart.has_method("is_dynamic_blocked"):
		var watcher:=Occupancy.new()
		watcher.name="UnderwoodSites"
		watcher.chart=chart
		watcher.beds=beds
		watcher.revision=chart.navigation_revision()
		watcher.index_edges(wood.overhang)
		region.geo.add_child(watcher)


func _site(cell:Vector2i)->bool:
	var tile:=land.terrain(cell)
	if tile<0 or reserved.has(cell) or land.walls.has(cell):return false
	if land.fort and Layout.RTS_TERRACE.has_point(cell):return false
	if tile==T.CLIFF and land.level=="level3":return false
	return tile in NATURAL or town_trees.has(cell)


func _grow(kind:int,p:Vector2,k:float,age:float,fixed_yaw:=INF,road_margin:=.0)->void:
	var c:=Vector2i((p*.5).floor())
	if not _site(c):return
	if town_trees.has(c):
		if kind!=LITTER or p.distance_squared_to(town_trees[c])>.88:return
		k*=.72
	# 押解大道、南侧潜行弯道和酒肆前的交手区域保留透景空隙。
	var low:=false
	if deep_forest:
		low=absf(p.y-41.)<5.73 or (p.x<49. and absf(p.y-(48.+8.*sin(p.x*.078)))<3.93)
	elif land.level=="level7":
		low=absf(p.y-39.)<(9.6 if p.x>86. else 6.4)
	if low and kind!=LITTER and kind!=SNAG:
		if kind==BUSH:return
		k*=.73
	# 叶梢可相交，植丛不能越过门楼、仓房、庄稼和码头的格边。
	var margin:float=SHOULDER[kind]*k
	var delta:=p-land.center(c)
	var span:=Rect2i()
	if absf(delta.x)+margin>1. or absf(delta.y)+margin>1.:
		var lo:=Vector2i(((p-Vector2.ONE*margin)*.5).floor())
		var hi:=Vector2i(((p+Vector2.ONE*margin)*.5).floor())
		for y in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):
				var other:=Vector2i(x,y)
				if not _site(other) or (kind!=LITTER and town_trees.has(other)):return
		span=Rect2i(lo,hi-lo+Vector2i.ONE)
	var before:=counts[kind]
	super._grow(kind,p,k,age,fixed_yaw,maxf(road_margin,ROAD_SETBACK[kind]))
	if counts[kind]>before and span.has_area():overhang[p]=span


func _root_beds()->void:
	for tree:Vector3 in trunks:
		var base:=Vector2(tree.x,tree.y)
		var cell:=Vector2i((base*.5).floor())
		var courtyard:=land.terrain(cell)==T.TOWN
		var size:=clampf(tree.z,.78,1.25)
		var incline:=land.normal_at(base)
		# 坡上落叶顺坡往下聚，平地多在下风侧，树根另一侧透出腐殖土。
		var run:=Vector2(incline.x,incline.z)
		var angle:=(run*3.8+Vector2(.57,.23)).angle()+rng.randfn(.0,.834)
		var age:=clampf(rng.randf()*.73+.26*climate.w,.04,1.)
		var leaves:=roundi(rng.randf_range(7.,14.)*climate.x*size)
		for j in leaves:
			var r:=rng.randf()
			var spread:=(.25+(1.33 if not courtyard else .54)*r*r)*size
			var q:=base+Vector2.from_angle(angle+rng.randfn(.0,.941))*spread
			_grow(LITTER,q,rng.randf_range(.69,1.37),age)
		if courtyard:continue
		var wet:=1.-smoothstep(1.,9.,land.near_water(base))
		var bank:=base+Vector2.from_angle(angle+1.87)*rng.randf_range(.71,1.39)*size
		var fertile:=not dry_hill and rng.randf()<.43+.31*climate.z+.27*wet
		for j in rng.randi_range(2,5):
			var stem:=bank+Vector2.from_angle(angle+rng.randfn(.0,.39))*rng.randfn(.0,.477)
			var kind:=FERN if fertile and j<2 else SWARD
			if j==2 and wet>.27:kind=DRIFT
			_grow(kind,stem,rng.randf_range(.67,1.24)*size,age)
		if rng.randf()>climate.y:continue
		var arm:=Vector2.from_angle(angle-.94)
		var head:=base+arm*rng.randf_range(.98,1.97)
		var wing:=arm.orthogonal()*rng.randf_range(.51,.89)
		var vigour:=rng.randf_range(.81,1.29)*(1.-climate.w*.244)
		_grow(BUSH,head,vigour,age)
		_grow(BUSH,head+wing,vigour*.69,age)
		if rng.randf()<.41:_grow(BUSH,head-wing.rotated(.35),vigour*.54,age)
		_grow(SWARD,head+arm*.47,.92,age)


func _deadwood()->void:
	# 沿实际倒枝的轴线聚集腐殖碎叶，在低处的断头长出一小片蕨。
	# 枝干由湖边同一套横坡、碰撞与远近端落地检查安放。
	_windfall()
	var fallen:Array[Transform3D]=[]
	for key:Vector3i in patches:
		if key.z!=SNAG:continue
		for pose:Transform3D in patches[key][0]:fallen.append(pose)
	for log_pose:Transform3D in fallen:
		var center:=Vector2(log_pose.origin.x,log_pose.origin.z)
		var axis:=Vector2(log_pose.basis.x.x,log_pose.basis.x.z)
		var side:=axis.orthogonal().normalized()
		if land.ground(center+axis*.48)>land.ground(center-axis*.48):axis=-axis
		if land.ground(center+side*.23)>land.ground(center-side*.23):side=-side
		for j in rng.randi_range(4,8):
			var p:=center+axis*rng.randf_range(-.57,.62)+side*rng.randf_range(.135,.41)
			_grow(LITTER,p,rng.randf_range(.63,1.03),rng.randf_range(.0,.36))
		_grow(SWARD if dry_hill else FERN,center+axis*.67+side*.17,.79,.26)


func _crevices()->void:
	for rock:Vector3 in rocks:
		var base:=Vector2(rock.x,rock.y)
		var cell:=Vector2i((base*.5).floor())
		var cover:=shade[cell.x+cell.y*land.w]
		var water:=1.-smoothstep(1.3,8.3,land.near_water(base))
		if rng.randf()>.21+.54*cover+.47*water+(.11 if dry_hill else 0.):continue
		var age:=clampf(.32+climate.w*.39+rng.randfn(.0,.19),.0,1.)
		var side:=Vector2.from_angle(rng.randf_range(.0,TAU))
		var lush:=not dry_hill and cover+water>.65
		for j in rng.randi_range(3,7):
			var q:=base+side.rotated(rng.randfn(.0,.655))*(rock.z+rng.randf_range(.103,.486))
			var kind:=SWARD
			if lush and j==0:kind=FERN
			elif j==1 and cover>.19:kind=LITTER
			elif j==2 and water>.18:kind=DRIFT
			_grow(kind,q,rng.randf_range(.57,.97),age)


func _openings()->void:
	# 两种频率决定林隙的疏密和叶龄；根沿等高线成带，留出自然空地。
	# 城镇只沿江岸生草，骑战平原只在树荫、沟边和荆棘旁出苗。
	for y in land.h:
		for x in land.w:
			var c:=Vector2i(x,y)
			if not _site(c) or town_trees.has(c):continue
			var p:=land.center(c)
			var tile:=land.terrain(c)
			var cover:=shade[x+y*land.w]
			var shore:=1.-smoothstep(1.5,9.3,land.near_water(p))
			if tile==T.FOREST:cover=maxf(cover,.49)
			elif tile==T.MARSH:shore=maxf(shore,.85)
			if cover<.038 and shore<.02 and not dry_hill:continue
			var local:=land.noise.get_noise_2dv(p*.58+Vector2(-17.,37.))
			var fertile:=.13+.63*cover+.64*shore+.57*local
			if dry_hill:fertile+=.19
			if rng.randf()>climate.z*fertile:continue
			var origin:=p+Vector2(rng.randf_range(-1.04,1.04),rng.randf_range(-1.04,1.04))
			var grade:=land.normal_at(origin)
			var axis:=Vector2(-grade.z,grade.x).rotated(rng.randfn(.0,.44)).normalized()
			if axis==Vector2.ZERO:axis=Vector2.from_angle(rng.randf_range(0.,TAU))
			var spread:=rng.randf_range(.56,1.411)
			var wet:=not dry_hill and rng.randf()<.12+.48*shore+.11*cover
			var fern:=not dry_hill and cover>.42 and local>.04
			var age:=clampf(.29+climate.w*.4+.51*local+rng.randfn(.0,.17),.0,1.)
			var size:=rng.randf_range(.77,1.29)*(1.-climate.w*.22)
			for j in rng.randi_range(5,10):
				var r:=rng.randf_range(-1.,1.)
				var point:=origin+axis*(spread*r)+axis.orthogonal()*(.21*r*r+rng.randfn(.0,.224))
				var kind:=SWARD
				if j==0 and fern:kind=FERN
				elif wet and j<4:kind=DRIFT
				elif j<2 and cover>.59:kind=LITTER
				var scale_by:=size*rng.randf_range(.66,1.17)*(1.-.22*absf(r))
				_grow(kind,point,scale_by,age)


# 快活林路边的干草与林下落叶。窄小种群向草坡伸展，留出屋前脚道。
func _inn_verges() -> void:
	var road := preload("res://chronicle/terrain/wine_road90.gd")
	var seats: Array = land.get_meta("booths90",[])
	for side: float in [-1.,1.]:
		for j in 57:
			var x := 13.32+j*1.403+rng.randf_range(-.535,.535)
			var offset := 4.37+.562*sin(x*.482)+.423*cos(x*.912)
			var cluster := Vector2(x,39.+side*offset)
			for k in 3:
				var center := cluster+Vector2(rng.randfn(0.,.271),side*(k*3.05+rng.randf_range(.12,1.91)))
				var age := clampf(.39+.275*cos(x*.537)+rng.randfn(0.,.093),.043,.927)
				var axis := Vector2.RIGHT.rotated(rng.randf_range(-.497,.497))
				if rng.randf() < .16:continue
				var gap := false
				for yard: Vector2 in road.YARDS:
					if absf(center.x-yard.x) < 3.33 and absf(center.y-yard.y-1.4)<4.38:
						gap=true
				for shop: Vector3 in seats:
					if center.distance_squared_to(Vector2(shop.x,shop.z))<5.4:gap=true
				if gap:continue
				var scale_by := rng.randf_range(.748,1.47)
				var cnt := rng.randi_range(5,12)
				for n in cnt:
					var pos := center+axis*rng.randfn(0.,.703)+axis.orthogonal()*rng.randfn(0.,.385)
					var kind := SWARD
					if n==0 and k>0 and rng.randf()<.34:kind=BUSH
					elif n==1 and k>0:kind=FERN
					elif n<3:kind=DRIFT
					elif n==3:kind=LITTER
					var factor := .74 if kind == BUSH else 1.
					_grow(kind,pos,scale_by*factor*rng.randf_range(.54,1.12),age)


func _weave(geo:Landscape)->void:
	# PC 层岩有旋转和倾角，按其三维包围半径留空。移动端仍用
	# nature 的未倾斜山形，按平面投影避让。树根外沿允许积叶交叠。
	rock_radius=Vector2(1.612,.758) if geo.has_meta("ridge80") else Vector2(1.37,.87)
	trunk_radius=Vector2(.348,.245)
	_survey(geo)
	rng.seed=land.salt+800119
	_deadwood()
	for tree:Vector3 in trunks:
		var p:=Vector2(tree.x,tree.y)
		var c:=Vector2i((p*.5).floor())
		if land.terrain(c)==T.TOWN:town_trees[c]=p
	rng.seed=land.salt+800123
	_root_beds()
	rng.seed=land.salt+800137
	_crevices()
	rng.seed=land.salt+800153
	_openings()
	if land.level=="level7" and not land.editable:
		rng.seed=land.salt+900731
		_inn_verges()
