import QtQuick
import qs

// Tokens del estilo iOS de los widgets. Copia de jaxparrow07/liquidglass-kde-widgets (GPL v3):
// los colores de 1-common/components/MacOSColors.qml y los valores del vidrio de config/main.xml.
// Dos ejes, como alli: material (vidrio / solido) y aspecto (oscuro / claro), ambos en la clave
// widgetsEstilo de menisco.json (iosMaterial, iosAspecto).
// Letras SF Pro e iconos del clima: los trae ese repositorio, son de Apple y solo para uso
// personal (ver su README). Viven en widgets/ios/recursos/: no publicarlos en menisco-dots.
QtObject {
    id: ios
    property string material: "vidrio"      // vidrio | solido
    property string aspecto: "oscuro"       // oscuro | claro
    readonly property bool vidrio: material !== "solido"
    readonly property bool claro: aspecto === "claro"
    readonly property bool vidrioClaro: vidrio && claro       // glassIsLight
    readonly property bool solidoClaro: !vidrio && claro      // isLight

    // ---- Letras ----
    readonly property string letra: Ios.letra
    readonly property string letraCifras: Ios.letraCifras
    readonly property string letraRedonda: Ios.letraRedonda
    readonly property string letraDigital: Ios.letraDigital
    readonly property string letraVidrio: Ios.letraVidrio
    function recurso(r) { return Ios.recurso(r); }

    // ---- Vidrio (valores por defecto de main.xml) ----
    readonly property real radio: 100            // se recorta a la mitad del lado corto: squircle entero
    readonly property real redondez: 7.5
    readonly property real banda: 35             // refractThickness
    readonly property real ior: 1.7
    readonly property real escala: 65            // refractScale
    readonly property real croma: 0.30
    readonly property real brillo: 0.70          // specStrength
    readonly property color tinte: claro ? "#ffffff" : "#000000"
    readonly property real tinteAlfa: 0.10
    readonly property real opacidadSinFondo: claro ? 0.72 : 0.55     // sin wallpaper detras (vistas previas)

    // ---- Paleta ----
    readonly property color fondoSolido: solidoClaro ? "#ffffff" : "#1A1B1E"
    readonly property color texto: claro ? "#1A1B1E" : "#ffffff"     // foreground
    readonly property color texto2: Qt.alpha(texto, 0.70)
    readonly property color texto3: Qt.alpha(texto, 0.55)            // musicSecondary
    readonly property color rojo: solidoClaro ? "#D70015" : "#FF3B30"  // accentRed
    readonly property color hoy: vidrio ? (claro ? rojo : "#ffffff") : rojo   // todayAccent
    readonly property bool perforar: vidrio                           // el numero de hoy se recorta del circulo
    readonly property color tarjeta: claro ? "#000000" : "#ffffff"   // cardBackground
    readonly property real tarjetaAlfa: claro ? 0.08 : 0.10
    readonly property color naranja: "#FF8E00"
    readonly property color segundero: "#F6A029"
    readonly property color amarillo: "#ffd60a"
    readonly property color verde: "#00A832"
    readonly property color rosa: "#ff375f"
    readonly property color gris: "#8e8e93"
    readonly property color pistaVidrio: Qt.alpha(texto, 0.30)
    readonly property color pistaSolido: solidoClaro ? "#e5e5ea" : "#2c2c2e"
    readonly property real margen: 21

    // ---- Relojes ----
    readonly property real cifraAlfa: vidrio ? 0.55 : 1.0             // digitOpacity
    readonly property real marcaAlfa: vidrio ? 0.18 : 0.30            // baseOpacity del anillo de marcas
    // Analogico: tarjeta siempre oscura en solido (opaqueBackground), esfera blanca si es claro.
    readonly property color esfera: vidrio ? Qt.rgba(1, 1, 1, 0.20) : (solidoClaro ? "#ffffff" : "#343436")
    readonly property color esferaTinta: solidoClaro ? "#000000" : "#ffffff"

    // ---- Clima ----
    readonly property color climaTexto: vidrioClaro ? texto : "#ffffff"
    readonly property string climaIconos: vidrio ? (claro ? "mono-dark" : "mono-light") : "default"
    readonly property color climaSeparador: vidrio ? Qt.alpha(climaTexto, 0.15) : Qt.rgba(1, 1, 1, 0.20)
    readonly property color climaBarra: vidrio ? Qt.alpha(climaTexto, 0.12) : Qt.rgba(1, 1, 1, 0.15)
    readonly property color climaRelleno: vidrio ? Qt.alpha(climaTexto, 0.50) : Qt.rgba(1, 1, 1, 0.60)
    readonly property var climaDegradados: ({
        clear: ["#5188BD", "#194E84"], cloudy: ["#8E9EAF", "#4A5568"], rain: ["#607B8A", "#2C3E50"],
        storm: ["#3A3A4A", "#1A1A2E"], snow: ["#B0C4DE", "#708090"], fog: ["#9CA3AF", "#6B7280"],
        nightclear: ["#1A1A3E", "#0D0D2B"], nightcloudy: ["#2C3040", "#1A1E2A"]
    })
}
