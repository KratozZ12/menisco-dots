import QtQuick
import QtQuick.Shapes
import qs.widgets.estilos
import "formasM3.js" as F

// Una forma usada como vaso: la forma en "pista" y, encima, la parte de abajo rellena de "tono"
// hasta el nivel (0..1). El nivel cambia en 600 ms; en reposo no se mueve.
Item {
    id: v
    property var mat: Material.base
    property string forma: "galleta9"
    property real nivel: 0
    property color tono: v.mat.r.primary
    property color pista: v.mat.r.secondaryContainer
    property real visto: Math.max(0, Math.min(1, nivel))
    Behavior on visto { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
    default property alias contenido: centro.data
    readonly property bool conTamano: width > 4 && height > 4
    readonly property var pts: F.puntos(forma, 160)
    Shape {
        anchors.fill: parent
        visible: v.conTamano
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: v.pista; PathSvg { path: v.conTamano ? F.trazo(v.pts, 0, 0, v.width, v.height) : "" } }
        ShapePath {
            strokeWidth: -1; fillColor: v.tono
            PathSvg { path: v.conTamano && v.visto > 0.01 ? F.trazo(F.recortarAbajo(v.pts, 1 - v.visto), 0, 0, v.width, v.height) : "" }
        }
    }
    Item { id: centro; anchors.fill: parent }
}
