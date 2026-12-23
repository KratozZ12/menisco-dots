import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire

// Lanzador (Super+D): una pildora en el centro de la pantalla, con la Gota dentro. Al abrirse no
// muestra nada mas; al escribir, la misma pildora crece hacia abajo con los resultados dentro,
// el primero grande. Busca calculadora, temporizador, apps, acciones, archivos, emojis (":palabra") y web.
// Esc o un clic fuera lo cierran.
PanelWindow {
    id: lanz

    required property var raiz          // lanzadorAbierto, temporizador, ajustes

    readonly property string carpeta: Quickshell.env("HOME") + "/.config/quickshell/isla"
    readonly property bool abierta: raiz.lanzadorAbierto
    readonly property int maximo: 7     // tarjetas a la vista

    property string consulta: ""
    property int elegido: 0
    property var usos: ({})            // { idDesktop: veces abierta }: desempata entre apps
    property var ultimas: ({})         // { idDesktop: fecha (ms) de la ultima vez }: "Recientes"
    property var encontrados: []       // archivos que coinciden con la busqueda
    readonly property bool noMolestar: Estilo.noMolestar
    property string confirmar: ""      // accion que espera un segundo Enter (apagar, reiniciar)

    // ---- Estilos elegidos en Ajustes > Lanzador ----
    readonly property string modoRes: Estilo.valor("lanzadorResultados")          // lista | vista | panel
    readonly property bool conFiltros: Estilo.valor("lanzadorFiltros")
    readonly property var secc: Object.assign({ recientes: true, rapidos: true, copiado: true, atajos: true }, Estilo.valor("lanzadorInicioSecciones"))
    readonly property bool enInicio: !consulta.trim() && Estilo.valor("lanzadorInicio") === "inicio"
        && (secc.atajos || filasInicio.length > 0)
    readonly property bool conVista: modoRes === "vista" && resultados.length > 0

    // 0 -> 1 al abrir, con rebote; al cerrar baja rapido y la ventana se oculta al llegar a 0.
    property real mostrar: abierta ? 1 : 0
    Behavior on mostrar { NumberAnimation { duration: Estilo.t(lanz.abierta ? 460 : 150); easing.type: Easing.BezierSpline; easing.bezierCurve: lanz.abierta ? Estilo.curvaRebote : Estilo.curvaIos } }

    visible: abierta || mostrar > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lanzador"
    WlrLayershell.keyboardFocus: abierta && !Estilo.capturando ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onAbiertaChanged: {
        if (abierta) {
            consulta = ""; buscador.text = ""; elegido = 0; confirmar = ""; encontrados = []; leerRed.running = true;
            filtro = "todo"; filaIni = 0; colIni = 0;
            if (Estilo.valor("lanzadorInicio") === "inicio" && secc.copiado) leerCopiado.running = true;
            buscador.forceActiveFocus();
        }
    }

    function cerrar() { raiz.lanzadorAbierto = false }
    function escribir(texto) { buscador.text = texto }
    function ejecutar(cmd) { Quickshell.execDetached(cmd) }

    // ---- Datos ----
    FileView {
        id: archivoUsos
        path: lanz.carpeta + "/lanzador.json"
        watchChanges: true
        onFileChanged: reload()
        // Formato: { id: { n, ultima } }. El viejo { id: n } se sigue leyendo (sin fecha).
        onLoaded: {
            try {
                const d = JSON.parse(text()), u = {}, f = {};
                for (const k in d) {
                    if (typeof d[k] === "number") u[k] = d[k];
                    else { u[k] = d[k].n || 0; if (d[k].ultima) f[k] = d[k].ultima; }
                }
                lanz.usos = u; lanz.ultimas = f;
            } catch (e) {}
        }
    }
    // accion: una accion de escritorio de la app (DesktopAction); sin ella se abre la app.
    function abrirApp(entrada, accion) {
        if (!entrada) return;
        const u = Object.assign({}, usos), f = Object.assign({}, ultimas), d = {};
        u[entrada.id] = (u[entrada.id] || 0) + 1;
        f[entrada.id] = Date.now();
        usos = u; ultimas = f;
        for (const k in u) d[k] = f[k] ? { n: u[k], ultima: f[k] } : { n: u[k] };
        archivoUsos.setText(JSON.stringify(d));
        (accion || entrada).execute();
        cerrar();
    }

    readonly property var apps: DesktopEntries.applications.values.filter(e => !e.noDisplay)

    // Archivos: plocate en la carpeta personal, sin carpetas ocultas.
    Process {
        id: buscarArchivos
        stdout: StdioCollector {
            onStreamFinished: {
                const casa = Quickshell.env("HOME") + "/";
                lanz.encontrados = text.trim().split("\n")
                    .filter(p => p.startsWith(casa) && !p.slice(casa.length).split("/").some(s => s.startsWith(".")))
                    .slice(0, 3)
                    .map(p => ({ nombre: p.split("/").pop(), ruta: p, carpeta: "~/" + p.slice(casa.length).split("/").slice(0, -1).join("/") }));
            }
        }
    }
    Timer {
        id: esperaArchivos
        interval: 180
        onTriggered: {
            if (lanz.consulta.length < 2 || lanz.consulta.startsWith(":")) { lanz.encontrados = []; return; }
            buscarArchivos.command = ["plocate", "-i", "-b", "-l", "60", lanz.consulta];
            buscarArchivos.running = true;
        }
    }

    // emojis.json: [emoji, "palabras en espanol e ingles"], los comunes primero (~1700).
    property var emojis: []
    FileView {
        path: lanz.carpeta + "/emojis.json"
        onLoaded: { try { lanz.emojis = JSON.parse(text()); } catch (e) {} }
    }
    // Apps por nombre, y tambien por su descripcion, palabras clave y tipo: "minecraft"
    // encuentra Prism Launcher porque su descripcion lo menciona. Primero lo que coincide
    // en el nombre; a igualdad, la que mas se abre.
    function buscarApps(k) {
        const r = [];
        for (const e of apps) {
            const nombre = sinAcentos(e.name);
            const claves = (e.keywords || []).map(sinAcentos);
            const tipo = sinAcentos(e.genericName || "");
            const desc = sinAcentos(e.comment || "");
            let p = 0, sub = e.genericName || e.comment || "Aplicación";
            if (nombre.startsWith(k)) p = 100;
            else if (nombre.split(/[\s.-]+/).some(w => w.startsWith(k))) p = 80;
            else if (nombre.includes(k)) p = 60;
            else if (claves.some(w => w.startsWith(k)) || tipo.includes(k)) { p = 40; sub = e.comment || e.genericName || sub; }
            else if (k.length >= 3 && desc.includes(k)) { p = 20; sub = e.comment; }
            if (p) r.push({ e: e, p: p, sub: sub });
        }
        return r.sort((a, b) => b.p - a.p || (usos[b.e.id] || 0) - (usos[a.e.id] || 0) || a.e.name.length - b.e.name.length);
    }
    function sinAcentos(s) { return s.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase(); }
    function buscarEmojis(k, max) {
        const r = [];
        for (const e of emojis) {
            if (r.length >= max) break;
            if (!k || e[1].split(" ").some(p => p.startsWith(k))) r.push(e);
        }
        return r;
    }

    // ---- Resultados al escribir ----
    function calcular(t) {
        if (!/^[\d\s.+\-*/()%^]+$/.test(t) || !/\d/.test(t) || !/[+\-*/%^]/.test(t)) return null;
        try { const r = Function("return (" + t.replace(/\^/g, "**") + ")")(); return Number.isFinite(r) ? Math.round(r * 1e6) / 1e6 : null; }
        catch (e) { return null; }
    }
    // ---- Acciones y ajustes rapidos ----
    // id = color propio (Estilo.tonos). claves = otras palabras con las que se encuentra.
    // interruptor: Enter lo cambia sin cerrar; encendido() dice como esta. avanzado: pagina de la
    // barra lateral que abre "Opciones avanzadas". peligro: pide Enter dos veces.
    property bool wifiOn: false
    property string redNombre: ""
    Process {
        id: leerRed
        command: ["sh", "-c", "nmcli -t radio wifi; nmcli -t -f NAME,TYPE connection show --active | grep -v ':loopback$' | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n");
                lanz.wifiOn = l[0] === "enabled";
                const c = (l[1] || "").split(":");
                lanz.redNombre = !l[1] ? "Sin conexión" : c[1] && c[1].includes("ethernet") ? "Cable conectado" : c[0];
            }
        }
    }
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var entrada: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [lanz.salida, lanz.entrada] }
    function mmss(s) { return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0"); }
    readonly property var acciones: [
        { id: "bt", titulo: "Bluetooth", icono: "bluetooth", claves: "bt inalambrico audifonos auriculares bocina", interruptor: true, avanzado: "bt",
          encendido: () => Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.enabled : false,
          sub: () => { const a = Bluetooth.defaultAdapter, d = Bluetooth.devices.values.filter(x => x.connected);
                       return !(a && a.enabled) ? "Apagado" : d.length ? d.map(x => x.name).join(", ") : "Encendido, sin dispositivos"; },
          fn: () => { const a = Bluetooth.defaultAdapter; Estilo.bluetooth(a, !(a && a.enabled)); } },
        { id: "wifi", titulo: "Wi-Fi", icono: "wifi", claves: "wifi wi-fi internet red redes conexion wlan inalambrica ethernet cable", interruptor: true, avanzado: "red",
          encendido: () => lanz.wifiOn, sub: () => lanz.redNombre,
          fn: () => { ejecutar(["nmcli", "radio", "wifi", lanz.wifiOn ? "off" : "on"]); lanz.wifiOn = !lanz.wifiOn; } },
        { id: "dnd", titulo: "No molestar", icono: "dark_mode", claves: "silencio notificaciones dnd concentracion avisos", interruptor: true,
          encendido: () => lanz.noMolestar, sub: () => lanz.noMolestar ? "Las notificaciones esperan" : "Apagado",
          fn: () => Estilo.ponerNoMolestar(!lanz.noMolestar) },
        { id: "cafe", titulo: "Modo café", icono: "coffee", claves: "cafe cafeina despierto no dormir suspension pantalla", interruptor: true,
          encendido: () => raiz.cafe, sub: () => raiz.cafe ? "El equipo no se suspende" : "Apagado", fn: () => raiz.alternarCafe() },
        { id: "juego", titulo: "Modo juego", icono: "sports_esports", claves: "juego juegos gaming jugar rendimiento", interruptor: true,
          encendido: () => raiz.modoJuego, sub: () => raiz.modoJuego ? "Sin animaciones ni avisos" : "Apagado", fn: () => raiz.alternarModoJuego() },
        { id: "sonido", titulo: "Silenciar sonido", icono: "volume_off", claves: "silenciar mute volumen sonido audio callar bocinas", interruptor: true,
          encendido: () => !!(lanz.salida && lanz.salida.audio && lanz.salida.audio.muted),
          sub: () => lanz.salida && lanz.salida.audio ? (lanz.salida.audio.muted ? "Silenciado" : "Volumen " + Math.round(lanz.salida.audio.volume * 100) + " %") : "",
          fn: () => { if (lanz.salida && lanz.salida.audio) lanz.salida.audio.muted = !lanz.salida.audio.muted; } },
        { id: "mic", titulo: "Micrófono", icono: "mic", claves: "mic micro microfono silenciar micro voz", interruptor: true,
          encendido: () => !!(lanz.entrada && lanz.entrada.audio && !lanz.entrada.audio.muted),
          sub: () => lanz.entrada && lanz.entrada.audio ? (lanz.entrada.audio.muted ? "Silenciado" : "Escuchando") : "",
          fn: () => { if (lanz.entrada && lanz.entrada.audio) lanz.entrada.audio.muted = !lanz.entrada.audio.muted; } },
        { id: "cronometro", titulo: "Cronómetro", icono: "timer_play", claves: "cronometro stopwatch contar tiempo",
          sub: () => raiz.cronometroInicio > 0 ? "Corriendo · " + lanz.mmss(raiz.cronometroSegundos) + " · Enter lo detiene" : "Cuenta hacia arriba en la isla",
          fn: () => raiz.alternarCronometro() },
        { id: "grabar", titulo: "Grabar pantalla", icono: "videocam", claves: "grabar grabacion record video pantalla",
          sub: () => raiz.grabando ? "Grabando · Enter la detiene" : "Con sonido", fn: () => raiz.alternarGrabacion() },
        { id: "captura", titulo: "Captura de pantalla", icono: "screenshot_region", claves: "captura screenshot pantallazo recorte imprimir",
          fn: () => ejecutar(["sh", "-c", "sleep 0.4; qs -p '" + Estilo.carpeta + "' ipc call captura abrir zona"]) },
        { id: "color", titulo: "Tomar color", icono: "colorize", claves: "color gotero cuentagotas picker hex",
          sub: () => "Se copia el código del color", fn: () => ejecutar(["sh", "-c", "sleep 0.4; c=$(niri msg pick-color | grep -o '#[0-9a-fA-F]\\{6\\}'); [ -n \"$c\" ] && wl-copy \"$c\""]) },
        { id: "portapapeles", titulo: "Portapapeles", icono: "content_paste", claves: "portapapeles clipboard copiado pegar historial",
          fn: () => ejecutar(["sh", "-c", "m=$(niri msg -j focused-output | jq -r .name); q='qs -p " + Estilo.carpeta + "'; $q ipc call gota_$m pestana acciones; $q ipc call gota_$m vista portapapeles"]) },
        { id: "fondo", titulo: "Siguiente fondo", icono: "wallpaper", claves: "fondo wallpaper fondo de pantalla imagen", fn: () => ejecutar(Estilo.comandoSiguienteFondo) },
        { id: "ajustes", titulo: "Ajustes de Menisco", icono: "tune", claves: "ajustes configuracion preferencias menisco opciones", fn: () => raiz.abrirAjustes() },
        { id: "bloquear", titulo: "Bloquear pantalla", icono: "lock", claves: "bloquear lock candado", fn: () => raiz.bloquear() },
        { id: "suspender", titulo: "Suspender", icono: "bedtime", claves: "suspender dormir suspend reposo", fn: () => ejecutar(["systemctl", "suspend"]) },
        { id: "salir", titulo: "Cerrar sesión", icono: "logout", claves: "cerrar sesion salir logout", fn: () => raiz.pedirSalir() },
        { id: "reiniciar", titulo: "Reiniciar", icono: "restart_alt", claves: "reiniciar reboot restart", peligro: true, fn: () => ejecutar(["systemctl", "reboot"]) },
        { id: "apagar", titulo: "Apagar", icono: "power_settings_new", claves: "apagar poweroff shutdown", peligro: true, rojo: true, fn: () => ejecutar(["systemctl", "poweroff"]) },
        { id: "papelera", titulo: "Vaciar papelera", icono: "delete", claves: "papelera trash basura vaciar", peligro: true, fn: () => ejecutar(["gio", "trash", "--empty"]) }
    ]
    // 100: el titulo empieza asi; 90: una palabra clave empieza asi; 60: aparece en algun lado.
    function puntuarAccion(a, k) {
        const t = sinAcentos(a.titulo), c = sinAcentos(a.claves || "");
        if (t.startsWith(k)) return 100;
        if (c.split(" ").some(w => w.startsWith(k)) || (" " + c).includes(" " + k)) return 90;
        return t.includes(k) || c.includes(k) ? 60 : 0;
    }
    // Todo lo encontrado, sin recortar (los filtros cuentan sobre esto); "resultados" es lo que se ve.
    readonly property var todos: {
        const t = consulta.trim(), tl = t.toLowerCase(), r = [];
        if (!t) return r;
        if (tl.startsWith(":")) {   // ":" = solo emojis
            for (const e of buscarEmojis(sinAcentos(tl.slice(1)), maximo)) r.push({ tipo: "emoji", titulo: e[0], sub: e[1].split(" ")[0], palabras: e[1] });
            return r;
        }
        // "temporizador 5 min", "timer 30 s", "temporizador 1 h"
        const tm = tl.match(/^(?:temporizador|timer|alarma)\s+(\d+(?:[.,]\d+)?)\s*(s|seg|segundos?|m|min|minutos?|h|horas?)?$/);
        if (tm) {
            const n = parseFloat(tm[1].replace(",", ".")), u = (tm[2] || "min")[0];
            const seg = Math.round(n * (u === "s" ? 1 : u === "h" ? 3600 : 60));
            r.push({ tipo: "timer", titulo: "Temporizador de " + tm[1] + " " + ({ s: "s", m: "min", h: "h" })[u], sub: "Cuenta regresiva en la isla", segundos: seg });
        }
        // "temporizador" a secas: las duraciones de siempre
        if (!tm && /^(tempo|timer|alarm|cuenta reg)/.test(sinAcentos(tl)) && raiz.temporizadorRestante <= 0)
            for (const n of [1, 5, 10, 25]) r.push({ tipo: "timer", titulo: "Temporizador de " + n + " min", sub: "Cuenta regresiva en la isla · escriba \"temporizador 7 min\" para otra", segundos: n * 60 });
        if (raiz.temporizadorRestante > 0 && /^(cancelar|parar|detener|temporizador|timer)/.test(tl))
            r.push({ tipo: "timerFin", titulo: "Cancelar temporizador", sub: "Quedan " + Math.ceil(raiz.temporizadorRestante / 60) + " min" });
        const c = calcular(t);
        if (c !== null) r.push({ tipo: "calc", titulo: c.toLocaleString(Qt.locale("es_MX"), "f", Number.isInteger(c) ? 0 : Math.min(6, String(c).split(".")[1].length)), sub: t + " =", valor: String(c) });
        const k = sinAcentos(t);
        const acc = acciones.map(a => ({ a: a, p: puntuarAccion(a, k) })).filter(x => x.p).sort((a, b) => b.p - a.p).slice(0, 3);
        const accion = x => ({ tipo: "accion", titulo: x.a.titulo, sub: x.a.sub ? x.a.sub() : "", accion: x.a });
        for (const x of acc.filter(x => x.p >= 90)) r.push(accion(x));        // lo que se busco por su nombre, primero
        // "tema", "jade", "tema rubi": cambia el color de Menisco
        for (const c of Object.keys(Estilo.temas)) {
            const n = sinAcentos(Estilo.temas[c].nombre);
            if ((k.length >= 3 && n.startsWith(k)) || (k.startsWith("tema") && (k.length <= 5 || n.startsWith(k.slice(5).trim()))))
                r.push({ tipo: "accion", titulo: "Tema " + Estilo.temas[c].nombre, sub: c === Estilo.valor("tema") ? "Es el actual" : "Color de todo Menisco",
                         tema: c, accion: { id: "tema", icono: "palette", fn: () => Estilo.poner("tema", c) } });
        }
        for (const x of buscarApps(k).slice(0, 4))
            r.push({ tipo: "app", titulo: x.e.name, sub: x.sub, entrada: x.e });
        for (const x of acc.filter(x => x.p < 90)) r.push(accion(x));
        if (tl.length >= 2)
            for (const e of buscarEmojis(sinAcentos(tl), 2)) r.push({ tipo: "emoji", titulo: e[0], sub: e[1].split(" ")[0], palabras: e[1] });
        for (const f of encontrados)
            r.push({ tipo: "archivo", titulo: f.nombre, sub: f.carpeta, ruta: f.ruta });
        if (c === null) r.push({ tipo: "web", titulo: "Buscar “" + t + "” en la web", sub: "" });
        return r;
    }
    // ---- Filtros por tipo (Ajustes > Lanzador) ----
    property string filtro: "todo"
    readonly property var gruposFiltro: [["todo", "Todo"], ["ajustes", "Ajustes"], ["apps", "Apps"], ["archivos", "Archivos"], ["emojis", "Emojis"]]
    function grupoDe(x) { return ({ accion: "ajustes", app: "apps", archivo: "archivos", emoji: "emojis" })[x.tipo] || ""; }
    readonly property var conteos: { const c = {}; for (const x of todos) { const g = grupoDe(x); if (g) c[g] = (c[g] || 0) + 1; } return c; }
    readonly property var pildorasFiltro: conFiltros && todos.length ? gruposFiltro.filter(g => g[0] === "todo" || conteos[g[0]]) : []
    readonly property string filtroVivo: pildorasFiltro.some(g => g[0] === filtro) ? filtro : "todo"
    function cambiarFiltro(paso) {
        const l = pildorasFiltro;
        if (l.length < 2) return;
        const i = l.findIndex(g => g[0] === filtroVivo);
        filtro = l[(i + paso + l.length) % l.length][0];
        elegido = 0;
    }
    readonly property var resultados: (filtroVivo === "todo" ? todos : todos.filter(x => grupoDe(x) === filtroVivo)).slice(0, maximo)

    // ---- Inicio (al abrir sin texto) ----
    readonly property var recientes: !secc.recientes ? [] : Object.keys(ultimas).sort((a, b) => ultimas[b] - ultimas[a])
        .map(id => apps.find(e => e.id === id)).filter(e => !!e).slice(0, 6)
    readonly property var rapidos: secc.rapidos ? ["bt", "wifi", "dnd", "cafe"].map(id => acciones.find(a => a.id === id)) : []
    // Ultimo copiado: la misma fuente que la vista Portapapeles de la isla (cliphist).
    property var copiado: null        // { id, texto, imagen }
    Process {
        id: leerCopiado
        command: ["sh", "-c", "cliphist list | head -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.replace(/\n$/, ""), i = l.indexOf("\t");
                if (i < 0) { lanz.copiado = null; return; }
                const t = l.slice(i + 1), img = t.startsWith("[[ binary data"), m = t.match(/(\d+x\d+)/);
                lanz.copiado = { id: l.slice(0, i), imagen: img, texto: img ? "Imagen" + (m ? " · " + m[1] : "") : t };
            }
        }
    }
    // Filas navegables del inicio: recientes, rapidos, copiado. filaIni/colIni = lo elegido.
    readonly property var filasInicio: {
        const f = [];
        if (recientes.length) f.push(recientes.map(e => ({ tipo: "app", entrada: e })));
        if (rapidos.length) f.push(rapidos.map(a => ({ tipo: "rapido", accion: a })));
        if (secc.copiado && copiado) f.push([{ tipo: "copiado" }]);
        return f;
    }
    property int filaIni: 0
    property int colIni: 0
    // Indice de fila de cada seccion (-1 si no se ve), para saber cual esta elegida.
    readonly property int filaRecientes: recientes.length ? 0 : -1
    readonly property int filaRapidos: rapidos.length ? filaRecientes + 1 : -1
    readonly property int filaCopiado: secc.copiado && copiado ? (recientes.length ? 1 : 0) + (rapidos.length ? 1 : 0) : -1
    function moverIni(df, dc) {
        const f = filasInicio;
        if (!f.length) return;
        let fi = Math.min(filaIni, f.length - 1), co = colIni;
        if (df) { fi = Math.max(0, Math.min(f.length - 1, fi + df)); co = Math.min(co, f[fi].length - 1); }
        else {
            co += dc;
            if (co >= f[fi].length) { fi = (fi + 1) % f.length; co = 0; }
            else if (co < 0) { fi = (fi - 1 + f.length) % f.length; co = f[fi].length - 1; }
        }
        filaIni = fi; colIni = co;
    }
    function activarIni(x) {
        if (!x) return;
        if (x.tipo === "app") abrirApp(x.entrada);
        else if (x.tipo === "rapido") x.accion.fn();
        else if (x.tipo === "copiado" && copiado) { ejecutar(["sh", "-c", "cliphist decode " + copiado.id + " | wl-copy"]); cerrar(); }
    }
    // Todas las teclas pasan por aqui (asi Ctrl+Tab y las flechas del inicio no chocan).
    function tecla(e) {
        const ctrl = e.modifiers & Qt.ControlModifier, k = e.key;
        e.accepted = true;
        if (k === Qt.Key_Escape) cerrar();
        else if (ctrl && (k === Qt.Key_Tab || k === Qt.Key_Backtab)) cambiarFiltro(k === Qt.Key_Backtab || (e.modifiers & Qt.ShiftModifier) ? -1 : 1);
        else if (ctrl && k >= Qt.Key_1 && k <= Qt.Key_9) {      // acciones de escritorio de la app elegida
            const x = resultados[elegido], a = x && x.tipo === "app" && modoRes !== "lista" ? x.entrada.actions[k - Qt.Key_1] : null;
            if (a) abrirApp(x.entrada, a);
        }
        else if (enInicio && filasInicio.length && [Qt.Key_Down, Qt.Key_Up, Qt.Key_Left, Qt.Key_Right, Qt.Key_Tab, Qt.Key_Backtab, Qt.Key_Return, Qt.Key_Enter].includes(k)) {
            if (k === Qt.Key_Down) moverIni(1, 0);
            else if (k === Qt.Key_Up) moverIni(-1, 0);
            else if (k === Qt.Key_Right || k === Qt.Key_Tab) moverIni(0, 1);
            else if (k === Qt.Key_Left || k === Qt.Key_Backtab) moverIni(0, -1);
            else activarIni((filasInicio[filaIni] || [])[colIni]);
        }
        else if (k === Qt.Key_Down) elegido = Math.min(elegido + 1, resultados.length - 1);
        else if (k === Qt.Key_Up) elegido = Math.max(elegido - 1, 0);
        else if (k === Qt.Key_Tab) elegido = (elegido + 1) % Math.max(1, resultados.length);
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) activar(resultados[elegido]);
        else e.accepted = false;
    }
    // Panel: el primer resultado se vuelve un mini panel si es de estos tipos.
    function conPanelPara(x) { return !!x && (x.tipo === "app" || x.tipo === "timer" || (x.tipo === "accion" && ["bt", "wifi", "sonido", "mic"].includes(x.accion.id))); }
    readonly property bool conPanel: modoRes === "panel" && conPanelPara(resultados[0])

    // Wi-Fi: redes conocidas que estan cerca (para el panel). Se lee al mostrarse.
    property var redesCerca: []       // [{ ssid, senal, activa }]
    Process {
        id: leerRedes
        command: ["sh", "-c", "nmcli -t -f IN-USE,SSID,SIGNAL dev wifi list --rescan no; echo ---; nmcli -t -f NAME,TYPE connection show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [cerca, guardadas] = text.split("---\n");
                const conocidas = (guardadas || "").trim().split("\n").filter(l => l.endsWith(":802-11-wireless")).map(l => l.slice(0, l.lastIndexOf(":")));
                const r = [];
                for (const l of (cerca || "").trim().split("\n")) {
                    const p = l.split(":");
                    if (p.length < 3 || !p[1] || r.some(x => x.ssid === p[1])) continue;
                    if (p[0] === "*" || conocidas.includes(p[1])) r.push({ ssid: p[1], senal: +p[2], activa: p[0] === "*" });
                }
                lanz.redesCerca = r.sort((a, b) => b.activa - a.activa || b.senal - a.senal).slice(0, 4);
            }
        }
    }
    readonly property bool panelWifi: conPanel && resultados[0].tipo === "accion" && resultados[0].accion.id === "wifi"
    onPanelWifiChanged: if (panelWifi) leerRedes.running = true
    readonly property string emocion: {
        if (!consulta.trim()) return "normal";
        if (consulta.trim().startsWith(":")) return resultados.length ? "emocion" : "confuso";
        const utiles = resultados.filter(x => x.tipo !== "web").length;
        if (resultados.some(x => x.tipo === "calc") || utiles === 1) return "feliz";
        return utiles === 0 ? "confuso" : "pensar";
    }
    onResultadosChanged: elegido = Math.min(elegido, Math.max(0, resultados.length - 1))

    function activar(x) {
        if (!x) return;
        switch (x.tipo) {
        case "app": abrirApp(x.entrada); return;
        case "calc": ejecutar(["wl-copy", x.valor]); cerrar(); return;
        case "timer": raiz.iniciarTemporizador(x.segundos); cerrar(); return;
        case "timerFin": raiz.cancelarTemporizador(); cerrar(); return;
        case "emoji": ejecutar(["wl-copy", x.titulo]); cerrar(); return;
        case "archivo": ejecutar(["xdg-open", x.ruta]); cerrar(); return;
        case "web": ejecutar(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(consulta.trim())]); cerrar(); return;
        case "accion":
            if (x.accion.peligro && confirmar !== x.titulo) { confirmar = x.titulo; return; }
            x.accion.fn();
            if (!x.accion.interruptor) cerrar();
            return;
        }
    }
    // Lo que dice la tarjeta a la derecha, y lo que hace Enter en la grande
    readonly property var etiquetas: ({ app: "App", accion: "Acción", emoji: "Emoji", web: "Web", calc: "Calculadora", timer: "Temporizador", timerFin: "Temporizador" })
    readonly property var verbos: ({ app: "abrir", calc: "copiar", emoji: "copiar", archivo: "abrir", web: "buscar", timer: "iniciar", timerFin: "cancelar", accion: "hacer" })

    // Un clic fuera de la pildora y las tarjetas lo cierra.
    MouseArea { anchors.fill: parent; onClicked: lanz.cerrar() }

    // ---- La pildora ----
    Rectangle {
        id: pildora
        // un tercio de pantalla hacia abajo: tiene sitio para crecer
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: Math.round(parent.height * 0.28) }
        // "Con vista previa" es mas ancha: lista a la izquierda, detalle a la derecha.
        width: lanz.conVista ? 840 : 600
        Behavior on width { NumberAnimation { duration: Estilo.t(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
        readonly property bool abiertaAbajo: lanz.resultados.length > 0 || lanz.enInicio
        readonly property real altoFiltros: lanz.pildorasFiltro.length && !lanz.enInicio ? 40 : 0
        readonly property real altoCuerpo: lanz.enInicio ? inicio.implicitHeight : Math.max(lista.implicitHeight, lanz.conVista ? detalle.implicitHeight : 0)
        height: 54 + (abiertaAbajo ? altoFiltros + altoCuerpo + 10 : 0)
        // Crece con rebote; al encogerse no rebota (se pasaria por debajo de su alto y se veria roto).
        Behavior on height {
            id: animAlto
            NumberAnimation { duration: Estilo.t(420); easing.type: Easing.BezierSpline; easing.bezierCurve: animAlto.targetValue < pildora.height ? Estilo.curvaIos : Estilo.curvaRebote }
        }
        radius: abiertaAbajo ? 24 : 27
        Behavior on radius { NumberAnimation { duration: Estilo.t(300) } }
        color: Estilo.fondo
        border.width: 1; border.color: Estilo.borde
        clip: true
        opacity: Math.min(1, lanz.mostrar * 1.6)
        transform: [
            Scale { origin.x: pildora.width / 2; origin.y: 27; xScale: 0.9 + 0.1 * lanz.mostrar; yScale: 0.9 + 0.1 * lanz.mostrar },
            Translate { y: (1 - lanz.mostrar) * -14 }
        ]
        MouseArea { anchors.fill: parent; onClicked: buscador.forceActiveFocus() }

        Item {
            id: cabeza
            width: parent.width; height: 54

            Rectangle {
                id: nido
                x: 9; anchors.verticalCenter: parent.verticalCenter
                width: 36; height: 36; radius: 18
                color: Estilo.tarjeta; border.width: 1; border.color: Estilo.borde
                Asistente {
                    id: asistente
                    anchors.centerIn: parent
                    width: 32; height: 32
                    emocion: lanz.emocion
                    fondoNegro: true
                    // Llega despues de la pildora: crece desde un punto, se estira y se asienta, y parpadea.
                    transform: Scale { id: llegadaEsc; origin.x: 16; origin.y: 16; xScale: 0; yScale: 0 }
                }
            }
            SequentialAnimation {
                id: llegada
                PropertyAction { target: llegadaEsc; properties: "xScale,yScale"; value: 0 }
                PauseAnimation { duration: Estilo.t(160) }
                ParallelAnimation {
                    NumberAnimation { target: llegadaEsc; property: "xScale"; to: 1; duration: Estilo.t(480); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2.2) }
                    SequentialAnimation {
                        NumberAnimation { target: llegadaEsc; property: "yScale"; to: 1.25; duration: Estilo.t(200); easing.type: Easing.OutCubic }
                        NumberAnimation { target: llegadaEsc; property: "yScale"; to: 1; duration: Estilo.t(360); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2.5) }
                    }
                }
                ScriptAction { script: asistente.parpadear() }
            }
            Connections {
                target: lanz
                function onAbiertaChanged() { if (lanz.abierta) llegada.restart(); }
            }

            TextInput {
                id: buscador
                anchors { left: nido.right; leftMargin: 12; right: pistaEsc.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                color: Estilo.texto
                selectionColor: Qt.alpha(Estilo.acento, 0.4)
                font { family: Estilo.letra; pixelSize: 17; letterSpacing: -0.2 }
                clip: true
                onTextChanged: { lanz.consulta = text; lanz.confirmar = ""; lanz.elegido = 0; esperaArchivos.restart(); }
                Keys.onPressed: e => lanz.tecla(e)
                Texto {
                    visible: !buscador.text
                    text: "Buscar apps, archivos, acciones…"
                    color: Estilo.texto3
                    font.pixelSize: 17; font.letterSpacing: -0.2
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            Texto {
                id: pistaEsc
                anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                text: "Esc"; color: Estilo.texto3; font.pixelSize: 11
            }
        }
        // Filtros por tipo: Todo · Ajustes · Apps · Archivos · Emojis (solo los que tienen algo).
        Row {
            x: 16; y: 54; height: 34
            spacing: 6
            visible: pildora.altoFiltros > 0
            Repeater {
                model: lanz.pildorasFiltro
                delegate: Rectangle {
                    id: pf
                    required property var modelData
                    readonly property bool activa: lanz.filtroVivo === modelData[0]
                    anchors.verticalCenter: parent.verticalCenter
                    width: filaPf.implicitWidth + 22; height: 28; radius: 14
                    color: activa ? Estilo.texto : zPf.containsMouse ? Estilo.realce : Estilo.tarjeta
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(160) } }
                    Row {
                        id: filaPf
                        anchors.centerIn: parent; spacing: 5
                        Texto { text: pf.modelData[1]; font.pixelSize: 12; color: pf.activa ? Estilo.fondo : Estilo.texto2 }
                        Texto {
                            visible: pf.modelData[0] !== "todo"
                            text: lanz.conteos[pf.modelData[0]] || 0
                            font { pixelSize: 12; family: Estilo.fuenteMono }
                            color: pf.activa ? Qt.alpha(Estilo.fondo, 0.6) : Estilo.texto3
                        }
                    }
                    MouseArea { id: zPf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { lanz.filtro = pf.modelData[0]; lanz.elegido = 0; buscador.forceActiveFocus(); } }
                }
            }
        }
        Rectangle {   // linea entre la busqueda y los resultados
            x: 16; y: 54 + pildora.altoFiltros; width: parent.width - 32; height: 1
            color: Estilo.linea
            opacity: pildora.abiertaAbajo ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Estilo.t(200) } }
        }

        // ---- Inicio: lo que se ve al abrir sin escribir ----
        LanzadorInicio {
            id: inicio
            lz: lanz
            x: 6; y: 60; width: parent.width - 12
            visible: lanz.enInicio
        }

        // ---- Los resultados ----
        // Modelo por indice (no el arreglo de resultados): al escribir las filas que ya estan
        // solo cambian de contenido, y solo las nuevas entran con su animacion.
        Column {
            id: lista
            x: 6; y: 60 + pildora.altoFiltros
            width: (lanz.conVista ? 380 : parent.width) - 12
            spacing: 2
            visible: !lanz.enInicio
            // Panel: el mejor resultado con sus controles; el resto debajo, bajo "TAMBIÉN".
            LanzadorPanel {
                visible: lanz.conPanel
                lz: lanz
                datos: lanz.conPanel ? lanz.resultados[0] : null
                marcada: lanz.elegido === 0
                width: parent.width
            }
            Texto {
                visible: lanz.conPanel && lanz.resultados.length > 1
                leftPadding: 10; topPadding: 12; bottomPadding: 6
                text: "TAMBIÉN"; color: Estilo.texto3
                font { pixelSize: 11; weight: Font.DemiBold; letterSpacing: 0.8 }
            }
            Repeater {
                model: lanz.resultados.length
                delegate: Tarjeta {
                    required property int index
                    visible: !(lanz.conPanel && index === 0)
                    datos: lanz.resultados[index] || null
                    grande: index === 0 && !lanz.conVista
                    marcada: index === lanz.elegido
                    orden: index
                }
            }
        }
        // Con vista previa: el detalle de la fila elegida, a la derecha.
        Rectangle {
            visible: lanz.conVista
            x: 380; y: 54 + pildora.altoFiltros; width: 1; height: pildora.altoCuerpo + 16
            color: Estilo.linea
        }
        LanzadorVista {
            id: detalle
            lz: lanz
            visible: lanz.conVista
            datos: lanz.conVista ? lanz.resultados[lanz.elegido] || null : null
            x: 381; y: 54 + pildora.altoFiltros; width: parent.width - 381
        }
    }

    component Tarjeta: Rectangle {
        id: t
        property var datos
        property bool grande
        property bool marcada
        property int orden
        readonly property string tipo: datos ? datos.tipo : ""
        readonly property bool conInterruptor: tipo === "accion" && !!datos.accion.interruptor
        readonly property bool encendido: conInterruptor && datos.accion.encendido()
        readonly property bool rojo: tipo === "accion" && !!datos.accion.rojo
        // Cada ajuste con su color: burbuja del icono, interruptor encendido y filo de la elegida.
        readonly property bool conTono: tipo === "accion"
        readonly property color tono: conTono ? Estilo.tono(datos.accion.id) : "transparent"
        readonly property bool claro: marcada && !conTono    // las demas elegidas usan la pastilla del tema
        readonly property string avanzado: conTono && datos.accion.avanzado ? datos.accion.avanzado : ""
        readonly property string titulo: !datos ? "" : lanz.confirmar === datos.titulo ? datos.titulo + ": pulse Enter otra vez" : tipo === "emoji" ? datos.sub : datos.titulo

        width: lista.width
        height: grande ? 70 : 42
        radius: grande ? 18 : 14
        color: marcada ? (conTono ? Qt.alpha(tono, 0.10) : Estilo.activo) : zona.containsMouse ? Estilo.realce : Estilo.nada
        border.width: 1; border.color: marcada ? (conTono ? Qt.alpha(tono, 0.5) : Estilo.activoBorde) : "transparent"
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        Behavior on border.color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        Behavior on height { NumberAnimation { duration: Estilo.t(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }

        // Entrada al aparecer: baja un poco y se asienta, cada una un instante despues que la anterior.
        opacity: 0
        transform: Translate { id: bajada; y: -6 }
        Component.onCompleted: entrada.start()
        ParallelAnimation {
            id: entrada
            SequentialAnimation {
                PauseAnimation { duration: Estilo.t(Math.min(t.orden, 5) * 28) }
                ParallelAnimation {
                    NumberAnimation { target: t; property: "opacity"; to: 1; duration: Estilo.t(200); easing.type: Easing.OutCubic }
                    NumberAnimation { target: bajada; property: "y"; to: 0; duration: Estilo.t(380); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaRebote }
                }
            }
        }
        scale: zona.pressed ? 0.98 : 1
        Behavior on scale { NumberAnimation { duration: Estilo.t(zona.pressed ? 80 : 320); easing.type: zona.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2) } }

        // Icono: el de la app, un emoji o un simbolo; la calculadora no lleva (el numero es grande)
        Item {
            id: icono
            visible: t.tipo !== "calc" || !t.grande
            x: t.grande ? 12 : 10
            width: t.grande ? 48 : 26; height: width
            anchors.verticalCenter: parent.verticalCenter
            Image {
                anchors.fill: parent; visible: t.tipo === "app"
                sourceSize: Qt.size(64, 64)
                source: t.tipo === "app" ? Quickshell.iconPath(t.datos.entrada.icon, "application-x-executable") : ""
            }
            Rectangle {
                anchors.fill: parent; visible: t.tipo !== "app"
                radius: t.grande ? 14 : 8
                color: t.conTono ? Qt.alpha(t.tono, t.marcada ? 0.22 : 0.15) : t.marcada ? Qt.alpha(Estilo.iconoActivo, 0.12) : Estilo.tarjeta
                Text { anchors.centerIn: parent; visible: t.tipo === "emoji"; text: t.datos ? t.datos.titulo : ""; font.pixelSize: t.grande ? 28 : 16 }
                Simbolo {
                    anchors.centerIn: parent; visible: t.tipo !== "emoji"
                    font.pixelSize: t.grande ? 26 : 17
                    color: t.conTono ? t.tono : t.rojo ? Estilo.peligro : t.marcada ? Estilo.iconoActivo : Estilo.texto
                    text: t.tipo === "accion" ? t.datos.accion.icono
                        : ({ archivo: "description", web: "travel_explore", calc: "calculate", timer: "timer", timerFin: "timer_off" })[t.tipo] || ""
                }
            }
        }

        Column {
            anchors { left: icono.visible ? icono.right : parent.left; leftMargin: icono.visible ? 12 : 22
                      right: avanzadas.visible ? avanzadas.left : lado.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 1
            Texto {   // en la calculadora grande, la cuenta va arriba del resultado
                visible: t.grande && t.tipo === "calc"
                text: t.datos ? t.datos.sub : ""; color: t.claro ? Qt.alpha(Estilo.enActivo, 0.6) : Estilo.texto2; font.pixelSize: 12
            }
            Texto {
                width: parent.width
                text: t.titulo
                elide: Text.ElideRight
                color: t.rojo ? Estilo.peligro : t.claro ? Estilo.enActivo : Estilo.texto
                font.pixelSize: t.grande ? (t.tipo === "calc" ? 28 : 17) : 13
                font.weight: t.grande ? Font.DemiBold : Font.Normal
                font.family: t.tipo === "calc" ? Estilo.fuenteMono : Estilo.letra
                font.features: { "tnum": 1 }
            }
            Texto {
                visible: t.grande && t.tipo !== "calc" && t.datos && t.datos.sub !== "" && t.tipo !== "emoji"
                width: parent.width; elide: Text.ElideRight
                text: t.datos ? t.datos.sub : ""
                color: t.claro ? Qt.alpha(Estilo.enActivo, 0.6) : Estilo.texto2; font.pixelSize: 12
            }
        }

        // "Opciones avanzadas": abre la barra lateral en la pagina de ese ajuste (Bluetooth, Red).
        Rectangle {
            id: avanzadas
            z: 1                       // por encima de la zona de clic de toda la fila
            visible: t.avanzado !== "" && (t.grande || t.marcada)
            anchors { right: lado.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            width: tAv.implicitWidth + 14; height: 22; radius: 7
            color: zAv.containsMouse ? Qt.alpha(t.tono, 0.18) : "transparent"
            border.width: 1; border.color: Qt.alpha(t.tono, zAv.containsMouse ? 0.7 : 0.4)
            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
            Texto { id: tAv; anchors.centerIn: parent; text: "Opciones avanzadas"; font.pixelSize: 11; color: Qt.lighter(t.tono, 1.35) }
            MouseArea { cursorShape: Qt.PointingHandCursor; id: zAv; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; onClicked: lanz.raiz.abrirBarraEn(t.avanzado) }
        }
        // A la derecha: interruptor, teclas (en la grande) o el tipo de resultado
        Item {
            id: lado
            anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
            width: t.conInterruptor ? 34 : t.grande ? teclas.implicitWidth : Math.min(200, etiqueta.implicitWidth)
            height: 22
            Rectangle {
                visible: t.conInterruptor
                width: 34; height: 20; radius: 10; anchors.verticalCenter: parent.verticalCenter
                color: t.encendido ? t.tono : Estilo.apagado
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(200) } }
                Rectangle {
                    width: 16; height: 16; radius: 8; y: 2
                    color: t.encendido ? "#ffffff" : Estilo.texto2
                    x: t.encendido ? 16 : 2
                    Behavior on x { NumberAnimation { duration: Estilo.t(320); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(1.6) } }
                }
            }
            Row {
                id: teclas
                visible: !t.conInterruptor && t.grande
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Tecla { texto: "Enter"; tenue: !t.marcada }
                Texto { text: lanz.verbos[t.tipo] || ""; font.pixelSize: 11; color: t.claro ? Qt.alpha(Estilo.enActivo, 0.7) : Estilo.texto3; anchors.verticalCenter: parent.verticalCenter }
            }
            Texto {
                id: etiqueta
                visible: !t.conInterruptor && !t.grande
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: Math.min(200, implicitWidth); elide: Text.ElideMiddle
                text: t.tipo === "archivo" ? t.datos.sub : lanz.etiquetas[t.tipo] || ""
                color: t.claro ? Qt.alpha(Estilo.enActivo, 0.7) : Estilo.texto3; font.pixelSize: 11
                font.family: t.tipo === "archivo" ? Estilo.fuenteMono : Estilo.letra
            }
        }

        MouseArea { cursorShape: Qt.PointingHandCursor; id: zona; anchors.fill: parent; hoverEnabled: true; onClicked: lanz.activar(t.datos); onEntered: lanz.elegido = t.orden }
    }

    component Tecla: Rectangle {
        property string texto
        property bool tenue
        width: tt.implicitWidth + 12; height: 20; radius: 6
        color: Estilo.hundido; border.width: 1; border.color: Estilo.borde
        Texto { id: tt; anchors.centerIn: parent; text: parent.texto; font.pixelSize: 10; font.family: Estilo.fuenteMono; color: parent.tenue ? Estilo.texto2 : Estilo.texto }
    }
    component Texto: Text {
        color: Estilo.texto
        font { family: Estilo.letra; pixelSize: 13; letterSpacing: -0.08 }
    }
    component Simbolo: Text {
        font { family: "Material Symbols Rounded"; pixelSize: 18 }
        font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 20 }
        renderType: Text.NativeRendering
    }
}
