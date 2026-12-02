import QtQuick
import QtQuick.Shapes
import "formasM3.js" as F

// Una forma de Material 3 Expressive (formasM3.js, portadas de androidx). Con "otra" y "t" se
// transforma en otra forma mezclando punto a punto; "giro" la rota (en grados). Relleno o contorno.
Item {
    id: f
    property string forma: "circulo"
    property string otra: forma
    property real t: 0
    property real giro: 0
    property color color: "white"
    property real borde: 0                  // > 0: solo el contorno, de este grosor
    property int puntos: 140
    default property alias contenido: centro.data
    // Sin tamaño, una forma degenerada atasca el hilo de dibujo; oculta, no se calcula nada.
    // (una mascara oculta con layer.enabled si se dibuja: esa tambien cuenta)
    readonly property bool conTamano: width > 4 && height > 4 && (visible || layer.enabled)
    // El contorno se recalcula solo cuando cambia algo (t y giro redondeados: 60 pasos bastan).
    readonly property real tPaso: Math.round(t * 60) / 60
    readonly property real giroPaso: Math.round(giro * 2) / 2
    Shape {
        anchors.fill: parent
        visible: f.conTamano
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: f.borde > 0 ? f.borde : -1
            strokeColor: f.borde > 0 ? f.color : "transparent"
            fillColor: f.borde > 0 ? "transparent" : f.color
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: f.conTamano ? F.trazoCache(f.forma, f.otra, f.tPaso, f.puntos, f.giroPaso, f.borde / 2, f.width - f.borde, f.height - f.borde) : ""
            }
        }
    }
    Item { id: centro; anchors.fill: parent }
}
