import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Almacenamiento iOS (solo P; como el widget pequeño de Baterias de Apple): un anillo grande con la
// carpeta dentro, el porcentaje usado y lo que queda libre. Solido: verde, naranja por encima
// del 80 %; vidrio: blanco.
Item {
    id: al
    property var ios: Ios.base
    property string tamano: "P"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property var dk: Datos.disco
    readonly property real uso: dk && dk.total ? dk.usado / dk.total : 0
    readonly property bool solido: !al.ios.vidrio
    readonly property real k: Math.min(1, height / 208)     // recortado a 160 junto al reproductor alto: todo mas chico
    Tarjeta {
ios: al.ios

        anchors.fill: parent
        fondo: al.fondo; gx: al.gx; gy: al.gy
        Anillo {
ios: al.ios

            id: anillo
            width: Math.round(112 * al.k); height: width; grosor: Math.round(10 * al.k)
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Math.round((al.ios.margen + 2) * al.k) }
            valor: al.uso
            pista: al.solido ? al.ios.pistaSolido : al.ios.pistaVidrio
            tono: !al.solido ? al.ios.texto : al.uso > 0.8 ? al.ios.naranja : al.ios.verde
            Text {
                anchors.centerIn: parent
                text: "folder"; color: al.ios.texto
                font { family: "Material Symbols Rounded"; pixelSize: Math.round(38 * al.k) }
                font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 40 }
                renderType: Text.NativeRendering
            }
        }
        Column {
            anchors { horizontalCenter: parent.horizontalCenter; top: anillo.bottom; topMargin: Math.round(10 * al.k * al.k) }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: al.dk ? Math.round(al.uso * 100) + "%" : "–"; color: al.ios.texto; font { family: al.ios.letra; pixelSize: Math.round(19 * al.k); weight: Font.DemiBold } }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: al.dk ? Math.round(al.dk.libre / 1e9) + " GB libres" : ""; color: al.solido ? al.ios.gris : al.ios.texto2; font { family: al.ios.letra; pixelSize: Math.round(14 * al.k); weight: Font.DemiBold } }
        }
    }
}
