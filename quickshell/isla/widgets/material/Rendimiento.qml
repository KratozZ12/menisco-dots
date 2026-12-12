import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Rendimiento Material You vivo (solo M; maqueta aprobada): CPU, RAM y GPU como formas de M3
// (galleta de 9, trebol, gema) que se llenan de color desde abajo segun el uso.
Item {
    id: re
    property var mat: Material.base
    property string tamano: "M"
    readonly property var e: Datos.equipo
    readonly property var k: re.mat.r
    readonly property var valores: [
        ["CPU", e.cpuUso, "galleta9", k.primary, k.onPrimary],
        ["RAM", e.ramTotal ? 100 * e.ramUsada / e.ramTotal : undefined, "trebol4", k.tertiary, k.onTertiary],
        ["GPU", e.gpuUso, "gema", k.secondary, k.onSecondary]
    ]
    Tarjeta {
mat: re.mat

        anchors.fill: parent
        fondo: re.k.surfaceContainer
        Row {
            anchors.centerIn: parent
            spacing: 26
            Repeater {
                model: re.valores
                delegate: Column {
                    id: col
                    required property var modelData
                    readonly property bool hay: modelData[1] !== undefined && modelData[1] !== null
                    spacing: 6
                    Vaso {
mat: re.mat

                        width: 118; height: 118
                        forma: col.modelData[2]
                        nivel: col.hay ? col.modelData[1] / 100 : 0
                        tono: col.modelData[3]
                        pista: re.k.surfaceContainerHighest
                        Text {
                            anchors.centerIn: parent
                            text: col.hay ? Math.round(col.modelData[1]) + "%" : "–"
                            // con el relleno por encima de la mitad, el numero queda sobre el color
                            color: col.hay && col.modelData[1] > 50 ? col.modelData[4] : re.k.onSurface
                            font { family: Material.letra; pixelSize: 28 }
                            font.variableAxes: { "wght": 800, "wdth": 120 }
                        }
                    }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: col.modelData[0]; color: re.k.onSurfaceVariant; font { family: Material.letra; pixelSize: 15; weight: Font.Bold } }
                }
            }
        }
    }
}
