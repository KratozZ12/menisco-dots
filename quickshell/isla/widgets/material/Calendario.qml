import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Calendario Material You (maqueta aprobada). P: cuadrado redondeado en secondaryContainer con
// "mié.", el numero grande y el mes. M: ese bloque a la izquierda y las dos semanas a la derecha.
// G: "noviembre" con la pastilla "Hoy", el mes con hoy en un circulo primary y una pildora de
// eventos (no hay agenda en este equipo).
Item {
    id: ca
    property string tamano: "P"
    readonly property date f: Datos.ahora
    readonly property var c: Material.r
    readonly property real m: Material.margen
    readonly property int inicio: Datos.semanaLunes ? 1 : 0
    readonly property var letras: [0, 1, 2, 3, 4, 5, 6].map(i => Datos.letrasDia[(i + inicio) % 7])
    function semanas(desde, n) {
        const ini = (desde.getDay() - inicio + 7) % 7, l = [];
        for (let i = 0; i < n * 7; i++) l.push(new Date(desde.getFullYear(), desde.getMonth(), desde.getDate() - ini + i));
        return l;
    }

    // ---- P (y la mitad izquierda de M) ----
    Rectangle {
        visible: ca.tamano !== "G"
        width: ca.tamano === "P" ? parent.width : 196; height: parent.height
        radius: Material.radio
        color: ca.c.secondaryContainer
        Column {
            x: ca.m + 4; y: ca.m
            Texto { text: Datos.diasCortos[ca.f.getDay()].toLowerCase() + "."; color: ca.c.onSecondaryContainer; font.pixelSize: 19; font.weight: Font.DemiBold }
            Texto { text: ca.f.getDate(); color: ca.c.onSecondaryContainer; font.pixelSize: 84; font.variableAxes: { "wght": 600, "wdth": 105 } topPadding: -4; bottomPadding: -6 }
            Texto { text: Datos.meses[ca.f.getMonth()]; color: ca.c.onSecondaryContainer; opacity: 0.8; font.pixelSize: 17 }
        }
    }
    // ---- M: las dos semanas ----
    Tarjeta {
        visible: ca.tamano === "M"
        x: 208; width: parent.width - 208; height: parent.height
        Rejilla { x: 16; y: 22; width: parent.width - 32; dias: ca.semanas(ca.f, 2); fila: 34 }
        Texto { x: 22; anchors { bottom: parent.bottom; bottomMargin: 18 } text: "Sin eventos hoy"; color: ca.c.onSurfaceVariant; font.pixelSize: 14 }
    }
    // ---- G ----
    Tarjeta {
        visible: ca.tamano === "G"
        anchors.fill: parent
        Item {
            x: ca.m + 6; y: ca.m; width: parent.width - 2 * ca.m - 12; height: 34
            Texto { anchors.verticalCenter: parent.verticalCenter; text: Datos.meses[ca.f.getMonth()]; font.pixelSize: 24; font.weight: Font.Medium }
            Rectangle {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: tHoy.implicitWidth + 24; height: 30; radius: 15; color: ca.c.surfaceContainerHigh
                Texto { id: tHoy; anchors.centerIn: parent; text: "Hoy"; font.pixelSize: 14 }
            }
        }
        Rejilla {
            x: ca.m; y: ca.m + 46; width: parent.width - 2 * ca.m; fila: 42; soloMes: true
            dias: {
                const l = ca.semanas(new Date(ca.f.getFullYear(), ca.f.getMonth(), 1), 6);
                return l[35].getMonth() !== ca.f.getMonth() ? l.slice(0, 35) : l;
            }
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: ca.m }
            height: 44; radius: 22; color: ca.c.secondaryContainer
            Texto { x: 18; anchors.verticalCenter: parent.verticalCenter; text: "Sin eventos este mes"; color: ca.c.onSecondaryContainer; font.pixelSize: 15; font.weight: Font.Medium }
        }
    }

    component Rejilla: Column {
        id: rj
        property var dias: []
        property int fila: 34
        property bool soloMes: false
        spacing: 4
        Row {
            Repeater {
                model: ca.letras
                Texto { required property string modelData; width: rj.width / 7; horizontalAlignment: Text.AlignHCenter; text: modelData; color: ca.c.onSurfaceVariant; font.pixelSize: 13; font.weight: Font.Medium }
            }
        }
        Grid {
            columns: 7
            Repeater {
                model: rj.dias
                delegate: Item {
                    required property var modelData
                    readonly property bool hoy: modelData.toDateString() === ca.f.toDateString()
                    readonly property bool otro: modelData.getMonth() !== ca.f.getMonth()
                    width: rj.width / 7; height: rj.fila
                    Rectangle { anchors.centerIn: parent; visible: parent.hoy; width: Math.min(parent.height, 38) - 4; height: width; radius: width / 2; color: ca.c.primary }
                    Texto {
                        anchors.centerIn: parent
                        visible: !(rj.soloMes && parent.otro)
                        text: parent.modelData.getDate()
                        color: parent.hoy ? ca.c.onPrimary : parent.otro ? ca.c.outline : ca.c.onSurface
                        font.pixelSize: 15; font.weight: parent.hoy ? Font.DemiBold : Font.Normal
                    }
                }
            }
        }
    }
    component Texto: Text {
        color: Material.r.onSurface
        font { family: Material.letra; pixelSize: 16 }
    }
}
