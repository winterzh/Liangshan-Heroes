extends RefCounted
## 触屏和键鼠共用的编队提示，以及触屏专用短文案。
const LANG := ["zh_CN", "zh_TW", "en", "ja", "ko", "ru", "de", "es"]
const WORDS := {
	"squad": ["全队指令", "全隊指令", "Group orders", "部隊命令", "부대 명령", "Приказы", "Befehle", "Órdenes"],
	"order_count": ["%d 人", "%d 人", "%d units", "%d 人", "%d 명", "%d ед.", "%d Einh.", "%d uds."],
	"leader": ["领队不跟随自己", "領隊不跟隨自己", "The leader is excluded", "先導役を除く", "선두 제외", "Кроме ведущего", "Ohne Anführer", "Se excluye al líder"],
	"frames": ["帧时间", "影格時間", "Frame times", "フレーム時間", "프레임 시간", "Время кадра", "Framezeiten", "Fotogramas"],
	"collapse": ["收起", "收合", "Collapse", "閉じる", "접기", "Свернуть", "Schließen", "Cerrar"],
	"no_frames": ["开战后可查看", "開戰後可查看", "Start battle to see frame times", "戦闘開始後に表示します", "전투 시작 후 확인 가능", "Доступно после начала боя", "Verfügbar nach Kampfbeginn", "Disponible al iniciar el combate"],
	"ram": [
		"选中步兵，点「跟随」，再点撞车指派护卫。", "選中步兵，點「跟隨」，再點撞車指派護衛。",
		"Select infantry, tap Follow, then tap the ram to assign guards.",
		"歩兵を選び、追従をタップしてから破城槌をタップすると護衛します。",
		"보병을 선택하고 따라가기를 누른 뒤 충차를 눌러 호위를 지정하세요.",
		"Выберите пехоту, нажмите «Следовать», затем коснитесь тарана для охраны.",
		"Zum Bewachen Infanterie wählen, auf Folgen und dann auf den Rammbock tippen.",
		"Elige infantería, toca Seguir y luego el ariete para asignar una escolta."
	],
	"empty": [
		"长按数字编队，轻点召回。长按技能或指令查看说明。",
		"長按數字編隊，輕點召回。長按技能或指令查看說明。",
		"Hold a number to assign a group. Tap to recall. Hold a skill or order for details.",
		"数字を長押しで編成、タップで呼出。技や命令を長押しで詳細。",
		"숫자를 길게 눌러 부대를 지정하고 탭하여 선택하세요. 기술이나 명령을 길게 눌러 설명을 봅니다.",
		"Удерживайте цифру для назначения группы, коснитесь для выбора. Удерживайте навык или приказ для справки.",
		"Zahl halten für Gruppe, antippen zur Auswahl. Fertigkeit oder Befehl für Details halten.",
		"Mantén un número para formar un grupo. Toca para elegirlo. Mantén una habilidad u orden para ver detalles.",
	],
	"point": ["点选目标位置", "點選目標位置", "Tap a location", "目標地点をタップ", "목표 지점을 탭하세요", "Коснитесь места", "Ziel antippen", "Toca un punto"],
	"unit": ["点选目标单位，超出射程会自动走近", "點選目標單位，超出射程會自動走近", "Tap a target. Your unit will move into range.", "対象をタップ。射程外なら近づきます。", "대상을 탭하세요. 사거리 밖이면 접근합니다.", "Укажите цель. Боец подойдёт на нужное расстояние.", "Ziel antippen. Die Einheit nähert sich bei Bedarf.", "Toca un objetivo. Tu unidad se acercará si hace falta."],
	"friend": ["点选友军", "點選友軍", "Tap an ally", "味方をタップ", "아군을 탭하세요", "Выберите союзника", "Verbündeten antippen", "Toca un aliado"],
	"rally": ["点地面设集结点，点资源自动采集", "點地面設集結點，點資源自動採集", "Tap to set a rally point or tap a resource to gather.", "地面で集合地点、資源で自動採集。", "지면을 탭해 집결하거나 자원을 탭해 채집하세요.", "Укажите точку сбора или ресурс для добычи.", "Boden für Sammelpunkt, Ressource für Abbau antippen.", "Toca un punto de reunión o un recurso para recogerlo."],
	"water": ["点水面设集结点，留出下水口", "點水面設集結點，留出下水口", "Tap the water to rally. Keep the launch clear.", "水面で集合地点を設定。出航口は空けてください。", "수면을 탭해 집결하세요. 출항로를 비워 두세요.", "Укажите точку сбора на воде. Не закрывайте спуск.", "Sammelpunkt im Wasser antippen. Ausfahrt freihalten.", "Toca el agua para reagrupar. Deja libre la salida."],
	"site": ["选中工人后点工地续建", "選中工人後點工地續建", "Select a worker and tap the site to resume.", "作業員を選び、工事現場をタップして再開。", "일꾼 선택 후 건설 현장을 탭해 재개하세요.", "Выберите рабочего и коснитесь стройки.", "Arbeiter wählen, Baustelle zum Fortsetzen antippen.", "Elige un trabajador y toca la obra para continuar."],
	"hall": ["拆除忠义堂将立即战败。再点拆除确认。", "拆除忠義堂將立即戰敗。再點拆除確認。", "Demolishing the hall means defeat. Tap Demolish again to confirm.", "忠義堂を壊すと敗北します。再度タップで確定。", "충의당을 철거하면 패배합니다. 다시 탭하면 확정됩니다.", "Снос главного зала означает поражение. Повторите для подтверждения.", "Abriss der Halle bedeutet Niederlage. Zum Bestätigen erneut antippen.", "Derribar el salón supone la derrota. Toca de nuevo para confirmar."],
	"demolish": ["再点拆除确认拆除 %d 座建筑。", "再點拆除確認拆除 %d 座建築。", "Tap Demolish again to remove %d building(s).", "再度タップで建物を %d 棟取り壊します。", "다시 탭하면 건물 %d개를 철거합니다.", "Повторите снос для подтверждения. Зданий — %d.", "Zum Abriss erneut antippen. Gebäude insgesamt — %d.", "Toca de nuevo para demoler %d edificio(s)."],
}


