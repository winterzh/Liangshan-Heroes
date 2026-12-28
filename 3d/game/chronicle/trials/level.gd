extends LevelBase
## 关卡坐标以米表示，正常战场的格点、碰撞、施法距离用逻辑像素表示。
const OFFSET:=Vector2(23.,11.5)
const SCALE:=float(GameMap.CELL)/2.
var blocks:Array[Rect2]=[]

static func logic(p:Vector2)->Vector2:
	return (p+OFFSET)*SCALE

static func meters(p:Vector2)->Vector2:
	return p/SCALE-OFFSET

func id()->String:return "gauntlet"
func display_title()->String:return "巨菇之乱"
func auto_start_after_intro()->bool:return true
func uses_campaign_difficulty()->bool:return false
func ignores_defense_scale()->bool:return true
func map_w()->int:return 35
func map_h()->int:return 19
func camera_start_cell()->Vector2i:return Vector2i(17,9)

func apply_overrides(defs:Dictionary,_abilities:Dictionary)->void:
	# 战役里的阮氏好汉是剧情单位。和驻守招募相同，只在本场副本启用英雄成长。
	var second:Dictionary=defs["ruan_brother"]
	second.hero=true
	second.name="阮小二"
	second.art_variant="ruan_xiaoer"

func paint_map(chart:GameMap)->void:
	for y in chart.h:
		for x in chart.w:
			var p:=meters(chart.cell_to_world(Vector2i(x,y)))
			for rect in blocks:
				if rect.has_point(p):
					chart.set_cell_t(x,y,GameMap.T.CLIFF)
					break
