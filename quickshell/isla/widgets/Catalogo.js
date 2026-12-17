// Catalogo de widgets de escritorio: tipos, nombres y tamaños, en un solo sitio.
// Medidas a 1080p (la capa escala con la pantalla). Rejilla fija de huecos de 208 px, 20 px entre widgets.
.pragma library

var separacion = 20;

// P 208x208 · M 436x208 · G 436x436 · T (tira) 436x100 · A (alto) 208x340
var medidas = {
    P: { ancho: 208, alto: 208 },
    A: { ancho: 208, alto: 340 },      // ocupa 2 huecos de alto, arriba (a 436 sobraba un trozo vacio)
    M: { ancho: 436, alto: 208 },
    G: { ancho: 436, alto: 436 },
    T: { ancho: 436, alto: 100 }
};

// tamanos en el orden en que se muestran; interactivo = recibe clics fuera del modo edicion.
// tamanosIos: los del estilo iOS cuando tiene mas (Musica cuadrada y alta, como la referencia).
var tipos = [
    { tipo: "reloj", nombre: "Reloj", tamanos: ["P", "M", "G"], claves: "hora fecha" },
    { tipo: "clima", nombre: "Clima", tamanos: ["P", "M", "G"], claves: "tiempo temperatura" },
    { tipo: "calendario", nombre: "Calendario", tamanos: ["P", "M", "G"], claves: "mes dia agenda" },
    { tipo: "musica", nombre: "Música", tamanos: ["T", "M", "G"], tamanosIos: ["T", "P", "M", "A", "G"], claves: "reproductor cancion", interactivo: true },
    { tipo: "rendimiento", nombre: "Rendimiento", tamanos: ["M"], claves: "cpu ram gpu equipo" },
    { tipo: "notas", nombre: "Notas", tamanos: ["M"], claves: "lista tareas texto", interactivo: true },
    { tipo: "almacenamiento", nombre: "Almacenamiento", tamanos: ["P"], claves: "disco espacio" },
    // Solo existen en iOS (la referencia no los trae en otro estilo): se dibujan asi con cualquier estilo.
    { tipo: "temporizador", nombre: "Temporizador", tamanos: ["P", "M", "G"], claves: "cuenta atras minutos alarma", interactivo: true, soloIos: true },
    { tipo: "fotos", nombre: "Fotos", tamanos: ["P", "M", "G"], claves: "imagenes galeria", interactivo: true, soloIos: true },
    // Los nuevos (widgets/extra/): un archivo para los tres estilos.
    { tipo: "sol", archivo: "Sol", nombre: "Amanecer y atardecer", tamanos: ["P", "M"], claves: "clima sol puesta salida" },
    { tipo: "luna", archivo: "Luna", nombre: "Fase lunar", tamanos: ["P", "M"], claves: "clima luna llena" },
    { tipo: "uv", archivo: "Uv", nombre: "Índice UV", tamanos: ["P", "M"], claves: "clima sol radiacion" },
    { tipo: "viento", archivo: "Viento", nombre: "Viento", tamanos: ["P", "M"], claves: "clima brujula rafagas" },
    { tipo: "lluvia", archivo: "Lluvia", nombre: "Lluvia", tamanos: ["P", "M"], claves: "clima precipitacion probabilidad" },
    { tipo: "sensacion", archivo: "Sensacion", nombre: "Sensación térmica", tamanos: ["P", "M"], claves: "clima temperatura humedad" },
    { tipo: "visualizador", archivo: "Visualizador", nombre: "Visualizador", tamanos: ["P", "M"], claves: "musica audio barras" },
    { tipo: "uso", archivo: "Uso", nombre: "Tiempo de uso", tamanos: ["M", "G"], claves: "apps horas pantalla" },
    { tipo: "unidades", archivo: "Unidades", nombre: "Unidades conectadas", tamanos: ["P", "M"], claves: "usb disco externo expulsar", interactivo: true },
    { tipo: "enfoque", archivo: "Enfoque", nombre: "Enfoque", tamanos: ["P", "M"], claves: "pomodoro concentracion no molestar", interactivo: true },
    { tipo: "cuenta", archivo: "Cuenta", nombre: "Cuenta regresiva", tamanos: ["P", "M"], claves: "dias fecha navidad" },
    { tipo: "paleta", archivo: "Paleta", nombre: "Paleta del fondo", tamanos: ["P", "M"], claves: "colores wallpaper hex", interactivo: true },
    { tipo: "gota", archivo: "Gota", nombre: "Gota", tamanos: ["P", "M"], claves: "asistente preguntar ia", interactivo: true }
];

