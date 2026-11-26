import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Rendimiento iOS (solo M): tres anillos, CPU, RAM y GPU. Solido: verde, azul y naranja de
// sistema; vidrio: blancos.
Item {
    id: re
    property string tamano: "M"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property var e: Datos.equipo
    readonly property bool solido: material === "solido"
    readonly property var valores: [
        ["CPU", e.cpuUso, Ios.verde],
        ["RAM", e.ramTotal ? 100 * e.ramUsada / e.ramTotal : undefined, Ios.azul],
        ["GPU", e.gpuUso, Ios.naranja]
    ]
    Tarjeta {
        anchors.fill: parent
        material: re.material; fondo: re.fondo; gx: re.gx; gy: re.gy
        Row {
            anchors.centerIn: parent
            spacing: 34
            Repeater {
                model: re.valores
                delegate: Column {
                    required property var modelData
                    readonly property bool hay: modelData[1] !== undefined && modelData[1] !== null
                    spacing: 12
                    Anillo {
                        width: 96; height: 96; grosor: 9
                        valor: parent.hay ? parent.modelData[1] / 100 : 0
                        tono: re.solido ? parent.modelData[2] : Ios.texto
                        Text { anchors.centerIn: parent; text: parent.parent.hay ? Math.round(parent.parent.modelData[1]) + "%" : "–"; color: Ios.texto; font { family: Ios.letra; pixelSize: 19; weight: Font.Bold } }
                    }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: parent.modelData[0]; color: Ios.texto; font { family: Ios.letra; pixelSize: 13; weight: Font.Bold } }
                }
            }
        }
    }
}
