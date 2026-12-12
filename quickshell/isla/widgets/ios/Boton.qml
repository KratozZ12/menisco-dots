import QtQuick

// ControlButton de la referencia: icono teñido que se encoge y rebota al pulsarlo.
Item {
    id: b
    property string icono: "play"
    property color color: "#ffffff"
    property real tam: 24
    signal pulsado()
    implicitWidth: tam * 1.6
    implicitHeight: tam * 1.6
    Icono {
        id: ic
        anchors.centerIn: parent
        width: b.tam; height: b.tam
        nombre: b.icono; color: b.color
        SequentialAnimation {
            id: rebote
            NumberAnimation { target: ic; property: "scale"; to: 0.7; duration: 100; easing.type: Easing.InQuad }
            NumberAnimation { target: ic; property: "scale"; to: 1.0; duration: 300; easing.type: Easing.OutBack; easing.overshoot: 2.5 }
        }
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: { rebote.restart(); b.pulsado(); }
    }
}
