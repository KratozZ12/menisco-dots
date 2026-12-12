import QtQuick
import qs.widgets.estilos

// Fondo de un widget iOS: el vidrio liquido de jaxparrow07/liquidglass-kde-widgets (vidrio.frag es
// su liquidglass.frag tal cual). Squircle (exponente 7.5, radio = medio lado corto), refraccion de
// Snell en una banda de 35 px junto al borde, aberracion cromatica, tinte del 10 % y el brillo del
// filo (arriba a la izquierda y, mas tenue, abajo a la derecha). Solido: el mismo shader con el
// tinte opaco (un color o un degradado de arriba a abajo) y sin refraccion.
// fondo: la textura del wallpaper desenfocado de toda la pantalla (Fondos.qml); gx/gy: donde cae
// el widget en ella. Sin fondo (vistas previas del selector), tinte plano translucido.
Item {
    id: t
    property var ios: Ios.base
    property Item fondo: null
    property string material          // lo pasan los widgets; manda t.ios.vidrio (es la misma clave)
    property real gx: 0
    property real gy: 0
    property color solido: t.ios.fondoSolido
    property color solidoAbajo: "transparent"
    property color tinte: t.ios.tinte
    property real tinteAlfa: t.ios.tinteAlfa
    property vector4d oscurecer: Qt.vector4d(0, 0, 0, 0)     // overlayDarken: rgb + alto de la banda de abajo
    default property alias contenido: interior.data
    readonly property bool vidrio: t.ios.vidrio
    readonly property Item origen: fondo && fondo.sourceItem ? fondo.sourceItem : null
    readonly property bool conFondo: vidrio && !!origen && origen.width > 0 && origen.height > 0
    readonly property real anchoFondo: conFondo ? origen.width : 1
    readonly property real altoFondo: conFondo ? origen.height : 1

    ShaderEffectSource { id: nada; width: 1; height: 1; visible: false }
    ShaderEffect {
        anchors.fill: parent
        visible: t.width >= 1 && t.height >= 1
        opacity: t.vidrio && !t.conFondo ? t.ios.opacidadSinFondo : 1
        fragmentShader: Qt.resolvedUrl("vidrio.frag.qsb")
        property variant backdrop: t.conFondo ? t.fondo : nada
        property size size: Qt.size(Math.max(1, t.width), Math.max(1, t.height))
        property real radius: t.ios.radio
        property real roundness: t.ios.redondez
        property real refractThickness: t.conFondo ? t.ios.banda : 0
        property real refractIOR: t.ios.ior
        property real refractScale: t.conFondo ? t.ios.escala : 0
        property real chromaStrength: t.conFondo ? t.ios.croma : 0
        property vector4d tint: !t.vidrio ? Qt.vector4d(t.solido.r, t.solido.g, t.solido.b, 1)
            : Qt.vector4d(t.tinte.r, t.tinte.g, t.tinte.b, t.conFondo ? t.tinteAlfa : 1)
        property vector4d tintBottom: !t.vidrio && t.solidoAbajo.a > 0
            ? Qt.vector4d(t.solidoAbajo.r, t.solidoAbajo.g, t.solidoAbajo.b, 1) : Qt.vector4d(0, 0, 0, 0)
        property vector2d uvOffset: Qt.vector2d(t.gx / t.anchoFondo, t.gy / t.altoFondo)
        property vector2d uvScale: Qt.vector2d(t.width / t.anchoFondo, t.height / t.altoFondo)
        property vector2d mousePos: Qt.vector2d(-1, -1)
        property real mouseFade: 0
        property real specStrength: t.ios.brillo
        property vector4d overlayDarken: t.oscurecer
    }
    Item { id: interior; anchors.fill: parent }
}
