extends RefCounted
## 图鉴的技能页只读取正式技能、常规天赋和闯关卡面，不开启战斗或抽取奖励。
const Traits=preload("res://chronicle/core/hero_traits.gd")
const Gifts=preload("res://chronicle/trials/talents.gd")
const Arts=preload("res://chronicle/trials/arts.gd")

static func talent(key:String,unit:Dictionary,abilities:Dictionary)->Dictionary:
	if not (Traits.GIFTS.has(key) or Traits.Extra.TABLE.has(key) or unit.get("hero",false)):return {}
	if unit.get("noncombat",false) or unit.get("building",false):return {}
	var slots:=[]
	for id in unit.get("abilities",[]):slots.append({"id":id})
	var variant:=Traits.Extra.special(key,slots)
	if not variant.is_empty():
		var skill:String=abilities.get(variant[6],{}).get("name","首招")
		return {"title":variant[1],"detail":Traits.Extra.describe(variant,skill),"variant":true}
	return {"title":Traits.field_title(key),"detail":Traits.field_text(key,abilities),"variant":false}

static func runes(key:String)->Array:
	return Arts.normal_profile(key).get("runes",[])

static func growth(key:String)->String:
	var marks:=PackedStringArray()
	for stage in Gifts.MILESTONES:marks.append(str(stage))
	var values:=PackedStringArray()
	for i in Gifts.STEPS.size():values.append(Gifts.Recovery.percent(Gifts.rate(key,1,i+1)))
	return "普通难度下通过第 %s 关后，天赋自动升阶。回复比例为 %s。"%["、".join(marks)," → ".join(values)]
