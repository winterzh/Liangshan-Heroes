extends RefCounted
## 补充新三维入口的短标签。人物、章节、战法与长篇原文仍走本作 Localize 词库。
const WEATHER:="动态天气与光照"
const WEATHER_HELP:="日照和雨雾随战局变化，驻守战有昼夜交替。\n关闭后天色固定。祭风仍会起风，技能效果不变。"
const DISPLAY_HELP:="选择全屏或窗口大小。桌面分辨率保持不变。\n三维分辨率在左侧单独设置。"
const LANGUAGES := ["en","ja","ko","ru","de","es"]
const ALIASES := {
	"聚义录":"梁山聚义录","梁山图鉴":"图鉴","音频馆":"音频","退出":"退出游戏",
	"画面":"显示","快捷键":"核心键位","恢复默认":"恢复默认键位","弱托管":"弱","强托管":"强",
	"空闲工人":"闲置工人","最近警报":"告警/基地","返回主寨":"选中基地",
	"静音":"全部静音","对手难度":"难度","冷却倒计时":"技能冷却数字","指令队列":"命令队列线",
	"氛围后期":"氛围特效","自动帧率调节":"自动降低显示延迟","战 役 八 幕":"八幕战役",
	"战前简报":"查看简报并出征","人物传记":"生平","详细生平":"生平","重温尾声":"重看尾声",
	"驻 守 战":"驻守战","读取进度":"读取","暂别梁山泊？":"退出游戏？","留在山寨":"取消",
	"技能 1":"命令槽 1","技能 2":"命令槽 2","技能 3":"命令槽 3","技能 4":"命令槽 4",
	"物品 1":"物品槽 1","物品 2":"物品槽 2","物品 3":"物品槽 3","物品 4":"物品槽 4","物品 5":"物品槽 5","物品 6":"物品槽 6"
}
const EXTRA := {
	"水浒英雄闯关":["Heroes of the Marsh","水滸英雄の試練","수호영웅의 시련","Испытания героев","Heldenprüfung","Prueba de héroes"],
	"七十二将　·　符文变招　·　五阵首领":["72 heroes · Skill runes · 5 bosses","七十二将・符文・五人の首領","영웅 72명 · 룬 · 우두머리 5명","72 героя · Руны · 5 боссов","72 Helden · Runen · 5 Bosse","72 héroes · Runas · 5 jefes"],
	"单指旋转  ·  双指缩放":["Drag to rotate · Pinch to zoom","指で回転 · ピンチで拡大縮小","드래그로 회전 · 두 손가락으로 확대","Поворот пальцем · Масштаб щипком","Ziehen zum Drehen · Zwei Finger zum Zoomen","Arrastra para girar · Pellizca para ampliar"],
	"重置视角":["Reset view","視点を戻す","시점 초기화","Сбросить вид","Ansicht zurücksetzen","Restablecer vista"],
	"战场信息":["Battle HUD","戦場情報","전장 정보","Интерфейс","Kampfanzeige","Interfaz"],
	"点选章节后查看战前简报":["Tap a chapter, then open its briefing","章をタップして出陣前の説明を開く","장을 탭한 후 브리핑을 여세요","Выберите главу и откройте сводку","Kapitel wählen und Lagebericht öffnen","Elige un capítulo y abre el informe"],
	"分辨率、抗锯齿、曝光、泛光、视差与水面反射":["Resolution, AA, exposure, bloom, parallax and water reflections","解像度、AA、露出、ブルーム、視差、水面反射","해상도, AA, 노출, 블룸, 시차 및 수면 반사","Разрешение, сглаживание, экспозиция, свечение, параллакс и вода","Auflösung, AA, Belichtung, Bloom, Parallaxe und Spiegelungen","Resolución, AA, exposición, brillo, paralaje y reflejos"],
	"仅限制三维画面高度，界面始终为原生分辨率。":["Only the 3D scene is capped. The UI stays at native resolution.","3D画面の高さのみ制限。UIは常にネイティブ解像度。","3D 화면 높이만 제한됩니다. UI는 기본 해상도로 표시됩니다.","Предел высоты только для 3D. У интерфейса родное разрешение.","Die Grenze gilt nur für 3D. Menüs bleiben in nativer Auflösung.","Solo se limita la altura de la escena 3D. La interfaz sigue en resolución nativa."],
	"窗口":["Window","窓","창","Окно","Fenster","Ventana"],
	"窗口大小":["Window size","ウィンドウサイズ","창 크기","Размер окна","Fenstergröße","Tamaño de ventana"],
	"当前":["Current","現在","현재","Сейчас","Aktuell","Actual"],
	DISPLAY_HELP:["Choose fullscreen or a window size. Your desktop stays unchanged.\nSet the 3D resolution separately on the left.","全画面かウィンドウサイズを選択。デスクトップは変更しません。\n3D解像度は左側で設定できます。","전체 화면 또는 창 크기를 선택하세요. 바탕 화면 해상도는 유지됩니다.\n3D 해상도는 왼쪽에서 따로 설정합니다.","Выберите полный экран или размер окна. Рабочий стол не изменится.\nРазрешение 3D настраивается отдельно слева.","Vollbild oder Fenstergröße wählen. Die Desktop-Auflösung bleibt gleich.\nDie 3D-Auflösung kann links separat eingestellt werden.","Elige pantalla completa o el tamaño de la ventana. El escritorio no cambia.\nAjusta la resolución 3D por separado a la izquierda."],
	WEATHER:["Weather & lighting","天候と日照の変化","날씨 및 조명 변화","Погода и свет","Wetter und Licht","Clima e iluminación"],
	WEATHER_HELP:["Sunlight and mist shift over time. Defense cycles through day and night.\nTurn off for fixed lighting. The wind ritual and skills still work.","日差しや雨霧が変化し、防衛戦では昼夜が移り変わります。\nオフにすると空の色が固定されます。風を呼ぶ術やスキルの効果は変わりません。","햇빛과 비, 안개가 변하고 방어전에서는 밤낮이 바뀝니다.\n끄면 하늘빛이 고정됩니다. 바람을 부르는 의식과 기술 효과는 그대로입니다.","Солнце, дождь и туман меняются. В обороне день сменяется ночью.\nОтключите, чтобы зафиксировать освещение. Ветер и умения сохранят свой эффект.","Sonne, Regen und Nebel ändern sich. In der Verteidigung wechseln Tag und Nacht.\nAusgeschaltet bleibt das Licht konstant. Windritual und Fähigkeiten wirken wie gewohnt.","El sol, la lluvia y la niebla cambian. En defensa se alternan el día y la noche.\nDesactiva para fijar la luz. El ritual del viento y las habilidades siguen funcionando."],
	"三维分辨率":["3D resolution","3D解像度","3D 해상도","Разрешение 3D","3D-Auflösung","Resolución 3D"],
	"原生":["Native","ネイティブ","기본","Родное","Nativ","Nativa"],
	"调整数值":["Edit value","数値の調整","수치 편집","Изменить значение","Wert ändern","Cambiar valor"],
	"退格":["Delete","一字削除","지우기","Стереть","Löschen","Borrar"],
	"还原":["Restore","元に戻す","복원","Восстановить","Zurücksetzen","Restaurar"],
	"撤销删除":["Undo delete","削除を取り消す","삭제 취소","Вернуть","Löschen widerrufen","Deshacer borrado"],
	"已删除本波。可点「撤销删除」恢复。":["Wave deleted. Tap Undo delete to restore it.","削除した波は「削除を取り消す」で戻せます。","웨이브가 삭제되었습니다. 삭제 취소를 탭해 복원하세요.","Волна удалена. Нажмите «Вернуть» для восстановления.","Welle gelöscht. Zum Wiederherstellen Löschen widerrufen.","Oleada eliminada. Pulsa Deshacer borrado para recuperarla."],
	"触控指挥":["Touch commands","タッチ操作","터치 명령","Сенсорные приказы","Touch-Befehle","Órdenes táctiles"],
	"选中部队后长按编队格保存，轻点编队格召回。":["Select units and hold a group slot to assign. Tap to recall.","部隊を選び枠を長押しして登録。タップで呼び出す。","부대를 선택하고 그룹을 길게 눌러 저장한 후 탭하여 불러오세요.","Выберите бойцов и удерживайте ячейку отряда для записи. Коснитесь для выбора.","Einheiten auswählen, Gruppenplatz zum Speichern halten. Zum Abruf antippen.","Selecciona unidades y mantén la ranura para asignarlas. Toca para recuperarlas."],
	"在设置的镜头页分别调整平移速度和缩放灵敏度。":["Adjust pan speed and zoom sensitivity in Camera settings.","設定のカメラ画面で移動速度とズーム感度を調整。","카메라 설정에서 이동 속도와 확대 민감도를 조정하세요.","Скорость и масштаб настраиваются в разделе камеры.","Tempo und Zoomempfindlichkeit in den Kameraoptionen ändern.","Ajusta la velocidad y sensibilidad en Cámara."],
	"长按技能图标可查看说明。需要指定目标时，拖到目标处松开。":["Hold a skill to see its description. Drag to the target and release.","技能を長押しで説明を表示。目標までドラッグして離す。","스킬을 길게 눌러 설명을 확인한 뒤 목표로 끌어 놓으세요.","Удерживайте навык для описания. Перетащите на цель и отпустите.","Für Details Fähigkeit halten. Zum Ziel ziehen und loslassen.","Mantén la habilidad para ver detalles. Arrastra al objetivo y suelta."],
	"轻点物品栏使用对应格。需要指定目标时，拖到目标处松开。":["Tap an item to use it. Drag targeted items to the destination and release.","アイテムをタップして使用。目標までドラッグして離す。","물품을 탭해 사용하세요. 목표가 있으면 끌어 놓으세요.","Коснитесь предмета для применения или перетащите на цель.","Gegenstand antippen oder zum Ziel ziehen und loslassen.","Toca el objeto para usarlo o arrástralo al objetivo y suelta."],
	"粘贴":["Paste","貼り付け","붙여넣기","Вставить","Einfügen","Pegar"],
	"名称或代号":["Name or ID","名前またはID","이름 또는 ID","Имя или код","Name oder ID","Nombre o ID"],
	"横拖刻度条调整，轻点数值输入或恢复默认值。金线标记默认值。":["Drag to adjust or tap a value to type or reset it. Gold marks the default.","横にドラッグして調整。数値をタップして入力または初期値に戻す。金線は初期値。","가로로 끌어 조정하고 값을 탭해 입력하거나 초기화합니다. 금색 선은 기본값입니다.","Проведите для изменения или коснитесь числа для ввода и сброса. Золотая черта — исходное значение.","Regler ziehen oder Wert zum Eingeben oder Zurücksetzen antippen. Gold zeigt den Standard.","Arrastra o toca un valor para introducirlo o restablecerlo. El oro marca el valor inicial."],
	" 轻点数值可修改或恢复默认值。":[" Tap a value to edit or reset it."," 数値をタップして編集またはリセット。"," 값을 탭해 변경하거나 초기화하세요."," Коснитесь числа для изменения или сброса."," Wert zum Ändern oder Zurücksetzen antippen."," Toca un valor para editarlo o restablecerlo."],
	"左右拖动查看各波战况":["Drag horizontally to review waves","左右にドラッグして波を確認","좌우로 끌어 각 웨이브 확인","Проведите вбок для просмотра волн","Zum Prüfen der Wellen seitlich ziehen","Desliza para revisar las oleadas"],
	"轻点曲目试听，拖动进度条跳转。":["Tap a track to listen. Drag the seek bar to jump.","曲をタップして再生。バーをドラッグして移動。","곡을 탭해 듣고 진행 막대를 끌어 이동하세요.","Коснитесь записи для прослушивания. Для перемотки потяните ползунок.","Titel zum Hören antippen. Zum Springen den Regler ziehen.","Toca una pista para escucharla. Arrastra la barra para avanzar."],
	"单指拖动平移，双指捏合缩放。双指操作会取消当前单指手势。":["Drag to pan. Pinch to zoom and cancel any one-finger gesture.","指で移動、ピンチで拡大縮小。2本指で直前の操作を中断。","드래그로 이동하고 두 손가락으로 확대합니다. 두 손가락은 이전 동작을 취소합니다.","Проведите для перемещения. Щипок меняет масштаб и отменяет жест одним пальцем.","Ziehen zum Verschieben. Zwei Finger zoomen und brechen die Einfingergeste ab.","Arrastra para moverte. Pellizca para ampliar y cancelar el gesto de un dedo."],
	"轻点己方选取，双击选同类。按住片刻再拖动可框选。":["Tap to select. Double-tap for the same type. Hold and drag for box selection.","味方をタップして選択。ダブルタップで同種、長押ししてドラッグで範囲選択。","아군을 탭해 선택하고 두 번 탭해 같은 유형을 선택합니다. 길게 누른 후 드래그하면 영역을 선택합니다.","Коснитесь для выбора, дважды для однотипных бойцов. Удерживайте и тяните для рамки.","Tippen zum Wählen, doppelt für gleiche Einheiten. Halten und ziehen für eine Bereichsauswahl.","Toca para seleccionar, dos veces para el mismo tipo. Mantén y arrastra para seleccionar un área."],
	"轻点地面移动，点敌人攻击。长按可驻守的建筑进驻。":["Tap the ground to move or an enemy to attack. Hold a garrisonable building to enter.","地面をタップして移動、敵で攻撃。駐留できる施設を長押しして入る。","땅을 탭해 이동하고 적을 탭해 공격합니다. 주둔할 건물을 길게 누르세요.","Коснитесь земли для движения или врага для атаки. Удерживайте здание для размещения в нём.","Zum Bewegen den Boden antippen, zum Angreifen den Gegner. Gebäude zum Einquartieren gedrückt halten.","Toca el suelo para moverte o un enemigo para atacar. Mantén pulsado el edificio para entrar."],
	"按住技能或指令，拖到目标位置松开。":["Hold a skill or command, drag to the target and release.","技能や命令を押したまま目標にドラッグして離す。","스킬이나 명령을 누르고 목표로 끌어서 놓으세요.","Удерживайте навык или приказ, перетащите на цель и отпустите.","Fähigkeit oder Befehl halten, zum Ziel ziehen und loslassen.","Mantén pulsada una habilidad u orden, arrastra al objetivo y suelta."],
	"抗锯齿":["Anti-aliasing","アンチエイリアス","안티앨리어싱","Сглаживание","Kantenglättung","Suavizado de bordes"],
	"曝光补偿":["Exposure","露出補正","노출 보정","Экспозиция","Belichtung","Exposición"],
	"高光泛光":["Bloom","ブルーム","블룸","Свечение","Leuchten","Resplandor"],
	"近景景深":["Close-up depth of field","近景の被写界深度","근접 피사계 심도","Глубина резкости вблизи","Tiefenschärfe im Nahbereich","Desenfoque en primer plano"],
	"视差遮挡":["Parallax occlusion","視差遮蔽","시차 차폐","Параллакс","Parallaxenverdeckung","Oclusión de paralaje"],
	"体积光雾":["Volumetric fog","ボリュームフォグ","볼류메트릭 안개","Объёмный туман","Volumetrischer Nebel","Niebla volumétrica"],
	"水面平面反射":["Planar water reflections","水面の平面反射","수면 평면 반사","Плоские отражения на воде","Wasserspiegelungen","Reflejos planos del agua"],
	"跟随画质":["Use preset","画質に合わせる","프리셋에 따름","По настройке качества","Nach Voreinstellung","Según la calidad"],
	"恢复画面默认":["Reset graphics","画質をリセット","그래픽 초기화","Сбросить графику","Grafik zurücksetzen","Restablecer gráficos"],
	"应用画面":["Apply graphics","画質を適用","그래픽 적용","Применить","Übernehmen","Aplicar gráficos"],
	"已开启":["On","オン","켜기","Вкл.","Ein","Sí"],
	"已关闭":["Off","オフ","끄기","Выкл.","Aus","No"],
	"高级画面":["Advanced graphics","高度な画質設定","고급 그래픽","Расширенная графика","Erweiterte Grafik","Gráficos avanzados"],
	"全图可见":["Reveal map","全域表示","전체 시야","Вся карта","Ganze Karte","Ver mapa"],
	"开局显示全图和普通敌军。隐身和芦苇隐蔽照常生效。":["Reveal the map and visible enemy forces from the start. Stealth and reed cover still apply.","最初から全域と通常の敵を表示。隠密と葦の遮蔽は有効。","시작부터 전체 지도와 일반 적을 표시합니다. 은신과 갈대 엄폐는 유지됩니다.","Карта и обычные враги видны с начала боя. Скрытность и укрытие в камышах работают.","Karte und reguläre Gegner ab Beginn sichtbar. Tarnung und Deckung im Schilf bleiben aktiv.","Muestra el mapa y los enemigos normales desde el inicio. Se mantienen el sigilo y los juncos."],
	"方向键平移　滚轮运镜":["Arrows to pan · Wheel to zoom","矢印で移動・ホイールで接近","방향키 이동 · 휠 확대","Стрелки — обзор · Колесо — зум","Pfeile bewegen · Rad zoomt","Flechas para mover · Rueda para acercar"],
	"左右旋转镜头":["Rotate left / right","カメラを左右に回転","카메라 좌우 회전","Поворот влево / вправо","Nach links / rechts drehen","Girar a izquierda o derecha"],
	"镜头左转":["Rotate left","カメラを左に回転","카메라 왼쪽 회전","Поворот влево","Nach links drehen","Girar a la izquierda"],
	"镜头右转":["Rotate right","カメラを右に回転","카메라 오른쪽 회전","Поворот вправо","Nach rechts drehen","Girar a la derecha"],
	"点按转动 15°，按住连续旋转。":["Tap for 15°. Hold to keep rotating.","1回で15°、長押しで連続回転。","한 번 누르면 15°씩, 길게 누르면 계속 회전합니다.","Нажатие — 15°. Удерживайте для вращения.","Kurz drücken für 15°. Zum Weiterdrehen halten.","Pulsa para girar 15°. Mantén para seguir girando."],
	"恢复镜头角度与远近":["Reset angle and zoom","角度とズームを戻す","카메라 각도와 거리 초기화","Сброс угла и масштаба","Winkel und Zoom zurücksetzen","Restablecer ángulo y zoom"],
	"观察位置不变。":["Keep the same point in view.","注視点は変わりません。","보던 위치는 그대로 유지됩니다.","Центр обзора не меняется.","Der Blickpunkt bleibt gleich.","El centro de la vista no cambia."],
	"滚轮运镜":["Wheel zoom","ホイールで移動","휠로 확대","Масштаб колесом","Mausrad-Zoom","Zoom con rueda"],
	"滚轮或加减键调整镜头远近。方向键可平移，点小地图快速定位。":["Zoom with the mouse wheel or +/−. Pan with the arrow keys or click the minimap to jump.","ホイールか＋／－でズーム。矢印で移動、ミニマップをクリックして移動先へ。","휠이나 +/− 키로 확대합니다. 방향키로 이동하거나 미니맵을 눌러 위치를 바꾸세요.","Колесо и +/− управляют масштабом. Перемещайтесь стрелками или щёлкните по мини-карте.","Mit Rad oder +/− zoomen. Pfeiltasten bewegen die Kamera. Ein Klick auf die Minikarte springt zum Ziel.","Usa la rueda o +/− para acercar. Mueve la cámara con las flechas o pulsa el minimapa."],
	"返回时自动保存。语言切换立即生效。":["Saved on return. Language changes immediately.","戻ると自動保存。言語の変更は即時反映。","돌아갈 때 저장합니다. 언어는 즉시 변경됩니다.","При выходе настройки сохранятся. Язык меняется сразу.","Speichert beim Zurückkehren. Die Sprache ändert sich sofort.","Se guarda al volver. El idioma cambia al instante."],
	"保存并返回":["Save and return","保存して戻る","저장 후 돌아가기","Сохранить и вернуться","Speichern und zurück","Guardar y volver"],
	"语言  /  Language":["Language","言語 / Language","언어 / Language","Язык / Language","Sprache / Language","Idioma / Language"],
	"低画质":["Low","低画質","낮음","Низкое","Niedrig","Baja"],
	"中画质":["Medium","中画質","중간","Среднее","Mittel","Media"],
	"高画质":["High","高画質","높음","Высокое","Hoch","Alta"],
	"自定义":["Custom","カスタム","사용자 지정","Своё","Benutzerdefiniert","Personalizada"],
	"水泊梁山":["The Marshes of Liangshan","水泊梁山","수박양산","Болота Ляншань","Die Sümpfe von Liangshan","Las marismas de Liangshan"],
	"三维画质":["3D quality","3D画質","3D 품질","Качество 3D","3D-Qualität","Calidad 3D"],
	"流畅":["Performance","軽量","성능","Скорость","Leistung","Rendimiento"],
	"均衡":["Balanced","標準","균형","Баланс","Ausgewogen","Equilibrada"],
	"精细":["High","高精細","정밀","Высокое","Hoch","Alta"],
	"人物志":["Portraits","人物録","인물지","Портреты","Porträts","Retratos"],
	"三维人物志":["3D portraits","3D人物録","3D 인물지","3D-портреты","3D-Porträts","Retratos 3D"],
	"人物造型":["Costumes","姿絵","인물 의상","Облики","Kostüme","Atuendos"],
	"剧情造型":["Story costume","物語の衣装","이야기 의상","Сюжетный облик","Szenenkostüm","Atuendo de historia"],
	"查看条目":["Read entry","項目を見る","항목 보기","К статье","Zum Eintrag","Ver ficha"],
	"继续战局":["Resume battle","戦いを再開","전투 계속","Продолжить бой","Fortsetzen","Continuar"],
	"尚无可继续的战局":["No saved battles","再開できる戦いはありません","저장한 전투가 없습니다","Нет сохранений","Kein Spielstand","No hay partidas guardadas"],
	"成就":["Achievements","実績","업적","Достижения","Erfolge","Logros"],
	"守住忠义堂，迎接各路来敌":["Defend the Hall of Loyalty","忠義堂を守り抜け","충의당을 지켜라","Защитите Зал верности","Verteidige die Halle der Treue","Defiende el Salón de la Lealtad"],
	"经营山寨，与官军争胜":["Build your stronghold and face the army","山寨を築き、官軍に挑む","산채를 세우고 관군과 겨루세요","Развивайте лагерь и сразитесь с армией","Baue dein Lager und schlage die Armee","Crea tu fortaleza y desafía al ejército"],
	"风火梁山泊":["Fire on Lake Liangshan","風火の梁山泊","불타는 양산박","Огонь на озере Ляншань","Feuer am Liangshan-See","Fuego en el lago Liangshan"],
	"水泊百景":["Liangshan Sights","梁山泊百景","양산박 백경","Виды Ляншаня","Rund um Liangshan","Paisajes de Liangshan"],
	"与六位好汉同游灯市、山寨、船坞等九景":["Explore nine sights with six heroes.","六人の好漢と灯籠市や山寨、船着場など九つの名所を巡る","여섯 호걸과 함께 등불 시장과 산채 등 아홉 명소를 둘러보세요.","Посетите девять мест с шестью героями.","Erkunde mit sechs Helden neun Orte.","Visita nueve lugares con seis héroes."],
	"先引公孙胜登坛，再命刘唐备火。":["Lead Gongsun Sheng to the altar, then have Liu Tang prepare the fire.","公孫勝を祭壇へ導き、劉唐に火攻めの支度を命じます。","공손승을 제단에 보내고 유당에게 화공을 명하세요.","Проводите Гунсунь Шэна к алтарю, затем поручите Лю Тану подготовить поджог.","Führe Gongsun Sheng zum Altar. Lass dann Liu Tang den Brandangriff vorbereiten.","Lleva a Gongsun Sheng al altar y ordena a Liu Tang que prepare el fuego."],
	"布置水寨与火船":["Preparing the fort and fireboat","水寨と火船を配置中","수채와 화선 배치 중","Подготовка крепости и брандера","Wasserfestung und Brander vorbereiten","Preparando la fortaleza y el brulote"],
	"水战演示　·　祭风破连船":["Naval demo · A wind ritual","水戦実演 · 風を呼ぶ","수전 시연 · 바람의 제사","Морской бой · Ритуал ветра","Seeschlacht · Windritual","Batalla naval · Ritual del viento"],
	"全部":["All","すべて","전체","Все","Alle","Todos"],
	"已达成":["Earned","達成済み","달성","Получено","Erreicht","Conseguido"],
	"未达成":["Locked","未達成","미달성","Не получено","Offen","Pendiente"],
	"未留战绩":["No record","記録なし","기록 없음","Нет данных","Kein Eintrag","Sin registro"],
	"尚未留下本地战绩":["No local results yet","まだ戦績はありません","기록된 전적이 없습니다","Результатов пока нет","Noch keine lokalen Ergebnisse","Sin resultados locales"],
	"胜利":["Wins","勝利","승리","Победы","Siege","Victorias"],
	"总局数":["Battles","戦闘数","전투 수","Боёв","Partien","Partidas"],
	"歼敌":["Defeated","撃破","격파","Повержено","Besiegt","Derrotados"],
	"胜率":["Win rate","勝率","승률","Доля побед","Siegquote","Victorias %"],
	"最快胜利":["Fastest win","最速勝利","최단 승리","Быстрейшая победа","Schnellster Sieg","Victoria más rápida"],
	"最高获胜难度":["Hardest win","最高難易度","최고 승리 난이도","Макс. сложность","Höchste Schwierigkeit","Dificultad máxima"],
	"最近一局":["Last battle","直近の戦い","최근 전투","Последний бой","Letzte Partie","Última partida"],
	"回看本幕":["Replay scenes","本幕を回想","다시 보기","Сцены главы","Szenen ansehen","Ver escenas"],
	"本幕战绩":["Act results","本幕の戦績","전적","Итоги главы","Aktstatistik","Resultados"],
	"立即出征":["Launch","出陣","출진","Начать","Starten","Comenzar"],
	"回车":["Enter","Enter","Enter","Enter","Enter","Entrar"],
	"推荐章节":["Suggested act","おすすめの幕","추천 장","Выбор главы","Empfehlung","Acto sugerido"],
	"战术支援":["Support","戦術支援","전술 지원","Поддержка","Unterstützung","Apoyo"],
	"返回选关":["Act selection","幕の選択へ","장 선택","К главам","Zur Aktwahl","Elegir acto"],
	"出征支援":["Tactical support","出陣支援","출진 지원","Выбор поддержки","Taktische Hilfe","Apoyo táctico"],
	"敌军生命  %d%%       攻击  %d%%":["Enemy HP  %d%%     ATK  %d%%","敵軍体力  %d%%     攻撃  %d%%","적 체력  %d%%     공격  %d%%","Здоровье  %d%%     Атака  %d%%","Gegner-LP  %d%%     Angriff  %d%%","Salud enemiga  %d%%     Ataque  %d%%"],
	"一百单八将":["108 Stars","百八星","108 호걸","108 звёзд","108 Sterne","108 estrellas"],
	"兵种":["Troops","兵種","병종","Войска","Truppen","Tropas"],
	"物品":["Items","道具","아이템","Предметы","Gegenstände","Objetos"],
	"科技":["Research","研究","연구","Технологии","Forschung","Investigación"],
	"战斗资料":["Battle data","戦闘記録","전투 정보","Данные","Kampfdaten","Ficha de combate"],
	"动作预览":["Animations","動作","동작 보기","Анимации","Animationen","Animaciones"],
	"上一条目":["Previous","前の項目","이전 항목","Назад","Zurück","Anterior"],
	"向左转":["Turn left","左回転","왼쪽 회전","Влево","Nach links","Girar a la izq."],
	"向右转":["Turn right","右回転","오른쪽 회전","Вправо","Nach rechts","Girar a la der."],
	"拖动人物可自由转向。":["Drag the character to rotate.","ドラッグで向きを変えられます。","드래그하여 회전하세요.","Поверните героя мышью.","Zum Drehen die Figur ziehen.","Arrastra para girar al personaje."],
	"搜索图鉴":["Search codex","図鑑を検索","도감 검색","Поиск по справочнику","Kodex durchsuchen","Buscar en el códice"],
	"搜索音乐":["Search music","曲を検索","음악 검색","Поиск музыки","Musik suchen","Buscar música"],
	"随机开战":["Start random waves","ランダム戦開始","무작위 시작","Случайные волны","Zufallswellen starten","Oleadas aleatorias"],
	"开始试炼":["Start trial","試練に挑む","도전 시작","Испытание","Prüfung starten","Iniciar desafío"],
	"速战、经典、史诗与双滩试炼":["Quick, Classic, Epic and Twin Shores","速戦・定番・長期戦と双灘の試練","속전, 클래식, 서사전과 양안 도전","Быстрая, классика, эпос и два берега","Kurz, klassisch, episch und zwei Ufer","Rápida, clásica, épica y dos riberas"],
	"经典驻守可续玩    ·    选局与试炼":["Classic save ready · Modes and trial","定番戦の続き・戦型と試練","클래식 이어하기 · 모드와 도전","Есть сохранение · Режимы и испытание","Klassischer Spielstand · Modi und Prüfung","Partida clásica guardada · Modos y desafío"],
	"驻守军令":["Defense guide","防衛指南","방어 지침","Памятка","Leitfaden","Guía de defensa"],
	"驻守简报":["Defense briefing","防衛作戦","방어 브리핑","План обороны","Einsatzplan","Plan de defensa"],
	"驻守战绩":["Defense log","防衛戦績","방어 기록","Итоги обороны","Ergebnisse","Historial"],
	"驻守战报":["Battle report","防衛報告","방어 보고서","Отчёт о бое","Kampfbericht","Informe"],
	"最近战局":["Recent matches","最近の戦闘","최근 경기","Последние бои","Letzte Partien","Últimas partidas"],
	"返回战绩":["Back to log","戦績へ戻る","기록으로 돌아가기","К списку боёв","Zum Verlauf","Volver al historial"],
	"战局总览":["Overview","戦況一覧","전투 개요","Обзор","Übersicht","Resumen"],
	"出战好汉":["Heroes","出撃した好漢","참전 영웅","Герои","Helden","Héroes"],
	"较新":["Newer","新しい","다음","Новее","Neuer","Nueva"],
	"较早":["Older","以前","이전","Ранее","Älter","Anterior"],
	"查阅图鉴":["Codex","図鑑へ","도감 열기","В справочник","Lexikon","Códice"],
	"技能贡献":["Skill damage","技の与ダメージ","스킬 피해","Урон навыков","Fähigkeiten","Daño por habilidad"],
	"物品贡献":["Items","道具の効果","아이템 효과","Предметы","Gegenstände","Objetos"],
	"继续经典驻守":["Resume Classic","定番戦を再開","클래식 계속","Продолжить классику","Klassik fortsetzen","Reanudar clásica"],
	"经典驻守 · 专属进度":["Classic · Dedicated save","定番戦・専用セーブ","클래식 · 전용 저장","Классика · Отдельное сохранение","Klassik · Eigener Spielstand","Clásica · Partida independiente"],
	"选择战局":["Select a mode","戦型を選択","전투 선택","Выбор режима","Modus wählen","Elegir modo"],
	"战局设置":["Battle setup","戦闘設定","전투 설정","Условия боя","Kampfeinstellungen","Ajustes de partida"],
	"按上局配置再战":["Last setup","前回の設定で再戦","지난 설정으로 재도전","Повторить условия","Wie letztes Mal","Repetir ajustes"],
	"速战 · 20 波":["Quick · 20 waves","速戦・20波","속전 · 20파","Быстрая · 20 волн","Kurz · 20 Wellen","Rápida · 20 oleadas"],
	"经典 · 30 波":["Classic · 30 waves","定番・30波","클래식 · 30파","Классика · 30 волн","Klassik · 30 Wellen","Clásica · 30 oleadas"],
	"史诗 · 60 波":["Epic · 60 waves","長期戦・60波","서사전 · 60파","Эпос · 60 волн","Episch · 60 Wellen","Épica · 60 oleadas"],
	"随机波次":["Random waves","ランダム襲撃","무작위 공세","Случайные волны","Zufällige Wellen","Oleadas aleatorias"],
	"梁山试炼 · 双滩告急":["Trial · Twin Shores","試練・双灘の危機","도전 · 양안의 위기","Испытание · Два берега","Prüfung · Zwei Ufer","Desafío · Dos riberas"],
	"双滩告急":["Twin Shores","双灘の危機","양안의 위기","Два берега","Zwei Ufer","Dos riberas"],
	"首波来敌":["First wave","第一波","첫 공세","Первая волна","Erste Welle","Primera oleada"],
	"读取配置":["Load setup","設定読込","설정 불러오기","Загрузить","Laden","Cargar ajustes"],
	"调整开局":["Battle setup","開戦設定","시작 설정","Настроить","Anpassen","Configurar"],
	"最近一局战报":["Latest report","直近の戦報","최근 전투 보고","Последний отчёт","Letzter Bericht","Último informe"],
	"汇总战绩":["Overview","戦績一覧","기록 요약","Сводка","Übersicht","Resumen"],
	"最高波次":["Furthest wave","最高到達波","최고 공세","Лучшая волна","Höchste Welle","Mayor oleada"],
	"累计歼敌":["Total kills","累計撃破","누적 처치","Всего убито","Besiegte Gegner","Bajas totales"],
	"寨防耐久":["Stronghold health","拠点耐久","요새 내구도","Прочность","Haltbarkeit","Resistencia"],
	"三路战况    ·    歼敌 / 来敌":["Lanes · Defeated / incoming","三路・撃破 / 襲来","경로 · 처치 / 적군","Пути · Убито / пришло","Wege · Besiegt / Angreifer","Rutas · Bajas / enemigos"],
	"经营与战损":["Economy and losses","内政と損失","경제와 손실","Хозяйство и потери","Wirtschaft und Verluste","Economía y pérdidas"],
	"自定义据守":["Custom defense","防衛戦の作成","맞춤 방어","Своя оборона","Eigene Verteidigung","Defensa propia"],
	"我的配置":["My setups","保存した設定","내 설정","Мои наборы","Meine Entwürfe","Mis ajustes"],
	"新建默认配置":["New setup","新規作成","새 설정","Новый набор","Neuer Entwurf","Crear ajuste"],
	"另存副本":["Save a copy","複製保存","사본 저장","Копия","Kopie","Duplicar"],
	"载入编辑":["Load and edit","読込・編集","불러와 편집","Изменить","Bearbeiten","Editar"],
	"按所选配置出征":["Play selected","選択して出撃","선택한 설정으로 시작","Начать с набором","Auswahl spielen","Jugar selección"],
	"分享码":["Share code","共有コード","공유 코드","Код","Teilen","Código"],
	"生成分享码":["Create code","コード作成","코드 생성","Создать код","Code erzeugen","Generar código"],
	"导入码":["Import code","コード読込","가져오기","Ввод кода","Importieren","Importar"],
	"检查分享码":["Check code","コード確認","코드 확인","Проверить","Code prüfen","Verificar"],
	"复制到剪贴板":["Copy to clipboard","クリップボードにコピー","클립보드에 복사","Скопировать код","Code kopieren","Copiar al portapapeles"],
	"开始驻守":["Start defense","防衛開始","방어 시작","К обороне","Verteidigen","Iniciar defensa"],
	"开始对战":["Start duel","対戦開始","대전 시작","Начать бой","Gefecht starten","Iniciar partida"],
	"自动指挥":["Auto command","自動指揮","자동 지휘","Автокоманда","Automatik","Mando automático"],
	"自动镜头":["Auto camera","自動カメラ","자동 카메라","Автокамера","Autokamera","Cámara automática"],
	"训练情报":["Training intel","訓練情報","훈련 정보","Разведданные","Trainingsinfos","Inteligencia"],
	"开启":["On","オン","켜기","Вкл.","An","Sí"],
	"关闭":["Off","オフ","끄기","Выкл.","Aus","No"]
}

