extends RefCounted
## 驻守战大图。保留旧寨内的经济区、建筑地基与两座关隘，在东南开辟独立水寨关。
## 旧存档、双滩告急和带舰队、固定炮台的自定义阵图仍有自己的航道。
const T:=GameMap.T
const Layout=preload("res://chronicle/core/liangshan_layout.gd")
const SIZE:=Vector2i(88,92)
const FORD:=Vector2i(27,44)
const DEPOT:=Vector2i(12,35)
const CAMPS:=[Vector2i(80,32),Vector2i(80,84),Vector2i(18,84)]
const TRAILS:=[
	[Vector2(80,32),Vector2(66,32),Vector2(56,29),Vector2(46,32),Vector2(38,32),Vector2(31,32)],
	[Vector2(80,84),Vector2(69,76),Vector2(57,64),Vector2(47,61),Vector2(40,55),Vector2(30,52),Vector2(27,48),Vector2(27,44)],
	[Vector2(18,84),Vector2(18,70),Vector2(15,61),Vector2(18,53),Vector2(18,44)]
]
const WEST:=[Vector2i(8,31),Vector2i(10,31),Vector2i(12,32),Vector2i(13,29),
	Vector2i(8,40),Vector2i(10,40),Vector2i(12,39),Vector2i(13,41)]
const CREW:=[Vector2i(10,35),Vector2i(14,36),Vector2i(11,30),Vector2i(14,32),Vector2i(13,38)]
const FIRST_LOGS:=[Vector2i(10,40),Vector2i(11,29),Vector2i(12,32),Vector2i(12,39)]
const OUTER:=[Rect2i(70,23,18,19),Rect2i(70,75,18,17),Rect2i(8,75,21,17)]

static func paint(map:GameMap)->void:
	map.set_meta("three_roads",true)
	map.set_meta("liangshan_rts_court",true)
	map.set_meta("zhongyi_hall_facing_cardinal","south")
	map.set_meta("zhongyi_hall_front_vector",Vector2i.DOWN)
	# Keep the three causeways separated by lake water until the stockade.
	# Vary each bank along the trail, with narrower crossings outside camp.
	for z in SIZE.y:
		for x in SIZE.x:
			var p:=Vector2(x,z)
			var edge:=sin(x*.47+z*.34)*.49+cos(z*.81-x*.24)*.42+sin(x*.12-z*.09)*.78
			var d:=INF
			for lane in 3:
				var path:Array=TRAILS[lane]
				# Exact Euclidean distance to the centreline keeps even diagonal straights navigable.
				for j in range(1,path.size()):
					var projected:=Geometry2D.get_closest_point_to_segment(p,path[j-1],path[j])
					d=minf(d,p.distance_to(projected)-3.63)
				d=minf(d,p.distance_to(Vector2(CAMPS[lane]))-6.1)
			var coast:=d+edge*.78
			var hillside:=((p-Vector2(17,21))/Vector2(15.8,18.5)).length()
			var upper:=((p-Vector2(29,13))/Vector2(11.6,9.1)).length()
			var island:=minf(((p-Vector2(62,12))/Vector2(14.8,6.2)).length(),((p-Vector2(67,49))/Vector2(10.,5.3)).length())
			if z<30:
				coast=minf(coast,(minf(hillside,upper)-1.)*12.+edge)
			# Small, non-traversable rocky islets frame the northern cove. No detached spawn cells.
			if coast>3. and island<1.+edge*.087:
				map.set_cell_t(x,z,T.CLIFF)
			elif coast<-.92:
				var cover:=T.FOREST if z<24 or (d> -2.9 and edge<-.74) else T.GRASS
				if z<17 and hillside<.66:cover=T.CLIFF
				map.set_cell_t(x,z,cover)
			elif coast<.44:
				map.set_cell_t(x,z,T.MARSH)
			elif coast<1.5:
				map.set_cell_t(x,z,T.REEDS if (x*7+z*11)%10<7 else T.SHORE)
	# Snip two tips that could let troops switch roads immediately in front of the two southern gates.
	for z in range(45,57):
		map.set_cell_t(23,z,T.WATER)
		map.set_cell_t(24,z,T.WATER)
	for path in TRAILS:map.paint_path(path,1,T.ROAD)
	Layout.paint(map)
	map.fill_rect(16,45,5,7,T.ROAD)
	map.fill_rect(FORD.x-2,FORD.y,5,3,T.ROAD)
	map.paint_path([Vector2(27,44),Vector2(27,40),Vector2(24,37),Vector2(21,35)],1,T.ROAD)
	map.fill_rect(17,29,3,3,T.HALL)

