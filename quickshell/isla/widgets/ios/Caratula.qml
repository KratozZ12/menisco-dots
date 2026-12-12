import QtQuick
import Quickshell.Widgets

// FlipAlbumArt de la referencia: al cambiar de cancion la caratula gira sobre su eje vertical y
// enseña la nueva por detras (hacia un lado al pasar a la siguiente, hacia el otro al volver).
// Gira cuando la nueva ya cargo, para no enseñar un hueco. Sin caratula: cuadro gris con una nota.
Flipable {
    id: fl
    property string url: ""
    property real radio: 12
    property color tinta: "#ffffff"
    property int sentido: 1
    property bool enA: true          // la cara visible es la A
    property real angulo: 0
    property string pendiente: ""
    readonly property Cara oculta: enA ? caraB : caraA
    front: Cara { id: caraA; anchors.fill: parent }
    back: Cara { id: caraB; anchors.fill: parent }
    transform: Rotation { origin.x: fl.width / 2; origin.y: fl.height / 2; axis { x: 0; y: 1; z: 0 } angle: fl.angulo }
    Component.onCompleted: caraA.fuente = url
    onUrlChanged: {
        // Otra cancion a mitad de un giro: el giro se termina de golpe antes de empezar el nuevo.
        // Si no, el nuevo arrancaba desde el angulo intermedio y la caratula se quedaba de canto.
        if (giro.running) { giro.stop(); terminar(); }
        if (url === (enA ? caraA.fuente : caraB.fuente)) return;
        oculta.fuente = url;
        pendiente = url;
        if (!url || oculta.listo) girar();
    }
    function terminar() {
        angulo = ((Math.round(giro.to / 180) * 180) % 360 + 360) % 360;
        enA = angulo === 0;
    }
    function girar() {
        pendiente = "";
        giro.from = angulo; giro.to = angulo + 180 * sentido;
        giro.restart();
    }
    NumberAnimation {
        id: giro; target: fl; property: "angulo"; duration: 500; easing.type: Easing.InOutQuad
        onFinished: fl.terminar()
    }
    component Cara: ClippingRectangle {
        property alias fuente: img.source
        readonly property bool listo: img.status === Image.Ready
        radius: fl.radio
        color: "#2c2c2e"
        Text {
            anchors.centerIn: parent
            visible: img.status !== Image.Ready
            text: "music_note"; color: fl.tinta; opacity: 0.5
            font { family: "Material Symbols Rounded"; pixelSize: Math.round(parent.width * 0.4) }
            font.variableAxes: { "FILL": 1 }
        }
        Image {
            id: img
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true; smooth: true; mipmap: true
            sourceSize: Qt.size(512, 512)
            onStatusChanged: if (status === Image.Ready && fl.pendiente !== "" && source.toString() === fl.pendiente) fl.girar()
        }
    }
}
