// Formas de Material 3 Expressive, portadas de androidx (compose/material3/MaterialShapes.kt).
// Cada forma es la misma lista de vertices con su redondeo (PointNRound) que usa Android, repetida
// alrededor del centro (doRepeat, con o sin espejo) y normalizada a la caja [0,1].
// puntos(nombre, n): contorno muestreado en n puntos (para dibujar y para transformar una forma en
// otra mezclando punto a punto). trazo(puntos, x, y, w, h): el contorno en SVG.
.pragma library

var R = function (r, s) { return { r: r || 0, s: s || 0 }; };
// [puntos [[x, y, r, s]], repeticiones, espejo]  (r = radio de redondeo, s = suavizado)
var FORMAS = {
    circulo: "circulo",
    galleta4: [[[1.237, 1.236, 0.258], [0.5, 0.918, 0.233]], 4, false],
    galleta6: [[[0.723, 0.884, 0.394], [0.5, 1.099, 0.398]], 6, false],
    galleta9: "estrella:9:0.8:0.5:-90",
    galleta12: "estrella:12:0.8:0.5:-90",
    sol: "estrella:8:0.8:0.15:0",
    solIntenso: [[[0.5, 1.08, 0.085], [0.358, 0.843, 0.085]], 8, false],
    flor: [[[0.37, 0.187, 0], [0.416, 0.049, 0.381], [0.479, 0.001, 0.095]], 8, true],
    trebol4: [[[0.5, 0.074, 0], [0.725, -0.099, 0.476]], 4, true],
    trebol8: [[[0.5, 0.036, 0], [0.758, -0.101, 0.209]], 8, false],
    estallido: [[[0.5, -0.006, 0.006], [0.592, 0.158, 0.006]], 12, false],
    estallidoSuave: [[[0.193, 0.277, 0.053], [0.176, 0.055, 0.053]], 10, false],
    gema: [[[0.499, 1.023, 0.241, 0.778], [-0.005, 0.792, 0.208], [0.073, 0.258, 0.228], [0.433, 0, 0.491]], 1, true],
    corazon: [[[0.5, 0.268, 0.016], [0.792, -0.066, 0.958], [1.064, 0.276, 1], [0.501, 0.946, 0.129]], 1, true],
    pentagono: [[[0.5, -0.009, 0.172], [1.03, 0.365, 0.164], [0.828, 0.97, 0.169]], 1, true],
    pildora: [[[0.961, 0.039, 0.426], [1.001, 0.428, 0], [1, 0.609, 1]], 2, true],
    nube: [[[0.5, 0.053, 0], [0.545, -0.04, 0.405], [0.67, -0.035, 0.426], [0.717, 0.066, 0.574], [0.722, 0.128, 0],
            [0.777, 0.002, 0.36], [0.914, 0.149, 0.66], [0.926, 0.289, 0.66], [0.881, 0.346, 0], [0.94, 0.344, 0.126],
            [1.003, 0.437, 0.255]], 2, true, 0.742],
    fantasma: [[[0.5, 0, 1], [1, 0, 1], [1, 1.14, 0.254, 0.106], [0.575, 0.906, 0.253]], 1, true]
};

