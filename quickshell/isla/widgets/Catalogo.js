// Catalogo de widgets de escritorio: tipos, nombres y tamaños, en un solo sitio.
// Medidas a 1080p (la capa escala con la pantalla). Rejilla de 20 px y 20 px entre widgets.
.pragma library

var rejilla = 20;
var separacion = 20;

// P 208x208 · M 436x208 · G 436x436 · T (tira) 436x100
var medidas = {
    P: { ancho: 208, alto: 208 },
    M: { ancho: 436, alto: 208 },
    G: { ancho: 436, alto: 436 },
    T: { ancho: 436, alto: 100 }
};

// tamanos en el orden en que se muestran; interactivo = recibe clics fuera del modo edicion.
var tipos = [
    { tipo: "reloj", nombre: "Reloj", tamanos: ["P", "M", "G"], claves: "hora fecha" },
    { tipo: "clima", nombre: "Clima", tamanos: ["P", "M", "G"], claves: "tiempo temperatura" },
    { tipo: "calendario", nombre: "Calendario", tamanos: ["P", "M", "G"], claves: "mes dia agenda" },
    { tipo: "musica", nombre: "Música", tamanos: ["T", "M", "G"], claves: "reproductor cancion", interactivo: true },
    { tipo: "rendimiento", nombre: "Rendimiento", tamanos: ["M"], claves: "cpu ram gpu equipo" },
    { tipo: "notas", nombre: "Notas", tamanos: ["M"], claves: "lista tareas texto", interactivo: true },
    { tipo: "almacenamiento", nombre: "Almacenamiento", tamanos: ["P"], claves: "disco espacio" }
];

function de(tipo) {
    for (var i = 0; i < tipos.length; i++) if (tipos[i].tipo === tipo) return tipos[i];
    return null;
}
function medida(tamano) { return medidas[tamano] || medidas.P; }
// Tamaño por defecto al añadir: el del medio si hay varios.
function tamanoInicial(tipo) {
    var t = de(tipo).tamanos;
    return t.length > 1 ? t[1] : t[0];
}
// ¿Se solapan dos rectangulos, contando los 20 px de separacion?
function chocan(a, b) {
    return a.x < b.x + b.w + separacion && b.x < a.x + a.w + separacion
        && a.y < b.y + b.h + separacion && b.y < a.y + a.h + separacion;
}
function rect(w) { var m = medida(w.tamano); return { x: w.x, y: w.y, w: m.ancho, h: m.alto }; }
// ¿Cabe el widget w (con su x, y, tamano) en una pantalla de ancho x alto, sin tocar a los demas?
function cabe(w, lista, ancho, alto) {
    var r = rect(w);
    if (r.x < separacion || r.y < separacion || r.x + r.w > ancho - separacion || r.y + r.h > alto - separacion) return false;
    for (var i = 0; i < lista.length; i++) {
        var o = lista[i];
        if (o.id === w.id || o.monitor !== w.monitor) continue;
        if (chocan(r, rect(o))) return false;
    }
    return true;
}
function ajustar(v) { return Math.round(v / rejilla) * rejilla; }
// Primer hueco libre, de arriba a abajo y de izquierda a derecha (null si no cabe).
// Empieza bajo la barra de arriba (y 80) para no quedar detras de la isla.
function primerHueco(w, lista, ancho, alto) {
    for (var y = 80; y < alto; y += rejilla)
        for (var x = 40; x < ancho; x += rejilla) {
            var p = { id: w.id, tipo: w.tipo, tamano: w.tamano, monitor: w.monitor, x: x, y: y };
            if (cabe(p, lista, ancho, alto)) return p;
        }
    return null;
}
