class_name TrialChallenges
extends RefCounted
## 官方固定试炼样板（D4-A 止损实验：仅 1 张 8 波 10–12 分钟固定配置挑战）。
## 复用 custom_defense.gd 运行通道，保持 custom 分类、不写经典 30 波续玩槽、不触发官方成就。

const TWIN_SHOALS_ID := "twin_shoals_trial"


static func twin_shoals_config() -> Dictionary:
	return {
		"trial_id": TWIN_SHOALS_ID,
		"name": "梁山试炼·双滩告急",
		"subtitle": "8波固定试炼 · 双滩换边攻防",
		"intro_text": "【梁山试炼·双滩告急】固定经济与 2 员英雄上限，10–12 分钟 8 波快节奏攻防！官军将在鸭嘴滩、金沙滩与山前大路轮番换边并配投石车压境，留意顶栏下波路线预告，守住忠义堂即告凯旋。",
		"start_gold": 420,
		"start_wood": 260,
		"pop_cap": 28,
		"hero_cap": 2,
		"fixed_scale": true,
		"units": {},
		"abilities": {},
		"waves": [
			{
				"t": 60.0,
				"cata": 0,
				"msg": "第一波：官军前锋抢登鸭嘴滩！稳住东山关后，提防下一波转攻金沙滩。",
				"groups": [["guan_dao", 6, 1, 1], ["guan_gong", 4, 1, 1]],
			},
			{
				"t": 52.0,
				"cata": 0,
				"msg": "第二波：官军换边突袭金沙滩，骑兵直扑山前关！下波将由山前大路压境。",
				"groups": [["guan_dao", 6, 2, 1], ["guan_qi", 4, 2, 1], ["guan_gong", 3, 2, 1]],
			},
			{
				"t": 52.0,
				"cata": 0,
				"msg": "第三波：山前大路步弓齐至！下波官军将同时分兵夹击鸭嘴滩与金沙滩。",
				"groups": [["guan_dao", 8, 0, 1], ["guan_gong", 5, 0, 1], ["guan_qi", 4, 0, 1]],
			},
			{
				"t": 56.0,
				"cata": 0,
				"msg": "第四波：双滩告急！栾廷玉亲攻鸭嘴滩，骑兵同步骚扰金沙滩！下波投石车与火枪队将逼近鸭嘴滩。",
				"groups": [["luan_tingyu", 1, 1, 1], ["guan_dao", 7, 1, 1], ["guan_gong", 4, 2, 1], ["guan_qi", 5, 2, 1]],
			},
			{
				"t": 56.0,
				"cata": 1,
				"msg": "第五波：投石车与震天雷直轰鸭嘴滩东山关！下波呼延灼连环铁骑将换边奇袭金沙滩。",
				"groups": [["guan_bomber", 3, 1, 1], ["guan_musket", 4, 1, 1], ["guan_dao", 8, 1, 1], ["guan_gong", 5, 0, 1]],
			},
			{
				"t": 58.0,
				"cata": 1,
				"msg": "第六波：呼延灼铁骑配投石车猛攻金沙滩，骆驼快骑牵制鸭嘴滩！下波将由山前大路与双滩三路试探。",
				"groups": [["hu_yanzhuo", 1, 2, 2], ["guan_jingqi", 6, 2, 2], ["guan_gong", 6, 2, 2], ["camel_rider", 4, 1, 1]],
			},
			{
				"t": 60.0,
				"cata": 1,
				"msg": "第七波：没羽箭张清督投石车压山前大路，双滩烽烟并起！守住此阵，迎战最终决战！",
				"groups": [["zhang_qing", 1, 0, 2], ["guan_jingqi", 6, 0, 2], ["guan_bomber", 4, 1, 2], ["guan_zhanzi", 6, 2, 2], ["guan_gong", 6, 1, 2]],
			},
			{
				"t": 66.0,
				"cata": 2,
				"msg": "最终波：高太尉攻鸭嘴滩、史文恭扑金沙滩，三路官军倾巢总攻——守住忠义堂即告凯旋！",
				"groups": [["gao_qiu", 1, 1, 2], ["shi_wengong", 1, 2, 2], ["guan_jingqi", 7, 1, 2], ["guan_zhanzi", 7, 2, 2], ["guan_musket", 5, 0, 2], ["guan_gong", 8, 1, 2]],
			},
		],
	}
