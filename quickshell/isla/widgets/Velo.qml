import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets
import qs
import qs.widgets.estilos

// Tarjeta de material Velo: el fondo de detras desenfocado (fondo = item con el wallpaper ya
// desenfocado, en las mismas coordenadas que gx/gy), oscurecido, borde fino, brillo de 1 px arriba
// y un tinte muy leve del acento desde la esquina de arriba a la izquierda.
Item {
    id: v
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    property real radio: Menisco.radio
    default property alias contenido: interior.data

    ClippingRectangle {
        anchors.fill: parent
        radius: v.radio
        color: "transparent"
        ShaderEffectSource {
            anchors.fill: parent
            visible: !!v.fondo && v.width >= 1 && v.height >= 1
            // Qt duplica el tamaño de la textura en un bucle hasta el minimo: con 0 px no termina nunca
            // (cuelga el hilo de dibujo). Por eso: nunca menos de 1 px, y sin dibujar hasta tener tamaño.
            sourceItem: v.fondo
            sourceRect: Qt.rect(v.gx, v.gy, Math.max(1, v.width), Math.max(1, v.height))
            live: true
        }
        Rectangle { anchors.fill: parent; color: Menisco.velo }
        Shape {
            anchors.fill: parent
            ShapePath {
                strokeWidth: -1
                fillGradient: LinearGradient {
                    x1: 0; y1: 0; x2: v.width * 0.7; y2: v.height * 0.9
                    GradientStop { position: 0; color: Qt.alpha(Menisco.acento, Menisco.tinteAcento) }
                    GradientStop { position: 1; color: Qt.alpha(Menisco.acento, 0) }
                }
                PathRectangle { x: 0; y: 0; width: v.width; height: v.height }
            }
        }
        Rectangle { x: v.radio * 0.6; y: 1; width: parent.width - v.radio * 1.2; height: 1; color: Menisco.brillo }
        Item { id: interior; anchors.fill: parent }
    }
    Rectangle {
        anchors.fill: parent
        radius: v.radio
        color: "transparent"
        border.width: 1; border.color: Menisco.borde
    }
}
