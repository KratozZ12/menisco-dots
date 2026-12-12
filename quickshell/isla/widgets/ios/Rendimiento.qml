import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Rendimiento iOS (solo M; maqueta aprobada, como el widget de Baterias de Apple): cuatro anillos
// con su icono dentro y el porcentaje debajo: CPU, RAM, GPU y disco. Solido: verde de sistema
// (el disco en naranja por encima del 80 %); vidrio: blancos sobre pista translucida.
Item {
    id: re
    property var ios: Ios.base
    property string tamano: "M"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property var e: Datos.equipo
    readonly property var dk: Datos.disco
    readonly property bool solido: !re.ios.vidrio
    readonly property var valores: [
        ["memory", e.cpuUso],
        ["memory_alt", e.ramTotal ? 100 * e.ramUsada / e.ramTotal : undefined],
        ["developer_board", e.gpuUso],
        ["folder", dk && dk.total ? 100 * dk.usado / dk.total : undefined]
    ]
    Tarjeta {
ios: re.ios

        anchors.fill: parent
        fondo: re.fondo; gx: re.gx; gy: re.gy
        Row {
            anchors.centerIn: parent
            spacing: 34
            Repeater {
                model: re.valores
                delegate: Column {
                    id: col
                    required property var modelData
                    readonly property bool hay: modelData[1] !== undefined && modelData[1] !== null
                    spacing: 12
                    Anillo {
ios: re.ios

                        width: 64; height: 64; grosor: 7
                        valor: col.hay ? col.modelData[1] / 100 : 0
                        pista: re.solido ? re.ios.pistaSolido : re.ios.pistaVidrio
                        tono: !re.solido ? re.ios.texto : col.modelData[0] === "folder" && col.modelData[1] > 80 ? re.ios.naranja : re.ios.verde
                        Text {
                            anchors.centerIn: parent
                            text: col.modelData[0]; color: re.ios.texto
                            font { family: "Material Symbols Rounded"; pixelSize: 24 }
                            font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 24 }
                            renderType: Text.NativeRendering
                        }
                    }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: col.hay ? Math.round(col.modelData[1]) + "%" : "–"; color: re.ios.texto; font { family: re.ios.letra; pixelSize: 17; weight: Font.DemiBold } }
                }
            }
        }
    }
}
