extends RefCounted
## 《水泊百景》游览条。地名由主按钮和九宫格共用，编号、箭头与存档索引留在界面层。
const LANG := ["zh_TW", "en", "ja", "ko", "ru", "de", "es"]
const WORDS := {
	"翠云灯市": ["翠雲燈市", "Lantern Fair", "翠雲の灯市", "취운 등불장", "Ярмарка", "Lichterfest", "Farolillos"],
	"大名城关": ["大名城關", "Daming Gate", "大名城門", "대명 성문", "Дамин", "Daming-Tor", "Pta. Daming"],
	"江州府衙": ["江州府衙", "Prefecture", "江州府衙", "강주 관아", "Управа", "Amtssitz", "Prefectura"],
	"忠义山寨": ["忠義山寨", "Loyalty Fort", "忠義の砦", "충의 산채", "Крепость", "Bergfeste", "Fortaleza"],
	"松崖山门": ["松崖山門", "Pine Gate", "松崖の山門", "송애 산문", "Горные врата", "Kieferntor", "El Pinar"],
	"竹溪渡": ["竹溪渡", "Zhuxi Ferry", "竹渓の渡し", "죽계 나루", "Переправа", "Zhuxi-Fähre", "Paso Zhuxi"],
	"稻香村": ["稻香村", "Rice Village", "稲香村", "도향촌", "Деревня", "Reisdorf", "Daoxiang"],
	"临湖船坞": ["臨湖船塢", "Lake Docks", "湖畔の船渠", "호반 조선소", "Верфь", "Werft am See", "Astillero"],
	"点将校场": ["點將校場", "Drill Field", "練兵場", "연병장", "Плац", "Übungsplatz", "Patio militar"],
	"晴昼": ["晴晝", "Day", "晴天", "맑음", "День", "Tag", "Día"],
	"斜阳": ["斜陽", "Dusk", "夕陽", "노을", "Закат", "Abend", "Ocaso"],
	"夜灯": ["夜燈", "Night", "夜灯", "등불", "Ночь", "Nacht", "Noche"],
	"烟雨": ["煙雨", "Rain", "霧雨", "안개비", "Дождь", "Regen", "Lluvia"],
	"净景": ["淨景", "Hide", "隠す", "숨김", "Вид", "Pur", "Vista"],
	"展开九处景观": [
		"展開九處景觀", "Choose one of nine sights", "九つの景勝地から選ぶ", "아홉 명소 중 선택",
		"Выбрать одно из девяти мест", "Einen von neun Orten wählen", "Elegir uno de los nueve lugares"
	],
	"上一景  Page Up": [
		"上一景  Page Up", "Previous sight  Page Up", "前の景色  Page Up", "이전 명소  Page Up",
		"Назад  Page Up", "Voriger Ort  Page Up", "Lugar anterior  Page Up"
	],
	"下一景  Page Down": [
		"下一景  Page Down", "Next sight  Page Down", "次の景色  Page Down", "다음 명소  Page Down",
		"Вперёд  Page Down", "Nächster Ort  Page Down", "Lugar siguiente  Page Down"
	],
	"切换晴昼、斜阳、夜灯、烟雨": [
		"切換晴晝、斜陽、夜燈、煙雨", "Cycle through daylight, sunset, lantern light and rain",
		"晴天・夕陽・夜灯・霧雨を切り替える", "맑음, 노을, 등불, 안개비 전환",
		"Сменить освещение и погоду · День, закат, ночные огни, дождь",
		"Zwischen Tag, Abend, Lichtern bei Nacht und Regen wechseln",
		"Alternar entre día, ocaso, noche con faroles y lluvia"
	],
	"暂收界面  F10   ·   再按 F10 或 Esc 返回": [
		"暫收介面  F10   ·   再按 F10 或 Esc 返回", "Hide interface  F10   ·   Restore with F10 or Esc",
		"画面表示を隠す  F10   ·   F10 または Esc で戻る", "화면 UI 숨기기  F10   ·   F10 또는 Esc로 복귀",
		"Скрыть интерфейс  F10   ·   Вернуть  F10 или Esc",
		"Oberfläche ausblenden  F10   ·   Zurück mit F10 oder Esc",
		"Ocultar interfaz  F10   ·   Volver con F10 o Esc"
	],
}


static func text(cn:String) -> String:
	var index := LANG.find(Localize.locale)
	if index >= 0 and WORDS.has(cn):
		return WORDS[cn][index]
	# 「返回」等通用词已在现有语言包中。
	return Localize.text(cn)
