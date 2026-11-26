import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Almacenamiento iOS (solo P): anillo con una carpeta en el centro y el espacio libre debajo.
// Solido: azul de sistema (naranja por encima del 80 %); vidrio: blanco.
Item {
    id: al
    property string tamano: "P"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property var dk: Datos.disco
    readonly property real uso: dk && dk.total ? dk.usado / dk.total : 0
    Tarjeta {
        anchors.fill: parent
        material: al.material; fondo: al.fondo; gx: al.gx; gy: al.gy
        Anillo {
            width: 112; height: 112; grosor: 11
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 30 }
            valor: al.uso
            tono: al.material === "solido" ? (al.uso > 0.8 ? Ios.naranja : Ios.azul) : Ios.texto
            Text {
                anchors.centerIn: parent
                text: "folder"; color: Ios.texto
                font { family: "Material Symbols Rounded"; pixelSize: 38 }
                font.variableAxes: { "FILL": 0, "wght": 500, "opsz": 40 }
                renderType: Text.NativeRendering
            }
        }
        Text {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Ios.margen + 4 }
            text: al.dk ? Math.round(al.dk.libre / 1e9) + " GB libres" : ""
            color: Ios.texto; font { family: Ios.letra; pixelSize: 15; weight: Font.Bold }
        }
    }
}
