import QtQuick

// Icono (Material Symbols Rounded, relleno).
Text {
    property Item b
    color: b ? b.texto : "white"
    font { family: "Material Symbols Rounded"; pixelSize: 22 }
    font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 24 }
    renderType: Text.NativeRendering
}
