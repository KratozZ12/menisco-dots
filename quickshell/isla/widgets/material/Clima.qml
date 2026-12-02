import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Clima Material You (maqueta aprobada). P: circulo en tertiaryContainer con icono, grados y
// max/min. M: tarjeta con el circulo a la izquierda; ciudad, estado y las proximas horas en
// pildoras (la de ahora en primaryContainer). G: M + los dias en una caja interior.
Item {
    id: c
    property string tamano: "M"
    readonly property var cl: Datos.clima
    readonly property var k: Material.r
    readonly property real m: Material.margen
    readonly property string grados: cl ? Math.round(cl.temp) + "°" : "—"
    readonly property string icono: cl ? Datos.iconoClima(cl.codigo, cl.noche) : "cloud"

    // ---- P ----
    Tarjeta {
        visible: c.tamano === "P"
        anchors.fill: parent; forma: "circulo"; fondo: c.k.tertiaryContainer
        Column {
            anchors.centerIn: parent
            Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: c.icono; color: c.k.onTertiaryContainer; font.pixelSize: 28 }
            Cifra { anchors.horizontalCenter: parent.horizontalCenter; text: c.grados; color: c.k.onTertiaryContainer; font.pixelSize: 62 }
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: c.cl ? c.cl.max + "° / " + c.cl.min + "°" : ""; color: c.k.onTertiaryContainer; font.pixelSize: 15 }
        }
    }
    // ---- M y G ----
    Tarjeta {
        visible: c.tamano !== "P"
        anchors.fill: parent
        Rectangle {
            id: bola
            x: c.m; y: (208 - height) / 2
            width: 156; height: 156; radius: 78
            color: c.k.tertiaryContainer
            Column {
                anchors.centerIn: parent
                Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: c.icono; color: c.k.onTertiaryContainer; font.pixelSize: 30 }
                Cifra { anchors.horizontalCenter: parent.horizontalCenter; text: c.grados; color: c.k.onTertiaryContainer; font.pixelSize: 50 }
            }
        }
        Column {
            anchors { left: bola.right; leftMargin: 18; right: parent.right; rightMargin: c.m }
            y: 34
            Texto { width: parent.width; elide: Text.ElideRight; text: c.cl ? c.cl.ciudad : "Clima"; font.pixelSize: 21; font.weight: Font.DemiBold }
            Texto { width: parent.width; elide: Text.ElideRight; text: c.cl ? c.cl.estado + " · " + c.cl.max + "° / " + c.cl.min + "°" : ""; color: c.k.onSurfaceVariant; font.pixelSize: 16; bottomPadding: 14 }
            Row {
                spacing: 6
                Repeater {
                    model: c.cl ? c.cl.horas.slice(0, 4) : []
                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: 50; height: 64; radius: 25
                        color: index === 0 ? c.k.primaryContainer : c.k.surfaceContainerHigh
                        Column {
                            anchors.centerIn: parent
                            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? "Ahora" : modelData.h.split(":")[0]; color: index === 0 ? c.k.onPrimaryContainer : c.k.onSurfaceVariant; font.pixelSize: 13 }
                            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.t) + "°"; color: index === 0 ? c.k.onPrimaryContainer : c.k.onSurface; font.pixelSize: 17; font.weight: Font.DemiBold }
                        }
                    }
                }
            }
        }
        // G: los dias en una caja interior
        Rectangle {
            visible: c.tamano === "G"
            x: c.m; y: 208; width: parent.width - 2 * c.m; height: parent.height - y - c.m
            radius: Material.radioInterior; color: c.k.surfaceContainerHigh
            Column {
                anchors { fill: parent; margins: 16 }
                Repeater {
                    model: c.cl ? c.cl.dias : []
                    delegate: Item {
                        required property var modelData
                        width: parent.width; height: 48
                        Texto { anchors.verticalCenter: parent.verticalCenter; text: modelData.nombre; font.pixelSize: 17 }
                        Simbolo { x: parent.width - 150; anchors.verticalCenter: parent.verticalCenter; text: Datos.iconoClima(modelData.codigo, false); color: c.k.primary; font.pixelSize: 20 }
                        Texto { x: parent.width - 100; anchors.verticalCenter: parent.verticalCenter; text: modelData.max + "°"; font.pixelSize: 17; font.weight: Font.DemiBold }
                        Texto { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: modelData.min + "°"; color: c.k.onSurfaceVariant; font.pixelSize: 17 }
                    }
                }
            }
        }
    }
    component Texto: Text {
        color: Material.r.onSurface
        font { family: Material.letra; pixelSize: 16 }
    }
    component Cifra: Text {
        font { family: Material.letra; pixelSize: 60 }
        font.variableAxes: { "wght": 600, "wdth": 105 }
    }
    component Simbolo: Text {
        font { family: "Material Symbols Rounded"; pixelSize: 24 }
        font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 24 }
        renderType: Text.NativeRendering
    }
}
