pragma Singleton
import QtQuick
import Quickshell
import qs

// Tokens del estilo Menisco de los widgets (material Velo). Medidas a 1080p.
// Velo NO es liquid glass: fondo de detras desenfocado y oscurecido, sin refraccion ni brillo
// especular. El acento sale del tema activo (con "Del fondo", del wallpaper).
Singleton {
    readonly property color velo: Qt.rgba(12 / 255, 14 / 255, 22 / 255, 0.34)
    readonly property color borde: Qt.rgba(1, 1, 1, 0.12)
    readonly property color brillo: Qt.rgba(1, 1, 1, 0.08)       // 1 px arriba, por dentro
    readonly property real radio: 26
    readonly property real desenfoque: 26                          // radio del desenfoque (blurMax)
    readonly property real saturacion: 0.4                          // x1.4 (MultiEffect: 0 = igual)
    readonly property real tinteAcento: 0.16                        // degradado desde arriba a la izquierda
    readonly property color acento: Estilo.acento
    readonly property color agua: Qt.alpha(Estilo.acento, 0.13)     // relleno de los niveles
    readonly property color ambar: "#e5a54b"                         // el de Inicio de Ajustes (>80 %)
    readonly property color texto: "#ffffff"
    readonly property color texto2: Qt.rgba(1, 1, 1, 0.62)
    readonly property color texto3: Qt.rgba(1, 1, 1, 0.42)
    readonly property real margen: 22
    readonly property int transicion: 600                           // niveles y curva
}
