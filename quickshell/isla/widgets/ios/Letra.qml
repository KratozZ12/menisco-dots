import QtQuick
import QtQuick.Effects
import qs.widgets

// SyncedLyricsView de jaxparrow07/liquidglass-kde-widgets: la linea que suena arriba, en negrita y
// entera; las siguientes cada vez mas tenues; las ya cantadas casi invisibles. Arriba y abajo la
// lista se desvanece (mascara) en vez de cortarse en seco. Sin desenfoque por linea: con la tarjeta
// pequeña se veia como manchas recortadas en cuadros. Se
// desplaza sola (600 ms) y pulsar una linea salta a ella. Sin arrastrar con el raton: los clics
// llegan a una copia invisible del widget (CapaWidgets.qml) y el desplazamiento no se veria.
Item {
    id: lv
    property real tam: 16
    property string familia: ""
    property color tinta: "#ffffff"
    signal buscar(real segundos)
    readonly property var lineas: Datos.letra
    readonly property int actual: {
        const pos = Datos.reproductor ? Datos.reproductor.position + 0.3 : 0;
        let i = -1;
        for (let k = 0; k < lineas.length && lineas[k][0] <= pos; k++) i = k;
        return i;
    }
    readonly property int visibles: Math.max(3, Math.floor(height / (tam * 2.5)))
    onActualChanged: lista.currentIndex = Math.max(0, actual)
    onLineasChanged: { lista.currentIndex = Math.max(0, actual); lista.positionViewAtIndex(lista.currentIndex, ListView.Beginning); }

    Rectangle {
        id: degradado
        anchors.fill: parent
        visible: false
        layer.enabled: true
        gradient: Gradient {
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.06; color: "white" }
            GradientStop { position: 0.72; color: "white" }
            GradientStop { position: 1.0; color: "transparent" }
        }
    }
    ListView {
        id: lista
        anchors.fill: parent
        visible: Datos.letraEstado === 2
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: degradado; maskThresholdMin: 0; maskSpreadAtMin: 1 }
        clip: true
        interactive: false
        spacing: Math.round(lv.tam * 0.15)
        topMargin: Math.round(lv.tam * 0.6)
        bottomMargin: Math.round(height * 0.7)
        model: lv.lineas.length
        highlightMoveDuration: 600
        highlightMoveVelocity: -1
        preferredHighlightBegin: 0
        preferredHighlightEnd: 0
        highlightRangeMode: ListView.StrictlyEnforceRange
        highlight: Item {}
        delegate: Item {
            id: del
            required property int index
            readonly property int dist: index - lv.actual
            readonly property bool cerca: Math.abs(dist) <= lv.visibles + 3
            width: lista.width
            height: texto.height + 2 * Math.round(lv.tam * 0.35)
            opacity: !cerca ? 0 : dist === 0 ? 1 : dist < 0 ? 0.18 : Math.max(0.22, 0.45 - (dist - 1) * 0.07)
            Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            Text {
                id: texto
                x: Math.round(lv.tam * 0.2); y: Math.round(lv.tam * 0.35)
                width: parent.width - 2 * x
                text: lv.lineas[del.index] ? lv.lineas[del.index][1] : ""
                color: lv.tinta
                wrapMode: Text.WordWrap
                lineHeight: 1.08
                font { family: lv.familia; pixelSize: lv.tam; weight: Font.Bold }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: lv.buscar(lv.lineas[del.index][0])
            }
        }
    }
    Text {
        anchors.centerIn: parent
        visible: Datos.letraEstado !== 2
        text: Datos.letraEstado === 1 ? "Buscando la letra…" : "Sin letra para esta canción"
        color: lv.tinta; opacity: 0.45
        font { family: lv.familia; pixelSize: Math.max(12, Math.round(lv.tam * 0.8)); weight: Font.Medium }
    }
}
