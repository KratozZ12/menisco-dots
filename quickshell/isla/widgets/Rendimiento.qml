import QtQuick
import qs
import qs.widgets.estilos

// Rendimiento (estilo Menisco, solo M): tres viales, CPU, RAM y GPU, cada uno con su agua.
Item {
    id: re
    property string tamano: "M"
    readonly property var e: Datos.equipo
    readonly property real m: 20
    readonly property var valores: [
        ["CPU", e.cpuUso],
        ["RAM", e.ramTotal ? 100 * e.ramUsada / e.ramTotal : undefined],
        ["GPU", e.gpuUso]
    ]
    Row {
        x: re.m; y: re.m; spacing: 12
        Repeater {
            model: re.valores
            delegate: Rectangle {
                id: vial
                required property var modelData
                readonly property bool hay: modelData[1] !== undefined && modelData[1] !== null
                width: (re.width - 2 * re.m - 24) / 3; height: re.height - 2 * re.m
                radius: 18; color: Qt.rgba(1, 1, 1, 0.04)
                border.width: 1; border.color: Menisco.borde
                Nivel { anchors { fill: parent; margins: 1 } radius: 17; nivel: vial.hay ? vial.modelData[1] / 100 : 0; tono: vial.modelData[1] > 80 ? Menisco.ambar : Menisco.acento }
                Rotulo { x: 14; y: 16; text: vial.modelData[0] }
                Row {
                    x: 14; y: 36
                    TextoVivo { text: vial.hay ? String(Math.round(vial.modelData[1])) : "–"; color: Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 30; weight: Font.Light } }
                    Text { text: "%"; color: Menisco.texto2; anchors.baseline: parent.children[0].baseline; font { family: Estilo.fuenteSans; pixelSize: 13 } }
                }
            }
        }
    }
}
