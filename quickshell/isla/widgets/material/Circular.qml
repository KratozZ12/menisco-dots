import QtQuick
import QtQuick.Shapes
import qs.widgets.estilos
import "formas.js" as Formas

// Progreso circular M3 Expressive: arco activo desde arriba, hueco a cada lado y la pista.
Item {
    id: c
    property var mat: Material.base
    property real valor: 0
    property real grosor: Material.grosor * 2
    property color tono: c.mat.r.primary
    property color pista: c.mat.r.secondaryContainer
    property real visto: Math.max(0, Math.min(1, valor))
    Behavior on visto { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
    default property alias contenido: centro.data
    readonly property real rad: (Math.min(width, height) - grosor) / 2
    readonly property real huecoGrados: (Material.hueco + grosor) / Math.max(1, rad) * 180 / Math.PI
    readonly property real a: 360 * visto
    Shape {
        anchors.fill: parent
        visible: c.width > 2 * c.grosor + 4 && c.height > 2 * c.grosor + 4     // sin tamaño se atasca el hilo de dibujo
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"; strokeColor: c.pista; strokeWidth: c.grosor; capStyle: ShapePath.RoundCap
            PathSvg { path: Formas.arco(c.width / 2, c.height / 2, c.rad, c.a + c.huecoGrados, 360 - c.huecoGrados) }
        }
        ShapePath {
            fillColor: "transparent"; strokeColor: c.visto > 0.003 ? c.tono : "transparent"; strokeWidth: c.grosor; capStyle: ShapePath.RoundCap
            PathSvg { path: Formas.arco(c.width / 2, c.height / 2, c.rad, 0, Math.max(0.6, c.a)) }
        }
    }
    Item { id: centro; anchors.fill: parent }
}