# 设置和驻守军令显示同一组可用键。战斗指令改绑后逐键让位，保留另一侧。
static func camera_shortcuts(bindings: Dictionary) -> Array[Dictionary]:
	var used := bindings.values()
	var rows: Array[Dictionary] = []
	var left := KEY_BRACKETLEFT not in used
	var right := KEY_BRACKETRIGHT not in used
	if left or right:
		var cap := "[ / ]" if left and right else ("[" if left else "]")
		var action := "左右旋转镜头" if left and right else ("镜头左转" if left else "镜头右转")
		rows.append({"cap":cap,"action":action,"detail":"点按转动 15°，按住连续旋转。"})
	var reset := PackedStringArray()
	if KEY_BACKSLASH not in used:reset.append("\\")
	if KEY_END not in used:reset.append("End")
	if not reset.is_empty():
		rows.append({"cap":" / ".join(reset),"action":"恢复镜头角度与远近","detail":"观察位置不变。"})
	return rows

static func localized(service: Object, source: String) -> String:
	if not service or source=="":
		return source
	var language := str(service.get("locale"))
	var translated := str(service.call("text",source))
	if language in ["zh_CN","zh_TW"] or translated!=source:
		return translated
	if ALIASES.has(source):
		var alias: String = ALIASES[source]
		var alternative := str(service.call("text",alias))
		if alternative!=alias:
			return alternative
	var index := LANGUAGES.find(language)
	if index>=0 and EXTRA.has(source):
		return EXTRA[source][index]
	if source.length()>3 and source.left(1)=="第" and source.substr(2,1)=="幕":
		var number := "一二三四五六七八".find(source.substr(1,1))+1
		if number>0:
			return str(number)+"    "+str(service.call("text",source.substr(3).strip_edges()))
	return translated
