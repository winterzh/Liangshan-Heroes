extends RefCounted
## 指示器和结算都传入按英雄倍率修正后的技能参数。坐标始终是地图逻辑坐标。
## 纯查询，不移动角色、不修改地形，也不依赖屏幕指针或当前的选中队伍。

static func direction(origin:Vector2, point:Vector2, face_left:bool)->Vector2:
	var delta:=point-origin
	if delta.length()<1.:
		return Vector2.LEFT if face_left else Vector2.RIGHT
	return delta.normalized()

static func open_center(field:GameMap, point:Vector2, profile:String)->Vector2:
	return field.cell_to_world(field.nearest_open(field.world_to_cell(point),profile))

static func blink_limit(origin:Vector2, point:Vector2, eff:Dictionary)->Vector2:
	var delta:=point-origin
	if delta.length()<=1.:return origin
	var distance:=minf(float(eff.get("dist",260.)),origin.distance_to(point))
	return origin+delta.normalized()*distance

static func blink(field:GameMap, origin:Vector2, point:Vector2, eff:Dictionary, profile:String)->Vector2:
	# 就地闪现保留格内原坐标。强行对齐格心会造成原地小跳。
	if (point-origin).length()<=1.:return origin
	var end:=blink_limit(origin,point,eff)
	# 闯关闪避已按整段通路逐步检查。落脚再吸到格心可能将已经躲开的玩家送回红区。
	if eff.get("clear_path",false) and field.is_open_world(end,profile):return end
	return open_center(field,end,profile)

static func blink_shot(field:GameMap, origin:Vector2, point:Vector2, eff:Dictionary, radius:float,
		face_left:bool, profile:String)->Dictionary:
	# 花荣的最短位移为 60。自定义的旧式带伤害技能沿未对齐格心的方向判定。
	var dir:=direction(origin,point,face_left)
	var distance:=minf(float(eff.get("len",radius)),maxf(60.,origin.distance_to(point)))
	var end:=origin+dir*distance
	return {"dir":dir,"length":distance,"end":end,"landing":open_center(field,end,profile)}

static func sector(origin:Vector2, point:Vector2, eff:Dictionary, radius:float, face_left:bool)->Dictionary:
	return {"dir":direction(origin,point,face_left),"reach":float(eff.get("range",radius)),
		"half_angle":deg_to_rad(float(eff.get("arc",60.))*.5)}

# Walking to a cast target ends upon entering reach. The next queued move
# starts there, not at the target's feet. A path can have several bends.
static func entry(a:Vector2, z:Vector2, target:Vector2, reach:float)->Vector2:
	if not is_finite(reach) or a.distance_squared_to(target)<=reach*reach:return a
	if a==z:return Vector2.INF
	var t:=Geometry2D.segment_intersects_circle(a,z,target,reach)
	return a.lerp(z,t) if t>=0. and t<=1. else Vector2.INF
