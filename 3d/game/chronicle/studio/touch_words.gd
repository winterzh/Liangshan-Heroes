extends RefCounted
## Touch-only instructions. Existing labels and all map-authored text keep
## using the studio's normal localization route.
const LANG:=["zh_CN","zh_TW","en","ja","ko","ru","de","es"]
const TEXT:={
	"untitled":["我的关卡","我的關卡","My scenario","マイシナリオ","내 시나리오","Мой сценарий","Mein Szenario","Mi escenario"],
	"bound":["受缚","受縛","Bound","捕縛","포박","Пленник","Gefangen","Cautivo"],
	"pan":["拖图","拖圖","Pan","移動","이동","Сдвиг","Karte","Mover"],
	"sample":["取样","取樣","Sample","採取","추출","Образец","Pipette","Muestra"],
	"paste":["粘贴","貼上","Paste","貼り付け","붙이기","Вставить","Einfügen","Pegar"],
	"clear":["清空","清空","Clear","クリア","지우기","Стереть","Leeren","Borrar"],
	"edit":["编辑","編輯","Edit","編集","편집","Правка","Bearbeiten","Editar"],
	"zoom":["双指捏合缩放，双指拖动平移。","雙指捏合縮放，雙指拖動平移。","Pinch to zoom. Drag with two fingers to pan.","二本指の開閉で拡縮、ドラッグで移動。","두 손가락으로 확대하거나 이동하세요.","Сведите пальцы для масштаба. Двумя пальцами двигайте карту.","Zum Zoomen zwei Finger spreizen, zum Verschieben ziehen.","Usa dos dedos para mover el mapa o ampliar."],
	"one":["打开「拖图」，就能用一根手指移动地图。","開啟「拖圖」，就能以單指移動地圖。","Turn on Pan for one-finger navigation.","「移動」で一本指でも地図を動かせます。","이동을 켜면 한 손가락으로 지도를 움직입니다.","Включите сдвиг для движения одним пальцем.","Im Kartenmodus reicht ein Finger zum Verschieben.","Activa Mover para arrastrar con un dedo."],
	"moving":["拖图中，再点「拖图」恢复编辑。","拖圖中，再點「拖圖」回到編輯。","Tap Pan again to resume editing.","再度「移動」を押すと編集できます。","편집하려면 이동을 다시 누르세요.","Для правки снова нажмите «Сдвиг».","Zum Bearbeiten erneut auf Karte tippen.","Toca Mover para volver a editar."],
	"select":["点按选取，拖动物件换位。重复点按可切换同格物件。","點按選取，拖動物件換位。重複點按可切換同格物件。","Tap to select. Drag an object to move it. Tap again to cycle a stack.","タップで選択、ドラッグで移動。重なった物は再タップで切替。","눌러 선택하고 끌어 옮기세요. 다시 누르면 겹친 대상을 바꿉니다.","Касание выбирает, жест перемещает. Повторное касание меняет объект.","Antippen wählt aus, Ziehen verschiebt. Erneut tippen wechselt den Eintrag.","Toca para elegir, arrastra para mover. Repite para cambiar de objeto."],
	"open":["双击单位或点「编辑单位与技能」修改本关属性。","連點單位兩下或點「編輯單位與技能」修改本關屬性。","Double-tap a unit or use the unit editor button.","ユニットをダブルタップするか編集ボタンを使います。","유닛을 두 번 누르거나 편집 버튼을 사용하세요.","Дважды коснитесь бойца или откройте редактор кнопкой.","Einheit zweimal antippen oder den Editor öffnen.","Toca dos veces una unidad o abre el editor."],
	"terrain":["单指涂画，双指移动和缩放。点「取样」再点地块可吸取地形。","單指繪製，雙指移動和縮放。點「取樣」後再點地塊。","Paint with one finger. Use two to navigate. Tap Sample, then a tile.","一本指で描画、二本指で移動と拡縮。「採取」で地形を取得。","한 손가락으로 그리고 두 손가락으로 이동하세요. 추출 후 지형을 누르세요.","Рисуйте одним пальцем. Двумя двигайте карту. «Образец» копирует рельеф.","Mit einem Finger malen, mit zweien navigieren. Die Pipette übernimmt Gelände.","Pinta con un dedo y mueve con dos. Toca Muestra y luego una casilla."],
	"erase":["点按移除最上层物件。空格恢复底色。误操作可点撤销。","點按移除最上層物件。空格恢復底色。可點復原。","Tap to remove the top object or restore the base terrain. Use Undo if needed.","タップで最上部を削除。空きマスは元の地形に戻ります。","눌러 맨 위 대상을 지우거나 바탕을 복원합니다. 실행 취소할 수 있습니다.","Касание убирает верхний объект или возвращает исходный рельеф.","Tippen entfernt das oberste Objekt oder stellt das Gelände wieder her.","Toca para quitar el objeto superior o restaurar el terreno."],
	"deploy":["点按地图布兵。要修改兵种，点「单位与技能」。","點按地圖布兵。要修改兵種，點「單位與技能」。","Tap the map to place a unit. Open Units & Skills to edit it.","地図をタップして配置。編集はユニットと技能から。","지도를 눌러 배치하고 유닛과 기술에서 편집하세요.","Коснитесь карты для размещения. Для правки откройте список бойцов.","Zum Platzieren Karte antippen. Werte im Einheiteneditor ändern.","Toca el mapa para colocar tropas. Edita en Unidades y habilidades."],
	"new":["地图边长 8 至 128 格。先放置开场兵马，再点「试玩」。","地圖邊長 8 至 128 格。先放置開場兵馬，再點「試玩」。","Use 8–128 cells per side. Place starting units, then tap Test.","一辺は8～128マス。部隊を配置して試します。","한 변은 8~128칸입니다. 병력을 배치하고 테스트하세요.","Сторона карты 8–128 клеток. Поставьте войска и начните тест.","8–128 Felder je Seite. Starttruppen aufstellen und testen.","De 8 a 128 casillas por lado. Coloca tropas y prueba."],
	"field":["点按数值可编辑。时间以秒计。","點按數值可編輯。時間以秒計。","Tap a value to edit it. Time is in seconds.","数値をタップして編集。時間は秒単位です。","값을 눌러 수정하세요. 시간은 초 단위입니다.","Коснитесь числа для правки. Время в секундах.","Wert zum Ändern antippen. Zeit in Sekunden.","Toca el valor para editarlo. El tiempo se indica en segundos."],
	"orbit":["拖动旋转","拖動旋轉","Drag to rotate","ドラッグで回転","끌어서 회전","Повернуть жестом","Zum Drehen ziehen","Arrastra para girar"]}

static func get_text(id:String)->String:
	var i:=LANG.find(Localize.locale)
	return TEXT[id][i if i>=0 else 2]
