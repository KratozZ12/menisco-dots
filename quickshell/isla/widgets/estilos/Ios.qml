pragma Singleton
import QtQuick
import Quickshell
import qs

// Tokens del estilo iOS de los widgets (fuera de la identidad de Menisco a proposito: solo si se elige).
// Fuentes (leidas del JSON de las paginas del HIG, developer.apple.com/tutorials/data/...):
//   Widgets  https://developer.apple.com/design/human-interface-guidelines/widgets
//   Materials https://developer.apple.com/design/human-interface-guidelines/materials
//   Color    https://developer.apple.com/design/human-interface-guidelines/color
// Escala: el widget pequeño de iPhone mide 170 pt (pantalla 430x932, HIG Widgets) y el nuestro 208 px,
// asi que 1 pt = 208/170 ≈ 1.22 px.
// Tipografia: SF Pro y SF Symbols NO se pueden usar fuera de plataformas Apple (licencia): se usa
// Inter (OFL) y los iconos Material Symbols Rounded con peso alto, imitando SF Symbols.
Singleton {
    readonly property real pt: 208 / 170
    // HIG Widgets: "the standard margin width for widgets — 16 points"; "margins of 11 points" ajustados.
    readonly property real margen: Math.round(16 * pt)                 // 20
    readonly property real margenAjustado: Math.round(11 * pt)         // 13
    // HIG Widgets: "display text using fonts at 11 points or larger".
    readonly property int letraMinima: Math.round(11 * pt)              // 13
    readonly property real radio: 26                                     // aproximado: el HIG no da el numero (lo pone el sistema)
    readonly property string letra: "Inter"

    // HIG Color, colores de sistema en modo oscuro (Default dark).
    readonly property color rojo: "#ff4245"
    readonly property color naranja: "#ff9230"
    readonly property color amarillo: "#ffd600"
    readonly property color verde: "#30d158"
    readonly property color azul: "#0091ff"
    readonly property color cian: "#3cd3fe"
    readonly property color indigo: "#6d7cff"
    // HIG Color, grises de sistema en oscuro: systemGray6 = R28 G28 B30, systemGray5 = 44 44 46, systemGray = 142 142 147.
    readonly property color gris6: "#1c1c1e"
    readonly property color gris5: "#2c2c2e"
    readonly property color gris4: "#3a3a3c"
    readonly property color gris: "#8e8e93"

    // ---- Liquid Glass (variante "clear": sobre el escritorio, que es fondo rico) ----
    // HIG Materials: "If the underlying content is bright, consider adding a dark dimming layer of 35% opacity."
    readonly property real oscurecer: 0.35
    readonly property real desenfoque: 40                                 // aproximado: Apple no publica el radio
    readonly property real saturacion: 0.5                                // aproximado (x1.5)
    readonly property color brilloArriba: Qt.rgba(1, 1, 1, 0.55)         // aproximado: brillo especular del borde
    readonly property color brilloAbajo: Qt.rgba(1, 1, 1, 0.12)          // aproximado
    // HIG Widgets (apariencia clara): el sistema reduce el contenido a blanco; aqui todo blanco salvo
    // el segundero naranja, como pide el diseño.
    readonly property color texto: "#ffffff"
    readonly property color texto2: Qt.rgba(1, 1, 1, 0.68)
    readonly property color texto3: Qt.rgba(1, 1, 1, 0.45)

    // ---- Solido ----
    readonly property color fondoSolido: gris6
    readonly property var climaNoche: ["#1f3a8f", "#152a66"]             // aproximado (degradado azul nocturno del diseño)
    readonly property var climaDia: ["#2f7fd6", "#2061b8"]               // aproximado
}
