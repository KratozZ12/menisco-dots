// Formas del estilo Material You (trazos SVG para PathSvg).
.pragma library

// MaterialShapes.Cookie9Sided de androidx (compose/material3/MaterialShapes.kt):
//   RoundedPolygon.star(numVerticesPerRadius = 9, innerRadius = .8f, rounding = CornerRounding(.5f))
//   girada -90 grados. Aqui: estrella de 18 vertices (radio 1 y 0.8), cada esquina redondeada con un
//   arco de radio 0.5 (recortado a lo que cabe en cada lado, como hace RoundedPolygon).
// cx, cy, R: centro y radio exterior en pixeles.
function galleta(cx, cy, R) {
    var n = 9, ri = 0.8, rr = 0.5, P = [], i;
    for (i = 0; i < 2 * n; i++) {
        var a = -Math.PI / 2 + i * Math.PI / n, r = i % 2 ? ri : 1;
        P.push([Math.cos(a) * r, Math.sin(a) * r]);
    }
    var L = P.length, corte = [], info = [];
    for (i = 0; i < L; i++) {
        var V = P[i], A = P[(i - 1 + L) % L], B = P[(i + 1) % L];
        var u = [A[0] - V[0], A[1] - V[1]], w = [B[0] - V[0], B[1] - V[1]];
        var lu = Math.hypot(u[0], u[1]), lw = Math.hypot(w[0], w[1]);
        var c = (u[0] * w[0] + u[1] * w[1]) / (lu * lw), ang = Math.acos(Math.max(-1, Math.min(1, c)));
        corte[i] = rr / Math.tan(ang / 2);
        info[i] = { V: V, u: [u[0] / lu, u[1] / lu], w: [w[0] / lw, w[1] / lw], ang: ang, largo: lw };
    }
    for (i = 0; i < L; i++) {
        var j = (i + 1) % L, s = corte[i] + corte[j];
        if (s > info[i].largo) { var k = info[i].largo / s; corte[i] = Math.min(corte[i], corte[i] * k); corte[j] = Math.min(corte[j], corte[j] * k); }
    }
    var d = "";
    function px(x) { return (cx + x * R).toFixed(2); }
    function py(y) { return (cy + y * R).toFixed(2); }
    for (i = 0; i < L; i++) {
        var f = info[i], cc = corte[i], ra = cc * Math.tan(f.ang / 2);
        var p1 = [f.V[0] + f.u[0] * cc, f.V[1] + f.u[1] * cc], p2 = [f.V[0] + f.w[0] * cc, f.V[1] + f.w[1] * cc];
        var giro = f.u[0] * f.w[1] - f.u[1] * f.w[0];
        d += (i ? "L " : "M ") + px(p1[0]) + " " + py(p1[1]) + " A " + (ra * R).toFixed(2) + " " + (ra * R).toFixed(2)
           + " 0 0 " + (giro < 0 ? 1 : 0) + " " + px(p2[0]) + " " + py(p2[1]) + " ";
    }
    return d + "Z";
}

// Onda del progreso M3 Expressive (lineal): de x0 a x1 a la altura y, amplitud amp, longitud lon,
// desplazada por fase (0..1). Con amp 0 es una linea recta.
function onda(x0, x1, y, amp, lon, fase) {
    if (x1 <= x0) return "";
    var d = "M " + x0.toFixed(2) + " " + (y + amp * Math.sin((fase) * 2 * Math.PI)).toFixed(2), paso = 2;
    for (var x = x0 + paso; x <= x1 + 0.01; x += paso) {
        var t = (x - x0) / lon + fase;
        d += " L " + Math.min(x, x1).toFixed(2) + " " + (y + amp * Math.sin(t * 2 * Math.PI)).toFixed(2);
    }
    return d;
}

// Arco circular (para el progreso circular con hueco): de a0 a a1 en grados (0 = arriba, sentido del reloj).
function arco(cx, cy, r, a0, a1) {
    if (a1 - a0 < 0.5) return "";
    function p(a) { var t = (a - 90) * Math.PI / 180; return (cx + r * Math.cos(t)).toFixed(2) + " " + (cy + r * Math.sin(t)).toFixed(2); }
    return "M " + p(a0) + " A " + r + " " + r + " 0 " + (a1 - a0 > 180 ? 1 : 0) + " 1 " + p(a1);
}
