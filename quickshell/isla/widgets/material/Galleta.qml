import QtQuick
import QtQuick.Shapes
import qs.widgets.estilos
import "formas.js" as Formas

// La galleta de 9 lados de Material 3 Expressive (MaterialShapes.Cookie9Sided de androidx).
Item {
    id: g
    property var mat: Material.base
    property color color: g.mat.r.primaryContainer
    default property alias contenido: centro.data
    Shape {
        anchors.fill: parent
        visible: g.width > 20 && g.height > 20        // sin tamaño se atasca el hilo de dibujo
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1; fillColor: g.color
            PathSvg { path: Formas.galleta(g.width / 2, g.height / 2, Math.min(g.width, g.height) / 2) }
        }
    }
    Item { id: centro; anchors.fill: parent }
}
