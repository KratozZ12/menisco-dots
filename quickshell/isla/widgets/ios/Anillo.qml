import QtQuick
import QtQuick.Shapes
import qs.widgets.estilos

// Anillo de progreso como el del widget de baterias de Apple: pista y arco redondeado desde arriba,
// en el sentido del reloj; dentro, lo que se ponga (un icono).
Item {
    id: a
    property var ios: Ios.base
    property real valor: 0          // 0..1
    property color tono: a.ios.texto
    property color pista: a.ios.pistaVidrio
    property real grosor: 7
    default property alias contenido: centro.data
    property real visto: Math.max(0, Math.min(1, valor))
    Behavior on visto { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        visible: a.width > 2 * a.grosor + 2 && a.height > 2 * a.grosor + 2   // sin tamaño, la forma degenerada atasca el hilo de dibujo
        ShapePath {
            fillColor: "transparent"
            strokeColor: a.pista; strokeWidth: a.grosor
            PathAngleArc { centerX: a.width / 2; centerY: a.height / 2; radiusX: (a.width - a.grosor) / 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: a.visto > 0.002 ? a.tono : "transparent"; strokeWidth: a.grosor
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: a.width / 2; centerY: a.height / 2; radiusX: (a.width - a.grosor) / 2; radiusY: radiusX; startAngle: -90; sweepAngle: Math.max(0.5, 360 * a.visto) }
        }
    }
    Item { id: centro; anchors.fill: parent }
}
