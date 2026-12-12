import QtQuick
import QtQuick.Shapes
import qs.widgets.estilos
import "formas.js" as Formas

// Progreso lineal M3 Expressive (tokens de androidx): tramo activo (ondulado si "onda"), hueco de
// 4 dp, pista, y el punto de parada de 4 dp al final. La onda solo entre el 10 % y el 95 %
// (WavyProgressIndicatorDefaults.indicatorAmplitude) y solo mientras "onda" (p. ej. suena).
Item {
    id: l
    property var mat: Material.base
    property real valor: 0
    property bool onda: false
    property color tono: l.mat.r.primary
    property color pista: l.mat.r.secondaryContainer
    readonly property real g: Material.grosor
    readonly property real v: Math.max(0, Math.min(1, valor))
    readonly property real amp: onda && v > 0.1 && v < 0.95 ? Material.amplitud : 0
    property real fase: 0
    NumberAnimation on fase { from: 0; to: 1; loops: Animation.Infinite; duration: 1400; running: l.amp > 0 && l.visible }
    height: Material.amplitud * 2 + l.g + 2
    readonly property real cy: height / 2
    readonly property real fin: width - l.g / 2                       // centro del punto de parada
    readonly property real xa: l.g / 2 + (fin - l.g - Material.hueco - l.g / 2) * v   // fin del tramo activo
    Shape {
        anchors.fill: parent
        visible: l.width > 20 && l.height > 2       // sin tamaño, una forma degenerada atasca el hilo de dibujo
        preferredRendererType: Shape.CurveRenderer
        ShapePath {   // pista
            fillColor: "transparent"; strokeColor: l.pista; strokeWidth: l.g; capStyle: ShapePath.RoundCap
            PathSvg { path: l.xa + Material.hueco + l.g < l.fin - l.g ? `M ${l.xa + Material.hueco + l.g} ${l.cy} L ${l.fin - l.g - Material.hueco / 2} ${l.cy}` : "" }
        }
        ShapePath {   // activo
            fillColor: "transparent"; strokeColor: l.tono; strokeWidth: l.g; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathSvg { path: l.v > 0.005 ? Formas.onda(l.g / 2, l.xa, l.cy, l.amp, Material.longitudOnda, l.fase) : "" }
        }
    }
    Rectangle { x: l.fin - width / 2; anchors.verticalCenter: parent.verticalCenter; width: Material.punto; height: width; radius: width / 2; color: l.tono }
}
