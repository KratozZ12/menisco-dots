import QtQuick
import qs.widgets
import qs.widgets.estilos
import "ciudades.js" as Ciudades

// Relojes del mundo de jaxparrow07/liquidglass-kde-widgets: city-1 (esfera con numeros) y city-2
// (esfera de barras, numeros: false). Con una ciudad, una esfera grande con el codigo y la diferencia
// horaria dentro; con varias, una rejilla de 2x2 o, en ancho, una fila con nombre, dia y diferencia
// debajo. En la rejilla cada esfera es blanca de dia (6 a 18 h alli) y oscura de noche.
Item {
    id: mu
    property var ios: Ios.base
    property var zonas: []
    property date f: new Date()
    property bool numeros: true
    readonly property var e: zonas.map(z => {
        const t = Datos.horaEn(z, f), c = Ciudades.buscar(z), o = Datos.zonas[z];
        const rel = o === undefined ? null : (o + f.getTimezoneOffset()) / 60;
        const dz = Date.UTC(t.getFullYear(), t.getMonth(), t.getDate()), dl = Date.UTC(f.getFullYear(), f.getMonth(), f.getDate());
        const dif = Math.round((dz - dl) / 86400000);
        const ab = rel === null ? 0 : Math.abs(rel);
        return {
            codigo: c.codigo, nombre: c.nombre, t: t,
            dia: t.getHours() >= 6 && t.getHours() < 18,
            palabra: dif < 0 ? "Ayer" : dif > 0 ? "Mañana" : "Hoy",
            desfase: rel === null ? "" : (rel > 0 ? "+" : rel < 0 ? "-" : "") + (ab % 1 === 0 ? ab : ab.toFixed(2).replace(/0+$/, "")) + " h"
        };
    })
    readonly property int n: Math.max(1, Math.min(e.length, 4))
    readonly property bool sola: e.length <= 1
    readonly property bool ancho: !sola && width >= height * 2
    readonly property int columnas: sola ? 1 : ancho ? n : 2
    readonly property real anota: (mu.ios.vidrio ? 0.55 : 1.0) * 0.55
    // En solido la tarjeta es siempre #1A1B1E (opaqueBackground de la referencia): letras blancas.
    readonly property color tinta: mu.ios.vidrio ? mu.ios.texto : "#ffffff"
    function hora(t) { return (t.getHours() % 12 + t.getMinutes() / 60) / 12 * 360; }
    function minuto(t) { return (t.getMinutes() + t.getSeconds() / 60) / 60 * 360; }

    // ---- Una ciudad ----
    Item {
        id: una
        visible: mu.sola && mu.e.length > 0
        anchors.fill: parent
        readonly property var x0: mu.e.length ? mu.e[0] : null
        readonly property real rr: Math.min(width, height) * 0.42
        CaraReloj {
            anchors { fill: parent; margins: Math.min(mu.width, mu.height) * 0.08 }
            marcas: mu.numeros ? "perimetro" : "barras"
            numeros: mu.numeros
            disco: mu.ios.vidrio ? Qt.rgba(1, 1, 1, 0.20) : (mu.ios.solidoClaro ? "#ffffff" : "#343436")
            tinta: mu.ios.texto
            numerosAlfa: mu.ios.vidrio ? 0.85 : 1.0
            manoAlfa: mu.ios.vidrio ? 0.92 : 1.0
            segGrosor: mu.numeros ? 1 : 2
            letra: mu.ios.letraRedonda
            hora: una.x0 ? mu.hora(una.x0.t) : 0
            minuto: una.x0 ? mu.minuto(una.x0.t) : 0
            segundo: mu.f.getSeconds() * 6
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height / 2 - una.rr * 0.40 - height / 2
            text: una.x0 ? una.x0.codigo : ""
            color: mu.ios.texto; opacity: mu.anota
            font { family: mu.ios.letraRedonda; pixelSize: Math.max(8, una.rr * 0.16); weight: Font.Medium }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height / 2 + una.rr * 0.40 - height / 2
            text: una.x0 ? una.x0.desfase.replace(" h", "") : ""
            color: mu.ios.texto; opacity: mu.anota
            font { family: mu.ios.letraRedonda; pixelSize: Math.max(8, una.rr * 0.16); weight: Font.Medium }
        }
    }

    // ---- Varias: rejilla o fila ----
    Grid {
        id: rejilla
        visible: !mu.sola
        readonly property real m: Math.round(Math.min(mu.width, mu.height) * 0.06)
        readonly property int filas: Math.ceil(mu.n / mu.columnas)
        x: m; y: m
        columns: mu.columnas
        spacing: Math.round(m * 0.4)
        readonly property real anchoC: (mu.width - 2 * m - (mu.columnas - 1) * spacing) / mu.columnas
        readonly property real altoC: (mu.height - 2 * m - (filas - 1) * spacing) / filas
        Repeater {
            model: mu.sola ? 0 : mu.n
            Item {
                id: celda
                required property int index
                readonly property var c: mu.e[index] || ({ t: mu.f, dia: true })
                readonly property real infoH: mu.ancho ? Math.round(height * 0.34) : 0
                readonly property real cara: Math.max(0, Math.min(width - (mu.ancho ? Math.round(width * 0.08) : 10), height - infoH))
                readonly property color marca: c.dia ? "#1A1B1E" : "#ffffff"
                width: rejilla.anchoC; height: rejilla.altoC
                Item {
                    width: celda.cara
                    height: celda.cara + (mu.ancho ? nombre.height + Math.round(celda.cara * 0.04) : 0)
                    anchors.centerIn: parent
                    CaraReloj {
                        id: esf
                        width: celda.cara; height: celda.cara
                        marcas: mu.numeros ? "ninguna" : "barras"
                        numeros: mu.numeros
                        disco: celda.c.dia ? "#ffffff" : "#343436"
                        tinta: celda.marca
                        numerosAlfa: 0.85; manoAlfa: 0.92
                        segGrosor: 2
                        letra: mu.ios.letraRedonda
                        hora: mu.hora(celda.c.t); minuto: mu.minuto(celda.c.t)
                        segundo: mu.f.getSeconds() * 6
                    }
                    Text {
                        anchors.horizontalCenter: esf.horizontalCenter
                        y: celda.cara * 0.30 - height / 2
                        text: celda.c.codigo || ""
                        color: celda.marca; opacity: mu.anota
                        font { family: mu.ios.letraRedonda; pixelSize: Math.max(7, celda.cara * 0.13); weight: Font.Medium }
                    }
                    Column {
                        id: nombre
                        visible: mu.ancho
                        anchors { top: esf.bottom; topMargin: Math.round(celda.cara * 0.04); horizontalCenter: esf.horizontalCenter }
                        readonly property real b: Math.max(8, celda.cara * 0.13)
                        spacing: Math.round(b * 0.15)
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: celda.c.nombre || ""; color: mu.tinta; font { family: mu.ios.letraRedonda; pixelSize: nombre.b; weight: Font.DemiBold } }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: celda.c.palabra || ""; color: mu.tinta; opacity: mu.ios.vidrio ? 0.85 : 0.6; font { family: mu.ios.letraRedonda; pixelSize: Math.round(nombre.b * 0.85); weight: Font.Medium } }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: celda.c.desfase || ""; color: mu.tinta; opacity: mu.ios.vidrio ? 0.85 : 0.6; font { family: mu.ios.letraRedonda; pixelSize: Math.round(nombre.b * 0.85); weight: Font.Medium } }
                    }
                }
            }
        }
    }
}
