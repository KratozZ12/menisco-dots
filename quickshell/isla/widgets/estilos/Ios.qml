pragma Singleton
import QtQuick
import Quickshell
import qs

// Fuentes y recursos del estilo iOS (comunes a todos los widgets) y el tema GLOBAL (base): el que
// usa un widget iOS que no trae el suyo. Cada widget tiene su propio TemaIos (Pieza.qml): vidrio o
// solido, oscuro o claro, por widget. Letras SF Pro e iconos del clima: de Apple, solo uso
// personal; viven en widgets/ios/recursos/ y no se publican en menisco-dots.
Singleton {
    id: ios
    property var prueba: ({})          // solo para las pruebas fuera de pantalla: pisa claves de cfg
    readonly property var cfg: Object.assign({}, Estilo.valor("widgetsEstilo") || {}, prueba)
    readonly property TemaIos base: TemaIos { material: ios.cfg.iosMaterial || "vidrio"; aspecto: ios.cfg.iosAspecto || "oscuro" }

    FontLoader { id: sfNormal; source: Qt.resolvedUrl("../ios/recursos/fuentes/sf_pro_display_regular.otf") }
    FontLoader { source: Qt.resolvedUrl("../ios/recursos/fuentes/SF-Pro-Display-Light.otf") }
    FontLoader { source: Qt.resolvedUrl("../ios/recursos/fuentes/sf_pro_display_thin.otf") }
    FontLoader { id: sfRedonda; source: Qt.resolvedUrl("../ios/recursos/fuentes/sf_pro_rounded.otf") }
    FontLoader { id: barlow; source: Qt.resolvedUrl("../ios/recursos/fuentes/barlow_medium.ttf") }
    FontLoader { id: sfSuave; source: Qt.resolvedUrl("../ios/recursos/fuentes/ios_default_sbold_soft.otf") }
    readonly property string letra: sfNormal.name || "Inter"
    readonly property string letraCifras: letra
    readonly property string letraRedonda: sfRedonda.name || letra
    readonly property string letraDigital: barlow.name || letra
    readonly property string letraVidrio: sfSuave.name || letra
    function recurso(r) { return Qt.resolvedUrl("../ios/recursos/" + r); }
}
