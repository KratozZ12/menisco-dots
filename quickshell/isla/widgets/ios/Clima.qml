import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Clima iOS. P: ciudad, temperatura, icono, estado y max/min. M: lo mismo arriba y la fila de las
// proximas horas (icono y temperatura). G: M + los dias con su tramo min-max. Solido: degradado
// azul (nocturno de noche); vidrio: todo en blanco.
Item {
    id: c
    property string tamano: "M"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property var cl: Datos.clima
    readonly property real m: Ios.margen
    readonly property string grados: cl ? Math.round(cl.temp) + "°" : "—"
    readonly property bool solido: material === "solido"
    function icono(codigo, noche) { return Datos.iconoClima(codigo, noche); }

    Tarjeta {
        anchors.fill: parent
        material: c.material; fondo: c.fondo; gx: c.gx; gy: c.gy
        degradado: c.cl && c.cl.noche ? Ios.climaNoche : Ios.climaDia

        // ---- Cabecera (todas) ----
        Row {
            x: c.m; y: c.m - 2; spacing: 3
            Text { text: c.cl ? c.cl.ciudad : "Clima"; color: Ios.texto; font { family: Ios.letra; pixelSize: 15; weight: Font.DemiBold } }
            Simbolo { text: "near_me"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
        }
        Text {
            x: c.m - 2; y: c.m + 14
            text: c.grados; color: Ios.texto
            font { family: Ios.letra; pixelSize: c.tamano === "P" ? 48 : 52; weight: Font.Light }
        }
        // P: icono, estado y max/min abajo
        Column {
            visible: c.tamano === "P"
            x: c.m; anchors { bottom: parent.bottom; bottomMargin: c.m - 2 }
            spacing: 1
            Simbolo { text: c.cl ? c.icono(c.cl.codigo, c.cl.noche) : "cloud"; font.pixelSize: 17; bottomPadding: 4 }
            Text { text: c.cl ? c.cl.estado : ""; color: Ios.texto; width: 168; elide: Text.ElideRight; font { family: Ios.letra; pixelSize: 14; weight: Font.DemiBold } }
            Text { text: c.cl ? "Máx. " + c.cl.max + "° Mín. " + c.cl.min + "°" : ""; color: Ios.texto; font { family: Ios.letra; pixelSize: 14; weight: Font.DemiBold } }
        }
        // M y G: arriba a la derecha
        Column {
            visible: c.tamano !== "P"
            anchors { right: parent.right; rightMargin: c.m; top: parent.top; topMargin: c.m - 2 }
            spacing: 1
            Simbolo { anchors.right: parent.right; text: c.cl ? c.icono(c.cl.codigo, c.cl.noche) : "cloud"; font.pixelSize: 18; bottomPadding: 4 }
            Text { anchors.right: parent.right; text: c.cl ? c.cl.estado : ""; color: Ios.texto; font { family: Ios.letra; pixelSize: 14; weight: Font.DemiBold } }
            Text { anchors.right: parent.right; text: c.cl ? "Máx. " + c.cl.max + "° Mín. " + c.cl.min + "°" : ""; color: Ios.texto; font { family: Ios.letra; pixelSize: 14; weight: Font.DemiBold } }
        }
        // M y G: las proximas horas
        Row {
            visible: c.tamano !== "P"
            x: c.m; y: 112; width: parent.width - 2 * c.m
            Repeater {
                model: c.cl ? c.cl.horas : []
                delegate: Column {
                    required property var modelData
                    required property int index
                    width: (c.width - 2 * c.m) / Math.max(1, c.cl.horas.length)
                    spacing: 5
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? "Ahora" : modelData.h.split(":")[0]; color: Ios.texto2; font { family: Ios.letra; pixelSize: 13; weight: Font.DemiBold } }
                    Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: c.icono(modelData.codigo, index === 0 ? c.cl.noche : modelData.hora < 7 || modelData.hora > 19); font.pixelSize: 16 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.t) + "°"; color: Ios.texto; font { family: Ios.letra; pixelSize: 13; weight: Font.DemiBold } }
                }
            }
        }
        // G: los dias
        Column {
            visible: c.tamano === "G"
            x: c.m; y: 208; width: parent.width - 2 * c.m
            Rectangle { width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.2) }
            Item { width: 1; height: 8 }
            Repeater {
                model: c.cl ? c.cl.dias : []
                delegate: Item {
                    id: dia
                    required property var modelData
                    readonly property real bajo: Math.min(...c.cl.dias.map(x => x.min))
                    readonly property real alto: Math.max(...c.cl.dias.map(x => x.max))
                    width: parent.width; height: 34
                    Text { anchors.verticalCenter: parent.verticalCenter; text: dia.modelData.nombre; color: Ios.texto; font { family: Ios.letra; pixelSize: 16; weight: Font.DemiBold } }
                    Simbolo { x: 66; anchors.verticalCenter: parent.verticalCenter; text: c.icono(dia.modelData.codigo, false); color: c.solido ? Ios.amarillo : Ios.texto; font.pixelSize: 16 }
                    Text { x: 96; width: 34; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: dia.modelData.min + "°"; color: Ios.texto2; font { family: Ios.letra; pixelSize: 16; weight: Font.DemiBold } }
                    Rectangle {
                        id: pista
                        x: 144; width: parent.width - 144 - 48; height: 5; radius: 2.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: Qt.rgba(1, 1, 1, 0.18)
                        Rectangle {
                            readonly property real esc: pista.width / Math.max(1, dia.alto - dia.bajo)
                            x: (dia.modelData.min - dia.bajo) * esc; width: Math.max(8, (dia.modelData.max - dia.modelData.min) * esc)
                            height: 5; radius: 2.5
                            // solido: de frio a calido (azul -> amarillo); vidrio: blanco
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: c.solido ? Ios.cian : "#ffffff" }
                                GradientStop { position: 1; color: c.solido ? Ios.amarillo : "#ffffff" }
                            }
                        }
                    }
                    Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: dia.modelData.max + "°"; color: Ios.texto; font { family: Ios.letra; pixelSize: 16; weight: Font.DemiBold } }
                }
            }
        }
    }
    component Simbolo: Text {
        color: Ios.texto
        font { family: "Material Symbols Rounded"; pixelSize: 16 }
        font.variableAxes: { "FILL": 1, "wght": 600, "opsz": 20 }
        renderType: Text.NativeRendering
    }
}
