import QtQuick

// MusicSlider de la referencia: pista de 3 px (8 al pasar o arrastrar), relleno del color de
// acento y los tiempos debajo al 50 %. Pulsar o arrastrar busca en la cancion.
Item {
    id: sl
    property real pos: 0          // segundos
    property real largo: 0
    property color relleno: "#ffffff"
    property color tinta: "#ffffff"
    property real tam: 10
    property bool tiempos: true
    property string familia: ""
    signal buscar(real segundos)
    function texto(s) { s = Math.max(0, Math.floor(s || 0)); const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), ss = String(s % 60).padStart(2, "0"); return h > 0 ? h + ":" + String(m).padStart(2, "0") + ":" + ss : m + ":" + ss; }
    implicitHeight: tiempos ? barra.height + filaT.height + 2 : barra.height
    readonly property bool activo: zona.containsMouse || zona.pressed
    Item {
        id: barra
        width: parent.width; height: 14
        Rectangle {
            id: pista
            anchors.centerIn: parent
            width: parent.width; height: sl.activo ? 8 : 3; radius: height / 2
            color: sl.tinta; opacity: 0.20
            Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
        Rectangle {
            anchors { verticalCenter: pista.verticalCenter; left: pista.left }
            width: sl.largo > 0 ? pista.width * Math.min(1, sl.pos / sl.largo) : 0
            height: pista.height; radius: height / 2
            color: sl.relleno
            Behavior on width { enabled: !zona.pressed; NumberAnimation { duration: 200 } }
        }
        MouseArea {
            id: zona
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            function ir(x) { sl.buscar(Math.max(0, Math.min(1, x / width)) * sl.largo); }
            onPressed: m => ir(m.x)
            onPositionChanged: m => { if (pressed) ir(m.x); }
        }
    }
    Item {
        id: filaT
        visible: sl.tiempos
        anchors { top: barra.bottom; topMargin: 2; left: parent.left; right: parent.right }
        height: tA.height
        Text { id: tA; text: sl.texto(sl.pos); color: sl.tinta; opacity: 0.5; font { family: sl.familia; pixelSize: sl.tam } }
        Text { anchors.right: parent.right; text: sl.texto(sl.largo); color: sl.tinta; opacity: 0.5; font { family: sl.familia; pixelSize: sl.tam } }
    }
}
