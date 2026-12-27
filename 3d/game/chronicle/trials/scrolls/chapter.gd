extends RefCounted
## 只接收本英雄已学过的后卷变招。位置为战斗坐标（16 单位一米），时间为每秒 30 步。
## 不把英雄、run、g 或自身强引用留在局内字典。延时动作排入 g._after，切关时统一丢弃。
## 每位英雄的编号 4～7 对应后卷四枚。前卷编号 0～3 永久保留。

func cast(_g,_run,_h:Dictionary,_data:Dictionary)->void:
	pass

func hit(_g,_run,_h:Dictionary,_foe:SagaUnit,_damage:float,_id:String,_basic:bool)->void:
	pass

func wounded(_g,_run,_h:Dictionary,_attacker)->void:
	pass

func evade(_g,_run,_h:Dictionary,_p:Vector2)->void:
	pass

func tick(_g,_run,_h:Dictionary)->void:
	pass
