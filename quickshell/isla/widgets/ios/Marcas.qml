import QtQuick

// TickRing de jaxparrow07/liquidglass-kde-widgets: 60 marcas siguiendo el squircle por dentro del
// borde; la del segundo actual brilla del todo y las anteriores se apagan en una estela de 270°.
// Con horas: true es su HourDial (clock-analog-3, city-3): sin estela, y las de las horas largas,
// mas gruesas y casi opacas, desde un circulo de 0.699 r.
Item {
    id: mr
    property real dentro: 0.05          // outerInset
    property real largo: 0.026          // tickLength
    property real esquina: 0.012        // cornerOuterExtension
    property real radio: 100
    property real redondez: 7.5
    property real base: 0.18            // baseOpacity
    property real grosor: 2.2
    property color color: "#ffffff"
    property real segundo: 0            // angulo de la aguja de segundos, en grados
    property bool horas: false
    property real alfaHora: 0.85
    property var hasta: []              // extremo de dentro de las marcas de las horas (modo horas)
    readonly property real lado: Math.min(width, height)
    property var fuera: []
    property var adentro: []

    function nivel(x, y, hw, hh, r, n) {
        const qx = Math.abs(x) - hw + r, qy = Math.abs(y) - hh + r;
        if (qx <= 0 && qy <= 0) return Math.max(qx, qy) - r;
        const arc = Math.pow(Math.pow(Math.max(qx, 0), n) + Math.pow(Math.max(qy, 0), n), 1 / n);
        return Math.min(Math.max(qx, qy), 0) + arc - r;
    }
    function rayo(cx, cy, dx, dy, hw, hh, r, n) {
        let lo = 0, hi = Math.min(Math.abs(dx) > 1e-9 ? hw / Math.abs(dx) : Infinity, Math.abs(dy) > 1e-9 ? hh / Math.abs(dy) : Infinity);
        for (let i = 0; i < 24; i++) { const m = (lo + hi) / 2; if (nivel(m * dx, m * dy, hw, hh, r, n) < 0) lo = m; else hi = m; }
        const t = (lo + hi) / 2;
        return { x: cx + t * dx, y: cy + t * dy };
    }
    function rehacer() {
        if (width < 1 || height < 1) return;
        const cx = width / 2, cy = height / 2, pIn = (dentro + largo) * lado;
        const o = [], d = [], h = [], rc = 0.699 * lado / 2;
        for (let i = 0; i < 60; i++) {
            const a = i * 6 * Math.PI / 180, dx = Math.sin(a), dy = -Math.cos(a);
            const pOut = Math.max(0, dentro * lado - esquina * lado * (1 - Math.abs(Math.abs(dx) - Math.abs(dy))));
            const rr = Math.min(radio, width / 2, height / 2);
            o.push(rayo(cx, cy, dx, dy, Math.max(1, width / 2 - pOut), Math.max(1, height / 2 - pOut), Math.max(0, rr - pOut), redondez));
            d.push(rayo(cx, cy, dx, dy, Math.max(1, width / 2 - pIn), Math.max(1, height / 2 - pIn), Math.max(0, rr - pIn), redondez));
            const p = o[i], qx = cx + dx * rc, qy = cy + dy * rc;
            h.push({ x: qx + (p.x - qx) * 0.10, y: qy + (p.y - qy) * 0.10 });
        }
        fuera = o; adentro = d; hasta = h;
        lienzo.requestPaint();
    }
    onWidthChanged: rehacer()
    onHeightChanged: rehacer()
    Component.onCompleted: rehacer()
    onSegundoChanged: if (!horas) lienzo.requestPaint()
    onHorasChanged: lienzo.requestPaint()
    onAlfaHoraChanged: lienzo.requestPaint()
    onBaseChanged: lienzo.requestPaint()
    onColorChanged: lienzo.requestPaint()

    Canvas {
        id: lienzo
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            if (mr.fuera.length !== 60) return;
            const pos = mr.segundo / 6, cur = Math.floor(pos) % 60, prev = (cur + 59) % 60;
            const f = Math.min(1, Math.max(0, pos - Math.floor(pos))), cabeza = f * f * (3 - 2 * f);
            ctx.lineCap = "round";
            ctx.lineWidth = mr.grosor;
            ctx.strokeStyle = Qt.rgba(mr.color.r, mr.color.g, mr.color.b, 1);
            for (let i = 0; i < 60; i++) {
                if (mr.horas) {
                    const hr = i % 5 === 0;
                    ctx.globalAlpha = hr ? mr.alfaHora : mr.base;
                    ctx.lineWidth = hr ? mr.grosor * 1.3225 : mr.grosor;
                    const de = hr ? mr.hasta[i] : mr.adentro[i];
                    ctx.beginPath(); ctx.moveTo(de.x, de.y); ctx.lineTo(mr.fuera[i].x, mr.fuera[i].y); ctx.stroke();
                    continue;
                }
                ctx.lineWidth = mr.grosor;
                let s = 0;
                if (i === cur) s = cabeza;
                else {
                    const off = (prev * 6 - i * 6 + 360) % 360;
                    if (off <= 270) s = Math.pow(1 - off / 270, 0.6);
                }
                ctx.globalAlpha = mr.base + (1 - mr.base) * s;
                ctx.beginPath();
                ctx.moveTo(mr.adentro[i].x, mr.adentro[i].y);
                ctx.lineTo(mr.fuera[i].x, mr.fuera[i].y);
                ctx.stroke();
            }
            ctx.globalAlpha = 1;
        }
    }
}
