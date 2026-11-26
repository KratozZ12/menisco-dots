import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell.Widgets
import qs.widgets.estilos

// Fondo de un widget iOS, con las dos cosas que delatan a Apple:
// - Esquinas CONTINUAS (squircle): la curva empieza antes (1.4 r del borde) y se suaviza, sin el
//   quiebre de un arco de circulo. Una curva cubica por esquina, asas a 0.38 r de la esquina.
// - Sombra suave y difusa debajo, como los widgets del escritorio de macOS.
// "vidrio": el escritorio de detras desenfocado con velo blanco (Clear look). "solido": gris de
// sistema con un degradado muy leve, o el color propio del widget.
Item {
    id: t
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    property var degradado: null            // [arriba, abajo] en solido; sin el, gris de sistema
    property real radio: Ios.radio
    property bool sombra: true
    default property alias contenido: interior.data
    readonly property bool vidrio: material === "vidrio"
    readonly property bool conTamano: width > 3 * radio && height > 3 * radio   // sin tamaño, formas y efectos degenerados atascan el hilo de dibujo
    readonly property var colores: degradado || Ios.solidoGris

    // Contorno continuo (x0, y0 desplaza; a = grosor del trazo interior)
    function trazo(a) {
        const w = width - 2 * a, h = height - 2 * a, r = radio - a, p = 1.4 * r, k = 0.38 * r, o = a;
        return `M ${o + p} ${o} H ${o + w - p} C ${o + w - k} ${o} ${o + w} ${o + k} ${o + w} ${o + p}`
             + ` V ${o + h - p} C ${o + w} ${o + h - k} ${o + w - k} ${o + h} ${o + w - p} ${o + h}`
             + ` H ${o + p} C ${o + k} ${o + h} ${o} ${o + h - k} ${o} ${o + h - p}`
             + ` V ${o + p} C ${o} ${o + k} ${o + k} ${o} ${o + p} ${o} Z`;
    }

    RectangularShadow {
        visible: t.sombra && t.conTamano
        anchors.fill: parent
        offset.y: 6
        radius: t.radio; blur: 28; spread: -2
        color: Qt.rgba(0, 0, 0, t.vidrio ? 0.16 : 0.32)
    }
    // Vidrio: el fondo desenfocado, recortado con un radio equivalente (el borde continuo lo tapa).
    ClippingRectangle {
        visible: t.vidrio && !!t.fondo && t.conTamano
        anchors.fill: parent
        radius: t.radio * 1.07
        color: "transparent"
        ShaderEffectSource {
            anchors.fill: parent
            // Qt duplica el tamaño de la textura en un bucle hasta el minimo: con 0 px no termina nunca.
            sourceItem: t.fondo
            sourceRect: Qt.rect(t.gx, t.gy, Math.max(1, t.width), Math.max(1, t.height))
        }
    }
    Shape {
        anchors.fill: parent
        visible: t.conTamano
        preferredRendererType: Shape.CurveRenderer
        ShapePath {   // relleno
            strokeWidth: -1
            fillColor: t.vidrio ? Ios.vidrioRelleno : "transparent"
            fillGradient: t.vidrio ? null : grad
            PathSvg { path: t.trazo(0) }
        }
        ShapePath {   // borde de 1 px (vidrio) y brillo de arriba
            fillColor: "transparent"
            strokeWidth: t.vidrio ? 1 : 0
            strokeColor: t.vidrio ? Ios.vidrioBorde : "transparent"
            PathSvg { path: t.trazo(0.5) }
        }
    }
    LinearGradient {
        id: grad
        x1: 0; y1: 0; x2: 0; y2: t.height
        GradientStop { position: 0; color: t.colores[0] }
        GradientStop { position: 1; color: t.colores[1] }
    }
    Item { id: interior; anchors.fill: parent }
}
