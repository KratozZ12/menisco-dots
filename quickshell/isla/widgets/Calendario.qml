import QtQuick
import qs
import qs.widgets.estilos

// Calendario (estilo Menisco). M: a la izquierda el dia de la semana (Mono, acento), el numero
// grande en Serif y el proximo evento; a la derecha el mes con dos semanas (la actual y la
// siguiente). G: el mes completo. P: mes, numero, dia de la semana. Hoy: aro de acento de 1.5 px.
// No hay calendario de eventos en este equipo: se dice "Sin eventos".
Item {
    id: ca
    property string tamano: "M"
    readonly property date f: Datos.ahora
    readonly property real m: Menisco.margen
    readonly property string mes: Datos.meses[f.getMonth()]
    readonly property int inicioSemana: Datos.semanaLunes ? 1 : 0
    readonly property var letras: [0, 1, 2, 3, 4, 5, 6].map(i => Datos.letrasDia[(i + inicioSemana) % 7])
    function mayus(s) { return s.charAt(0).toUpperCase() + s.slice(1); }
    // Dias desde el inicio de la semana de "desde", n semanas.
    function semanas(desde, n) {
        const ini = (desde.getDay() - inicioSemana + 7) % 7, l = [];
        for (let i = 0; i < n * 7; i++) l.push(new Date(desde.getFullYear(), desde.getMonth(), desde.getDate() - ini + i));
        return l;
    }

    // ---- P ----
    Column {
        visible: ca.tamano === "P"
        x: ca.m; y: ca.m; spacing: 0
        Rotulo { text: ca.mes.slice(0, 3) }
        Text { text: ca.f.getDate(); color: Menisco.texto; topPadding: 6; font { family: Estilo.fuenteSerif; pixelSize: 72 } }
        Text { text: Datos.dias[ca.f.getDay()]; color: Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 14 } }
        Text { text: "Sin eventos"; color: Menisco.texto3; topPadding: 4; font { family: Estilo.fuenteSans; pixelSize: 12 } }
    }

    // ---- M ----
    Item {
        visible: ca.tamano === "M"
        anchors.fill: parent
        Column {
            x: ca.m; y: ca.m + 4; spacing: 2
            Rotulo { text: Datos.dias[ca.f.getDay()]; color: Menisco.acento }
            Text { text: ca.f.getDate(); color: Menisco.texto; font { family: Estilo.fuenteSerif; pixelSize: 64 } }
            Text { text: "Sin eventos hoy"; color: Menisco.texto3; topPadding: 12; font { family: Estilo.fuenteSans; pixelSize: 12 } }
        }
        Column {
            x: 176; y: ca.m + 4; width: parent.width - x - ca.m
            spacing: 6
            Item {
                width: parent.width; height: 20
                Text { text: ca.mayus(ca.mes); color: Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 14; weight: Font.Medium } }
                Text { anchors.right: parent.right; text: ca.f.getFullYear(); color: Menisco.texto3; font { family: Estilo.fuenteMono; pixelSize: 11 } }
            }
            Rejilla { width: parent.width; dias: ca.semanas(ca.f, 2) }
        }
    }

    // ---- G ----
    Column {
        visible: ca.tamano === "G"
        x: ca.m; y: ca.m + 2; width: parent.width - 2 * ca.m
        spacing: 10
        Item {
            width: parent.width; height: 26
            Text { text: ca.mayus(ca.mes); color: Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 19; weight: Font.Medium } }
            Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: ca.f.getFullYear(); color: Menisco.texto3; font { family: Estilo.fuenteMono; pixelSize: 11 } }
        }
        Rejilla {
            width: parent.width; fila: 36
            dias: {
                const primero = new Date(ca.f.getFullYear(), ca.f.getMonth(), 1);
                const l = ca.semanas(primero, 6);
                // sin la ultima semana si ya es del mes siguiente
                return l[35].getMonth() !== ca.f.getMonth() ? l.slice(0, 35) : l;
            }
            soloMes: true
        }
        Rectangle { width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.08) }
        Text { text: "Sin eventos este mes"; color: Menisco.texto3; font { family: Estilo.fuenteSans; pixelSize: 13 } }
    }

    // Letras de la semana y los dias en filas de 7; hoy con aro; fuera del mes, atenuados.
    component Rejilla: Column {
        id: rj
        property var dias: []
        property int fila: 32
        property bool soloMes: false     // en el mes completo, los de otros meses no se ven
        spacing: 2
        Row {
            Repeater {
                model: ca.letras
                Text { required property string modelData; width: rj.width / 7; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Menisco.texto3; font { family: Estilo.fuenteMono; pixelSize: 10 } }
            }
        }
        Grid {
            columns: 7
            Repeater {
                model: rj.dias
                delegate: Item {
                    required property var modelData
                    readonly property bool hoy: modelData.toDateString() === ca.f.toDateString()
                    readonly property bool otroMes: modelData.getMonth() !== ca.f.getMonth()
                    width: rj.width / 7; height: rj.fila
                    Rectangle {
                        anchors.centerIn: parent
                        width: 28; height: 28; radius: 14
                        color: "transparent"
                        border.width: parent.hoy ? 1.5 : 0; border.color: Menisco.acento
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: !(rj.soloMes && parent.otroMes)
                        text: parent.modelData.getDate()
                        color: parent.otroMes ? Menisco.texto3 : parent.modelData < new Date(ca.f.getFullYear(), ca.f.getMonth(), ca.f.getDate()) ? Menisco.texto2 : Menisco.texto
                        font { family: Estilo.fuenteSans; pixelSize: 14 }
                    }
                }
            }
        }
    }
}
