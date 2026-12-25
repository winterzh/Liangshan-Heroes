extends RefCounted
## 孟州官道的逻辑铺面。四家可饮酒的店和招牌由关卡实体登记，其余固定摊位
## 不生成可选的假建筑。避让铺面与摊主，留出官道中线、酒望旗标和挑衅位置。
## 这些格子是固定步逻辑数据，不从可见性、镜头或三维网格反推。
const Clearance := preload("res://chronicle/defense/clearance.gd")
const SITES := [
	Rect2i(11,15,3,2), # 客店及灶后
	Rect2i(18,21,3,2), # 酒瓮
	Rect2i(28,16,3,2), # 布庄
	Rect2i(37,20,3,2), # 赌坊
	Rect2i(46,17,2,2), # 兑坊
	Rect2i(51,21,3,2), # 茶肆
	Rect2i(48,16,3,3), # 快活林正楼
	Rect2i(47,12,3,3), Rect2i(55,25,3,3), Rect2i(46,27,3,3), # 地形已有的三处民居
]
const EXCHANGE := Vector2(93.88,36.84)


static func install(map) -> void:
	map.clearance = Clearance.new(map.w)
	for i in SITES.size():
		var site: Rect2i = SITES[i]
		# 正编号只留给实体。已存档的动态占地、已烘入地形的宅基均不得重复计数。
		map.clearance.register_cells(-1-i,site)
		for y in range(site.position.y,site.end.y):
			for x in range(site.position.x,site.end.x):
				var cell:=Vector2i(x,y)
				if map.is_open_cell(cell):
					map.block_footprint(cell,0,true)


# 80110 及以前的旧档可能恰在棚内存盘，或有横穿客舍的未完成路点。
# 只修正受影响的身体和剩余路线，不撤销玩家指令、酒势或任务交互。
static func restore(b) -> void:
	var map = b.map
	var old_revision: int = map.navigation_revision()
	install(map)
	for u in b.units:
		if not u.is_building or u.hp<=0. or not u.setup_def.get("mission_solid",false):continue
		if u.get_meta("footprint_blocked",false):
			map.register_clearance(u,u.get_meta("fcell"),int(u.get_meta("fhalf")))
		else:
			b.register_building_footprint(u)
	if old_revision==map.navigation_revision():return
	for u in b.units:
		if not b._wall_actor(u):continue
		b.eject_from_buildings(u)
		map.sync_render_position(u)
		u._last_pos=u.position
		u._stuck_t=.0
		if u._has_home and not map.is_open_world(u._home,"land"):
			var home: Vector2i=map.nearest_open_from(map.world_to_cell(u._home),map.world_to_cell(u.position))
			u._home=map.cell_to_world(home) if home.x>=0 else u.position
		var before: Vector2 = u.position
		for i in range(u._path_i,u._path.size()):
			var next: Vector2=u._path[i]
			if not map.body_open(before,next,"land",u.radius):
				u._path=map.find_path(u.position,u._path[-1],u.faction,"land")
				u._path_i=0
				u._path_revision=map.navigation_revision() if u.manual_order_active else -1
				u._repath=.0
				break
			before=next
