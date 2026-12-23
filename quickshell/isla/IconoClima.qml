import QtQuick
import QtQuick.Shapes

// Muestra de los estilos de iconos (Ajustes > Color y estilo > Iconos): una nube con sol, dibujada en
// cada estilo como el selector de iOS. Lleva la forma elegida para los iconos.
Item {
    id: cl
    property string estilo: "normal"     // normal | oscuro | transparente | tintado
    property string forma: "squircle"    // squircle | circulo | redondeado
    width: 50; height: 50

    property color acento: Estilo.colorTinte     // color del tinte
    property string tono: Estilo.valor("iconoTono")          // tintado: oscuro (grafito, dibujo del color) | claro (fondo del color, dibujo blanco)
    readonly property bool palido: 0.2126 * acento.r + 0.7152 * acento.g + 0.0722 * acento.b > 0.7     // color casi blanco
    // Colores de cada estilo: fondo (arriba, abajo), sol (arriba, abajo), nube (arriba, abajo)
    readonly property var c: ({
        normal: ["#4b9fff", "#1460e4", "#ffd84a", "#ffa800", "#ffffff", "#d3e4ff"],
        oscuro: ["#2c2c2e", "#0f0f11", "#ffd84a", "#ffa800", "#c4c7ce", "#70737b"],
        transparente: [Qt.rgba(1, 1, 1, 0.30), Qt.rgba(1, 1, 1, 0.14), Qt.rgba(1, 1, 1, 0.70), Qt.rgba(1, 1, 1, 0.45), Qt.rgba(1, 1, 1, 0.95), Qt.rgba(1, 1, 1, 0.70)],
        tintado: tono === "claro"
            ? [palido ? "#8f8f96" : Qt.lighter(acento, 1.15), palido ? "#545459" : Qt.darker(acento, 1.6), Qt.rgba(1, 1, 1, 0.70), Qt.rgba(1, 1, 1, 0.50), "#ffffff", Qt.rgba(1, 1, 1, 0.82)]
            : ["#2c2c2e", "#0f0f11", Qt.alpha(acento, 0.75), Qt.alpha(Qt.darker(acento, 1.3), 0.75), Qt.lighter(acento, 1.15), Qt.darker(acento, 1.25)]
    })[estilo] ?? ["#4b9fff", "#1460e4", "#ffd84a", "#ffa800", "#ffffff", "#d3e4ff"]

    // Contorno de la forma, el mismo que menisco-enmarcar (squircle n=5, circulo, redondeado r=0.32)
    function contorno(s) {
        const a = s * 0.46, m = s / 2;
        if (forma === "redondeado") {
            const r = 0.32 * a, l = m - a, d = m + a;
            return `M${l + r} ${l} H${d - r} A${r} ${r} 0 0 1 ${d} ${l + r} V${d - r} A${r} ${r} 0 0 1 ${d - r} ${d} H${l + r} A${r} ${r} 0 0 1 ${l} ${d - r} V${l + r} A${r} ${r} 0 0 1 ${l + r} ${l} Z`;
        }
        const e = forma === "circulo" ? 2 : 5;
        let p = "";
        for (let i = 0; i < 96; i++) {
            const t = i / 96 * 2 * Math.PI, co = Math.cos(t), si = Math.sin(t);
            const x = m + a * Math.sign(co) * Math.pow(Math.abs(co), 2 / e), y = m + a * Math.sign(si) * Math.pow(Math.abs(si), 2 / e);
            p += (i ? "L" : "M") + x.toFixed(2) + " " + y.toFixed(2);
        }
        return p + "Z";
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 1
            strokeColor: cl.estilo === "normal" ? "transparent" : Qt.rgba(1, 1, 1, cl.estilo === "transparente" ? 0.35 : 0.12)
            fillGradient: LinearGradient { x1: 0; y1: 0; x2: 0; y2: cl.height
                GradientStop { position: 0; color: cl.c[0] }
                GradientStop { position: 1; color: cl.c[1] } }
            PathSvg { path: cl.contorno(cl.width) }
        }
    }

    // Sol, arriba a la derecha, detras de la nube
    Rectangle {
        x: cl.width * 0.50; y: cl.height * 0.20; width: cl.width * 0.32; height: width; radius: width / 2
        gradient: Gradient { GradientStop { position: 0; color: cl.c[2] } GradientStop { position: 1; color: cl.c[3] } }
    }

    // Nube: tres circulos unidos y una base plana, como un solo trazo (asi sale suave, sin dientes)
    function nube(s) {
        const A = [0.36, 0.61, 0.14], B = [0.51, 0.50, 0.17], C = [0.64, 0.63, 0.12];
        // punto de corte de arriba entre dos circulos
        const corte = (P, Q) => {
            const dx = Q[0] - P[0], dy = Q[1] - P[1], d = Math.hypot(dx, dy);
            const l = (P[2] * P[2] - Q[2] * Q[2] + d * d) / (2 * d), h = Math.sqrt(P[2] * P[2] - l * l);
            const mx = P[0] + dx * l / d, my = P[1] + dy * l / d;
            const p1 = [mx + h * dy / d, my - h * dx / d], p2 = [mx - h * dy / d, my + h * dx / d];
            return p1[1] < p2[1] ? p1 : p2;
        };
        const ab = corte(A, B), bc = corte(B, C), f = v => (v * s).toFixed(2);
        const arco = (P, q) => `A${f(P[2])} ${f(P[2])} 0 1 1 ${f(q[0])} ${f(q[1])}`;
        return `M${f(A[0])} ${f(A[1] + A[2])} ${arco(A, ab)} ${arco(B, bc)} ${arco(C, [C[0], C[1] + C[2]])} Z`;
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient { x1: 0; y1: cl.height * 0.34; x2: 0; y2: cl.height * 0.76
                GradientStop { position: 0; color: cl.c[4] }
                GradientStop { position: 1; color: cl.c[5] } }
            PathSvg { path: cl.nube(cl.width) }
        }
    }
}
