import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Reloj Material You vivo (maqueta aprobada). G: la hora dentro de un sol intenso (primary) y los
// minutos en un trebol (tertiaryContainer), sin tarjeta, con una pildora de fecha. Cada minuto las
// formas se transforman (sol <-> galleta de 12, trebol <-> flor) y giran un poco.
// M: pildora en primaryContainer con la hora grande y la fecha dentro de una flor (tertiary).
// P: trebol en primaryContainer con la hora apilada.
Item {
    id: r
    property var mat: Material.base
    property string tamano: "M"
    readonly property date f: Datos.ahora
    readonly property string hh: String(Estilo.valor("reloj12") ? (f.getHours() % 12 || 12) : f.getHours()).padStart(2, "0")
    readonly property string mm: String(f.getMinutes()).padStart(2, "0")
    readonly property var c: r.mat.r
    // 0 <-> 1 en cada minuto: la transformacion de las formas
    property real t: 0
    Behavior on t { NumberAnimation { duration: Estilo.t(900); easing.type: Easing.InOutCubic } }
    onMmChanged: t = t > 0.5 ? 0 : 1

    // ---- G ----
    Item {
        visible: r.tamano === "G"
        anchors.fill: parent
        Forma {
            x: 6; y: 6; width: 347; height: 347
            forma: "solIntenso"; otra: "galleta12"; t: r.t; giro: r.t * 22
            color: r.c.primary
            Cifra { x: 47; y: 68; text: r.hh; color: r.c.onPrimary; font.pixelSize: 164 }
        }
        Forma {
            x: 208; y: 208; width: 222; height: 222
            forma: "trebol4"; otra: "flor"; t: r.t; giro: -r.t * 45
            color: r.c.tertiaryContainer
            Cifra { anchors.centerIn: parent; text: r.mm; color: r.c.onTertiaryContainer; font.pixelSize: 108 }
        }
        Rectangle {
            x: 8; anchors.bottom: parent.bottom; anchors.bottomMargin: 10
            width: tFecha.implicitWidth + 36; height: 44; radius: 22
            color: r.c.secondaryContainer
            Texto { id: tFecha; anchors.centerIn: parent; text: Datos.diasCortos[r.f.getDay()].toLowerCase() + ". " + r.f.getDate(); color: r.c.onSecondaryContainer; font.pixelSize: 18; font.weight: Font.Bold }
        }
    }
    // ---- M ----
    Tarjeta {
mat: r.mat

        visible: r.tamano === "M"
        anchors.fill: parent
        forma: "pildora"; fondo: r.c.primaryContainer
        // Hasta la flor de la fecha (24 + 134 a la derecha, 14 de aire): con 4 cifras (10:00-12:59 o
        // 24 h) la hora se achica para no meterse debajo.
        Cifra {
            x: 40; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 40 - 24 - 134 - 14
            fontSizeMode: Text.HorizontalFit; minimumPixelSize: 60
            text: Datos.hora(r.f); color: r.c.onPrimaryContainer; font.pixelSize: 100
        }
        Forma {
            anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
            width: 134; height: 134
            forma: "flor"; otra: "galleta9"; t: r.t; giro: r.t * 30
            color: r.c.tertiary
            Column {
                anchors.centerIn: parent
                Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Datos.diasCortos[r.f.getDay()]; color: r.c.onTertiary; font.pixelSize: 16; font.weight: Font.Bold }
                Cifra { anchors.horizontalCenter: parent.horizontalCenter; text: r.f.getDate(); color: r.c.onTertiary; font.pixelSize: 48 }
            }
        }
    }
    // ---- P ----
    Forma {
        visible: r.tamano === "P"
        anchors.fill: parent
        forma: "trebol4"; otra: "galleta6"; t: r.t; giro: r.t * 45
        color: r.c.primaryContainer
        Column {
            anchors.centerIn: parent
            Cifra { anchors.horizontalCenter: parent.horizontalCenter; text: r.hh; color: r.c.onPrimaryContainer; font.pixelSize: 68; bottomPadding: -12 }
            Cifra { anchors.horizontalCenter: parent.horizontalCenter; text: r.mm; color: r.c.primary; font.pixelSize: 68 }
        }
    }

    component Texto: Text {
        color: r.mat.r.onSurface
        font { family: Material.letra; pixelSize: 16 }
    }
    // Cifras expresivas: Roboto Flex muy gruesa y ancha.
    component Cifra: Text {
        font { family: Material.letra; pixelSize: 80 }
        font.variableAxes: { "wght": 800, "wdth": 125 }
    }
}
