import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Calendario iOS. P: dia de la semana (rojo en solido), el numero grande y el proximo evento.
// M: P a la izquierda y las dos semanas a la derecha. G: el mes completo con hoy en un circulo
// (rojo en solido, blanco en vidrio). No hay agenda en este equipo: "Sin eventos".
Item {
    id: ca
    property string tamano: "P"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property date f: Datos.ahora
    readonly property real m: Ios.margen
    readonly property bool solido: material === "solido"
    readonly property color marca: solido ? Ios.rojo : Ios.texto
    readonly property int inicio: Datos.semanaLunes ? 1 : 0
    readonly property var letras: [0, 1, 2, 3, 4, 5, 6].map(i => Datos.letrasDia[(i + inicio) % 7])
    function semanas(desde, n) {
        const ini = (desde.getDay() - inicio + 7) % 7, l = [];
        for (let i = 0; i < n * 7; i++) l.push(new Date(desde.getFullYear(), desde.getMonth(), desde.getDate() - ini + i));
        return l;
    }

    Tarjeta {
        anchors.fill: parent
        material: ca.material; fondo: ca.fondo; gx: ca.gx; gy: ca.gy

        // ---- P y la mitad izquierda de M ----
        Item {
            visible: ca.tamano !== "G"
            x: ca.m; y: ca.m - 2; width: 168; height: parent.height - 2 * ca.m + 2
            Text { text: Datos.dias[ca.f.getDay()].toUpperCase(); color: ca.marca; font { family: Ios.letra; pixelSize: 13; weight: Font.Bold; letterSpacing: 0.4 } }
            Text { y: 14; text: ca.f.getDate(); color: Ios.texto; font { family: Ios.letra; pixelSize: 60; weight: Font.Light } }
            Row {
                anchors.bottom: parent.bottom
                spacing: 8
                Rectangle { width: 3; height: 30; radius: 1.5; color: ca.solido ? Ios.azul : Ios.texto }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: "Sin eventos"; color: Ios.texto; font { family: Ios.letra; pixelSize: 13; weight: Font.DemiBold } }
                    Text { text: "Hoy"; color: Ios.texto2; font { family: Ios.letra; pixelSize: 13 } }
                }
            }
        }
        // ---- M: las dos semanas ----
        Rejilla {
            visible: ca.tamano === "M"
            x: 196; y: ca.m + 4; width: parent.width - x - ca.m
            dias: ca.semanas(ca.f, 2); fila: 34
        }
        // ---- G: el mes ----
        Column {
            visible: ca.tamano === "G"
            x: ca.m; y: ca.m - 2; width: parent.width - 2 * ca.m
            spacing: 8
            Item {
                width: parent.width; height: 18
                Text { text: Datos.meses[ca.f.getMonth()].toUpperCase(); color: ca.marca; font { family: Ios.letra; pixelSize: 14; weight: Font.Bold; letterSpacing: 0.4 } }
                Text { anchors.right: parent.right; text: ca.f.getFullYear(); color: Ios.texto2; font { family: Ios.letra; pixelSize: 14; weight: Font.DemiBold } }
            }
            Rejilla {
                width: parent.width; fila: 36; soloMes: true
                dias: {
                    const l = ca.semanas(new Date(ca.f.getFullYear(), ca.f.getMonth(), 1), 6);
                    return l[35].getMonth() !== ca.f.getMonth() ? l.slice(0, 35) : l;
                }
            }
            Row {
                spacing: 8
                Rectangle { width: 3; height: 30; radius: 1.5; color: ca.solido ? Ios.azul : Ios.texto }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text { text: "Sin eventos"; color: Ios.texto; font { family: Ios.letra; pixelSize: 14; weight: Font.DemiBold } }
                    Text { text: "Este mes"; color: Ios.texto2; font { family: Ios.letra; pixelSize: 13 } }
                }
            }
        }
    }

    component Rejilla: Column {
        id: rj
        property var dias: []
        property int fila: 34
        property bool soloMes: false
        spacing: 2
        Row {
            Repeater {
                model: ca.letras
                Text { required property string modelData; width: rj.width / 7; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Ios.texto2; font { family: Ios.letra; pixelSize: 11; weight: Font.DemiBold } }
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
                    Rectangle { anchors.centerIn: parent; visible: parent.hoy; width: 30; height: 30; radius: 15; color: ca.solido ? Ios.rojo : "#ffffff" }
                    Text {
                        anchors.centerIn: parent
                        visible: !(rj.soloMes && parent.otro)
                        text: parent.modelData.getDate()
                        color: parent.hoy ? (ca.solido ? "#ffffff" : "#000000") : parent.otro ? Ios.texto3 : Ios.texto
                        font { family: Ios.letra; pixelSize: 15; weight: Font.DemiBold }
                    }
                }
            }
        }
    }
}
