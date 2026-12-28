extends RefCounted
## 独立列出后卷，保证旧版起手编号和四个按键的含义不变。
const Pilgrim=preload("res://chronicle/trials/scrolls/pilgrim.gd")
const Storm=preload("res://chronicle/trials/scrolls/storm.gd")
const Tiger=preload("res://chronicle/trials/scrolls/tiger.gd")
const Duel=preload("res://chronicle/trials/scrolls/duel.gd")
const Strategist=preload("res://chronicle/trials/scrolls/strategist.gd")
const CHAPTERS:={
	"lu_zhishen":Pilgrim,"gongsun_sheng":Pilgrim,"hua_rong":Storm,"qin_ming":Storm,
	"lin_chong":Duel,"hu_sanniang":Duel,"song_jiang":Strategist,"wu_yong":Strategist,
	"wu_song":Tiger,"li_kui":Tiger
}

static func cards(key:String)->Array:
	return CHAPTERS[key].CARDS[key]

static func timers(key:String)->Array:
	return CHAPTERS[key].TIMERS.get(key,[]) if CHAPTERS.has(key) else []
