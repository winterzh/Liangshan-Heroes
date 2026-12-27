extends RefCounted
## 进阶附着于本人的原技能槽。单将两次进阶，双将各一次。
var learned:Dictionary={}

func _choices(_key:String,info:Dictionary,floor_num:int,solo:bool)->Array:
	if floor_num==14:
		return [[info.skills[3].id,"天罡连破","施放大招后，立刻刷新前两招。忠义双旗可回满两面。"],
			[info.skills[3].id,"不动如山","施放大招时全队获得六秒护盾，吸收相当于一半气血上限的伤害。"]]
	if floor_num==10 and solo:
		return [[info.skills[1].id,"御风","施放第二招后四秒内移速提高 45%，攻速提高 60%。"],
			[info.skills[1].id,"归元","施放第二招时回复已损气血的 25%，并解除自身减速。每六秒一次。"]]
	var first:String=info.skills[0].name
	return [[info.skills[0].id,"燎原","%s落点燃起烈火，持续四秒。"%first],
		[info.skills[0].id,"势如破竹","施放%s后三秒内每次击杀令此招提前一秒就绪。"%first]]

func offer(host,key:String,info:Dictionary,solo:bool,floor_num:int,state:Dictionary,done:Callable)->void:
	if learned.has(floor_num):
		done.call()
		return
	var refine := floor_num==10 and solo
	var label := "绝艺" if floor_num==14 else ("精修" if refine else "进阶")
	var title := "%s · 终局绝艺"%info.name if floor_num==14 else "第 %d 关 · %s%s"%[floor_num,info.name,label]
	var sub := "本局二选一，已有符文继续生效。"
	var slot := "finale" if floor_num==14 else ("study" if refine else "form")
	var choices := _choices(key,info,floor_num,solo)
	var cards := []
	for i in 2:
		var row:Array = choices[i]
		var record := {"key":key,"label":label,"slot":slot,"branch":i+1,"row":row}
		cards.append([row[1],row[2],_learn.bind(host,floor_num,state,info,record,done),row[0],{"hero":key,"study":label}])
	host.choice(title,sub,cards)

func _learn(host,floor_num:int,state:Dictionary,_info:Dictionary,record:Dictionary,done:Callable)->void:
	if learned.has(floor_num):
		return
	learned[floor_num] = record
	state[record.slot] = record.branch
	host.sound("coin")
	done.call()

func list_for(key:String)->Array:
	var rows := []
	for record in learned.values():
		if record.key==key:
			rows.append(record)
	return rows

func fresh(key:String)->Dictionary:
	var state := {}
	for record in list_for(key):
		state[record.slot] = record.branch
	return state
