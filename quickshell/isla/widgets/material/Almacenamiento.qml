import QtQuick
import QtQuick.Shapes
import qs
import qs.widgets
import qs.widgets.estilos
import "formasM3.js" as F
import "formas.js" as Formas

// Almacenamiento Material You vivo (solo P; maqueta aprobada): anillo ondulado de M3 Expressive
// (onda de 1.6 dp; el tramo usado en primary, tertiary por encima del 80 %), hueco y pista, con
// el porcentaje en grande y lo libre debajo. Sobre secondaryContainer.
Item {
    id: al
    property var mat: Material.base
    property string tamano: "P"
    readonly property var dk: Datos.disco
    readonly property real uso: dk && dk.total ? dk.usado / dk.total : 0
    readonly property var k: al.mat.r
    property real visto: uso
    Behavior on visto { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
    Tarjeta {
mat: al.mat

        anchors.fill: parent
        fondo: al.k.secondaryContainer
        Item {
            id: anillo
            width: Math.min(168, parent.height - 46); height: width     // recortado a 160: anillo mas chico
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 8 }
            readonly property real g: 11
            readonly property real r: width / 2 - g - 3
            readonly property real hueco: (Material.hueco + g) / r * 180 / Math.PI
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    fillColor: "transparent"; strokeColor: Qt.alpha(al.k.onSecondaryContainer, 0.22); strokeWidth: anillo.g; capStyle: ShapePath.RoundCap
                    PathSvg { path: Formas.arco(anillo.width / 2, anillo.width / 2, anillo.r, 360 * al.visto + anillo.hueco, 360 - anillo.hueco) }
                }
                ShapePath {
                    fillColor: "transparent"; strokeColor: al.uso > 0.8 ? al.k.tertiary : al.k.primary; strokeWidth: anillo.g
                    capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                    PathSvg { path: F.arcoOndulado(anillo.width / 2, anillo.width / 2, anillo.r, 360 * al.visto, 1.6 * Material.dp, 18, 0) }
                }
            }
            Text {
                anchors.centerIn: parent
                text: al.dk ? Math.round(al.uso * 100) + "%" : "–"
                color: al.k.onSecondaryContainer
                font { family: Material.letra; pixelSize: Math.round(40 * Math.min(1, (al.height - 46) / 168)) }
                font.variableAxes: { "wght": 800, "wdth": 120 }
            }
        }
        Text {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
            text: al.dk ? Math.round(al.dk.libre / 1e9) + " GB libres" : ""
            color: al.k.onSecondaryContainer; font { family: Material.letra; pixelSize: 15; weight: Font.Bold }
        }
    }
}
