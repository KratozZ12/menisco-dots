import QtQuick
import QtQuick.Effects

// El vidrio del dock, dibujado aqui y no por el compositor: una copia desenfocada del fondo de
// pantalla que el canto dobla como una lente (vidrio-dock2.frag: luz direccional, saturacion y
// sombra interior, todo en el mismo shader; vidrio-dock.frag es el anterior). Asi se ve igual en niri y en Lniri.
// Lniri calcula su canto sobre la ventana entera, y la del dock es mas grande que su cuerpo (sombra
// y aire para el icono que crece): la refraccion caia fuera y se recortaba.
// Solo se ve el fondo, no las ventanas que pasen por detras.
Item {
    id: v
    property url fondo                  // imagen de detras, recortada al centro como hace awww
    property real escenaAncho: 1        // lo que ocupa esa imagen (la pantalla)
    property real escenaAlto: 1
    property real origenX: 0            // donde cae este cuerpo dentro de ella
    property real origenY: 0
    property real radio: 20
    // De 0 a 1 (Ajustes > Liquid glass)
    property real refraccion: 1
    property real aberracion: 0.8
    property real desenfoque: 0.3
    property real brillo: 0.3
    property real tinte: 0.02           // velo de luz del cuerpo
    property real satur: 1.35           // lo de detras, mas vivo
    property real grosor: 1.4           // filo brillante, en px
    property bool transicion: true      // fundido al cambiar de fondo
    // "menisco" (vidrio-dock2.frag) o "ios": el liquidglass.frag de la referencia de los widgets iOS,
    // a la escala del dock. Pasar de uno a otro es un fundido.
    property string modelo: "menisco"
    property real mIos: modelo === "ios" ? 1 : 0
    Behavior on mIos { NumberAnimation { duration: Estilo.t(380); easing.type: Easing.InOutCubic } }

    // Los ajustes de Liquid glass (y encender o apagar el dock) llegan con animacion.
    Behavior on refraccion { NumberAnimation { duration: Estilo.t(380); easing.type: Easing.OutCubic } }
    Behavior on aberracion { NumberAnimation { duration: Estilo.t(380); easing.type: Easing.OutCubic } }
    Behavior on desenfoque { NumberAnimation { duration: Estilo.t(380); easing.type: Easing.OutCubic } }
    Behavior on brillo { NumberAnimation { duration: Estilo.t(380); easing.type: Easing.OutCubic } }

    readonly property real cuerpo: Math.min(72, height)     // los efectos no crecen mas alla de un dock normal
    readonly property int margen: 24

    // Cambio de fondo: la imagen nueva se funde sobre la vieja cuando el circulo de awww, que crece
    // desde el centro, llega abajo.
    Component.onCompleted: nueva.source = fondo
    onFondoChanged: {
        if (transicion && nueva.status === Image.Ready) { fundido.stop(); vieja.source = nueva.source; nueva.opacity = 0; }
        nueva.source = fondo;
    }
    SequentialAnimation {
        id: fundido
        PauseAnimation { duration: 900 }
        NumberAnimation { target: nueva; property: "opacity"; to: 1; duration: 700; easing.type: Easing.InOutQuad }
        ScriptAction { script: vieja.source = "" }
    }

    // Solo la franja de pantalla donde esta el cuerpo.
    Item {
        id: franja
        width: v.escenaAncho; height: v.height + v.margen * 2
        visible: false
        layer.enabled: true
        component Foto: Image {
            y: v.margen - v.origenY
            width: v.escenaAncho; height: v.escenaAlto
            fillMode: Image.PreserveAspectCrop; asynchronous: true
            sourceSize: Qt.size(v.escenaAncho, v.escenaAlto)
        }
        Foto { id: vieja }
        Foto { id: nueva; onStatusChanged: if (status === Image.Ready && opacity < 1) fundido.restart() }
    }
    MultiEffect {
        id: borroso
        width: franja.width; height: franja.height
        source: franja
        visible: false
        layer.enabled: true
        autoPaddingEnabled: false
        blurEnabled: v.desenfoque > 0; blur: 1
        blurMax: v.modelo === "ios" ? Math.max(2, Math.round(24 * v.desenfoque)) : Math.max(2, Math.round((1 + 28 * Math.pow(v.desenfoque, 1.5)) * v.cuerpo / 72))
    }
    ShaderEffect {
        anchors.fill: parent
        visible: opacity > 0
        opacity: v.mIos
        property variant backdrop: borroso
        property size size: Qt.size(Math.max(1, width), Math.max(1, height))
        property real radius: v.radio
        property real roundness: 2      // arco circular: el mismo del cuerpo, la sombra y los demas presets
        property real refractThickness: v.cuerpo * 0.195
        property real refractIOR: 1.7
        property real refractScale: v.cuerpo * 0.555 * v.refraccion
        property real chromaStrength: v.aberracion
        property vector4d tint: Qt.vector4d(0, 0, 0, 0.10)
        property vector4d tintBottom: Qt.vector4d(0, 0, 0, 0)
        property vector2d uvOffset: Qt.vector2d(v.origenX / franja.width, v.margen / franja.height)
        property vector2d uvScale: Qt.vector2d(width / franja.width, height / franja.height)
        property vector2d mousePos: Qt.vector2d(-1, -1)
        property real mouseFade: 0
        property real specStrength: v.brillo * 1.4
        property vector4d overlayDarken: Qt.vector4d(0, 0, 0, 0)
        fragmentShader: Qt.resolvedUrl("widgets/ios/vidrio.frag.qsb")
    }
    ShaderEffect {
        anchors.fill: parent
        visible: opacity > 0
        opacity: 1 - v.mIos
        property variant fondo: borroso
        property vector2d tam: Qt.vector2d(width, height)
        property vector2d origen: Qt.vector2d(v.origenX, v.margen)
        property vector2d lienzo: Qt.vector2d(franja.width, franja.height)
        property real radio: v.radio
        property real banda: Math.max(1, v.cuerpo * 0.36 * Math.min(1, 0.4 + v.refraccion * 0.6))
        property real fuerza: v.cuerpo * 0.83 * v.refraccion
        property real croma: v.aberracion
        property real luz: v.brillo * 3
        property real tinte: v.tinte
        property real satur: v.satur
        property real grosor: v.grosor
        fragmentShader: Qt.resolvedUrl("vidrio-dock2.frag.qsb")
    }
}
