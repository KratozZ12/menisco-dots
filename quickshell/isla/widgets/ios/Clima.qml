import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Clima iOS (maqueta aprobada, como el widget del Tiempo de Apple). Ciudad en seminegrita,
// temperatura grande y muy fina; icono, estado y "Máx.: · Mín.:" a la derecha; fila de las
// proximas horas (hora, icono, grados). P: ciudad y grados arriba, icono, estado y max/min abajo.
// G: M + los dias con su tramo. Solido: azul nocturno de noche, azul de dia; vidrio: blanco.
Item {
    id: c
    property string tamano: "M"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property var cl: Datos.clima
    readonly property real m: Ios.margen
    readonly property bool solido: material === "solido"
    readonly property string grados: cl ? Math.round(cl.temp) + "°" : "—"
    readonly property string maxmin: cl ? "Máx.:" + cl.max + "° Mín.:" + cl.min + "°" : ""
    function icono(codigo, noche) { return Datos.iconoClima(codigo, noche); }
    // El sol en amarillo solo en solido (como Apple a todo color); en vidrio todo blanco.
    function tono(ic) { return c.solido && (ic === "sunny" || ic === "partly_cloudy_day") ? Ios.amarillo : Ios.texto; }

    Tarjeta {
        anchors.fill: parent
        material: c.material; fondo: c.fondo; gx: c.gx; gy: c.gy
        degradado: c.cl && c.cl.noche ? Ios.climaNoche : Ios.climaDia

        // ---- Ciudad y temperatura (todas) ----
        Column {
            x: c.m; y: c.m - 2
            Row {
                spacing: 4
                Text { text: c.cl ? c.cl.ciudad : "Clima"; color: Ios.texto; font { family: Ios.letra; pixelSize: 19; weight: Font.DemiBold } }
                Simbolo { visible: c.solido; text: "near_me"; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
            }
            Text { text: c.grados; color: Ios.texto; font { family: Ios.letraCifras; pixelSize: 54; weight: Font.Light; letterSpacing: -1 } topPadding: -2 }
        }
        // ---- P: abajo ----
        Column {
            visible: c.tamano === "P"
            x: c.m; anchors { bottom: parent.bottom; bottomMargin: c.m - 2 }
            Simbolo { readonly property string ic: c.cl ? c.icono(c.cl.codigo, c.cl.noche) : "cloud"; text: ic; color: c.tono(ic); font.pixelSize: 21; bottomPadding: 4 }
            Text { width: 166; elide: Text.ElideRight; text: c.cl ? c.cl.estado : ""; color: Ios.texto; font { family: Ios.letra; pixelSize: 16; weight: Font.DemiBold } }
            Text { text: c.maxmin; color: Ios.texto; font { family: Ios.letra; pixelSize: 16; weight: Font.DemiBold } }
        }
        // ---- M y G: arriba a la derecha ----
        Column {
            visible: c.tamano !== "P"
            anchors { right: parent.right; rightMargin: c.m; top: parent.top; topMargin: c.m - 2 }
            Simbolo { anchors.right: parent.right; readonly property string ic: c.cl ? c.icono(c.cl.codigo, c.cl.noche) : "cloud"; text: ic; color: c.tono(ic); font.pixelSize: 22; bottomPadding: 8 }
            Text { anchors.right: parent.right; text: c.cl ? c.cl.estado : ""; color: Ios.texto; font { family: Ios.letra; pixelSize: 16; weight: Font.DemiBold } }
            Text { anchors.right: parent.right; text: c.maxmin; color: Ios.texto; font { family: Ios.letra; pixelSize: 16; weight: Font.DemiBold } }
        }
        // ---- M y G: las proximas horas ----
        Row {
            visible: c.tamano !== "P"
            x: c.m; y: 108; width: parent.width - 2 * c.m
            Repeater {
                model: c.cl ? c.cl.horas : []
                delegate: Column {
                    required property var modelData
                    required property int index
                    readonly property string ic: c.icono(modelData.codigo, index === 0 ? c.cl.noche : modelData.hora < 7 || modelData.hora > 19)
                    width: (c.width - 2 * c.m) / Math.max(1, c.cl.horas.length)
                    spacing: 4
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? "Ahora" : modelData.h.split(":")[0]; color: Ios.texto; font { family: Ios.letra; pixelSize: 14; weight: Font.DemiBold } }
                    Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: parent.ic; color: c.tono(parent.ic); font.pixelSize: 21 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.t) + "°"; color: Ios.texto; font { family: Ios.letra; pixelSize: 17; weight: Font.DemiBold } }
                }
            }
        }
        // ---- G: los dias ----
        Column {
            visible: c.tamano === "G"
            x: c.m; y: 214; width: parent.width - 2 * c.m
            Rectangle { width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.22) }
            Item { width: 1; height: 6 }
            Repeater {
                model: c.cl ? c.cl.dias : []
                delegate: Item {
                    id: dia
                    required property var modelData
                    readonly property real bajo: Math.min(...c.cl.dias.map(x => x.min))
                    readonly property real alto: Math.max(...c.cl.dias.map(x => x.max))
                    readonly property string ic: c.icono(dia.modelData.codigo, false)
                    width: parent.width; height: 38
                    Text { anchors.verticalCenter: parent.verticalCenter; text: dia.modelData.nombre; color: Ios.texto; font { family: Ios.letra; pixelSize: 17; weight: Font.DemiBold } }
                    Simbolo { x: 68; anchors.verticalCenter: parent.verticalCenter; text: dia.ic; color: c.tono(dia.ic); font.pixelSize: 19 }
                    Text { x: 102; width: 36; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter; text: dia.modelData.min + "°"; color: Ios.texto2; font { family: Ios.letra; pixelSize: 17; weight: Font.DemiBold } }
                    Rectangle {
                        id: pista
                        x: 150; width: parent.width - 150 - 48; height: 5; radius: 2.5
                        anchors.verticalCenter: parent.verticalCenter
                        color: Qt.rgba(1, 1, 1, 0.22)
                        Rectangle {
                            readonly property real esc: pista.width / Math.max(1, dia.alto - dia.bajo)
                            x: (dia.modelData.min - dia.bajo) * esc; width: Math.max(8, (dia.modelData.max - dia.modelData.min) * esc)
                            height: 5; radius: 2.5
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: c.solido ? "#5ac8fa" : "#ffffff" }
                                GradientStop { position: 1; color: c.solido ? Ios.amarillo : "#ffffff" }
                            }
                        }
                    }
                    Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: dia.modelData.max + "°"; color: Ios.texto; font { family: Ios.letra; pixelSize: 17; weight: Font.DemiBold } }
                }
            }
        }
    }
    component Simbolo: Text {
        color: Ios.texto
        font { family: "Material Symbols Rounded"; pixelSize: 20 }
        font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 24 }
        renderType: Text.NativeRendering
    }
}