static func landing(map:GameMap,gate:Vector2i,offset:Vector2i,profile:String)->Vector2i:
	var lane:=CAMPS.find(gate)
	if lane<0:return map.nearest_open(gate+offset,profile)
	var zone:Rect2i=OUTER[lane]
	var center:Vector2i=(gate+offset).clamp(zone.position,zone.end-Vector2i.ONE)
	const YARD:=Vector2i(18,34)
	for r in range(maxi(zone.size.x,zone.size.y)):
		for dy in range(-r,r+1):
			for dx in range(-r,r+1,1 if absi(dy)==r else 2*r):
				var c:=center+Vector2i(dx,dy)
				if not zone.has_point(c) or not map.is_open_cell(c,profile):continue
				if not map.roads or map.roads.on_shore(map,c,YARD):return c
	return Vector2i(-1,-1)

## 仅在开战时执行一次。工地使用和手动建造相同的花费、可取消状态与工期。
static func open_economy(b,crew:Array)->void:
	var mine:SagaUnit
	var trees:={}
	for u in b.units:
		if not is_instance_valid(u) or not u.is_resource or u.res_left<=0.:continue
		if u.key=="gold_mine":mine=u
		elif u.key=="tree":trees[b.map.world_to_cell(u.position)]=u
	var builder:SagaUnit=crew[1] if crew.size()>1 else null
	var site:SagaUnit
	if builder and mine and b.building_terrain_valid("depot",DEPOT) and b.outposts.site_ok(b,DEPOT,b.building_footprint_half("depot")) and not b.outposts.workers(b.map,[builder],DEPOT).is_empty():
		var cost:Dictionary=b._defs.depot
		if b.spend(cost.cost_gold,cost.cost_wood):
			site=b.ai_start_construction("depot",DEPOT,SagaUnit.FACTION_LIANG,builder)
			if not site:b.refund(cost.cost_gold,cost.cost_wood)
	for i in crew.size():
		var worker:SagaUnit=crew[i]
		var target:SagaUnit=mine if not i else trees.get(FIRST_LOGS[(i-1)%FIRST_LOGS.size()])
		if not is_instance_valid(target):target=b.nearest_resource(worker.position,"gold" if not i else "wood")
		if target:worker.order_gather(target,worker==builder and site!=null)
	if site:b.msg("矿旁开建仓库。喽啰已分赴金矿和林地，完工后再添一人伐木。",4.)
	else:b.msg("喽啰已开始采金伐木。",3.)

## Split the counts after applying the difficulty multiplier. Never mint extra
## units or duplicate a named commander. Forecast and spawn use the same list.
## Classic assistance changes routes, never the named troops, counts, timings or RNG.
## Keep siege (wave % 3) on the main approach. Preview and deployment share this code.
static func deploy_groups(level,raw:Array,scale:float,wave:=-1)->Array:
	var groups:=raw.duplicate(true)
	var strength:=[0,0,0]
	var rotating: bool = level.three_roads and wave >= 0 and level.defense_rotation and (wave+1)%10 != 0
	var first := wave % 3
	var active_lanes: Array = [first] if wave < 3 else [first, (first+1)%3]
	for g in groups:
		g[1]=level._wave_group_count(String(g[0]),int(g[1]),scale)
		if rotating:
			g[2] = active_lanes[int(g[2]) % active_lanes.size()]
		strength[clampi(int(g[2]),0,2)]+=int(g[1])
	if not level.three_roads or not strength.has(0):return groups
	for lane in 3:
		if strength[lane] or (rotating and lane not in active_lanes):continue
		var donor:=-1
		for index in groups.size():
			var member:Array=groups[index]
			if int(member[1])<2 or level._is_hero_key(member[0]):continue
			if donor<0 or int(member[1])>int(groups[donor][1]):donor=index
		if donor<0:continue
		var source:Array=groups[donor]
		var count:=maxi(1,roundi(float(source[1])/float(2 if rotating else 1+strength.count(0))))
		var detachment:=source.duplicate()
		source[1]-=count
		strength[source[2]]-=count
		strength[lane]+=count
		detachment[1]=count
		detachment[2]=lane
		groups.append(detachment)
	return groups
