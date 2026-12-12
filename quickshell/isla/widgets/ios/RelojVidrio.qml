import QtQuick
import qs.widgets.estilos

// clock-glass-text de jaxparrow07/liquidglass-kde-widgets: las cifras SON el vidrio, el fondo se
// refracta dentro de cada trazo. Sin tarjeta. Como alli: la hora en una mascara invisible, un
// desenfoque gaussiano de esa mascara que hace de rampa de distancia (difuminarH/V), el campo de
// distancia y normales (distancia.frag) y el vidrio con forma de texto (vidriotexto.frag) sobre el
// wallpaper NITIDO (blurRadius 0 por defecto alli). Encima, la misma hora en blanco al 20 %
// (textTintPct). Valores por defecto de su config: grosor 20, IOR 1.7, escala 60, croma 0.30,
// brillo 0.70. Solido: las cifras rellenas del color de fondo del tema.
// Cada paso queda visible y lo esconde su ShaderEffectSource (hideSource): con la fuente invisible o
// de 0 px Qt puede atascarse en el hilo de dibujo.
Item {
    id: g
    property var ios: Ios.base
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    property date f: new Date()
    readonly property Item origen: fondo && fondo.sourceItem ? fondo.sourceItem : null
    readonly property Item nitido: origen && origen.source ? origen.source : null     // el wallpaper sin desenfocar (Fondos.fuente)
    readonly property bool conFondo: g.ios.vidrio && !!nitido && origen.width > 0 && origen.height > 0
    readonly property real ancho: Math.max(1, width)
    readonly property real alto: Math.max(1, height)
    readonly property real rampa: Math.max(5.0, 20 * 0.8)          // _sdfBlurPx con refractThickness 20
    readonly property size tex: Qt.size(Math.round(ancho), Math.round(alto))

    // La hora: dia arriba ("11  viernes") y h:mm con los dos puntos redondos (GlassClockText).
    Item {
        id: mascara
        anchors.fill: parent
        readonly property real grande: Math.min(g.width * 0.42, g.height * 0.62)
        readonly property real disponible: Math.max(40, g.width * 0.86)
        readonly property string hh: String((g.f.getHours() + 11) % 12 + 1)
        readonly property string mm: String(g.f.getMinutes()).padStart(2, "0")
        TextMetrics { id: mH; font { family: g.ios.letraVidrio; pixelSize: mascara.grande; letterSpacing: -mascara.grande * 0.02 } text: mascara.hh }
        TextMetrics { id: mM; font { family: g.ios.letraVidrio; pixelSize: mascara.grande; letterSpacing: -mascara.grande * 0.02 } text: mascara.mm }
        readonly property real natural: mH.width + mM.width + Math.max(3, Math.round(grande * 0.11)) + 2 * grande * 0.10
        readonly property real t: grande * (natural > disponible ? disponible / natural : 1)
        readonly property real punto: Math.max(3, Math.round(t * 0.11))
        Column {
            anchors.centerIn: parent
            spacing: mascara.t * 0.04
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: g.f.getDate() + "  " + Qt.locale("es_MX").dayName(g.f.getDay(), Locale.LongFormat)
                color: "#ffffff"
                font { family: g.ios.letraVidrio; pixelSize: mascara.t * 0.22; letterSpacing: -mascara.t * 0.0022 }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: mascara.t * 0.10
                Text { id: tH; text: mascara.hh; color: "#ffffff"; font { family: g.ios.letraVidrio; pixelSize: mascara.t; letterSpacing: -mascara.t * 0.02 } }
                Item {
                    width: mascara.punto; height: tH.height
                    Column {
                        anchors.centerIn: parent
                        spacing: mascara.punto * 1.4
                        Repeater { model: 2; Rectangle { width: mascara.punto; height: width; radius: width / 2; color: "#ffffff"; antialiasing: true } }
                    }
                }
                Text { text: mascara.mm; color: "#ffffff"; font { family: g.ios.letraVidrio; pixelSize: mascara.t; letterSpacing: -mascara.t * 0.02 } }
            }
        }
    }

    ShaderEffectSource { id: texMascara; sourceItem: g.width >= 1 && g.height >= 1 ? mascara : null; width: 1; height: 1; opacity: 0.01; hideSource: true; textureSize: g.tex; smooth: true }
    ShaderEffect {
        id: pasoH
        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("difuminarH.frag.qsb")
        property variant source: texMascara
        property real radiusPx: g.rampa
        property vector2d sourceSizePx: Qt.vector2d(g.ancho, g.alto)
    }
    ShaderEffectSource { id: texH; sourceItem: g.width >= 1 ? pasoH : null; width: 1; height: 1; opacity: 0.01; hideSource: true; textureSize: g.tex; smooth: true }
    ShaderEffect {
        id: pasoV
        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("difuminarV.frag.qsb")
        property variant source: texH
        property real radiusPx: g.rampa
        property vector2d sourceSizePx: Qt.vector2d(g.ancho, g.alto)
    }
    ShaderEffectSource { id: texV; sourceItem: g.width >= 1 ? pasoV : null; width: 1; height: 1; opacity: 0.01; hideSource: true; textureSize: g.tex; smooth: true }
    ShaderEffect {
        id: pasoDistancia
        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("distancia.frag.qsb")
        property variant src: texV
        property size size: Qt.size(g.ancho, g.alto)
        property vector2d texel: Qt.vector2d(1 / g.ancho, 1 / g.alto)
        property real sdfRange: 64.0
        property real fastSDF: 1.0
        property real rampScale: g.rampa * 2.0
        property real gradStepPx: Math.max(2.0, g.rampa * 0.5)
    }
    ShaderEffectSource { id: texDistancia; sourceItem: g.width >= 1 ? pasoDistancia : null; width: 1; height: 1; opacity: 0.01; hideSource: true; textureSize: g.tex; smooth: true }
    ShaderEffectSource { id: nada; width: 1; height: 1; visible: false }
    ShaderEffect {
        anchors.fill: parent
        visible: g.width >= 1 && g.height >= 1
        fragmentShader: Qt.resolvedUrl("vidriotexto.frag.qsb")
        property variant backdrop: g.conFondo ? g.nitido : nada
        property variant sdfTex: texDistancia
        property variant maskTex: texMascara
        property size size: Qt.size(g.ancho, g.alto)
        property real refractThickness: g.ios.vidrio ? 20 : 0
        property real refractIOR: 1.7
        property real refractScale: g.ios.vidrio ? 60 : 0
        property real chromaStrength: g.ios.vidrio ? 0.30 : 0
        property real sdfRange: 64.0
        property real solidMode: g.ios.vidrio ? 0 : 1
        property real fallbackMode: g.ios.vidrio && !g.conFondo ? 1 : 0
        property real fallbackOpacity: g.ios.opacidadSinFondo
        property vector4d tint: g.ios.vidrio ? Qt.vector4d(g.ios.tinte.r, g.ios.tinte.g, g.ios.tinte.b, 0)
            : Qt.vector4d(g.ios.fondoSolido.r, g.ios.fondoSolido.g, g.ios.fondoSolido.b, 1)
        property real specStrength: 0.70
        property vector2d uvOffset: g.conFondo ? Qt.vector2d(g.gx / g.origen.width, g.gy / g.origen.height) : Qt.vector2d(0, 0)
        property vector2d uvScale: g.conFondo ? Qt.vector2d(g.width / g.origen.width, g.height / g.origen.height) : Qt.vector2d(1, 1)
    }
    // El texto blanco al 20 % sobre el vidrio, solo en vidrio.
    ShaderEffectSource { anchors.fill: parent; visible: g.ios.vidrio && g.width >= 1 && g.height >= 1; sourceItem: visible ? mascara : null; opacity: 0.20 }
}