// doRepeat de androidx
function repetir(p, reps, espejo) {
    var c = [0.5, 0.5], out = [], i, k;
    if (espejo) {
        var ang = p.map(function (q) { return Math.atan2(q[1] - c[1], q[0] - c[0]) * 180 / Math.PI; });
        var dis = p.map(function (q) { return Math.hypot(q[0] - c[0], q[1] - c[1]); });
        var total = reps * 2, sec = 360 / total;
        for (k = 0; k < total; k++)
            for (var idx = 0; idx < p.length; idx++) {
                i = k % 2 === 0 ? idx : p.length - 1 - idx;
                if (i > 0 || k % 2 === 0) {
                    var a = (sec * k + (k % 2 === 0 ? ang[i] : sec - ang[i] + 2 * ang[0])) * Math.PI / 180;
                    out.push([Math.cos(a) * dis[i] + c[0], Math.sin(a) * dis[i] + c[1], p[i][2] || 0]);
                }
            }
    } else {
        for (k = 0; k < p.length * reps; k++) {
            var q = p[k % p.length], t = Math.floor(k / p.length) * 2 * Math.PI / reps;
            var dx = q[0] - c[0], dy = q[1] - c[1];
            out.push([dx * Math.cos(t) - dy * Math.sin(t) + c[0], dx * Math.sin(t) + dy * Math.cos(t) + c[1], q[2] || 0]);
        }
    }
    return out;
}
function estrella(n, ri, rr, giro) {
    var out = [], g = giro * Math.PI / 180;
    for (var i = 0; i < 2 * n; i++) {
        var a = i * Math.PI / n + g, r = i % 2 ? ri : 1;
        out.push([0.5 + 0.5 * Math.cos(a) * r, 0.5 + 0.5 * Math.sin(a) * r, rr * 0.5]);
    }
    return out;
}
// Vertices con redondeo -> contorno muestreado: arcos tangentes en cada esquina (radio recortado a
// lo que cabe en cada lado, como RoundedPolygon) y tramos rectos entre ellos.
function contorno(V) {
    var L = V.length, info = [], i, segs = [];
    for (i = 0; i < L; i++) {
        var P = V[i], A = V[(i - 1 + L) % L], B = V[(i + 1) % L];
        var u = [A[0] - P[0], A[1] - P[1]], w = [B[0] - P[0], B[1] - P[1]];
        var lu = Math.hypot(u[0], u[1]), lw = Math.hypot(w[0], w[1]);
        var ang = Math.acos(Math.max(-1, Math.min(1, (u[0] * w[0] + u[1] * w[1]) / (lu * lw))));
        info.push({ P: P, u: [u[0] / lu, u[1] / lu], w: [w[0] / lw, w[1] / lw], ang: ang, largo: lw, corte: P[2] > 0 ? P[2] / Math.tan(ang / 2) : 0 });
    }
    for (i = 0; i < L; i++) {
        var j = (i + 1) % L, s = info[i].corte + info[j].corte;
        if (s > info[i].largo && s > 0) { var k = info[i].largo / s; info[i].corte = Math.min(info[i].corte, info[i].corte * k); info[j].corte = Math.min(info[j].corte, info[j].corte * k); }
    }
    var pts = [];
    for (i = 0; i < L; i++) {
        var f = info[i], c = f.corte;
        if (c <= 1e-6) { pts.push([f.P[0], f.P[1]]); continue; }
        var p1 = [f.P[0] + f.u[0] * c, f.P[1] + f.u[1] * c], p2 = [f.P[0] + f.w[0] * c, f.P[1] + f.w[1] * c];
        var ra = c * Math.tan(f.ang / 2);
        var bis = [f.u[0] + f.w[0], f.u[1] + f.w[1]], lb = Math.hypot(bis[0], bis[1]);
        var dc = ra / Math.sin(f.ang / 2), C = [f.P[0] + bis[0] / lb * dc, f.P[1] + bis[1] / lb * dc];
        var a1 = Math.atan2(p1[1] - C[1], p1[0] - C[0]), a2 = Math.atan2(p2[1] - C[1], p2[0] - C[0]);
        var d = a2 - a1; while (d > Math.PI) d -= 2 * Math.PI; while (d < -Math.PI) d += 2 * Math.PI;
        var pasos = Math.max(2, Math.ceil(Math.abs(d) / 0.12));
        for (var m = 0; m <= pasos; m++) { var a = a1 + d * m / pasos; pts.push([C[0] + ra * Math.cos(a), C[1] + ra * Math.sin(a)]); }
    }
    return pts;
}
// Remuestrea un contorno cerrado a n puntos por longitud, empezando por el punto mas alto
// (asi dos formas se pueden mezclar punto a punto sin retorcerse).
function remuestrear(pts, n) {
    var i, area = 0;
    for (i = 0; i < pts.length; i++) { var q1 = pts[i], q2 = pts[(i + 1) % pts.length]; area += q1[0] * q2[1] - q2[0] * q1[1]; }
    if (area < 0) pts = pts.slice().reverse();            // todas en el sentido del reloj (en pantalla)
    var ini = 0, mejor = 1e9;
    for (i = 0; i < pts.length; i++) {                     // empieza por el punto mas cercano a "arriba"
        var d0 = Math.abs(Math.atan2(pts[i][1] - 0.5, pts[i][0] - 0.5) + Math.PI / 2);
        if (d0 < mejor) { mejor = d0; ini = i; }
    }
    var p = pts.slice(ini).concat(pts.slice(0, ini)); p.push(p[0]);
    var acum = [0];
    for (i = 1; i < p.length; i++) acum.push(acum[i - 1] + Math.hypot(p[i][0] - p[i - 1][0], p[i][1] - p[i - 1][1]));
    var total = acum[acum.length - 1], out = [], j = 1;
    for (i = 0; i < n; i++) {
        var t = total * i / n;
        while (j < acum.length - 1 && acum[j] < t) j++;
        var f = (t - acum[j - 1]) / Math.max(1e-9, acum[j] - acum[j - 1]);
        out.push([p[j - 1][0] + (p[j][0] - p[j - 1][0]) * f, p[j - 1][1] + (p[j][1] - p[j - 1][1]) * f]);
    }
    return out;
}
var cache = {};
function puntos(nombre, n) {
    n = n || 160;
    var clave = nombre + ":" + n;
    if (cache[clave]) return cache[clave];
    var def = FORMAS[nombre] || FORMAS.circulo, V;
    if (def === "circulo") {
        V = []; for (var i = 0; i < n; i++) { var a = -Math.PI / 2 + i * 2 * Math.PI / n; V.push([0.5 + 0.5 * Math.cos(a), 0.5 + 0.5 * Math.sin(a)]); }
        return (cache[clave] = V);
    }
    var vert;
    if (typeof def === "string") { var e = def.split(":"); vert = estrella(+e[1], +e[2], +e[3], +e[4]); }
    else vert = repetir(def[0], def[1], def[2]);
    var pts = contorno(vert);
    if (Array.isArray(def) && def[3]) pts = pts.map(function (q) { return [q[0], 0.5 + (q[1] - 0.5) * def[3]]; });
    // normalizar a [0,1] conservando la proporcion
    var x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
    pts.forEach(function (q) { x0 = Math.min(x0, q[0]); y0 = Math.min(y0, q[1]); x1 = Math.max(x1, q[0]); y1 = Math.max(y1, q[1]); });
    var esc = 1 / Math.max(x1 - x0, y1 - y0), ox = (1 - (x1 - x0) * esc) / 2, oy = (1 - (y1 - y0) * esc) / 2;
    pts = pts.map(function (q) { return [(q[0] - x0) * esc + ox, (q[1] - y0) * esc + oy]; });
    return (cache[clave] = remuestrear(pts, n));
}
// Mezcla de dos formas (0 = a, 1 = b), con giro opcional en grados.
function mezcla(a, b, t, n, giro) {
    var A = puntos(a, n), B = puntos(b, n), g = (giro || 0) * Math.PI / 180, out = [];
    for (var i = 0; i < A.length; i++) {
        var x = A[i][0] + (B[i][0] - A[i][0]) * t - 0.5, y = A[i][1] + (B[i][1] - A[i][1]) * t - 0.5;
        out.push([x * Math.cos(g) - y * Math.sin(g) + 0.5, x * Math.sin(g) + y * Math.cos(g) + 0.5]);
    }
    return out;
}
function trazo(pts, x, y, w, h) {
    if (!pts.length || w <= 0 || h <= 0) return "";
    var d = "M " + (x + pts[0][0] * w).toFixed(2) + " " + (y + pts[0][1] * h).toFixed(2);
    for (var i = 1; i < pts.length; i++) d += " L " + (x + pts[i][0] * w).toFixed(2) + " " + (y + pts[i][1] * h).toFixed(2);
    return d + " Z";
}

