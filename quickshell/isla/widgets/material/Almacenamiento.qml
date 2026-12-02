import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Almacenamiento Material You (solo P): progreso circular con hueco, el porcentaje dentro y lo
// libre debajo. Por encima del 80 % el arco pasa a tertiary (aviso sin salir del esquema).
Item {
    id: al
    property string tamano: "P"
    readonly property var dk: Datos.disco
    readonly property real uso: dk && dk.total ? dk.usado / dk.total : 0
    readonly property var k: Material.r
    Tarjeta {
        anchors.fill: parent
        Circular {
            width: 128; height: 128
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 22 }
            valor: al.uso
            tono: al.uso > 0.8 ? al.k.tertiary : al.k.primary
            Text {
                anchors.centerIn: parent
                text: al.dk ? Math.round(al.uso * 100) + "%" : "–"
                color: al.k.onSurface
                font { family: Material.letra; pixelSize: 30 }
                font.variableAxes: { "wght": 600, "wdth": 105 }
            }
        }
        Text {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 22 }
            text: al.dk ? Math.round(al.dk.libre / 1e9) + " GB libres" : ""
            color: al.k.onSurfaceVariant; font { family: Material.letra; pixelSize: 15 }
        }
    }
}
