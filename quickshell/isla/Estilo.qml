pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Ajustes de Menisco compartidos por todas las piezas: se leen y guardan en menisco.json.
// Lo que vive en niri o Lniri (esquinas, espacio, borde, monitores, vidrio, atajos) lo
// escribe menisco-niri.py; aqui solo se recuerda el valor elegido.
Singleton {
    id: estilo

    readonly property string carpeta: Quickshell.env("HOME") + "/.config/quickshell/isla"
    // Archivos temporales: /run/user/<uid>, privado de cada usuario. En /tmp un archivo de otra cuenta no se puede sobrescribir.
    readonly property string tmp: Quickshell.env("XDG_RUNTIME_DIR")

    property var datos: ({})
    readonly property var porDefecto: ({
        velocidad: "normal",            // lenta | normal | rapida
        rebote: "suave",                // nada | suave | mucho
        tema: "onix",                   // ver ordenTemas
        superficies: "suave",           // suave | negro | intenso
        menuEscritorio: "compacto",     // menu del clic derecho en el fondo: compacto | rejilla | lista
        seguirFondo: true, fondoAcento: "", fondoAcento2: "", modoColor: "tonal",   // tema "delfondo"
        letra: "SF Pro",                // SF Pro | Inter
        esquinas: 20, espacio: 16, borde: 40, marco: false, dockPegado: true,
        islaAsistente: true, islaVisualizador: true, reloj12: false, segundos: false,
        personalidad: "normal",         // tranquilo | normal | inquieto
        reaccionMusica: true,
        // Isla: como se abre y que avisos muestra (los avisos se ajustan en Notificaciones)
        dockMaterial: "vidrio", dockForma: "redondeada",   // vidrio | solido | ahumado | escarcha | tinte | contorno | materialyou
        // Dock: tamano de iconos (40-64), aumento bajo el cursor, cuando se esconde (nunca | siempre |
        // ventana), indicador (pildora | punto), apps abiertas sin fijar, retraso al esconderse (ms),
        // clic en app abierta (enfocar | siguiente), nombre al pasar el cursor y monitor ("" = todos).
        dockIcono: 48, dockAumento: true, dockOcultar: "nunca", dockIndicador: "pildora", dockSinFijar: true,
        dockRetraso: 300, dockClic: "siguiente", dockNombre: true, dockMonitor: "",
        // Iconos de las apps (Color y estilo): forma (squircle | circulo | redondeado | original), brillo del borde
        // (apagado | sutil | normal | marcado) y estilo (normal | oscuro | transparente | tintado).
        iconoForma: "squircle", iconoBrillo: "sutil", iconoEstilo: "normal",
        // Tintado: color ("tema" = el acento del tema, o un "#rrggbb") y tono (oscuro | claro)
        iconoTinte: "tema", iconoTono: "oscuro",
        islaForma: "clasica", islaFormaAbierta: "clasica",
        reproductorForma: "redondeada", reproductorTinte: "nada", miniDockApps: [],   // botones de arriba
        botonesDiseno: "cuadros",   // ver FondoBoton.qml
        sesgoModo: "espejo",   // inclinacion segun el lugar: espejo | invertido | desactivado
        islaImagen: "",   // imagen de fondo de la pestana Acciones ("" = ninguna)
          // clasica | biselada | octagono | ola | liquida | recta | pildora
        islaAjustar: false, islaCursor: true, islaEspera: "normal", islaPestana: "acciones",
        islaVista: "musica", islaVistaUltima: "musica", islaLetraVisible: false, islaWidgetsEstilo: "ios",   // modo grande: vista al abrir (musica | widgets | ultima), letra a la vista, estilo de los widgets
        avisoMusica: true, avisoBt: true, avisoCaptura: true, avisoTemp: true,
        avisoGrados: 80, avisoDuracion: "normal",                          // corta | normal | larga
        bloqueoMinutos: 5, apagarMinutos: 2,    // bloqueo por inactividad y pantallas apagadas despues (0 = nunca)
        avisoBateria: true, avisoSalida: false, avisoFallos: true,
        // Notificaciones: No molestar automatico y aviso de "ahora suena"
        dndPantallaCompleta: true, dndGrabando: true,
        musicaIgnorar: [], musicaNoAlFrente: true, musicaConCaratula: false, musicaReanudar: false,   // musicaIgnorar: identity de MPRIS
        hokumApps: [],                  // apps listadas en Por aplicacion (sus reglas viven en el config.kdl de Hokum)
        // Pestana Musica de la isla
        musicaLetra: true, letraNetease: true, musicaTinte: true, musicaAudio: true, ocultarVisualizador: true,
        // Asistente
        // Gotas guardadas (forma y color de reposo); la activa es la que vive en la isla.
        gotas: [{ nombre: "Gota", forma: "esfera", color: "#0b0b0c", cambia: true }], gotaActiva: 0,
        botSub: "Pregúntame",
        botLuz: true, botChispas: true, botEnPaginas: true, succion: true,
        // Lanzador: que se ve al abrir (barra | inicio), sus secciones, como salen los resultados
        // (lista | vista | panel) y las pildoras de filtro por tipo.
        lanzadorInicio: "barra", lanzadorInicioSecciones: { recientes: true, rapidos: true, copiado: true, atajos: true },
        lanzadorResultados: "lista", lanzadorFiltros: false,
        vidrio: { encendido: true, refraccion: 70, aberracion: 95, desenfoque: 20, brillo: 35, dock: true, ventanas: true, notificaciones: false },
        // Cursor (Lniri): estela al mover el puntero rapido. Son los valores de cursor.motion-blur.
        estela: { encendida: true, opacity: 50, lengthMs: 25, minSpeed: 30, hideCursor: true, hideSpeed: 30, pauseInFullscreen: true },
        barra: { lado: "derecha", altura: "centro", ancho: 372, boton: true, borde: false, clicFuera: true,
                 secciones: [{ id: "rapidos", ver: true }, { id: "niveles", ver: true }, { id: "equipo", ver: true }, { id: "calendario", ver: true },
                             { id: "energia", ver: true }, { id: "musica", ver: true }],
                 energia: { estilo: "boton" }, equipoDiseno: "barras", calendarioDiseno: "semana", nivelesDiseno: "columnas", musicaDiseno: "compacto",
                 rapidos: ["red", "bt", "dnd", "cafe"], rapidosDiseno: "tarjetas", semanaLunes: true,
                 subpaginas: "barra" }     // barra (la ocupan entera) | flotante
    })
    function valor(clave) { return datos[clave] !== undefined ? datos[clave] : porDefecto[clave]; }
    // Ajustes de la barra lateral, con los que falten tomados de porDefecto.
    // Migraciones al leer (el archivo viejo no se toca hasta que se cambie algo): "sonido" pasa a
    // "niveles" con su mismo orden y estado; "equipo" entra justo despues; la energia estilo fila
    // se conserva si ya estaba encendida y, si no existia, es un boton junto a Ajustes.
    readonly property var barra: {
        const d = datos.barra || {};
        const b = Object.assign({}, porDefecto.barra, d);
        const s = (d.secciones || porDefecto.barra.secciones).map(x => x.id === "sonido" ? { id: "niveles", ver: x.ver } : x);
        if (!s.some(x => x.id === "equipo")) {
            const i = s.findIndex(x => x.id === "niveles");
            s.splice(i < 0 ? s.length : i + 1, 0, { id: "equipo", ver: true });
        }
        for (const x of porDefecto.barra.secciones) if (!s.some(y => y.id === x.id)) s.push(x);
        b.secciones = s;
        b.energia = { estilo: d.energia && d.energia.estilo ? d.energia.estilo
                      : (d.secciones || []).some(x => x.id === "energia" && x.ver) ? "fila" : "boton" };
        return b;
    }
    readonly property var gotas: valor("gotas")
    readonly property int gotaActiva: Math.min(valor("gotaActiva"), gotas.length - 1)
    readonly property var gota: gotas[gotaActiva] || porDefecto.gotas[0]
    function guardarGota(i, g) {                      // i = -1 agrega una nueva y la activa
        const l = gotas.slice();
        if (i < 0) { l.push(g); poner("gotas", l); poner("gotaActiva", l.length - 1); }
        else { l[i] = g; poner("gotas", l); }
    }
    function borrarGota(i) {
        if (gotas.length < 2) return;
        const activa = gotaActiva;
        poner("gotas", gotas.filter((g, j) => j !== i));
        poner("gotaActiva", activa > i ? activa - 1 : Math.min(activa, gotas.length - 1));
    }
    // Isla pequena: que muestra cada hueco. Sin la clave guardada se deduce de los
    // interruptores viejos (islaAsistente / islaVisualizador).
    readonly property var huecosDefecto: ({ izquierda: "asistente", centro: "hora", derecha: "visualizador" })
    readonly property var huecos: datos.islaHuecos ? Object.assign({}, huecosDefecto, datos.islaHuecos)
        : { izquierda: valor("islaAsistente") ? "asistente" : "nada", centro: "hora", derecha: valor("islaVisualizador") ? "visualizador" : "nada" }
    // Hueco donde esta un miniwidget ("" si no esta). Hora y fecha cuentan como el mismo reloj.
    function ladoDe(id) {
        const grupo = id === "hora" || id === "fecha" ? ["hora", "fecha"] : [id];
        for (const k of ["izquierda", "centro", "derecha"]) if (grupo.includes(huecos[k])) return k;
        return "";
    }
    // Poner algo que ya estaba en otro hueco lo intercambia con lo de este.
    function ponerHueco(lado, id) {
        const h = Object.assign({}, huecos);
        const otro = id === "nada" ? "" : ladoDe(id);
        if (otro && otro !== lado) h[otro] = h[lado] === "fecha" && otro !== "centro" ? "hora" : h[lado];
        h[lado] = id;
        poner("islaHuecos", h);
    }
    // Botones de las esquinas de arriba (Esquina.qml), de izquierda a derecha como se ven.
    // Sin la clave guardada: como antes, Menisco enfrente de la barra, que sigue a barra.lado.
    // Las claves que ya no existen (el lanzador se quito) se descartan al leer.
    // Cuatro sitios, de izquierda a derecha: esquina izquierda, junto a la isla por la izquierda,
    // junto a la isla por la derecha y esquina derecha. Cada boton esta en uno solo.
    readonly property var zonasBotones: ["izquierda", "izquierdaIsla", "derechaIsla", "derecha"]
    readonly property var botones: datos.botonesArriba ? (b => {
            const r = {};
            for (const z of zonasBotones) r[z] = (b[z] || []).filter(c => botonesCatalogo.some(x => x[0] === c));
            return r;
        })(datos.botonesArriba)
        : barra.lado === "izquierda"
            ? { izquierda: (barra.boton ? ["barra"] : []).concat(["bandeja"]), izquierdaIsla: [], derechaIsla: [], derecha: ["menisco"] }
            : { izquierda: ["menisco"], izquierdaIsla: [], derechaIsla: [], derecha: ["bandeja"].concat(barra.boton ? ["barra"] : []) }
    // Diseno de los botones de arriba (FondoBoton.qml). Los unidos van pegados y algo mas anchos.
    readonly property string botonesDiseno: valor("botonesDiseno")
    readonly property bool botonesUnidos: botonesDiseno === "sesgadoUnido" || botonesDiseno === "capsula"
    readonly property int anchoBotonArriba: botonesUnidos ? 38 : 34
    readonly property var disenosBotones: [["cuadros", "Cuadros"], ["sesgado", "Sesgado"], ["sesgadoUnido", "Sesgado unido"],
        ["capsula", "Cápsula"], ["pestana", "Pestaña"], ["circulo", "Círculo"], ["solo", "Solo icono"], ["arco", "Arco"]]
    function zonaDe(c) { return zonasBotones.find(z => botones[z].includes(c)) || "" }
    // Inclinacion de los botones sesgados segun el lugar (FondoBoton.volteado).
    readonly property string sesgoModo: valor("sesgoModo")
    function sesgoVolteado(lado) {
        if (sesgoModo === "desactivado") return false;
        const der = lado === "derecha" || lado === "derechaIsla";
        return sesgoModo === "invertido" ? der : !der;
    }
    // [clave, nombre, icono]
    readonly property var botonesCatalogo: [["menisco", "Menisco (ajustes)", "deployed_code"], ["barra", "Barra lateral", "auto_awesome"],
        ["bandeja", "Bandeja de iconos", "more_horiz"], ["reproductor", "Mini reproductor", "play_circle"], ["minidock", "Mini dock", "dock_to_bottom"],
        ["micro", "Micrófono", "mic"], ["volumen", "Volumen", "volume_up"], ["color", "Color", "colorize"], ["grabar", "Grabar", "radio_button_checked"],
        ["captura", "Captura", "screenshot_region"],
        ["nomolestar", "No molestar", "do_not_disturb_on"], ["juego", "Modo juego", "sports_esports"], ["vista", "Vista general", "grid_view"],
        ["flotante", "Escritorio flotante", "web_asset"], ["bloquear", "Bloquear", "lock"], ["fondo", "Siguiente fondo", "wallpaper"]]
    // ---- Perfiles de diseño (Ajustes > Apariencia) ----
    // Guardan solo la apariencia; nunca el No molestar, el fondo ni rutas personales.
    readonly property var clavesPerfil: ["tema", "letra", "velocidad", "rebote", "marco", "esquinas", "espacio", "borde",
        "dockMaterial", "dockForma", "dockPegado", "islaForma", "islaFormaAbierta", "islaHuecos", "botonesArriba", "botonesDiseno", "sesgoModo", "reproductorForma", "reproductorTinte", "vidrio",
        "iconoForma", "iconoBrillo", "iconoEstilo", "iconoTinte", "iconoTono"]
    readonly property var perfiles: datos.perfiles || []
    readonly property var fotoActual: {
        const d = {};
        for (const k of clavesPerfil) d[k] = k === "islaHuecos" ? huecos : k === "botonesArriba" ? botones : valor(k);
        return JSON.parse(JSON.stringify(d));
    }
    // El perfil que coincide en todo con lo que se ve ahora (-1 si ninguno)
    // Claves que un perfil viejo no tiene (agregadas despues) no cuentan: si no, ninguno saldria activo.
    readonly property int perfilActivo: perfiles.findIndex(p => clavesPerfil.every(k => !(k in p.datos) || JSON.stringify(p.datos[k]) === JSON.stringify(fotoActual[k])))
    function guardarPerfil(nombre) { poner("perfiles", perfiles.concat([{ nombre: nombre, datos: fotoActual }])); }
    function actualizarPerfil(i) { const l = perfiles.slice(); l[i] = { nombre: l[i].nombre, datos: fotoActual }; poner("perfiles", l); }
    function renombrarPerfil(i, n) { const l = perfiles.slice(); l[i] = { nombre: n, datos: l[i].datos }; poner("perfiles", l); }
    function borrarPerfil(i) { poner("perfiles", perfiles.filter((p, j) => j !== i)); }
    function aplicarPerfil(i) {
        const p = perfiles[i];
        if (!p) return;
        const d = Object.assign({}, datos, p.datos);   // una sola escritura del archivo
        datos = d;
        archivo.setText(JSON.stringify(d, null, 2));
        // Lo que vive en niri / Lniri
        niri(["esquinas", valor("esquinas")]);
        niri(["espacio", valor("espacio")]);
        niri(["borde", valor("borde")]);
        niri(["vidrio", JSON.stringify(valor("vidrio"))]);
    }
    function ponerBotones(b) { const r = {}; for (const z of zonasBotones) r[z] = (b[z] || []).slice(); poner("botonesArriba", r); }
    function ponerBarra(clave, v) { const b = Object.assign({}, barra); b[clave] = v; poner("barra", b); }

    function poner(clave, v) {
        const d = Object.assign({}, datos);
        d[clave] = v;
        datos = d;
        archivo.setText(JSON.stringify(d, null, 2));
    }

    FileView {
        id: archivo
        path: estilo.carpeta + "/menisco.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            let d;
            try { d = JSON.parse(text()); } catch (e) { return; }
            // Temas quitados (20/11 y 19/12/2026): pasan a su pariente mas cercano, en el archivo y en los perfiles.
            const viejos = { jade: "aurora", rubi: "vino", medianoche: "tokyonight", niebla: "onix", grafito: "champan",
                             tinta: "tokyonight", neon: "tokyonight", obsidiana: "vino", agave: "aurora", onedark: "nord", rosepine: "catppuccin" };
            let cambio = false;
            if (viejos[d.tema]) { d.tema = viejos[d.tema]; cambio = true; }
            for (const p of d.perfiles || [])
                if (p.datos && viejos[p.datos.tema]) { p.datos.tema = viejos[p.datos.tema]; cambio = true; }
            estilo.datos = d;
            if (cambio) setText(JSON.stringify(d, null, 2));
        }
    }

    // ---- Movimiento ----
    // t(ms): duracion ajustada a la velocidad elegida. En modo juego todo es instantaneo.
    property bool juego: false                      // lo pone shell.qml (modoJuego)
    readonly property real factorTiempo: juego ? 0 : ({ lenta: 1.45, normal: 1, rapida: 0.7 })[valor("velocidad")] ?? 1
    function t(ms) { return ms * factorTiempo; }
    // o(x): sobrepaso de Easing.OutBack segun el rebote elegido (0 = sin rebote).
    readonly property real factorRebote: ({ nada: 0, suave: 1, mucho: 1.7 })[valor("rebote")] ?? 1
    function o(x) { return Math.max(0.0001, x * factorRebote); }
    // Curva con rebote (pasa de largo y se asienta); sin rebote es la curva de iOS.
    readonly property var curvaIos: [0.32, 0.72, 0, 1, 1, 1]
    readonly property var curvaRebote: factorRebote === 0 ? curvaIos
        : [0.3, 1 + 0.55 * factorRebote, 0.5, 1, 1, 1]

    // ---- Color ----
    // Doce temas oscuros (con "Del fondo"). Las piezas leen solo estos nombres, nunca un gris escrito a mano:
    // fondo (paneles), tarjeta (bloques dentro del panel), hover, hundido (campos y pistas),
    // borde y linea (filos finos), texto/texto2/texto3, apagado (interruptor sin activar),
    // activo + enActivo + iconoActivo + activoBorde (lo que esta encendido), acento (deslizadores,
    // interruptores, seleccion) y sobreAcento (la perilla encima del acento).
    // acento2: segundo tono, solo decorativo (franja de la tarjeta del tema, rayo y halo de la Gota).
    // texto2/texto3 pasan 4.5:1 sobre fondo y tarjeta en todos.
    readonly property var temasFijos: ({
        // El original: negro de verdad; el blanco marca lo que se toca.
        onix:       { nombre: "Manantial", desc: "Donde nace Menisco", fondo: "#000000", tarjeta: "#141416", hover: "#1c1c1f", hundido: "#0c0c0e",
                      lateral: "#060607", luz: "#ffffff",
                      borde: "#1fffffff", linea: "#14ffffff", texto: "#f2f2f3", texto2: "#a1a1a6", texto3: "#7e7e84",
                      apagado: "#2a2a2d", activo: "#f2f2f3", enActivo: "#000000", iconoActivo: "#000000",
                      activoBorde: "#00000000", acento: "#f2f2f3", acento2: "#8e8e93", sobreAcento: "#000000" },
        champan:     { nombre: "Champán", desc: "Dorado y burbujas", fondo: "#050403", tarjeta: "#13110d", hover: "#1b1812", hundido: "#0b0a08",
                      borde: "#1ff5e8d0", linea: "#14f5e8d0", texto: "#f5f1ea", texto2: "#96938d", texto3: "#827f79",
                      apagado: "#232018", activo: "#e6c68a", enActivo: "#000000", iconoActivo: "#000000",
                      activoBorde: "#00000000", acento: "#e6c68a", acento2: "#f5e9d0", sobreAcento: "#000000" },
        mercurio:    { nombre: "Mercurio", desc: "Plata líquida", fondo: "#050507", tarjeta: "#131418", hover: "#1b1c21", hundido: "#0b0c0f",
                      borde: "#1fe9ebef", linea: "#14e9ebef", texto: "#eef0f4", texto2: "#96989c", texto3: "#7e8084",
                      apagado: "#23252c", activo: "#dde3ea", enActivo: "#000000", iconoActivo: "#000000",
                      activoBorde: "#00000000", acento: "#dde3ea", acento2: "#8e96a3", sobreAcento: "#000000" },
        aurora:      { nombre: "Aurora", desc: "Verde y violeta", fondo: "#040807", tarjeta: "#0d1614", hover: "#121e1b", hundido: "#080e0d",
                      borde: "#1fcbfae6", linea: "#14cbfae6", texto: "#ecf7f3", texto2: "#939d9a", texto3: "#78827f",
                      apagado: "#172623", activo: "#7cf2c0", enActivo: "#000000", iconoActivo: "#000000",
                      activoBorde: "#00000000", acento: "#7cf2c0", acento2: "#b59cff", sobreAcento: "#000000" },
        cempasuchil: { nombre: "Cempasúchil", desc: "Flor y papel picado", fondo: "#080503", tarjeta: "#17100a", hover: "#1f160e", hundido: "#0f0a06",
                      borde: "#1fffd0a5", linea: "#14ffd0a5", texto: "#fbf0e6", texto2: "#a0968e", texto3: "#877e76",
                      apagado: "#281d12", activo: "#ff8a1f", enActivo: "#000000", iconoActivo: "#000000",
                      activoBorde: "#00000000", acento: "#ff8a1f", acento2: "#9b5cf0", sobreAcento: "#000000" },
        fosforo:    { nombre: "Fósforo", desc: "Ámbar de terminal", fondo: "#0a0702", tarjeta: "#130e05", hover: "#21180a", hundido: "#1a1307",
                      borde: "#26ffb347", linea: "#14ffb347", texto: "#ffd9a0", texto2: "#b08a52", texto3: "#977645",
                      apagado: "#2c2210", activo: "#ffb347", enActivo: "#1a1003", iconoActivo: "#1a1003",
                      activoBorde: "#00000000", acento: "#ffb347", acento2: "#b8701c", sobreAcento: "#1a1003" },
        pitahaya:    { nombre: "Pitahaya", desc: "Rosa y verde", fondo: "#08040a", tarjeta: "#170e19", hover: "#1f1421", hundido: "#0f0811",
                      borde: "#1fffb9da", linea: "#14ffb9da", texto: "#f9edf6", texto2: "#9f949e", texto3: "#867b85",
                      apagado: "#281a2a", activo: "#ff4fa3", enActivo: "#000000", iconoActivo: "#000000",
                      activoBorde: "#00000000", acento: "#ff4fa3", acento2: "#7bd88f", sobreAcento: "#000000" },
        // Temas conocidos (y Oleo, sacado de una captura suya): cada uno con su fondo original, no negro.
        // Oleo: lo encendido va en gris oliva, el oxido solo marca.
        oleo: { nombre: "Óleo", desc: "El tiempo en capas", fondo: "#161616", tarjeta: "#1d1d1d", hover: "#232323", hundido: "#191919",
                      borde: "#1fc5c6bd", linea: "#14c5c6bd", texto: "#c5c6bd", texto2: "#84857e", texto3: "#6e6f69",
                      apagado: "#363634", activo: "#53544d", enActivo: "#c5c6bd", iconoActivo: "#c5c6bd",
                      activoBorde: "#00000000", acento: "#77573f", acento2: "#4e624e", sobreAcento: "#c5c6bd" },
        catppuccin: { nombre: "Catppuccin", desc: "La calma es color", fondo: "#11111b", tarjeta: "#1e1e2e", hover: "#262637", hundido: "#181825",
                      borde: "#1fcdd6f4", linea: "#14cdd6f4", texto: "#cdd6f4", texto2: "#a6adc8", texto3: "#7f849c",
                      apagado: "#313244", activo: "#cba6f7", enActivo: "#1e1e2e", iconoActivo: "#1e1e2e",
                      activoBorde: "#00000000", acento: "#cba6f7", acento2: "#89b4fa", sobreAcento: "#1e1e2e" },
        everforest: { nombre: "Everforest", desc: "Crecer sin prisa", fondo: "#232a2e", tarjeta: "#2d353b", hover: "#343f44", hundido: "#272e33",
                      borde: "#1fd3c6aa", linea: "#14d3c6aa", texto: "#d3c6aa", texto2: "#9da9a0", texto3: "#859289",
                      apagado: "#475258", activo: "#a7c080", enActivo: "#2d353b", iconoActivo: "#2d353b",
                      activoBorde: "#00000000", acento: "#a7c080", acento2: "#83c092", sobreAcento: "#2d353b" },
        gruvbox: { nombre: "Gruvbox", desc: "Lo viejo aún arde", fondo: "#1d2021", tarjeta: "#282828", hover: "#32302f", hundido: "#232425",
                      borde: "#1febdbb2", linea: "#14ebdbb2", texto: "#ebdbb2", texto2: "#a89984", texto3: "#928374",
                      apagado: "#504945", activo: "#fabd2f", enActivo: "#282828", iconoActivo: "#282828",
                      activoBorde: "#00000000", acento: "#fabd2f", acento2: "#8ec07c", sobreAcento: "#282828" },
        nord: { nombre: "Nord", desc: "El norte calla", fondo: "#242933", tarjeta: "#2e3440", hover: "#3b4252", hundido: "#292e39",
                      borde: "#1feceff4", linea: "#14eceff4", texto: "#eceff4", texto2: "#a7b0c0", texto3: "#8a93a5",
                      apagado: "#434c5e", activo: "#88c0d0", enActivo: "#2e3440", iconoActivo: "#2e3440",
                      activoBorde: "#00000000", acento: "#88c0d0", acento2: "#81a1c1", sobreAcento: "#2e3440" },
        tokyonight: { nombre: "Tokyo Night", desc: "Nadie duerme aquí", fondo: "#16161e", tarjeta: "#1a1b26", hover: "#24283b", hundido: "#181820",
                      borde: "#1fc0caf5", linea: "#14c0caf5", texto: "#c0caf5", texto2: "#a9b1d6", texto3: "#787c99",
                      apagado: "#292e42", activo: "#7aa2f7", enActivo: "#1a1b26", iconoActivo: "#1a1b26",
                      activoBorde: "#00000000", acento: "#7aa2f7", acento2: "#bb9af7", sobreAcento: "#1a1b26" },
        dracula: { nombre: "Dracula", desc: "La noche piensa", fondo: "#21222c", tarjeta: "#282a36", hover: "#343746", hundido: "#242530",
                      borde: "#1ff8f8f2", linea: "#14f8f8f2", texto: "#f8f8f2", texto2: "#a3a8c3", texto3: "#8a8fae",
                      apagado: "#44475a", activo: "#bd93f9", enActivo: "#282a36", iconoActivo: "#282a36",
                      activoBorde: "#00000000", acento: "#bd93f9", acento2: "#ff79c6", sobreAcento: "#282a36" },
        kanagawa: { nombre: "Kanagawa", desc: "Toda ola regresa", fondo: "#16161d", tarjeta: "#1f1f28", hover: "#2a2a37", hundido: "#1a1a22",
                      borde: "#1fdcd7ba", linea: "#14dcd7ba", texto: "#dcd7ba", texto2: "#a6a69c", texto3: "#8a8980",
                      apagado: "#363646", activo: "#7e9cd8", enActivo: "#1f1f28", iconoActivo: "#1f1f28",
                      activoBorde: "#00000000", acento: "#7e9cd8", acento2: "#e6c384", sobreAcento: "#1f1f28" },
        solarized: { nombre: "Solarized", desc: "Orden en el caos", fondo: "#00212b", tarjeta: "#002b36", hover: "#073642", hundido: "#00262f",
                      borde: "#1feee8d5", linea: "#14eee8d5", texto: "#eee8d5", texto2: "#93a1a1", texto3: "#839496",
                      apagado: "#0a4250", activo: "#268bd2", enActivo: "#fdf6e3", iconoActivo: "#fdf6e3",
                      activoBorde: "#00000000", acento: "#268bd2", acento2: "#b58900", sobreAcento: "#fdf6e3" },
        // Vino: el unico con el fondo de color (borgona) y oro viejo de acento.
        vino: { nombre: "Vino", desc: "El tiempo lo afina", fondo: "#14070b", tarjeta: "#22101a", hover: "#2b1521", hundido: "#1a0b12",
                      borde: "#1ff3e6d8", linea: "#14f3e6d8", texto: "#f3e6d8", texto2: "#b59a9f", texto3: "#9a7f85",
                      apagado: "#3b1d29", activo: "#d9a44a", enActivo: "#22101a", iconoActivo: "#22101a",
                      activoBorde: "#00000000", acento: "#d9a44a", acento2: "#9c2f4a", sobreAcento: "#22101a" },
        // Cozy (19/12/2026): Melange y Biscuit (temas de editor), Pumpkin Patch y Glomzy (Lospec), Kanagawa Dragon.
        melange: { nombre: "Melange", desc: "Tierra al anochecer", fondo: "#292522", tarjeta: "#34302C", hover: "#403A36", hundido: "#2e2a27",
                      borde: "#1fece1d7", linea: "#14ece1d7", texto: "#ECE1D7", texto2: "#C1A78E", texto3: "#867462",
                      apagado: "#403A36", activo: "#E49B5D", enActivo: "#292522", iconoActivo: "#292522",
                      activoBorde: "#00000000", acento: "#E49B5D", acento2: "#EBC06D", sobreAcento: "#292522" },
        biscuit: { nombre: "Biscuit", desc: "Té con galletas", fondo: "#1A1515", tarjeta: "#2D2424", hover: "#453636", hundido: "#221c1c",
                      borde: "#1fffe9c7", linea: "#14ffe9c7", texto: "#FFE9C7", texto2: "#DCC9BC", texto3: "#9C8181",
                      apagado: "#453636", activo: "#E39C45", enActivo: "#1A1515", iconoActivo: "#1A1515",
                      activoBorde: "#00000000", acento: "#E39C45", acento2: "#F07342", sobreAcento: "#1A1515" },
        pumpkin: { nombre: "Pumpkin Patch", desc: "Otoño en el huerto", fondo: "#18221c", tarjeta: "#2e3124", hover: "#444127", hundido: "#232a20",
                      borde: "#1fefe3c8", linea: "#14efe3c8", texto: "#efe3c8", texto2: "#969874", texto3: "#63635f",
                      apagado: "#444127", activo: "#dc8b4d", enActivo: "#18221c", iconoActivo: "#18221c",
                      activoBorde: "#00000000", acento: "#dc8b4d", acento2: "#66896b", sobreAcento: "#18221c" },
        glomzy: { nombre: "Glomzy", desc: "Gris y tibio", fondo: "#2a202a", tarjeta: "#3e2730", hover: "#473354", hundido: "#33232d",
                      borde: "#1fd9d3d9", linea: "#14d9d3d9", texto: "#d9d3d9", texto2: "#a097a1", texto3: "#6b5e6b",
                      apagado: "#473354", activo: "#df9b5b", enActivo: "#2a202a", iconoActivo: "#2a202a",
                      activoBorde: "#00000000", acento: "#df9b5b", acento2: "#c65550", sobreAcento: "#2a202a" },
        dragon: { nombre: "Dragon", desc: "Tinta negra", fondo: "#0d0c0c", tarjeta: "#181616", hover: "#282727", hundido: "#12120f",
                      borde: "#1fc5c9c5", linea: "#14c5c9c5", texto: "#c5c9c5", texto2: "#a6a69c", texto3: "#737c73",
                      apagado: "#393836", activo: "#b6927b", enActivo: "#0d0c0c", iconoActivo: "#0d0c0c",
                      activoBorde: "#00000000", acento: "#b6927b", acento2: "#c4b28a", sobreAcento: "#0d0c0c" },
        // Gemelo verde de Fosforo (19/12/2026): pantalla de fosforo verde. Colores propios, no de un tema publicado.
        terminal: { nombre: "Terminal", desc: "Verde de fósforo", fondo: "#030a05", tarjeta: "#0a140c", hover: "#102016", hundido: "#06100a",
                      borde: "#2633ff66", linea: "#1433ff66", texto: "#33ff66", texto2: "#1f9e45", texto3: "#178239",
                      apagado: "#10301a", activo: "#00ff41", enActivo: "#03140a", iconoActivo: "#03140a",
                      activoBorde: "#00000000", acento: "#00ff41", acento2: "#0b7a2a", sobreAcento: "#03140a" }
    })
    // "Del fondo": el acento sale del fondo de pantalla; las superficies son negro con un 4-5 % de el.
    // Con "Seguir al fondo" apagado se queda el ultimo acento calculado (fondoAcento).
    function colorVivo(colores) {
        let mejor = null, puntos = -1;
        for (const c of colores) {
            const p = c.hsvSaturation * Math.min(1, c.hsvValue * 2);
            if (p > puntos) { puntos = p; mejor = c; }
        }
        if (!mejor || mejor.hsvSaturation < 0.12) return Qt.color("#d8d8dc");
        return Qt.hsla(mejor.hslHue, Math.min(0.8, Math.max(0.45, mejor.hslSaturation)), 0.72, 1);
    }
    // ---- "Del fondo" con Material Color Utilities (Google): roles M3 del wallpaper (QuantizerCelebi +
    // Score, SchemeTonalSpot oscuro), los mismos que usan los widgets Material. Si node o la biblioteca
    // no estan, se usa la formula de antes (colorVivo / colorVivo2).
    property var rolesModos: null       // los seis modos, ya calculados: cambiar de modo es inmediato
    readonly property var rolesFondo: rolesModos ? rolesModos[modoColor] || rolesModos.tonal : null
    readonly property bool usaRolesFondo: valor("seguirFondo")   // siempre: la tarjeta de Ajustes los enseña
    onUsaRolesFondoChanged: if (usaRolesFondo) leerRolesFondo.restart()
    onFondoPantallaChanged: if (usaRolesFondo) leerRolesFondo.restart()
    readonly property string modoColor: valor("modoColor")
    Timer { id: leerRolesFondo; interval: 200; onTriggered: if (estilo.fondoPantalla) { rolesProceso.command = ["node", estilo.carpeta + "/widgets/mcu/roles.mjs", "--imagen", estilo.fondoPantalla, "--modo", "todos"]; rolesProceso.running = true; } }
    Process {
        id: rolesProceso
        stdout: StdioCollector { onStreamFinished: { try { const j = JSON.parse(text); if (j.tonal) estilo.rolesModos = j; } catch (e) {} } }
    }
    readonly property bool conRoles: usaRolesFondo && !!rolesFondo
    readonly property color acentoFondo: valor("seguirFondo") || !valor("fondoAcento") ? (conRoles ? Qt.color(rolesFondo.primary) : colorVivo(cuantizador.colors)) : Qt.color(valor("fondoAcento"))
    // acento2 de "Del fondo": el segundo color mas vivo del mismo cuantizador, con otro matiz si lo hay;
    // si el fondo solo tiene uno, el acento oscurecido.
    function colorVivo2(colores, a) {
        let mejor = null, puntos = -1;
        for (const c of colores) {
            const d = Math.abs(c.hslHue - a.hslHue), dh = Math.min(d, 1 - d);
            const p = c.hsvSaturation * Math.min(1, c.hsvValue * 2);
            if (dh > 0.08 && c.hsvSaturation > 0.12 && p > puntos) { puntos = p; mejor = c; }
        }
        if (!mejor) return Qt.hsla(a.hslHue, a.hslSaturation * 0.8, 0.42, 1);
        return Qt.hsla(mejor.hslHue, Math.min(0.75, Math.max(0.4, mejor.hslSaturation)), 0.6, 1);
    }
    readonly property color acento2Fondo: valor("seguirFondo") || !valor("fondoAcento2") ? (conRoles ? Qt.color(rolesFondo.tertiary) : colorVivo2(cuantizador.colors, acentoFondo)) : Qt.color(valor("fondoAcento2"))
    readonly property var temaFondo: {
        const a = acentoFondo, t = (base, k) => Qt.tint(base, Qt.alpha(a, k));
        // Con los roles de Google: superficies y textos del esquema M3 (todo teñido por la semilla).
        if (conRoles) {
            const r = rolesFondo;
            return { nombre: "Mi fondo", desc: "Sigue tu pantalla", fondo: r.surface, tarjeta: r.surfaceContainer, hover: r.surfaceContainerHigh,
                     hundido: r.surfaceContainerLow, lateral: r.surface, luz: a,
                     borde: Qt.alpha(r.outlineVariant, 0.9), linea: Qt.alpha(r.outlineVariant, 0.6),
                     texto: r.onSurface, texto2: r.onSurfaceVariant, texto3: r.outline, apagado: r.surfaceContainerHighest,
                     activo: a, enActivo: r.onPrimary, iconoActivo: r.onPrimary, activoBorde: "#00000000",
                     acento: a, acento2: acento2Fondo, sobreAcento: r.onPrimary };
        }
        return { nombre: "Mi fondo", desc: "Sigue tu pantalla", fondo: t("#000000", 0.045), tarjeta: t("#141416", 0.05), hover: t("#1c1c1f", 0.06),
                 hundido: t("#0c0c0e", 0.05), lateral: t("#060607", 0.045), luz: a,
                 borde: Qt.alpha(t("#ffffff", 0.3), 0.12), linea: Qt.alpha(t("#ffffff", 0.3), 0.08),
                 texto: "#f2f2f3", texto2: "#a1a1a6", texto3: "#86868c", apagado: t("#2a2a2d", 0.08),
                 activo: a, enActivo: "#000000", iconoActivo: "#000000", activoBorde: "#00000000", acento: a, acento2: acento2Fondo, sobreAcento: "#000000" };
    }
    readonly property var temas: Object.assign({ delfondo: temaFondo }, temasFijos)
    // Los seis de arriba se ven siempre en Ajustes; el resto, con "Mostrar más".
    readonly property var ordenTemas: ["delfondo", "onix", "champan", "mercurio", "aurora",
        "cempasuchil", "fosforo", "pitahaya",
        "oleo", "catppuccin", "everforest", "gruvbox", "nord", "tokyonight", "dracula", "kanagawa", "solarized", "vino",
        "melange", "biscuit", "pumpkin", "glomzy", "dragon", "terminal"]
    // Superficies "negro": fondo, tarjetas y menu de Ónix con el acento del tema elegido.
    readonly property var tema: {
        const t = temas[valor("tema")] || temas.onix;
        if (t === temas.onix) return t;
        // "intenso": el color del tema se ve de verdad. Fondo y tarjetas se tinen con el acento y las
        // letras (y con ellas los iconos, que usan su color) toman bastante de el.
        if (valor("superficies") === "intenso") {
            const m = (c, k) => Qt.tint(c, Qt.alpha(t.acento, k));
            return Object.assign({}, t, {
                fondo: m(t.fondo, 0.10), tarjeta: m(t.tarjeta, 0.16), hover: m(t.hover, 0.20), hundido: m(t.hundido, 0.09),
                lateral: m(t.lateral ?? t.fondo, 0.12), borde: Qt.alpha(t.acento, 0.22), linea: Qt.alpha(t.acento, 0.14),
                texto: m(t.texto, 0.30), texto2: m(t.texto2, 0.45), texto3: m(t.texto3, 0.40)
            });
        }
        if (valor("superficies") !== "negro") return t;
        const o = temas.onix;
        return Object.assign({}, t, { fondo: o.fondo, tarjeta: o.tarjeta, hover: o.hover, hundido: o.hundido, lateral: o.lateral });
    }
    // Al cambiar de tema cada color pasa al nuevo en un fundido (Behavior), no de golpe. Mientras dura,
    // las piezas apagan su animacion propia (enabled: !Estilo.cambiandoTema): si no, persiguen a un color
    // que ya se esta animando y llegan tarde.
    readonly property string firmaTema: [tema.fondo, tema.tarjeta, tema.texto, tema.texto2, tema.acento, tema.activo].join()
    property bool cambiandoTema: false
    onFirmaTemaChanged: { cambiandoTema = true; finCambioTema.restart(); }
    Timer { id: finCambioTema; interval: estilo.t(450) + 60; onTriggered: estilo.cambiandoTema = false }
    property color fondo: tema.fondo
    Behavior on fondo { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color tarjeta: tema.tarjeta
    Behavior on tarjeta { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color hover: tema.hover
    Behavior on hover { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    readonly property color nada: Qt.alpha(hover, 0)     // hover apagado: transparente del mismo tono
    property color hundido: tema.hundido
    Behavior on hundido { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    // Menu lateral de Ajustes: el fondo apenas mas claro (Ónix: #060607).
    property color lateral: tema.lateral ?? Qt.tint(tema.fondo, Qt.alpha(tema.texto, 0.025))
    Behavior on lateral { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    // La unica luz de Ajustes (rayo y halo de la Gota, luz de arriba): blanca en Ónix, el acento en los demas.
    property color luz: tema.luz ?? tema.acento
    Behavior on luz { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    // Hover: el tono de hover aclarado para que se note sobre cualquier fondo del tema.
    readonly property color realce: Qt.tint(hover, Qt.alpha(texto, 0.09))
    function aclarar(c) { return Qt.tint(c, Qt.alpha(texto, 0.14)) }
    property color borde: tema.borde
    Behavior on borde { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color linea: tema.linea
    Behavior on linea { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color texto: tema.texto
    Behavior on texto { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color texto2: tema.texto2
    Behavior on texto2 { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color texto3: tema.texto3
    Behavior on texto3 { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color apagado: tema.apagado
    Behavior on apagado { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color activo: tema.activo
    Behavior on activo { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color enActivo: tema.enActivo
    Behavior on enActivo { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color iconoActivo: tema.iconoActivo
    Behavior on iconoActivo { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color activoBorde: tema.activoBorde
    Behavior on activoBorde { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color acento: tema.acento
    Behavior on acento { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color acento2: tema.acento2 ?? Qt.darker(tema.acento, 1.6)
    Behavior on acento2 { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    property color sobreAcento: tema.sobreAcento
    Behavior on sobreAcento { ColorAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    readonly property color peligro: "#ff6b6b"
    // En Ónix cada funcion lleva su color de sistema de iOS (la tabla "tonos", mas abajo): azul red y
    // bluetooth, indigo no molestar, rojo grabar/apagar/hoy, naranja microfono, amarillo brillo...
    // En los demas temas ios(...) devuelve el acento del tema, como siempre.
    readonly property bool coloresIos: valor("tema") === "onix"
    // mezclaIos: cuanto hay de color iOS (1) o del tema (0). Pasa suave, al ritmo del resto.
    property real mezclaIos: coloresIos ? 1 : 0
    Behavior on mezclaIos { NumberAnimation { duration: estilo.t(450); easing.type: Easing.InOutQuad } }
    function mezclar(a, b, k) {
        if (k <= 0) return a;
        if (k >= 1) return b;
        const x = Qt.color(a), y = Qt.color(b);
        return Qt.rgba(x.r + (y.r - x.r) * k, x.g + (y.g - x.g) * k, x.b + (y.b - x.b) * k, x.a + (y.a - x.a) * k);
    }
    function ios(nombre, otro) {
        const base = otro === undefined ? acento : otro;
        return tonos[nombre] ? mezclar(base, tonos[nombre], mezclaIos) : base;
    }
    // Texto o icono encima de un color de iOS: negro sobre amarillo y cian, blanco en el resto.
    function sobreIos(nombre, otro) {
        const base = otro === undefined ? sobreAcento : otro;
        if (!tonos[nombre]) return base;
        return mezclar(base, ["brillo", "cronometro", "captura", "vidrio", "isla", "fondo"].includes(nombre) ? "#000000" : "#ffffff", mezclaIos);
    }

    // Hokum dibuja las notificaciones: su tema (themes/menisco.kdl, que parte de "capsule") se
    // reescribe con los colores del tema elegido. Hokum lee #RRGGBBAA; Qt da #AARRGGBB.
    function rgba(c) { const s = String(c); return s.length === 9 ? "#" + s.slice(3) + s.slice(1, 3) : s; }
    // Iconos que enmarco menisco-enmarcar: solo esos tienen formas, estilos y brillo (IconoApp.qml).
    readonly property string carpetaIconos: Quickshell.env("HOME") + "/.local/share/icons/Menisco-Icons-Originales"
    property var iconosEnmarcados: []
    readonly property color colorTinte: valor("iconoTinte") === "tema" ? acento : valor("iconoTinte")
    FileView {
        path: estilo.carpetaIconos + "/enmarcados.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { estilo.iconosEnmarcados = JSON.parse(text()); } catch (e) {} }
    }
    FileView { id: temaHokum; path: Quickshell.env("HOME") + "/.config/hokum/themes/menisco.kdl"; blockWrites: false }
    function escribirHokum() {
        temaHokum.setText(`// Lo escribe Menisco (Estilo.qml) al cambiar de color; no editar a mano.
theme "capsule"
name "Menisco"
tokens {
    fill "${rgba(tema.tarjeta)}"
    text "${rgba(tema.texto)}"
    muted "${rgba(tema.texto2)}"
    faint "${rgba(tema.texto3)}"
    border 1 "${rgba(tema.borde)}"
    accent "${rgba(tema.acento)}"
    shadow "soft"
}
`);
    }
    onTemaChanged: escribirHokum()
    Component.onCompleted: { escribirHokum(); if (usaRolesFondo) leerRolesFondo.restart(); }

    // Mitad izquierda de la forma de la isla (Ajustes > Isla > Forma). Todas tienen los mismos
    // 8 puntos (inicio arriba, hombro, lado, esquina de abajo), asi se puede pasar de una a la
    // clasica mezclando numeros. La derecha es su espejo.
    //   [S inicio, A y B control del hombro, P fin del hombro, L1 fin del lado, K1 y K2 control
    //    de la esquina, Bt inicio del fondo]
    // x0 = borde izquierdo del fondo, h = alto, r = radio de las esquinas, hom = hombro clasico.
    function mitadForma(f, x0, h, r, hom) {
        const k = 0.62;
        switch (f) {
        case "biselada": {          // trapecio: lados en diagonal hasta un fondo plano
            const d = Math.min(h, 60) * 1.15, j = 5, lg = Math.hypot(d, h), ux = d / lg, uy = h / lg;
            return [[x0 - d - j, 0], [x0 - d - j * 0.4, 0], [x0 - d + ux * j * 0.4, uy * j * 0.4], [x0 - d + ux * j, uy * j],
                    [x0 - ux * j, h - uy * j], [x0 - ux * j * 0.4, h - uy * j * 0.4], [x0 + j * 0.4, h], [x0 + j, h]];
        }
        case "octagono": {          // lados rectos y las esquinas de abajo cortadas
            // el corte crece con el alto: 12 en la isla pequena, ~28 en la vista grande
            const c = Math.max(12, Math.min(28, h * 0.08));
            return [[x0, 0], [x0, 0.3], [x0, 0.6], [x0, 1], [x0, h - c], [x0 + c * 0.33, h - c * 0.67], [x0 + c * 0.67, h - c * 0.33], [x0 + c, h]];
        }
        case "ola": {               // una sola curva desde el borde de arriba hasta el fondo
            // proporcional al alto (con tope al abrirse); el fondo plano llega hasta el contenido
            const b = Math.min(h, 60), f = [x0 + b * 0.1, h];
            return [[x0 - b * 2, 0], [x0 - b, 0], [x0 - b * 0.55, h], f, f, f, f, f];
        }
        case "liquida":             // la clasica con hombros largos
            return [[x0 - hom * 3, 0], [x0 - hom * 0.9, 0], [x0 - hom * 0.2, hom * 0.4], [x0, hom * 1.1],
                    [x0, Math.max(hom * 1.1, h - r)], [x0, h - r * (1 - k)], [x0 + r * (1 - k), h], [x0 + r, h]];
        case "recta": {             // bloque con esquinas casi vivas
            const q = 4;
            return [[x0, 0], [x0, 0.3], [x0, 0.6], [x0, 1], [x0, h - q], [x0, h - q * (1 - k)], [x0 + q * (1 - k), h], [x0 + q, h]];
        }
        case "pildora": {           // suelta del borde: arriba queda un hueco
            const g = 5, R = Math.min((h - g) / 2, 30);
            return [[x0 + R, g], [x0 + R * (1 - k), g], [x0, g + R * k], [x0, g + R], [x0, h - R], [x0, h - R * (1 - k)], [x0 + R * (1 - k), h], [x0 + R, h]];
        }
        default:                    // clasica
            return [[x0 - hom, 0], [x0 - hom * 0.28, 0], [x0, hom * 0.17], [x0, hom], [x0, h - r],
                    [x0, h - r * (1 - k)], [x0 + r * (1 - k), h], [x0 + r, h]];
        }
    }

    // Cuanto se ensancha cada forma alrededor del contenido y cuanto baja el contenido, para que
    // la Gota y el reloj queden bien dentro: [margen a cada lado, bajada].
    function ajusteForma(f) {
        return ({ octagono: [6, 0], pildora: [12, 2.5] })[f] || [0, 0];
    }

    // Camino SVG de la forma entera: la mitad izquierda y su espejo alrededor de cx.
    function trazoForma(l, cx) {
        const m = q => [2 * cx - q[0], q[1]];
        const n = q => q[0].toFixed(2) + " " + q[1].toFixed(2);
        const [S, A, B, P, L1, K1, K2, Bt] = l;
        return `M${n(S)} C${n(A)} ${n(B)} ${n(P)} L${n(L1)} C${n(K1)} ${n(K2)} ${n(Bt)} L${n(m(Bt))} `
             + `C${n(m(K2))} ${n(m(K1))} ${n(m(L1))} L${n(m(P))} C${n(m(B))} ${n(m(A))} ${n(m(S))} Z`;
    }
    readonly property var formasIsla: [["clasica", "Clásica"], ["biselada", "Biselada"], ["octagono", "Octágono"], ["ola", "Ola"],
                                       ["liquida", "Líquida"], ["recta", "Recta"], ["pildora", "Píldora"]]

    // ---- Color propio de cada ajuste (la paleta de sistema de Apple) ----
    // Solo en detalles: la burbuja del icono, el interruptor encendido y un filo fino. Nunca de relleno.
    readonly property var tonos: ({
        bt: "#0a84ff", red: "#0a84ff", wifi: "#0a84ff", dnd: "#5e5ce6", cafe: "#ff9f0a", captura: "#64d2ff",
        isla: "#5ac8fa", vidrio: "#64d2ff", grabar: "#ff375f", juego: "#ff375f", mic: "#ff9f0a", sonido: "#ff2d55",
        temporizador: "#ff9f0a", cronometro: "#ffd60a", color: "#ff6482", portapapeles: "#a2845e", fondo: "#32ade6",
        tema: "#bf5af2", ajustes: "#8e8e93", bloquear: "#7d7aff", salir: "#8e8e93", suspender: "#5e5ce6",
        reiniciar: "#ff9f0a", apagar: "#ff453a", papelera: "#ff453a", nocturna: "#ff9f0a", perfil: "#30d158",
        brillo: "#ffd60a", hoy: "#ff453a", musica: "#ff375f", gris: "#8e8e93", verde: "#30d158", indigo: "#5e5ce6",
        azul: "#0a84ff", rojo: "#ff453a", cian: "#64d2ff", morado: "#bf5af2", menta: "#63e6e2"
    })
    function tono(id) { return tonos[id] || "#8e8e93"; }
    // Siguiente fondo de ~/Imágenes/Wallpapers, en orden (isla y lanzador).
    readonly property var comandoSiguienteFondo: ["sh", "-c", "d=\"$HOME/Imágenes/Wallpapers\"; a=$(awww query | sed -n 's/.*image: //p' | head -1); " +
        "ls \"$d\" | grep -iE '\\.(jpe?g|png|webp)$' > $XDG_RUNTIME_DIR/menisco-fondos.txt; " +
        "n=$(grep -nxF \"$(basename \"$a\")\" $XDG_RUNTIME_DIR/menisco-fondos.txt | cut -d: -f1); " +
        "s=$(sed -n \"$(( ${n:-0} + 1 ))p\" $XDG_RUNTIME_DIR/menisco-fondos.txt); [ -z \"$s\" ] && s=$(head -1 $XDG_RUNTIME_DIR/menisco-fondos.txt); " +
        "awww img \"$d/$s\" --transition-type grow --transition-fps 144"]

    // ---- Formas del dock (solo sin vidrio: el vidrio es siempre un rectangulo redondeado) ----
    // Mitad izquierda como tres curvas: abajo (esquina, u hombro si va pegado), lado y arriba.
    // Diez puntos [S, a1, b1, P1, a2, b2, P2, a3, b3, T]; todas las formas tienen los mismos, asi
    // que el dock pasa de una a otra mezclando punto a punto. x0 = lado del cuerpo, h = alto.
    readonly property var formasDock: [["redondeada", "Redondeada"], ["capsula", "Cápsula"], ["biselada", "Biselada"],
                                       ["octagono", "Octágono"], ["ola", "Ola"], ["liquida", "Líquida"], ["recta", "Recta"]]
    function mitadDock(f, x0, h, pegado, s) {
        const k = 0.62;
        const sum = (p, q, t) => [p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t];
        const recta = (A, B) => [sum(A, B, 1 / 3), sum(A, B, 2 / 3), B];
        const esquina = (A, C, B, kk) => [sum(A, C, kk), sum(B, C, kk), B];
        // una sola cubica partida en tres (de Casteljau) para que tenga los mismos puntos
        const partir = (P0, P1, P2, P3) => {
            const en = t => { const a = sum(P0, P1, t), b = sum(P1, P2, t), c = sum(P2, P3, t), d = sum(a, b, t), e = sum(b, c, t); return [a, b, c, d, e, sum(d, e, t)]; };
            const c1 = en(1 / 3), q = c1[5];
            const r = (u, v) => sum(u, v, 0.5);    // tramo [1/3, 1]: se vuelve a partir a la mitad
            const R0 = q, R1 = c1[4], R2 = c1[2], R3 = P3;
            const m01 = r(R0, R1), m12 = r(R1, R2), m23 = r(R2, R3), m012 = r(m01, m12), m123 = r(m12, m23), mid = r(m012, m123);
            return [P0, c1[0], c1[3], q, m01, m012, mid, m123, m23, R3];
        };
        const lado = (xb, xt, rb, rt) => {
            const L = Math.hypot(xt - xb, h), u = [(xt - xb) / L, -h / L];
            const Cb = [xb, h], Ct = [xt, 0];
            const abajo = pegado ? esquina([xb - s, h], Cb, [xb + u[0] * s, h + u[1] * s], 0.75)
                                 : esquina([xb + rb, h], Cb, [xb + u[0] * rb, h + u[1] * rb], k);
            const P2 = [xt - u[0] * rt, -u[1] * rt];          // a rt de la esquina de arriba, sobre el lado
            const arriba = esquina(P2, Ct, [xt + rt, 0], k);
            const S = pegado ? [xb - s, h] : [xb + rb, h];
            return [S, ...abajo, ...recta(abajo[2], P2), ...arriba];
        };
        const chafl = (c) => {
            const S = pegado ? [x0 - s, h] : [x0 + c, h];
            const abajo = pegado ? esquina(S, [x0, h], [x0, h - s], 0.75) : recta(S, [x0, h - c]);
            return [S, ...abajo, ...recta(abajo[2], [x0, c]), ...recta([x0, c], [x0 + c, 0])];
        };
        switch (f) {
        case "capsula":   return lado(x0, x0, h / 2, h / 2);
        case "biselada":  return lado(x0, x0 + 10, 6, 6);
        case "octagono":  return chafl(14);
        case "recta":     return lado(x0, x0, 4, 4);
        case "ola": {     // pegado, la de la isla al reves: una sola curva larga desde el borde del marco
            const b = Math.min(h, 60);
            return pegado ? partir([x0 - b * 2, h], [x0 - b, h], [x0 - b * 0.55, 0], [x0 + b * 0.1, 0])
                          : partir([x0 + 8, h], [x0 - 12, h], [x0 - 2, 0], [x0 + 24, 0]);
        }
        case "liquida": { // pegado, la clasica con hombros largos (como la isla); flotante, la redondeada
            const r = Math.min(22, h / 2);
            if (!pegado) return lado(x0, x0, r, r);
            const P1 = [x0, h - s * 1.1], P2 = [x0, r];
            return [[x0 - s * 3, h], [x0 - s * 0.9, h], [x0 - s * 0.2, h - s * 0.4], P1, ...recta(P1, P2), ...esquina(P2, [x0, 0], [x0 + r, 0], k)];
        }
        default:          return lado(x0, x0, Math.min(22, h / 2), Math.min(22, h / 2));   // redondeada
        }
    }
    // Contorno completo de la mitad l reflejada en cx. abajo = alto hasta donde baja el relleno
    // pegado (cubre la franja del marco); -1 = sin cerrar por abajo (el filo de Contorno pegado).
    function trazoDock(l, cx, pegado, abajo) {
        const m = q => [2 * cx - q[0], q[1]];
        const n = q => q[0].toFixed(2) + " " + q[1].toFixed(2);
        const [S, a1, b1, P1, a2, b2, P2, a3, b3, T] = l;
        const p = `M${n(S)} C${n(a1)} ${n(b1)} ${n(P1)} C${n(a2)} ${n(b2)} ${n(P2)} C${n(a3)} ${n(b3)} ${n(T)} L${n(m(T))} `
                + `C${n(m(b3))} ${n(m(a3))} ${n(m(P2))} C${n(m(b2))} ${n(m(a2))} ${n(m(P1))} C${n(m(b1))} ${n(m(a1))} ${n(m(S))}`;
        if (abajo < 0) return p;
        return pegado ? p + ` V${abajo.toFixed(2)} H${S[0].toFixed(2)} Z` : p + " Z";
    }

    // ---- Materiales del dock (Dock.qml y sus muestras en Ajustes) ----
    function dockConVidrio(m) { return ["vidrio", "ahumado", "escarcha", "tinte"].includes(m); }
    // Material You: el color mas vivo del fondo de pantalla, llevado a un tono oscuro.
    // Casi gris: el acento del tema, para que nunca quede apagado.
    function tonoMaterialYou(colores) {
        let mejor = null, puntos = -1;
        for (const c of colores) {
            const p = c.hsvSaturation * Math.min(1, c.hsvValue * 2);
            if (p > puntos) { puntos = p; mejor = c; }
        }
        const base = mejor && mejor.hsvSaturation > 0.12 ? mejor : acento;
        return Qt.hsla(base.hslHue, Math.min(0.32, Math.max(0.18, base.hslSaturation * 0.5)), 0.17, 1);
    }
    // Tono de Material You del fondo de pantalla actual (el dock y el fundido del marco).
    property string fondoPantalla: ""
    Process {
        id: leerFondo
        command: ["sh", "-c", "awww query 2>/dev/null | sed -n 's/.*image: //p' | head -1; ls -t \"$HOME\"/.cache/awww/*/* 2>/dev/null | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n");
                estilo.fondoPantalla = (l[0] || "").trim();
                avisoFondo.path = (l[1] || "").trim();
            }
        }
    }
    // awww anota aqui cada cambio de fondo: el vidrio del dock se entera al momento.
    FileView { id: avisoFondo; watchChanges: true; preload: false; printErrors: false; onFileChanged: esperaFondo.restart() }
    Timer { id: esperaFondo; interval: 250; onTriggered: leerFondo.running = true }
    // Cada 5 s cuando el color depende del fondo (dock Material You o tema "Mi fondo"); si no, una vez
    // por minuto, para que la muestra de "Mi fondo" en Ajustes ya tenga su color.
    Timer {
        readonly property bool importa: estilo.valor("dockMaterial") === "materialyou" || (estilo.valor("tema") === "delfondo" && estilo.valor("seguirFondo"))
        running: true; repeat: true; triggeredOnStart: true; interval: importa ? 5000 : 60000
        onTriggered: leerFondo.running = true
    }
    ColorQuantizer { id: cuantizador; source: estilo.fondoPantalla ? "file://" + estilo.fondoPantalla : ""; depth: 3; rescaleSize: 64 }
    readonly property color tonoDock: tonoMaterialYou(cuantizador.colors)
    // Dock pegado al borde de abajo del marco: hace falta el marco y un material sin vidrio
    // (el vidrio no se puede fundir con el marco).
    readonly property bool dockPegado: valor("dockPegado") && grosorMarco > 0 && !dockConVidrio(valor("dockMaterial"))
    // Color al que baja el marco: el del dock pegado de Material You; en los demas, el negro de siempre.
    readonly property color colorMarcoAbajo: dockPegado && valor("dockMaterial") === "materialyou" ? tonoDock : fondo
    // Cada material: relleno, filo de 1 px (blanco con [arriba, lados, abajo] de opacidad, o un color
    // fijo en "color"), ancho del filo y reflejo (blanco arriba que se apaga hacia el 40 % del alto).
    // Los de vidrio llevan la misma estructura con otros valores; Solido, Contorno y Material You,
    // sin reflejo.
    function aspectoDock(m, tono) {
        return ({
            vidrio:      { relleno: Qt.rgba(1, 1, 1, 0), filo: [0.5, 0.16, 0.08], ancho: 1, reflejo: 0 },   // el shader pone velo, filo y tapa
            ahumado:     { relleno: Qt.rgba(0, 0, 0, 0.32), filo: [0.36, 0.14, 0.08], ancho: 1, reflejo: 0 },
            escarcha:    { relleno: Qt.rgba(1, 1, 1, 0.22), filo: [0.6, 0.22, 0.1], ancho: 1, reflejo: 0 },
            tinte:       { relleno: Qt.alpha(acento, 0.16), filo: [0.5, 0.13, 0.05], ancho: 1, reflejo: 0 },
            solido:      { relleno: fondo, filo: [0.07, 0.07, 0.07], ancho: 1, reflejo: 0 },
            contorno:    { relleno: Qt.rgba(1, 1, 1, 0), filo: [0.5, 0.5, 0.5], ancho: 1.5, reflejo: 0 },
            materialyou: { relleno: tono, color: Qt.alpha(Qt.hsla(tono.hslHue, 0.6, 0.85, 1), 0.18), ancho: 1, reflejo: 0 }
        })[m] || aspectoDock("vidrio", tono);
    }

    // ---- Aspecto ----
    // Marco de pantalla (Marco.qml): grosor real, 0 si esta apagado. La isla baja lo mismo.
    readonly property int anchoMarco: 6
    readonly property int grosorMarco: valor("marco") ? anchoMarco : 0
    // Lo mismo, pero con animacion (0 a 1): con el se mueven a la vez la isla, los botones de arriba, la
    // bandeja y las orejas al poner o quitar el marco. grosorMarco cambia de golpe: solo para reservar sitio.
    property real marcoVisto: valor("marco") && !juego ? 1 : 0
    Behavior on marcoVisto { NumberAnimation { duration: estilo.t(560); easing.type: Easing.InOutCubic } }
    readonly property real grosorVisto: anchoMarco * marcoVisto
    property real sepBandeja: -1           // lo escribe Esquina.qml: distancia del borde al hueco de la bandeja
    property real xBandeja: 0              // junto a la isla: x del hueco desde el borde izquierdo (Esquina.qml)
    property bool bandejaPrimero: true     // diseños unidos: si la bandeja va pegada a su izquierda / derecha (Esquina.qml)
    property bool bandejaUltimo: true
    property real anchoBandeja: 0          // lo escribe Bandeja.qml; la oreja del marco se ensancha
    // Tipografia: Geist (Vercel, OFL 1.1) en todo el shell. Instancias estaticas (400, 500 y 600; Qt las
    // junta bajo una sola familia y el peso elige el archivo). Sans para la interfaz, Mono para los datos
    // (horas, porcentajes, tamanos, temperaturas, atajos) y Serif (un solo peso: Regular) solo para los
    // nombres de version de la pagina Menisco. La palabra MENISCO del logo usa Archivo (Novedades.qml).
    // Si una fuente no carga, su nombre queda vacio y Qt usa una fuente del sistema: el texto nunca se pierde.
    // El ajuste "letra" (SF Pro | Inter) sigue guardado pero ya no se lee.
    FontLoader { id: geistSans; source: Qt.resolvedUrl("fuentes/Geist-Regular.ttf") }
    FontLoader { source: Qt.resolvedUrl("fuentes/Geist-Medium.ttf") }
    FontLoader { source: Qt.resolvedUrl("fuentes/Geist-SemiBold.ttf") }
    FontLoader { id: geistMono; source: Qt.resolvedUrl("fuentes/GeistMono-Regular.ttf") }
    FontLoader { source: Qt.resolvedUrl("fuentes/GeistMono-Medium.ttf") }
    FontLoader { id: geistSerif; source: Qt.resolvedUrl("fuentes/GeistSerif-Regular.ttf") }
    readonly property string fuenteSans: geistSans.name || "sans-serif"
    readonly property string fuenteMono: geistMono.name || "monospace"
    readonly property string fuenteSerif: geistSerif.name || "serif"
    readonly property string letra: fuenteSans

    // Bluetooth: al encender, primero se quita el bloqueo de rfkill (Plasma lo deja bloqueado al
    // apagarlo desde alli, y con el bloqueo BlueZ se niega a encender). Apagar no bloquea.
    // Si BlueZ ya lo tiene encendido, el boton solo se ve apagado porque Quickshell se perdio el
    // aviso (ver shell.qml): se apaga y enciende para que se entere.
    function bluetooth(adaptador, encender) {
        if (encender) Quickshell.execDetached(["sh", "-c", "rfkill unblock bluetooth; sleep 0.5; bluetoothctl show | grep -q 'Powered: yes' && bluetoothctl power off; bluetoothctl power on"]);
        else if (adaptador) adaptador.enabled = false;
    }

    // ---- No molestar: lo guarda Hokum (que recibe las notificaciones) ----
    // --watch avisa cada vez que cambia, venga de donde venga (Hokum, la barra, el lanzador...).
    // Vista general de niri abierta (la pone shell.qml): la isla, el dock y los botones se van
    // con una ola de colores (Gelatina) y salen el fondo borroso y el minimapa.
    property bool vistaGeneral: false
    onVistaGeneralChanged: if (vistaGeneral) leerFondo.running = true
    // Modo recorte abierto (lo pone Captura.qml). niri le da el teclado a la PRIMERA ventana con
    // teclado exclusivo de la capa Overlay: con Ajustes, el lanzador o el modo edicion abiertos, el
    // Espacio y el Enter del recorte se iban a ellas. Mientras vale true, sueltan el teclado.
    property bool capturando: false
    property bool noMolestar: false
    function ponerNoMolestar(v) { Quickshell.execDetached(["hokum", "dnd", v ? "on" : "off"]); }
    Process {
        running: true
        command: ["hokum", "dnd", "--watch"]
        stdout: SplitParser { onRead: data => estilo.noMolestar = data.trim() === "on" }
    }

    function niri(args) { Quickshell.execDetached(["python3", carpeta + "/menisco-niri.py"].concat(args)); }
}