// Estilo de un widget: el suyo (clave "estilo" de su entrada) o, si no tiene, el de todos (global).
function estiloDe(w, global) {
    var e = w && w.estilo;
    if (e === "ios" || e === "material" || e === "menisco") return e;
    return global === "ios" || global === "material" ? global : "menisco";
}
function de(tipo) {
    for (var i = 0; i < tipos.length; i++) if (tipos[i].tipo === tipo) return tipos[i];
    return null;
}
function medida(tamano) { return medidas[tamano] || medidas.P; }
// Tamaño por defecto al añadir: M si lo tiene, si no el primero.
function tamanoInicial(tipo) {
    var t = de(tipo).tamanos;
    return t.indexOf("M") >= 0 ? "M" : t[0];
}
// Los tamaños que se ofrecen con el estilo dado.
function tamanosDe(tipo, estilo) {
    var c = de(tipo);
    return c ? (estilo === "ios" && c.tamanosIos) || c.tamanos : [];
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
// ---- Rejilla fija (como los canales de la Wii) ----
// Huecos de 208 px con 20 entre ellos, centrados en la pantalla, bajo la barra de arriba y sobre
// el dock. P ocupa 1x1, M 2x1, G 2x2, A 1x2 y T (tira) 2x1, arriba de su hueco.
var paso = 208 + separacion;
var margen = { arriba: 70, abajo: 96, lados: 40 };
function malla(ancho, alto) {
    var cols = Math.max(1, Math.floor((ancho - 2 * margen.lados + separacion) / paso));
    var filas = Math.max(1, Math.floor((alto - margen.arriba - margen.abajo + separacion) / paso));
    return {
        cols: cols, filas: filas,
        x0: Math.round((ancho - (cols * paso - separacion)) / 2),
        y0: Math.round(margen.arriba + (alto - margen.arriba - margen.abajo - (filas * paso - separacion)) / 2)
    };
}
function huecos(tamano) {
    var m = medida(tamano);
    return { c: Math.max(1, Math.round((m.ancho + separacion) / paso)), f: Math.max(1, Math.round((m.alto + separacion) / paso)) };
}
// El widget w en el hueco mas cercano a su x, y (copia con x, y de ese hueco).
function encajar(w, ancho, alto) {
    var g = malla(ancho, alto), h = huecos(w.tamano);
    var c = Math.max(0, Math.min(g.cols - h.c, Math.round((w.x - g.x0) / paso)));
    var f = Math.max(0, Math.min(g.filas - h.f, Math.round((w.y - g.y0) / paso)));
    var y = g.y0 + f * paso, m = medida(w.tamano);
    // Los de una sola fila y mas bajos que el hueco (la tira): arriba del hueco o pegados a su pie,
    // la que quede mas cerca. Asi se pueden poner bien abajo, contra el dock.
    if (h.f === 1 && m.alto < medidas.P.alto) {
        var pie = y + medidas.P.alto - m.alto;
        if (Math.abs(w.y - pie) < Math.abs(w.y - y)) y = pie;
    }
    return Object.assign({}, w, { x: g.x0 + c * paso, y: y });
}
function enRejilla(w, ancho, alto) { var e = encajar(w, ancho, alto); return e.x === w.x && e.y === w.y; }
// Primer hueco libre, de arriba a abajo y de izquierda a derecha (null si no cabe).
function primerHueco(w, lista, ancho, alto) {
    var g = malla(ancho, alto), h = huecos(w.tamano);
    for (var f = 0; f + h.f <= g.filas; f++)
        for (var c = 0; c + h.c <= g.cols; c++) {
            var p = Object.assign({}, w, { x: g.x0 + c * paso, y: g.y0 + f * paso });
            if (cabe(p, lista, ancho, alto)) return p;
        }
    return null;
}
// Pasa a la rejilla los widgets de un monitor que estaban sueltos (de antes de la rejilla): al hueco
// mas cercano o, si esta ocupado, al primero libre. Los que no caben se quedan como estaban.
function recolocar(lista, monitor, ancho, alto) {
    var hechos = lista.filter(function (w) { return w.monitor !== monitor || enRejilla(w, ancho, alto); });
    var sueltos = lista.filter(function (w) { return w.monitor === monitor && !enRejilla(w, ancho, alto); });
    for (var i = 0; i < sueltos.length; i++) {
        var e = encajar(sueltos[i], ancho, alto);
        if (!cabe(e, hechos, ancho, alto)) e = primerHueco(sueltos[i], hechos, ancho, alto) || sueltos[i];
        hechos.push(e);
    }
    return hechos;
}

// ---- Recorte junto al reproductor alto ----
// El tamaño A mide 340 de alto pero ocupa 2 filas (436): debajo sobra un trozo. Los widgets de una
// sola fila que estan a su lado (pegados a el, o pegados a otro que lo esta) en esas dos filas se
// recortan para acabar a la vez que el: dos uno encima del otro miden la mitad cada uno (160); uno
// solo en la fila de abajo, 160 pegado abajo; uno solo arriba se queda como esta.
// Devuelve { id: { y, alto } } solo de los que cambian (en px de 1080p).
function recortes(lista) {
    var banda = medida("A").alto, mitad = (banda - separacion) / 2, r = {};
    function fila1(w) { var m = medida(w.tamano); return huecos(w.tamano).f === 1 && m.alto >= 200; }
    function pegados(a, b) {
        var ra = rect(a), rb = rect(b);
        return ra.x + ra.w + separacion === rb.x || rb.x + rb.w + separacion === ra.x;
    }
    lista.forEach(function (a) {
        if (a.tamano !== "A") return;
        var cand = lista.filter(function (w) {
            return w.monitor === a.monitor && fila1(w) && (w.y === a.y || w.y === a.y + paso);
        });
        var unidos = [a], cambio = true;
        while (cambio) {
            cambio = false;
            cand.forEach(function (w) {
                if (unidos.indexOf(w) < 0 && unidos.some(function (u) { return pegados(u, w); })) { unidos.push(w); cambio = true; }
            });
        }
        unidos.forEach(function (w) {
            if (w === a) return;
            var arriba = w.y === a.y;
            var pareja = cand.some(function (o) { return o !== w && o.x === w.x && o.y !== w.y && unidos.indexOf(o) >= 0; });
            if (arriba && !pareja) return;
            r[w.id] = { y: arriba ? a.y : a.y + banda - mitad, alto: mitad };
        });
    });
    return r;
}
