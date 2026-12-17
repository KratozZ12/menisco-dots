import QtQuick

// Texto normal de un widget nuevo, con la letra de su estilo.
Text {
    property Item b
    property bool fuerte: true
    color: b.texto
    font.family: b.letra
    font.pixelSize: 15
    font.weight: fuerte && !b.menisco ? Font.DemiBold : Font.Normal
}
