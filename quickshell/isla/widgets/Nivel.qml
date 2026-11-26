import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import qs.widgets.estilos

// "Agua": un relleno del acento al 13 % hasta el nivel (0..1) y su menisco, una linea de 1.5 px
// concava (los bordes suben un poco). Cambia en 600 ms; en reposo no se mueve.
ClippingRectangle {
    id: n
    property real nivel: 0
    property color tono: Menisco.acento
    property real curva: 5              // cuanto suben los bordes del menisco
    property bool lineaVisible: true
    color: "transparent"
    property real nivelVisto: Math.max(0, Math.min(1, nivel))
    Behavior on nivelVisto { NumberAnimation { duration: Menisco.transicion; easing.type: Easing.OutCubic } }
    readonly property real yAgua: height * (1 - nivelVisto)

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        visible: n.width > 2 * n.curva + 2 && n.height > 2 * n.curva + 2   // sin tamaño, una forma degenerada atasca el hilo de dibujo
        ShapePath {
            strokeWidth: -1
            fillColor: Qt.alpha(n.tono, 0.13)
            PathSvg { path: `M 0 ${n.yAgua - n.curva} Q ${n.width / 2} ${n.yAgua + n.curva} ${n.width} ${n.yAgua - n.curva} L ${n.width} ${n.height} L 0 ${n.height} Z` }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: n.lineaVisible ? n.tono : "transparent"
            strokeWidth: 1.5
            capStyle: ShapePath.RoundCap
            PathSvg { path: `M 0 ${n.yAgua - n.curva} Q ${n.width / 2} ${n.yAgua + n.curva} ${n.width} ${n.yAgua - n.curva}` }
        }
    }
}