// Parte de la forma por debajo de la altura "nivel" (0..1): el "agua" de un vaso con esa forma.
// Recorte de Sutherland-Hodgman contra el semiplano y >= nivel.
function recortarAbajo(pts, nivel) {
    var out = [], n = pts.length;
    for (var i = 0; i < n; i++) {
        var a = pts[i], b = pts[(i + 1) % n], ain = a[1] >= nivel, bin = b[1] >= nivel;
        if (ain) out.push(a);
        if (ain !== bin) { var t = (nivel - a[1]) / (b[1] - a[1]); out.push([a[0] + (b[0] - a[0]) * t, nivel]); }
    }
    return out;
}
// Anillo ondulado (progreso circular M3 Expressive): de 0 a "grados" desde arriba, radio r con una
// onda de amplitud amp y "ondas" crestas por vuelta.
function arcoOndulado(cx, cy, r, grados, amp, ondas, fase) {
    if (grados < 1) return "";
    var d = "", pasos = Math.max(8, Math.ceil(grados / 2));
    for (var i = 0; i <= pasos; i++) {
        var a = grados * i / pasos, t = (a - 90) * Math.PI / 180, rr = r + amp * Math.sin(a * Math.PI / 180 * ondas + (fase || 0));
        d += (i ? " L " : "M ") + (cx + rr * Math.cos(t)).toFixed(2) + " " + (cy + rr * Math.sin(t)).toFixed(2);
    }
    return d;
}

// Trazo ya calculado (las mismas formas se repiten en el escritorio, la miniatura y el catalogo).
var cacheTrazo = {}, nTrazo = 0;
function trazoCache(a, b, t, n, giro, m, w, h) {
    var k = a + "|" + b + "|" + t + "|" + n + "|" + giro + "|" + m + "|" + w.toFixed(1) + "|" + h.toFixed(1);
    var v = cacheTrazo[k];
    if (v) return v;
    if (++nTrazo > 3000) { cacheTrazo = {}; nTrazo = 0; }      // tope de memoria
    return (cacheTrazo[k] = trazo(a === b && !giro ? puntos(a, n) : mezcla(a, b, t, n, giro), m, m, w, h));
}
