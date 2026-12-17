import QtQuick

// Cifra grande: Geist ligera (Menisco), SF (iOS), Roboto Flex ancha y gruesa (Material).
Text {
    property Item b
    color: b.texto
    font.family: b.letra
    font.pixelSize: 48
    font.weight: b.menisco ? Font.Light : b.esIos ? Font.Medium : Font.Normal
    font.letterSpacing: b.menisco ? -2 : b.esIos ? -1 : 0
    font.variableAxes: b.material ? { "wght": 800, "wdth": 125 } : ({})
}
