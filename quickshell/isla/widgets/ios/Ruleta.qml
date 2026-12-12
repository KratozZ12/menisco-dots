import QtQuick
import qs.widgets.estilos

// CylinderPicker de jaxparrow07/liquidglass-kde-widgets: un tambor vertical de cifras 00..N. Las
// cifras se curvan como en un cilindro (escala y opacidad por el coseno del angulo) y entre dos
// rayas queda la elegida. No guarda su posicion: la recibe (pos, en unidades de fila, con
// decimales mientras se arrastra) y avisa de lo que el usuario hace; quien la usa la mueve.
// Solo se dibujan las filas cercanas al centro, no las 100.
Item {
    id: ru
    property int count: 60
    property real pos: 0
    property string etiqueta: ""
    property color tinta: "#ffffff"
    property string familia: ""
    property real escalaLetra: 0.82
    signal desplazar(real filas)        // arrastre: filas a sumar a pos
    signal soltado(real impulso)        // al soltar: filas de inercia
    signal rueda(real pasos)            // rueda del raton
    readonly property real paso: height / 5
    readonly property real radioVisible: height / 2
    readonly property real anguloMax: Math.PI / 2.2

    Item {
        id: tambor
        anchors.fill: parent
        clip: true
        Repeater {
            model: 9
            delegate: Item {
                id: fila
                required property int index
                readonly property int n: Math.round(ru.pos) - 4 + index
                readonly property real desvio: (n - ru.pos) * ru.paso
                readonly property real ang: (desvio / ru.radioVisible) * ru.anguloMax
                readonly property real cosA: Math.cos(ang)
                visible: n >= 0 && n < ru.count && Math.abs(ang) < Math.PI / 2
                width: ru.width; height: ru.paso
                y: ru.height / 2 + Math.sin(ang) * ru.radioVisible - height / 2
                opacity: Math.max(0, Math.pow(cosA, 2.5))
                scale: Math.pow(Math.max(0, cosA), 0.6)
                Text {
                    anchors.centerIn: parent
                    text: fila.n < 10 ? "0" + fila.n : String(fila.n)
                    color: ru.tinta
                    font { family: ru.familia; pixelSize: ru.paso * ru.escalaLetra; weight: Font.Medium }
                }
            }
        }
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height / 2 - ru.paso / 2 - 1; width: parent.width * 0.85; height: 1; color: ru.tinta; opacity: 0.20 }
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: parent.height / 2 + ru.paso / 2; width: parent.width * 0.85; height: 1; color: ru.tinta; opacity: 0.20 }
        MouseArea {
            id: zona
            anchors.fill: parent
            property real ultimo: 0
            property real velocidad: 0
            cursorShape: Qt.PointingHandCursor
            onPressed: m => { ultimo = m.y; velocidad = 0; }
            onPositionChanged: m => { velocidad = ultimo - m.y; ru.desplazar((ultimo - m.y) / ru.paso); ultimo = m.y; }
            onReleased: ru.soltado(velocidad * 5 / ru.paso)
            onWheel: w => ru.rueda(-w.angleDelta.y / 120 * 0.8)
        }
    }
    Text {
        anchors { left: tambor.right; leftMargin: 6; verticalCenter: tambor.verticalCenter }
        text: ru.etiqueta; color: ru.tinta; opacity: 0.45
        font { family: ru.familia; pixelSize: ru.paso * 0.52 }
    }
}
