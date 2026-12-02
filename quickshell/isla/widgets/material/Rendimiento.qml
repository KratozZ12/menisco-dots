import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Rendimiento Material You (solo M): CPU, RAM y GPU como progreso lineal de M3 (tramo, hueco,
// pista y punto de parada), con el porcentaje a la derecha.
Item {
    id: re
    property string tamano: "M"
    readonly property var e: Datos.equipo
    readonly property var k: Material.r
    readonly property var valores: [
        ["CPU", e.cpuUso],
        ["RAM", e.ramTotal ? 100 * e.ramUsada / e.ramTotal : undefined],
        ["GPU", e.gpuUso]
    ]
    Tarjeta {
        anchors.fill: parent
        Column {
            anchors.centerIn: parent
            width: parent.width - 2 * Material.margen - 12
            spacing: 18
            Repeater {
                model: re.valores
                delegate: Item {
                    required property var modelData
                    readonly property bool hay: modelData[1] !== undefined && modelData[1] !== null
                    width: parent.width; height: 26
                    Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[0]; color: re.k.onSurface; font { family: Material.letra; pixelSize: 16; weight: Font.DemiBold } }
                    Lineal { x: 56; width: parent.width - 56 - 62; anchors.verticalCenter: parent.verticalCenter; valor: parent.hay ? parent.modelData[1] / 100 : 0 }
                    Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: parent.hay ? Math.round(parent.modelData[1]) + "%" : "–"; color: re.k.onSurfaceVariant; font { family: Material.letra; pixelSize: 16 } }
                }
            }
        }
    }
}
