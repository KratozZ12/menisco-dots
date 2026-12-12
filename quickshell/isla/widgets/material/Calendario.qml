import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Calendario Material You vivo (maqueta aprobada). P: secondaryContainer con el mes y el numero
// de hoy dentro de una galleta de 12 (primary). M: P a la izquierda y las dos semanas a la derecha.
// G: el mes con hoy en galleta de 12 y los fines de semana en tertiary. Al cambiar de dia la
// galleta gira y se transforma.
Item {
    id: ca
    property var mat: Material.base
    property string tamano: "P"
    readonly property date f: Datos.ahora
    readonly property var c: ca.mat.r
    readonly property real m: Material.margen
    readonly property int inicio: Datos.semanaLunes ? 1 : 0
    readonly property var letras: [0, 1, 2, 3, 4, 5, 6].map(i => Datos.letrasDia[(i + inicio) % 7])
    property real t: 0
    Behavior on t { NumberAnimation { duration: Estilo.t(900); easing.type: Easing.InOutCubic } }
    readonly property int dia: f.getDate()
    onDiaChanged: t = t > 0.5 ? 0 : 1
    function semanas(desde, n) {
        const ini = (desde.getDay() - inicio + 7) % 7, l = [];
        for (let i = 0; i < n * 7; i++) l.push(new Date(desde.getFullYear(), desde.getMonth(), desde.getDate() - ini + i));
        return l;
    }
    function finde(d) { return d.getDay() === 0 || d.getDay() === 6; }

    // ---- P (y la mitad izquierda de M) ----
    Tarjeta {
mat: ca.mat

        visible: ca.tamano !== "G"
        width: ca.tamano === "P" ? parent.width : 208; height: parent.height
        fondo: ca.c.secondaryContainer
        Texto { x: ca.m; y: ca.m - 2; text: Datos.meses[ca.f.getMonth()]; color: ca.c.onSecondaryContainer; font.pixelSize: 19; font.weight: Font.Bold }
        Forma {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
            width: Math.min(136, parent.height - 62); height: width     // menos alto (recortado): galleta mas chica
            forma: "galleta12"; otra: "galleta9"; t: ca.t; giro: ca.t * 30
            color: ca.c.primary
            Cifra { anchors.centerIn: parent; text: ca.f.getDate(); color: ca.c.onPrimary; font.pixelSize: Math.round(66 * parent.width / 136) }
        }
    }
    // ---- M: las dos semanas ----
    Tarjeta {
mat: ca.mat

        visible: ca.tamano === "M"
        x: 220; width: parent.width - 220; height: parent.height
        Texto { x: 18; y: 16; text: Datos.diasCortos[ca.f.getDay()].toLowerCase() + "."; color: ca.c.primary; font.pixelSize: 17; font.weight: Font.Bold }
        Rejilla { x: 12; y: 50; width: parent.width - 24; dias: ca.semanas(ca.f, 2); fila: 34; hoyTam: 32 }
    }
    // ---- G ----
    Tarjeta {
mat: ca.mat

        visible: ca.tamano === "G"
        anchors.fill: parent
        fondo: ca.c.surfaceContainer
        Item {
            x: ca.m + 4; y: ca.m - 2; width: parent.width - 2 * ca.m - 8; height: 50
            Cifra { anchors.verticalCenter: parent.verticalCenter; text: Datos.meses[ca.f.getMonth()]; color: ca.c.primary; font.pixelSize: 36 }
            Rectangle {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: tHoy.implicitWidth + 24; height: 32; radius: 16; color: ca.c.tertiaryContainer
                Texto { id: tHoy; anchors.centerIn: parent; text: "Hoy"; color: ca.c.onTertiaryContainer; font.pixelSize: 14; font.weight: Font.Bold }
            }
        }
        Rejilla {
            x: ca.m - 4; y: ca.m + 58; width: parent.width - 2 * ca.m + 8; fila: 50; soloMes: true; hoyTam: 48
            dias: {
                const l = ca.semanas(new Date(ca.f.getFullYear(), ca.f.getMonth(), 1), 6);
                return l[35].getMonth() !== ca.f.getMonth() ? l.slice(0, 35) : l;
            }
        }
    }

    component Rejilla: Column {
        id: rj
        property var dias: []
        property int fila: 34
        property real hoyTam: 32
        property bool soloMes: false
        spacing: 2
        Row {
            Repeater {
                model: ca.letras
                Texto { required property string modelData; width: rj.width / 7; horizontalAlignment: Text.AlignHCenter; text: modelData; color: ca.c.onSurfaceVariant; font.pixelSize: 13; font.weight: Font.Bold }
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
                    Loader {               // solo el dia de hoy lleva su forma
                        active: parent.hoy
                        anchors.centerIn: parent; width: rj.hoyTam; height: rj.hoyTam
                        sourceComponent: Forma { forma: "galleta12"; otra: "galleta9"; t: ca.t; giro: ca.t * 30; color: ca.c.primary }
                    }
                    Texto {
                        anchors.centerIn: parent
                        visible: !(rj.soloMes && parent.otro)
                        text: parent.modelData.getDate()
                        color: parent.hoy ? ca.c.onPrimary : parent.otro ? ca.c.outline : ca.finde(parent.modelData) ? ca.c.tertiary : ca.c.onSurface
                        font.pixelSize: 16; font.weight: parent.hoy ? Font.ExtraBold : Font.Medium
                    }
                }
            }
        }
    }
    component Texto: Text {
        color: ca.mat.r.onSurface
        font { family: Material.letra; pixelSize: 16 }
    }
    component Cifra: Text {
        font { family: Material.letra; pixelSize: 60 }
        font.variableAxes: { "wght": 800, "wdth": 125 }
    }
}