static func text(key: String) -> String:
	var index := LANG.find(Localize.locale)
	return WORDS[key][index if index >= 0 else 2]


static func message(value: String, _battle) -> String:
	if value == Localize.text("移动 · 左键指定位置"):
		return Localize.text("移动") + " · " + text("point")
	if value == Localize.text("跟随 · 左键点选友军"):
		return Localize.text("跟随") + " · " + text("friend")
	if value == Localize.text("巡逻：左键选择另一端"):
		return Localize.text("巡逻") + " · " + text("point")
	if value == Localize.text("驻扎 · 左键点选己方箭楼或忠义堂") or value == Localize.text("驻扎：左键点选要进驻的己方建筑（箭楼/聚义厅）"):
		return Localize.text("驻扎") + " · " + Localize.text("点选建筑")
	for source in ["左键选择目标位置", "左键点选目标单位（超射程会自动走近）", "左键点选目标单位（超射程会自动走近再放）", "请点选一个目标单位（右键取消）"]:
		var suffix := Localize.text(source)
		if not suffix.is_empty() and value.ends_with(suffix):
			return value.trim_suffix(suffix) + text("point" if source == "左键选择目标位置" else "unit")
	# A history entry can outlive the confirmation and its original selection.
	# Only translate a complete, exactly matching game-authored warning.
	var key := Settings.key_label("demolish")
	if value == Localize.text("拆除忠义堂将立即战败。再点拆除或按 %s 确认。") % key:
		return text("hall")
	var confirm := Localize.text("再点拆除或按 %s 确认拆除 %d 座建筑。按住 Shift 跳过确认。")
	var pieces := confirm.replace("%s", key).split("%d", true, 1)
	if pieces.size() == 2 and value.begins_with(pieces[0]) and value.ends_with(pieces[1]):
		var amount := value.trim_prefix(pieces[0]).trim_suffix(pieces[1])
		if amount.is_valid_int() and value == confirm % [key, amount.to_int()]:
			return text("demolish") % amount.to_int()
	return value
