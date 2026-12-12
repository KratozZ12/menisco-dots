import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Calendario iOS: copia del widget de calendario de jaxparrow07/liquidglass-kde-widgets.
//   P y G  el mes: nombre en mayusculas (blanco en vidrio oscuro, rojo si no), letras de la semana,
//          seis filas de dias; fin de semana atenuado y hoy en un circulo con el numero recortado
//          (en vidrio se ve el fondo a traves de la cifra).
//   M      ancho (a partir de 2:1): el mes a la derecha, en un cuadrado del alto del widget, y a la
//          izquierda la lista de eventos. En este equipo no hay calendario de eventos, asi que
//          sale el estado vacio de la referencia.
Item {
    id: ca
    property var ios: Ios.base
    property string tamano: "P"
    property string material
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property date f: Datos.ahora
    readonly property bool ancho: width >= height * 2
    readonly property real et: Math.max(10, Math.round(height * 0.058))       // labelSize
    readonly property real ev: Math.max(10, Math.round(height * 0.052))       // eventSize
    readonly property int inicio: Datos.semanaLunes ? 1 : 0
    readonly property var letras: [0, 1, 2, 3, 4, 5, 6].map(i => Datos.letrasDia[(i + inicio) % 7])
    function finde(col) { return inicio === 1 ? col >= 5 : col === 0 || col === 6; }
    readonly property var dias: {
        const ini = (new Date(f.getFullYear(), f.getMonth(), 1).getDay() - inicio + 7) % 7;
        const ult = new Date(f.getFullYear(), f.getMonth() + 1, 0).getDate();
        const l = [];
        for (let i = 0; i < 42; i++) { const d = i - ini + 1; l.push(d < 1 || d > ult ? 0 : d); }
        return l;
    }

    Tarjeta {
ios: ca.ios

        anchors.fill: parent
        fondo: ca.fondo; gx: ca.gx; gy: ca.gy

        // ---- Eventos (solo en ancho) ----
        Item {
            visible: ca.ancho
            anchors { top: parent.top; left: parent.left; bottom: parent.bottom; right: derecha.left; rightMargin: Math.round(ca.height * 0.04) }
            Text {
                anchors.centerIn: parent
                text: "Sin próximos eventos"
                color: ca.ios.texto; opacity: 0.45
                font { family: ca.ios.letra; pixelSize: Math.round(ca.ev * 1.12) }
            }
        }

        // ---- El mes ----
        Item {
            id: derecha
            anchors { top: parent.top; right: parent.right; bottom: parent.bottom }
            width: ca.ancho ? ca.height : ca.width
            Column {
                id: col
                anchors { fill: parent; margins: Math.round(ca.height * 0.09); topMargin: Math.round(ca.height * 0.14) }
                spacing: Math.round(ca.height * 0.02)
                readonly property real celda: width / 7
                TextMetrics { id: mS; font { family: ca.ios.letra; pixelSize: ca.et } text: ca.letras[0] }
                Item {
                    width: parent.width; height: ca.et * 1.4
                    Text {
                        x: col.celda / 2 - mS.width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        text: Datos.meses[ca.f.getMonth()].toUpperCase()
                        color: ca.ios.hoy
                        font { family: ca.ios.letra; pixelSize: ca.et; letterSpacing: 1 }
                    }
                }
                Row {
                    width: parent.width; height: ca.et * 1.4
                    Repeater {
                        model: 7
                        Item {
                            required property int index
                            width: col.celda; height: parent.height
                            Text { anchors.centerIn: parent; text: ca.letras[parent.index]; color: ca.ios.texto; opacity: ca.finde(parent.index) ? 0.45 : 0.75; font { family: ca.ios.letra; pixelSize: ca.et } }
                        }
                    }
                }
                Grid {
                    id: rej
                    width: parent.width
                    height: col.height - 2 * (ca.et * 1.4) - 2 * col.spacing
                    columns: 7
                    readonly property real alto: height / 6
                    readonly property real diametro: Math.min(col.celda, alto) * 1.02
                    Repeater {
                        model: 42
                        Item {
                            required property int index
                            readonly property int dia: ca.dias[index]
                            readonly property bool hoy: dia === ca.f.getDate()
                            width: col.celda; height: rej.alto
                            Text {
                                anchors.centerIn: parent
                                visible: parent.dia > 0 && !parent.hoy
                                text: parent.dia
                                color: ca.ios.texto; opacity: ca.finde(parent.index % 7) ? 0.45 : 1
                                font { family: ca.ios.letra; pixelSize: ca.et }
                            }
                            // TodayBadge: el circulo y la cifra en un Canvas; en vidrio la cifra se
                            // recorta (destination-out) y deja ver el fondo.
                            Canvas {
                                id: hoyC
                                visible: parent.hoy
                                anchors.centerIn: parent
                                width: parent.width + rej.diametro * 0.30; height: parent.height + rej.diametro * 0.30
                                readonly property var claves: [parent.dia, ca.ios.hoy, ca.ios.perforar, rej.diametro, ca.et, ca.ios.letra]
                                onClavesChanged: requestPaint()
                                onPaint: {
                                    const ctx = getContext("2d");
                                    ctx.reset();
                                    const cx = width / 2, cy = height / 2;
                                    ctx.fillStyle = ca.ios.hoy;
                                    ctx.beginPath();
                                    ctx.arc(cx + ca.et * 0.04, cy - ca.et * 0.05, rej.diametro / 2, 0, Math.PI * 2);
                                    ctx.fill();
                                    const px = Math.round(ca.et);
                                    ctx.font = "400 " + px + "px \"" + ca.ios.letra + "\"";
                                    ctx.textAlign = "center";
                                    ctx.textBaseline = "alphabetic";
                                    if (ca.ios.perforar) ctx.globalCompositeOperation = "destination-out";
                                    else ctx.fillStyle = "#ffffff";
                                    const t = String(parent.dia), mt = ctx.measureText(t);
                                    const asc = mt.actualBoundingBoxAscent || px * 0.72, desc = mt.actualBoundingBoxDescent || px * 0.20;
                                    ctx.fillText(t, cx, cy + (asc - desc) / 2);
                                    ctx.globalCompositeOperation = "source-over";
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
