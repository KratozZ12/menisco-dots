import QtQuick
import QtQuick.Shapes
import qs
import qs.widgets.estilos

// Clima (estilo Menisco). M: ciudad, temperatura, estado y max/min arriba; abajo la "linea de
// flotacion", la curva de las proximas horas (Catmull-Rom) con su area. G: lo mismo + los dias
// (wttr.in da 3). P: numero + vial vertical (donde esta hoy entre la minima y la maxima).
Item {
    id: c
    property string tamano: "M"
    readonly property var cl: Datos.clima
    readonly property real m: Menisco.margen
    readonly property string grados: cl ? Math.round(cl.temp) + "°" : "—"
    readonly property string icono: cl ? Datos.iconoClima(cl.codigo, cl.noche) : "cloud"

    // ---- P ----
    Item {
        visible: c.tamano === "P"
        anchors.fill: parent
        Rotulo { x: c.m; y: c.m; text: c.cl ? c.cl.ciudad : "Clima" }
        Column {
            x: c.m; anchors { bottom: parent.bottom; bottomMargin: c.m }
            TextoVivo { text: c.grados; color: Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 56; weight: Font.Light; letterSpacing: -2 } }
            Text { text: c.cl ? c.cl.estado : ""; color: Menisco.texto2; font { family: Estilo.fuenteSans; pixelSize: 13 } width: 130; elide: Text.ElideRight }
            Text { text: c.cl ? c.cl.max + "° / " + c.cl.min + "°" : ""; color: Menisco.texto3; topPadding: 4; font { family: Estilo.fuenteMono; pixelSize: 11 } }
        }
        Rectangle {
            x: parent.width - c.m - 14; y: c.m + 26; width: 14; height: parent.height - y - c.m
            radius: 7; color: Qt.rgba(1, 1, 1, 0.05); border.width: 1; border.color: Menisco.borde
            Nivel {
                anchors { fill: parent; margins: 1 }
                radius: 6; curva: 2
                nivel: c.cl && c.cl.max > c.cl.min ? (c.cl.temp - c.cl.min) / (c.cl.max - c.cl.min) : 0.5
            }
        }
    }

    // ---- M y la parte de arriba de G ----
    Item {
        visible: c.tamano !== "P"
        width: parent.width; height: 208
        Row {
            x: c.m; y: c.m - 2; spacing: 4
            Text { text: c.cl ? c.cl.ciudad : "Clima"; color: Menisco.texto2; font { family: Estilo.fuenteSans; pixelSize: 13 } }
            Simbolo { text: "near_me"; font.pixelSize: 11; color: Menisco.texto2; anchors.verticalCenter: parent.verticalCenter }
        }
        TextoVivo { x: c.m - 2; y: c.m + 12; text: c.grados; color: Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 56; weight: Font.Light; letterSpacing: -2 } }
        Column {
            anchors { right: parent.right; rightMargin: c.m; top: parent.top; topMargin: c.m - 4 }
            spacing: 3
            Simbolo { anchors.right: parent.right; text: c.icono; color: Menisco.acento; font.pixelSize: 20 }
            Text { anchors.right: parent.right; text: c.cl ? c.cl.estado : ""; color: Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 13 } }
            TextoVivo { anchors.right: parent.right; text: c.cl ? "Máx " + c.cl.max + "°  ·  Mín " + c.cl.min + "°" : ""; color: Menisco.texto2; font { family: Estilo.fuenteMono; pixelSize: 11 } }
        }
        Curva { x: 0; y: 92; width: parent.width; height: 116 }
    }

    // ---- G: los dias ----
    Column {
        visible: c.tamano === "G"
        x: c.m; y: 220; width: parent.width - 2 * c.m
        spacing: 0
        Rectangle { width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.08) }
        Rotulo { text: (c.cl ? c.cl.dias.length : 0) + " días"; topPadding: 14; bottomPadding: 8 }
        Repeater {
            model: c.cl ? c.cl.dias : []
            delegate: Item {
                id: dia
                required property var modelData
                readonly property real bajo: Math.min(...c.cl.dias.map(x => x.min))
                readonly property real alto: Math.max(...c.cl.dias.map(x => x.max))
                width: parent.width; height: 40
                Text { y: 11; text: dia.modelData.nombre; color: Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 14 } }
                Text { x: 72; y: 12; width: 36; horizontalAlignment: Text.AlignRight; text: dia.modelData.min + "°"; color: Menisco.texto2; font { family: Estilo.fuenteMono; pixelSize: 12 } }
                Rectangle {
                    id: pista
                    x: 122; y: 18; width: parent.width - 122 - 52; height: 4; radius: 2
                    color: Qt.rgba(1, 1, 1, 0.08)
                    Rectangle {
                        readonly property real escala: pista.width / Math.max(1, dia.alto - dia.bajo)
                        x: (dia.modelData.min - dia.bajo) * escala; width: Math.max(6, (dia.modelData.max - dia.modelData.min) * escala)
                        height: 4; radius: 2; color: Menisco.acento
                        Behavior on x { NumberAnimation { duration: Menisco.transicion; easing.type: Easing.OutCubic } }
                        Behavior on width { NumberAnimation { duration: Menisco.transicion; easing.type: Easing.OutCubic } }
                    }
                }
                Text { anchors.right: parent.right; y: 12; text: dia.modelData.max + "°"; color: Menisco.texto; font { family: Estilo.fuenteMono; pixelSize: 12 } }
            }
        }
    }

    // Curva de temperatura de las proximas horas (Catmull-Rom a Bezier), area con degradado,
    // temperaturas sobre cada punto y horas abajo; el punto actual con disco y halo.
    component Curva: Item {
        id: cv
        readonly property var horas: c.cl ? c.cl.horas : []
        readonly property real minT: horas.length ? Math.min(...horas.map(h => h.t)) : 0
        readonly property real maxT: horas.length ? Math.max(...horas.map(h => h.t)) : 1
        readonly property real arriba: 30          // y de la temperatura mas alta
        readonly property real abajo: 62           // y de la mas baja
        property real t: 1                          // 0 -> 1 al cambiar los datos
        onHorasChanged: { t = 0; llegar.restart(); }
        NumberAnimation { id: llegar; target: cv; property: "t"; to: 1; duration: Menisco.transicion; easing.type: Easing.OutCubic }
        function px(i) { return (i + 0.5) * width / Math.max(1, horas.length); }
        function py(i) {
            const k = maxT > minT ? (horas[i].t - minT) / (maxT - minT) : 0.5;
            const final = abajo - k * (abajo - arriba);
            return abajo + (final - abajo) * t;
        }
        readonly property string trazo: {
            if (horas.length < 2) return "";
            const p = horas.map((h, i) => [px(i), py(i)]);
            const ext = [[0, p[0][1]]].concat(p).concat([[width, p[p.length - 1][1]]]);
            let s = `M ${ext[0][0]} ${ext[0][1]}`;
            for (let i = 0; i < ext.length - 1; i++) {
                const p0 = ext[Math.max(0, i - 1)], p1 = ext[i], p2 = ext[i + 1], p3 = ext[Math.min(ext.length - 1, i + 2)];
                s += ` C ${p1[0] + (p2[0] - p0[0]) / 6} ${p1[1] + (p2[1] - p0[1]) / 6} ${p2[0] - (p3[0] - p1[0]) / 6} ${p2[1] - (p3[1] - p1[1]) / 6} ${p2[0]} ${p2[1]}`;
            }
            return s;
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            visible: cv.width > 10 && cv.height > 10 && cv.trazo !== ""   // sin tamaño, la forma degenerada atasca el hilo de dibujo
            ShapePath {
                strokeWidth: -1
                fillGradient: LinearGradient {
                    x1: 0; y1: cv.arriba; x2: 0; y2: cv.height
                    GradientStop { position: 0; color: Qt.alpha(Menisco.acento, 0.26) }
                    GradientStop { position: 1; color: Qt.alpha(Menisco.acento, 0) }
                }
                PathSvg { path: cv.trazo ? cv.trazo + ` L ${cv.width} ${cv.height} L 0 ${cv.height} Z` : "" }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: Menisco.acento; strokeWidth: 1.6
                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                PathSvg { path: cv.trazo }
            }
        }
        Repeater {
            model: cv.horas
            delegate: Item {
                required property var modelData
                required property int index
                Text {
                    x: cv.px(index) - width / 2; y: cv.py(index) - 22
                    text: Math.round(modelData.t) + "°"; color: Menisco.texto2
                    font { family: Estilo.fuenteMono; pixelSize: 11 }
                }
                Text {
                    x: cv.px(index) - width / 2; y: cv.height - 20
                    text: modelData.h; color: Menisco.texto3
                    font { family: Estilo.fuenteMono; pixelSize: 10 }
                }
            }
        }
        // El punto de ahora
        Rectangle { visible: cv.horas.length > 0; x: cv.px(0) - 9; y: (cv.horas.length ? cv.py(0) : 0) - 9; width: 18; height: 18; radius: 9; color: Qt.alpha(Menisco.acento, 0.2) }
        Rectangle { visible: cv.horas.length > 0; x: cv.px(0) - 4; y: (cv.horas.length ? cv.py(0) : 0) - 4; width: 8; height: 8; radius: 4; color: Menisco.acento }
    }
    component Simbolo: Text {
        font { family: "Material Symbols Rounded"; pixelSize: 18 }
        font.variableAxes: { "FILL": 1, "wght": 400, "opsz": 20 }
        renderType: Text.NativeRendering
    }
}
