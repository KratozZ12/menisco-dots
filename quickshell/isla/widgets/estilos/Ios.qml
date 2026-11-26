pragma Singleton
import QtQuick
import Quickshell
import qs

// Tokens del estilo iOS de los widgets (fuera de la identidad de Menisco a proposito: solo si se elige).
// Referencia visual: las imagenes oficiales de Apple de los widgets de escritorio con Liquid Glass
// (WWDC25, "Clear look" y "dark tint"):
//   https://www.apple.com/newsroom/2025/06/apple-introduces-a-delightful-and-elegant-new-software-design/
// Valores del HIG (leidos del JSON de developer.apple.com/tutorials/data/design/human-interface-guidelines/...):
//   Widgets: margen estandar 16 pt, ajustado 11 pt; letra de 11 pt o mas.
//   Color:   colores de sistema en modo oscuro; systemGray6 oscuro = R28 G28 B30.
// Medidas: maqueta aprobada (widget pequeño de 150 px) escalada a nuestro P de 208 px (x1.39).
// Tipografia: SF Pro y SF Symbols NO se pueden usar fuera de plataformas Apple (licencia): Inter (OFL)
// con los mismos pesos (ExtraLight para las cifras grandes, SemiBold para etiquetas) y Material Symbols.
Singleton {
    readonly property real e: 208 / 150                                 // de la maqueta a nuestro tamaño
    readonly property real margen: 21                                   // HIG: 16 pt (aprox. 20-21 px aqui)
    readonly property real radio: 42                                    // aproximado: medido en la imagen de Apple (~20 % del lado)
    readonly property string letra: "Inter"

    // HIG Color, sistema en modo oscuro (Default dark)
    readonly property color rojo: "#ff4245"
    readonly property color naranja: "#ff9230"
    readonly property color amarillo: "#ffd600"
    readonly property color verde: "#30d158"
    readonly property color azul: "#0091ff"
    readonly property color rosa: "#ff375f"
    // HIG Color, grises de sistema en oscuro
    readonly property color gris6: "#1c1c1e"
    readonly property color gris5: "#2c2c2e"
    readonly property color gris: "#8e8e93"

    // ---- Vidrio ("Clear look"): claro y lechoso, no oscuro ----
    // aproximado: Apple no publica los valores; sacados de la imagen oficial.
    readonly property color vidrioRelleno: Qt.rgba(1, 1, 1, 0.16)
    readonly property color vidrioBorde: Qt.rgba(1, 1, 1, 0.28)
    readonly property color vidrioBrillo: Qt.rgba(1, 1, 1, 0.35)      // 1 px arriba, por dentro
    readonly property color pistaVidrio: Qt.rgba(1, 1, 1, 0.30)       // pista de los anillos
    readonly property color hoyVidrioTexto: Qt.rgba(0, 0, 0, 0.72)

    // ---- Solido (widgets oscuros de iOS a todo color) ----
    readonly property color fondoSolido: gris6
    // Tarjeta oscura de Apple: un gris algo mas claro que systemGray6 arriba, con un degradado leve (aproximado, de sus imagenes).
    readonly property var solidoGris: ["#2a2a2c", "#1c1c1e"]
    // Cifras grandes: Inter Display (la version de Inter para tamaños grandes, mas apretada; parecida a SF en cifras).
    readonly property string letraCifras: "Inter Display"
    readonly property color pistaSolido: gris5
    readonly property var climaNoche: ["#1f2c4a", "#3a4f7a"]          // aproximado (maqueta aprobada)
    readonly property var climaDia: ["#2a6fc9", "#5a9be0"]            // aproximado

    readonly property color texto: "#ffffff"
    readonly property color texto2: Qt.rgba(1, 1, 1, 0.75)
    readonly property color texto3: Qt.rgba(1, 1, 1, 0.55)
}
