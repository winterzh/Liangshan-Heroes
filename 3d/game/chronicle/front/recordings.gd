extends RefCounted
const Sound = preload("res://audio/soundscape.gd")
const MenuScore = preload("res://audio/main_theme.gd")
const MANIFEST := "res://assets/audio/manifest.json"
const TITLES := {
	"menu":"主菜单","calm":"山水","battle":"战斗","victory":"胜利","defeat":"战败","alert":"警报","amb_pines":"松涛",
	"amb_plain":"原野","amb_reeds":"苇丛","atk_axe":"斧击","atk_bow":"弓弦","atk_catapult":"投石机",
	"atk_crossbow":"弩机","atk_fist":"拳脚","atk_mace":"锤击","atk_spear":"枪刺","atk_staff":"棍击",
	"atk_sword":"刀剑","attack_order":"进攻号令","build":"营建","cant":"无法执行","cast":"施放技能",
	"strike_wind":"挥刃破风","strike_thrust":"枪尖刺入","strike_iron":"禅杖重击","strike_cleave":"斧刃劈落",
	"strike_edge":"刀锋交击","strike_punch":"拳脚着身","strike_shaft":"箭镞命中","strike_guard":"盾面格挡",
	"click":"点选","complete":"建造完成","death":"倒地","follow":"跟随","foot":"步履","hit":"命中",
	"hold":"据守","hoof":"蹄声","levelup":"晋级","order":"军令","page":"翻页","patrol":"巡逻",
	"queue":"队列","select":"选择","sk_axes":"双斧","sk_banner":"旌旗","sk_beast":"猛兽",
	"sk_blink":"闪身","sk_chain":"连环","sk_charge":"冲锋","sk_chrono":"时停","sk_debuff":"削弱",
	"sk_fire":"烈焰","sk_fury":"怒意","sk_haste":"疾行","sk_holy":"灵光","sk_ice":"冰霜",
	"sk_poison":"毒雾","sk_rain":"骤雨","sk_rally":"振奋","sk_shadow":"暗影","sk_smite":"重击",
	"sk_stone":"落石","sk_swap":"换位","sk_sweep":"横扫","sk_thrust":"突刺","sk_thunder":"惊雷",
	"sk_water":"水势","splash":"入水","stop":"停止",
	"fort_advance":"来袭军号","fort_last":"末波军号","fort_warning":"城防警钟",
	"fort_breach":"破门警报","fort_return":"英雄重返"
}
const LOCAL := {
	"mountain":"泽上行","signal":"战鼓","reed":"苇风","waves":"水浪","downpour":"大雨",
	"embers":"火星","crickets":"虫鸣","touch":"落印","order":"传令","advance":"进发",
	"ready":"整队","alarm":"告警","chime":"铃音","vow":"誓师","wind":"起风","thunder":"雷声",
	"rain":"雨点","flare":"举火","board":"登舟","wake":"船尾浪","breach":"破阵","fall":"落水",
	"charge":"突进","guard":"格挡","swing":"挥击","rush":"掠过","miss":"闪避","arrow":"飞箭",
	"magic":"符法","wood":"木响","steel":"金铁","step":"脚步","oar":"桨声","win":"凯旋","loss":"折戟"
}
var groups := {}
var paths: Array[String] = []

func collect() -> void:
	_add("bgm_"+MenuScore.ID,MenuScore.TITLE,0,"menu",MenuScore.PATH,MenuScore.WAVE)
	if FileAccess.file_exists(MANIFEST):
		var sheet: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
		if sheet is Dictionary:
			for row in sheet.get("assets",[]):
				var path := "res://"+str(row.get("path",""))
				if not path.begins_with("res://assets/audio/") or path.contains(".."):
					continue
				var music: bool = row.get("kind","")=="bgm"
				var slot := str(row.get("slot",""))
				var title: String = row.get("title",TITLES.get(slot,slot))
				if title.strip_edges().is_empty():title=TITLES.get(slot,slot)
				var id: String = row.id if music else "fx_"+slot
				_add(id,title,0 if music else 1,slot,path,str(row.get("waveform","")))
	for name in Sound.BEDS+Sound.ONCE:
		var stem := str(name).trim_suffix("_b").trim_suffix("_c")
		var tab := 0 if stem in ["mountain","signal","win","loss"] else 1
		_add("wind_"+stem,LOCAL.get(stem,stem),tab,"wind","res://audio/"+name+".wav","")

func _add(id: String, title: String, tab: int, slot: String, path: String, wave: String) -> void:
	if path in paths or not ResourceLoader.exists(path):
		return
	if not groups.has(id):
		groups[id] = {"title":title,"tab":tab,"slot":slot,"takes":[]}
	groups[id].takes.append({"path":path,"wave":wave})
	paths.append(path)

func open(take: Dictionary) -> AudioStream:
	var source := load(take.path) as AudioStream
	if not source:
		return null
	if source is AudioStreamWAV and source.loop_mode!=AudioStreamWAV.LOOP_DISABLED:
		source = source.duplicate()
		source.loop_mode = AudioStreamWAV.LOOP_DISABLED
	elif source is AudioStreamOggVorbis and source.loop:
		source = source.duplicate()
		source.loop = false
	return source

func peaks(stream: AudioStream, wave: String) -> PackedByteArray:
	if not wave.is_empty() and wave.length()%2==0:
		return wave.hex_decode()
	var result := PackedByteArray()
	if not stream is AudioStreamWAV or stream.format!=AudioStreamWAV.FORMAT_16_BITS:
		return result
	var pcm: PackedByteArray = stream.data
	var stride := 4 if stream.stereo else 2
	var n := floori(float(pcm.size())/stride)
	for i in 160:
		var start := floori(i*n/160.)
		var end := floori((i+1)*n/160.)
		var peak := 0
		for j in range(start,end,maxi(1,floori((end-start)/128.))):
			peak = maxi(peak,absi(pcm.decode_s16(j*stride)))
		result.append(clampi(roundi(255.*sqrt(peak/32768.)),0,255))
	return result
