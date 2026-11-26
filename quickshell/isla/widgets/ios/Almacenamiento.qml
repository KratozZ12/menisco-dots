import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Almacenamiento iOS (solo P; como el widget pequeño de Baterias de Apple): un anillo grande con la
// carpeta dentro, el porcentaje usado y lo que queda libre. Solido: verde, naranja por encima
// del 80 %; vidrio: blanco.
Item {
    id: al
    property string tamano: "P"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property var dk: Datos.disco
    readonly property real uso: dk && dk.total ? dk.usado / dk.total : 0
    readonly property bool solido: material === "solido"
    Tarjeta {
        anchors.fill: parent
        material: al.material; fondo: al.fondo; gx: al.gx; gy: al.gy
        Anillo {
            id: anillo
            width: 112; height: 112; grosor: 10
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Ios.margen + 2 }
            valor: al.uso
            pista: al.solido ? Ios.pistaSolido : Ios.pistaVidrio
            tono: !al.solido ? Ios.texto : al.uso > 0.8 ? Ios.naranja : Ios.verde
            Text {
                anchors.centerIn: parent
                text: "folder"; color: Ios.texto
                font { family: "Material Symbols Rounded"; pixelSize: 38 }
                font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 40 }
                renderType: Text.NativeRendering
            }
        }
        Column {
            anchors { horizontalCenter: parent.horizontalCenter; top: anillo.bottom; topMargin: 10 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: al.dk ? Math.round(al.uso * 100) + "%" : "–"; color: Ios.texto; font { family: Ios.letra; pixelSize: 19; weight: Font.DemiBold } }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: al.dk ? Math.round(al.dk.libre / 1e9) + " GB libres" : ""; color: al.solido ? Ios.gris : Ios.texto2; font { family: Ios.letra; pixelSize: 14; weight: Font.DemiBold } }
        }
    }
}
