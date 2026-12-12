import QtQuick

// MarqueeText de la referencia: si el texto no cabe, espera 5 s, se desliza hasta el final, espera
// 3 s y vuelve; dos veces y se queda quieto. Si cabe, se corta con puntos suspensivos.
Item {
    id: mq
    property string text: ""
    property real tam: 14
    property int peso: Font.Normal
    property color color: "#ffffff"
    property real alfa: 1
    property bool desplazar: true
    property int alineacion: Text.AlignLeft
    property string familia: ""
    clip: true
    implicitHeight: et.implicitHeight
    Text {
        id: et
        readonly property bool largo: mq.desplazar && implicitWidth > mq.width
        readonly property real recorrido: Math.max(0, implicitWidth - mq.width)
        text: mq.text
        textFormat: Text.PlainText
        color: mq.color; opacity: mq.alfa
        font { family: mq.familia; pixelSize: mq.tam; weight: mq.peso }
        elide: largo ? Text.ElideNone : Text.ElideRight
        width: largo ? implicitWidth : mq.width
        horizontalAlignment: largo ? Text.AlignLeft : mq.alineacion
        anchors.verticalCenter: parent.verticalCenter
        SequentialAnimation on x {
            id: anim
            running: mq.visible && et.largo
            loops: 2
            PauseAnimation { duration: 5000 }
            NumberAnimation { from: 0; to: -et.recorrido; duration: et.recorrido * 45 }
            PauseAnimation { duration: 3000 }
            NumberAnimation { from: -et.recorrido; to: 0; duration: et.recorrido * 45 }
            PauseAnimation { duration: 3000 }
        }
    }
    onTextChanged: { anim.stop(); et.x = 0; if (et.largo && visible) anim.restart(); }
    onWidthChanged: { anim.stop(); et.x = 0; if (et.largo && visible) anim.restart(); }
}
