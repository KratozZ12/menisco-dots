import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import qs.widgets.estilos

// Fondo de un widget iOS. "vidrio": Liquid Glass claro (el escritorio de detras desenfocado y mas
// saturado, la capa oscura del 35 % que pide el HIG Materials sobre fondos claros y un brillo
// especular en el borde, fuerte arriba y que se apaga hacia abajo). "solido": superficie de
// sistema o el color propio del widget (relleno, o degradado de dos colores).
Item {
    id: t
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    property color relleno: Ios.fondoSolido
    property var degradado: null            // [arriba, abajo] en solido
    property real radio: Ios.radio
    default property alias contenido: interior.data
    readonly property bool vidrio: material === "vidrio"

    ClippingRectangle {
        anchors.fill: parent
        radius: t.radio
        color: t.vidrio ? "transparent" : t.relleno
        ShaderEffectSource {
            anchors.fill: parent
            visible: t.vidrio && !!t.fondo && t.width >= 1 && t.height >= 1
            // Qt duplica el tamaño de la textura en un bucle hasta el minimo: con 0 px no termina nunca
            // (cuelga el hilo de dibujo). Por eso: nunca menos de 1 px, y sin dibujar hasta tener tamaño.
            sourceItem: t.fondo
            sourceRect: Qt.rect(t.gx, t.gy, Math.max(1, t.width), Math.max(1, t.height))
        }
        Rectangle { anchors.fill: parent; visible: t.vidrio; color: Qt.rgba(0, 0, 0, Ios.oscurecer) }
        Rectangle {
            anchors.fill: parent
            visible: !t.vidrio && !!t.degradado
            gradient: Gradient {
                GradientStop { position: 0; color: t.degradado ? t.degradado[0] : "transparent" }
                GradientStop { position: 1; color: t.degradado ? t.degradado[1] : "transparent" }
            }
        }
        Item { id: interior; anchors.fill: parent }
    }
    // Borde del vidrio: un anillo de 1.5 px con degradado vertical, brillo especular fuerte arriba
    // que se apaga hacia abajo (aproximado: Apple no publica los valores). Sin capas ni mascaras:
    // con ellas, la ventana de widgets se atascaba al aparecer.
    Shape {
        id: filo
        anchors.fill: parent
        visible: t.vidrio && t.width > 2 * t.radio + 4 && t.height > 2 * t.radio + 4   // sin tamaño, la forma degenerada atasca el hilo de dibujo
        preferredRendererType: Shape.CurveRenderer
        readonly property real a: 1.5
        function rect(x, y, w, h, r) {
            return `M${x + r} ${y} H${x + w - r} A${r} ${r} 0 0 1 ${x + w} ${y + r} V${y + h - r} A${r} ${r} 0 0 1 ${x + w - r} ${y + h} `
                 + `H${x + r} A${r} ${r} 0 0 1 ${x} ${y + h - r} V${y + r} A${r} ${r} 0 0 1 ${x + r} ${y} Z`;
        }
        ShapePath {
            strokeWidth: -1
            fillRule: ShapePath.OddEvenFill
            fillGradient: LinearGradient {
                y1: 0; y2: t.height
                GradientStop { position: 0; color: Ios.brilloArriba }
                GradientStop { position: 0.45; color: Ios.brilloAbajo }
                GradientStop { position: 1; color: Ios.brilloAbajo }
            }
            PathSvg { path: filo.rect(0, 0, t.width, t.height, t.radio) + " " + filo.rect(filo.a, filo.a, t.width - 2 * filo.a, t.height - 2 * filo.a, t.radio - filo.a) }
        }
    }
}
