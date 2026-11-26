import QtQuick
import QtQuick.Shapes
import qs.widgets.estilos

// Anillo de progreso iOS: pista tenue y arco redondeado desde arriba, en el sentido del reloj.
Item {
    id: a
    property real valor: 0          // 0..1
    property color tono: Ios.texto
    property real grosor: 8
    property real visto: Math.max(0, Math.min(1, valor))
    Behavior on visto { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        visible: a.width > 2 * a.grosor + 2 && a.height > 2 * a.grosor + 2   // sin tamaño, la forma degenerada atasca el hilo de dibujo
        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.alpha(a.tono, 0.22); strokeWidth: a.grosor
            PathAngleArc { centerX: a.width / 2; centerY: a.height / 2; radiusX: (a.width - a.grosor) / 2; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: a.visto > 0.002 ? a.tono : "transparent"; strokeWidth: a.grosor
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: a.width / 2; centerY: a.height / 2; radiusX: (a.width - a.grosor) / 2; radiusY: radiusX; startAngle: -90; sweepAngle: Math.max(0.5, 360 * a.visto) }
        }
    }
}
