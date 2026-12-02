import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Reloj Material You (maqueta aprobada, como los relojes de Pixel).
// G: la galleta de 9 lados en primaryContainer con la hora apilada (la hora en onPrimaryContainer,
// el minuto en primary) y una pildora con la fecha y la temperatura debajo.
// M: pildora con la hora en primary y la fecha a la derecha. P: circulo con la hora apilada.
Item {
    id: r
    property string tamano: "M"
    readonly property date f: Datos.ahora
    readonly property string hh: String(Estilo.valor("reloj12") ? (f.getHours() % 12 || 12) : f.getHours()).padStart(2, "0")
    readonly property string mm: String(f.getMinutes()).padStart(2, "0")
    readonly property var c: Material.r

    // ---- G ----
    Item {
        visible: r.tamano === "G"
        anchors.fill: parent
        Galleta {
            width: 382; height: 382
            anchors.horizontalCenter: parent.horizontalCenter
            color: r.c.primaryContainer
            Column {
                anchors.centerIn: parent; anchors.verticalCenterOffset: -6
                Cifra { anchors.horizontalCenter: parent.horizontalCenter; text: r.hh; color: r.c.onPrimaryContainer; font.pixelSize: 144; bottomPadding: -26 }
                Cifra { anchors.horizontalCenter: parent.horizontalCenter; text: r.mm; color: r.c.primary; font.pixelSize: 144 }
            }
        }
        Rectangle {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            width: fecha.implicitWidth + 44; height: 46; radius: 23
            color: r.c.surfaceContainerHigh
            Texto {
                id: fecha; anchors.centerIn: parent
                text: Datos.diasCortos[r.f.getDay()].toLowerCase() + "., " + r.f.getDate() + " " + Datos.meses[r.f.getMonth()].slice(0, 3) + "."
                    + (Datos.clima ? "  ·  " + Math.round(Datos.clima.temp) + "°" : "")
                font.pixelSize: 18; font.weight: Font.Medium
            }
        }
    }
    // ---- M ----
    Tarjeta {
        visible: r.tamano === "M"
        anchors.fill: parent
        forma: "pildora"
        Cifra { x: 38; anchors.verticalCenter: parent.verticalCenter; text: Datos.hora(r.f); color: r.c.primary; font.pixelSize: 88; font.variableAxes: { "wght": 500, "wdth": 105 } }
        Column {
            anchors { right: parent.right; rightMargin: 38; verticalCenter: parent.verticalCenter }
            Texto { anchors.right: parent.right; text: Datos.dias[r.f.getDay()]; font.pixelSize: 21; font.weight: Font.DemiBold }
            Texto { anchors.right: parent.right; text: r.f.getDate() + " de " + Datos.meses[r.f.getMonth()]; color: r.c.onSurfaceVariant; font.pixelSize: 17 }
        }
    }
    // ---- P ----
    Tarjeta {
        visible: r.tamano === "P"
        anchors.fill: parent
        forma: "circulo"
        fondo: r.c.primaryContainer
        Column {
            anchors.centerIn: parent
            Cifra { anchors.horizontalCenter: parent.horizontalCenter; text: r.hh; color: r.c.onPrimaryContainer; font.pixelSize: 70; bottomPadding: -12 }
            Cifra { anchors.horizontalCenter: parent.horizontalCenter; text: r.mm; color: r.c.primary; font.pixelSize: 70 }
        }
    }

    component Texto: Text {
        color: Material.r.onSurface
        font { family: Material.letra; pixelSize: 16 }
    }
    // Cifras grandes y anchas: Roboto Flex con los ejes de peso y anchura.
    component Cifra: Text {
        font { family: Material.letra; pixelSize: 80 }
        font.variableAxes: { "wght": 600, "wdth": 110 }
    }
}
