import QtQuick
import Quickshell.Widgets
import qs.widgets.estilos

// Fondo de un widget iOS. "vidrio": como el "Clear look" de Apple, el escritorio de detras
// desenfocado con un velo blanco (claro y lechoso), borde de 1 px casi invisible y un brillo de
// 1 px arriba. "solido": gris de sistema o el color propio del widget (relleno o degradado).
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
            // Qt duplica el tamaño de la textura en un bucle hasta el minimo: con 0 px no termina nunca
            // (cuelga el hilo de dibujo). Por eso: nunca menos de 1 px, y sin dibujar hasta tener tamaño.
            visible: t.vidrio && !!t.fondo && t.width >= 1 && t.height >= 1
            sourceItem: t.fondo
            sourceRect: Qt.rect(t.gx, t.gy, Math.max(1, t.width), Math.max(1, t.height))
        }
        Rectangle { anchors.fill: parent; visible: t.vidrio; color: Ios.vidrioRelleno }
        Rectangle {
            anchors.fill: parent
            visible: !t.vidrio && !!t.degradado
            gradient: Gradient {
                GradientStop { position: 0; color: t.degradado ? t.degradado[0] : "transparent" }
                GradientStop { position: 1; color: t.degradado ? t.degradado[1] : "transparent" }
            }
        }
        Rectangle { visible: t.vidrio; x: t.radio * 0.5; y: 1; width: parent.width - t.radio; height: 1; color: Ios.vidrioBrillo }
        Item { id: interior; anchors.fill: parent }
    }
    Rectangle {
        anchors.fill: parent
        visible: t.vidrio
        radius: t.radio; color: "transparent"
        border.width: 1; border.color: Ios.vidrioBorde
    }
}
