// Tipografia Geist (Estilo.fuenteSans / fuenteMono); iconos Material Symbols Rounded; solo colores de Estilo.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Bluetooth
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

// Barra lateral (centro de control): entra por un lado con Super+A y se va con Escape.
// Pagina principal: fecha, botones rapidos, niveles, equipo, calendario, energia y reproductor.
// Subpaginas: Bluetooth, Red y Salida de sonido.
PanelWindow {
    id: barra

    required property var raiz
    required property var ajustes       // comparte No molestar y Modo cafe con la ventana de ajustes

    readonly property bool abierta: raiz.barraAbierta
    property string pagina: "inicio"
    // Subpaginas en ventana flotante (Ajustes > Barra lateral): la barra se queda y la subpagina sale
    // en una tarjeta encima. ventanaPag recuerda cual fue, para no encoger la tarjeta mientras se va.
    readonly property bool flotante: cfg.subpaginas === "flotante"
    property string ventanaPag: "bt"
    property string confirmar: ""        // "reiniciar" o "apagar" esperan un segundo clic
    property bool menuEnergia: false     // el menu pequeno de Energia (estilo "boton")

    // Lado, altura y ancho salen de los ajustes (seccion Barra lateral).
    readonly property var cfg: Estilo.barra
    // Las subpaginas (Bluetooth, Red, Sonido) toman el estilo de los botones rapidos; no se eligen aparte.
    readonly property string estiloPag: ["tarjetas", "burbujas", "pildoras", "lista", "chips", "partidos"].includes(cfg.rapidosDiseno) ? cfg.rapidosDiseno : "tarjetas"
    readonly property bool derecha: cfg.lado !== "izquierda"
    readonly property bool energiaEnBoton: cfg.energia.estilo === "boton" && cfg.secciones.some(s => s.id === "energia" && s.ver)
    anchors.right: derecha
    anchors.left: !derecha
    // La ventana es mas grande que el panel (holgura a cada lado): cuando el rebote lo agranda
    // un poco, no choca con los bordes de la ventana ni se ve cortado.
    readonly property int holgura: 24
    // Con el marco encendido la barra sale de el: su lado de fuera es el borde del marco, con
    // hombros arriba y abajo, y entra deslizandose desde detras del borde (el recorte la tapa ahi).
    // "tapa" es la parte del panel que queda escondida detras del borde para que el rebote no deje
    // un hueco entre el panel y el marco.
    readonly property real g: Estilo.grosorMarco
    readonly property bool enMarco: g > 0
    readonly property real tapa: enMarco ? 40 : 0
    readonly property real hombro: 14
    implicitWidth: cfg.ancho + holgura * 2
    // Alto fijo (toda la pantalla): si la ventana cambiara de alto con cada pagina, niri tendria
    // que reconfigurarla en cada cuadro de la animacion y se veia a saltos. Solo el panel cambia;
    // la mascara hace que el resto no reciba clics.
    implicitHeight: screen ? screen.height : 1080
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "barra"
    WlrLayershell.keyboardFocus: abierta ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    visible: abierta || panel.mostrar > 0.01
    mask: Region { x: panel.x; y: panel.y; width: panel.width; height: panel.height }

    onAbiertaChanged: {
        if (abierta) {
            pagina = "inicio"; confirmar = ""; menuEnergia = false; cpuHist = []; leerRed.running = true; panel.forceActiveFocus();
            leerBrillo();
            if (!clima.temp || Date.now() - climaHora > 1800000) lecturaClima.running = true;
        }
        else if (Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.discovering) Bluetooth.defaultAdapter.discovering = false;
    }
    function cerrar() { raiz.barraAbierta = false }
    function ejecutar(cmd) { Quickshell.execDetached(cmd) }
    function ir(p) {
        if (p !== "inicio") { ventanaPag = p; desplazaF.contentY = 0; }
        pagina = p; menuEnergia = false; btInfo = "";
        if (Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.discovering !== (p === "bt")) Bluetooth.defaultAdapter.discovering = p === "bt";
        if (p === "red") leerRed.running = true;
        if (p === "portapapeles") leerClip.running = true;
    }

    // ---- Portapapeles (cliphist): los ultimos 30. De cada texto se lee el largo real y un trozo
    // (los saltos de linea viajan como \x1e); las imagenes se sacan a archivos para la miniatura.
    property var portapapeles: []
    property string clipCopiado: ""     // id recien copiado: muestra "Copiado" un momento
    Timer { id: tCopiado; interval: 1400; onTriggered: barra.clipCopiado = "" }
    function copiarClip(id) {
        ejecutar(["sh", "-c", "cliphist decode " + id + " | wl-copy"]);
        clipCopiado = id; tCopiado.restart();
    }
    Process {
        id: leerClip
        command: ["sh", "-c", "d=\"$XDG_RUNTIME_DIR\"; rm -f \"$d\"/menisco-barra-clip-*; cliphist list | head -30 | while IFS=\"$(printf '\\t')\" read -r id t; do " +
            "case \"$t\" in \"[[ binary data\"*) cliphist decode \"$id\" </dev/null > \"$d/menisco-barra-clip-$id\"; printf '%s\\timg\\t0\\t%s\\n' \"$id\" \"$t\";; " +
            "*) n=$(cliphist decode \"$id\" </dev/null | tr -d '\\000' | wc -m); printf '%s\\ttxt\\t%s\\t' \"$id\" \"$n\"; cliphist decode \"$id\" </dev/null | tr -d '\\000' | head -c 600 | tr '\\n\\t\\r' '\\036  '; printf '\\n';; esac; done"]
        stdout: StdioCollector {
            onStreamFinished: barra.portapapeles = text.split("\n").filter(l => l).map(l => {
                const p = l.split("\t"), resto = p.slice(3).join(" ");
                if (p[1] === "img") {
                    const m = /(\w+) (\d+)x(\d+) \]\]/.exec(resto);
                    return { id: p[0], img: true, formato: m ? m[1].toUpperCase() : "", ancho: m ? +m[2] : 1, alto: m ? +m[3] : 1 };
                }
                return { id: p[0], img: false, largo: +p[2], texto: resto.replace(/\x1e/g, "\n").trim().replace(/\uFFFD+$/, "").trim() };
            })
        }
    }

    // ---- Red (NetworkManager) ----
    property var cables: []     // [{ dispositivo, conectado, velocidad }]
    property var redesWifi: []  // [{ ssid, senal, segura, activa }]
    property bool hayWifi: false
    Process {
        id: leerRed
        running: true   // al arrancar, para que el boton Red no cambie de color mientras la barra entra
        command: ["sh", "-c", "nmcli -t -f DEVICE,TYPE,STATE device; echo ---; " +
            "for d in /sys/class/net/*; do [ -f $d/speed ] && echo \"$(basename $d):$(cat $d/speed 2>/dev/null)\"; done; echo ---; " +
            "nmcli -t -f ACTIVE,SSID,SIGNAL,SECURITY device wifi list 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [dev, vel, wifi] = text.split("---\n").map(s => (s || "").trim().split("\n").filter(l => l));
                const velocidades = {};
                for (const l of vel) { const [d, s] = l.split(":"); velocidades[d] = parseInt(s); }
                barra.cables = dev.map(l => l.split(":")).filter(c => c[1] === "ethernet")
                    .map(c => ({ dispositivo: c[0], conectado: c[2] === "connected", velocidad: velocidades[c[0]] || 0 }));
                barra.hayWifi = dev.some(l => l.split(":")[1] === "wifi");
                const vistas = {};
                barra.redesWifi = wifi.map(l => l.split(":")).filter(w => w[1] && !vistas[w[1]] && (vistas[w[1]] = true))
                    .map(w => ({ activa: w[0] === "yes", ssid: w[1], senal: parseInt(w[2]) || 0, segura: !!w[3] }));
            }
        }
    }
    property string btInfo: ""          // direccion del dispositivo Bluetooth con la ficha abierta
    property string redPidiendo: ""     // SSID que espera contrasena
    function conectarWifi(ssid, clave) {
        ejecutar(clave ? ["nmcli", "device", "wifi", "connect", ssid, "password", clave] : ["nmcli", "device", "wifi", "connect", ssid]);
        redPidiendo = "";
        releerRed.restart();
    }
    Timer { id: releerRed; interval: 2500; onTriggered: leerRed.running = true }

    // ---- Sonido ----
    readonly property var salida: Pipewire.defaultAudioSink
    readonly property var entrada: Pipewire.defaultAudioSource
    readonly property var salidas: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var apps: Pipewire.nodes.values.filter(n => n.isSink && n.isStream && n.audio)
    // Nombre legible de un flujo de audio: "PipeWire ALSA [sonora]" -> "Sonora".
    function nombreApp(n) {
        const s = n.properties["application.name"] || n.name || "";
        const m = s.match(/\[(.+)\]/);
        const r = m ? m[1] : s;
        return r.charAt(0).toUpperCase() + r.slice(1);
    }
    // Una fila por app aunque abra varios flujos (Sonora abre tres): el deslizador mueve todos.
    readonly property var appsAgrupadas: {
        const g = {};
        for (const n of apps) (g[nombreApp(n)] = g[nombreApp(n)] || []).push(n);
        return Object.keys(g).map(k => ({ nombre: k, nodos: g[k] }));
    }
    PwObjectTracker { objects: [barra.salida, barra.entrada].concat(barra.apps) }
    readonly property string nombreSalida: salida ? (salida.nickname || salida.description || salida.name || "") : ""
    function iconoSalida(n) {
        return /blue|buds|head|auric/i.test((n.name || "") + (n.nickname || n.description || "")) ? "headphones"
             : /hdmi|display/i.test((n.name || "") + (n.nickname || n.description || "")) ? "tv" : "speaker";
    }

    readonly property var reproductor: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    SystemClock { id: reloj; precision: SystemClock.Minutes }

    // ---- Datos en vivo: equipo, bajada de red y tiempo encendido, cada 2 s y solo con la barra abierta ----
    // Lo que no se puede leer queda en -1 y se muestra como "—".
    property real cpuUso: -1
    property real ramUsada: -1          // GB
    property real ramTotal: -1          // GB
    property real gpuTemp: -1
    property real gpuUso: -1            // %
    property real cpuTemp: -1           // grados
    property real cpuW: -1              // vatios (RAPL: diferencia de energia entre lecturas)
    property var raplAntes: null
    property var cpuHist: []            // ultimas 30 lecturas de uso de CPU (un minuto)
    property real uptime: -1            // segundos
    property string bajada: ""          // "2.4 MB/s"
    property var cpuAntes: null
    property var redAntes: null
    Process {
        id: leerEquipo
        command: ["sh", "-c", "head -1 /proc/stat; echo ---; grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; echo ---; tail -n +3 /proc/net/dev; echo ---; " +
                              "nvidia-smi --query-gpu=temperature.gpu,utilization.gpu --format=csv,noheader,nounits 2>/dev/null; echo ---; cat /proc/uptime; echo ---; " +
                              "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name) in k10temp|coretemp|zenpower) cat $h/temp1_input;; esac; done | head -1; echo ---; " +
                              "cat /sys/class/powercap/intel-rapl:0/energy_uj 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [stat, mem, net, gpu, up, ctemp, rapl] = text.split("---\n");
                const n = (stat || "").trim().split(/\s+/).slice(1).map(Number);
                if (n.length > 4) {
                    const total = n.reduce((a, b) => a + b, 0), libre = n[3] + (n[4] || 0);
                    if (barra.cpuAntes && total > barra.cpuAntes[0]) {
                        barra.cpuUso = Math.round(100 * (1 - (libre - barra.cpuAntes[1]) / (total - barra.cpuAntes[0])));
                        barra.cpuHist = barra.cpuHist.concat([barra.cpuUso]).slice(-30);
                    }
                    barra.cpuAntes = [total, libre];
                }
                const kb = k => Number(((mem || "").match(new RegExp(k + ":\\s+(\\d+)")) || [0, 0])[1]);
                barra.ramUsada = kb("MemTotal") > 0 ? (kb("MemTotal") - kb("MemAvailable")) / 1048576 : -1;
                barra.ramTotal = kb("MemTotal") > 0 ? kb("MemTotal") / 1048576 : -1;
                let rx = 0;
                for (const l of (net || "").trim().split("\n")) {
                    const [nombre, datos] = l.split(":");
                    if (!datos || /^(lo|veth|docker|br-|virbr)/.test(nombre.trim())) continue;
                    rx += Number(datos.trim().split(/\s+/)[0]);
                }
                const ahora = Date.now();
                if (barra.redAntes) {
                    const bps = Math.max(0, (rx - barra.redAntes[0]) / ((ahora - barra.redAntes[1]) / 1000));
                    barra.bajada = bps >= 1e6 ? (bps / 1e6).toFixed(1) + " MB/s" : Math.round(bps / 1e3) + " KB/s";
                }
                barra.redAntes = [rx, ahora];
                const g = (gpu || "").trim().split(",").map(parseFloat);
                barra.gpuTemp = isNaN(g[0]) ? -1 : g[0];
                barra.gpuUso = isNaN(g[1]) ? -1 : g[1];
                const ct = parseFloat((ctemp || "").trim());
                barra.cpuTemp = isNaN(ct) ? -1 : Math.round(ct / 1000);
                const er = parseFloat((rapl || "").trim());
                if (isNaN(er)) barra.cpuW = -1;
                else {
                    if (barra.raplAntes && er >= barra.raplAntes[0]) barra.cpuW = (er - barra.raplAntes[0]) / 1e6 / ((ahora - barra.raplAntes[1]) / 1000);
                    barra.raplAntes = [er, ahora];
                }
                const u = parseFloat((up || "").trim());
                barra.uptime = isNaN(u) ? -1 : u;
            }
        }
    }
    Timer { interval: 2000; repeat: true; triggeredOnStart: true; running: barra.abierta; onTriggered: leerEquipo.running = true }
    function duracion(s) {
        if (s < 0) return "—";
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        return d > 0 ? d + " d " + h + " h" : h > 0 ? h + " h " + m + " min" : m + " min";
    }
    function minutos(s) { return Math.floor(s / 60) + ":" + String(Math.floor(s % 60)).padStart(2, "0"); }

    // ---- Clima de afuera (el mismo servicio que el miniwidget de la isla; wttr.in ubica por la IP) ----
    property var clima: ({ temp: "", icono: "partly_cloudy_day", estado: "" })
    property double climaHora: 0
    Process {
        id: lecturaClima
        command: ["curl", "-sf", "--max-time", "10", "https://wttr.in/?format=%t|%x|%C&m&lang=es"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [t, x, c] = text.trim().split("|");
                if (!t || !/°/.test(t)) return;
                const icono = { "o": "clear_day", "m": "partly_cloudy_day", "mm": "cloud", "mmm": "cloud", "=": "foggy",
                                "/": "rainy", "//": "rainy", "///": "rainy", ".": "rainy", "x": "weather_mix",
                                "*": "weather_snowy", "**": "weather_snowy", "*/*": "weather_snowy", "*/": "weather_snowy", "x/": "weather_mix",
                                "/!/": "thunderstorm", "!/": "thunderstorm", "*!*": "thunderstorm" }[x] || "partly_cloudy_day";
                barra.clima = { temp: t.replace("+", "").replace("C", ""), icono: icono, estado: c || "" };
                barra.climaHora = Date.now();
            }
        }
    }

    // ---- Brillo (DDC con ddcutil: solo lo tienen los monitores que lo permiten; sin el, no hay columna) ----
    property string brilloBus: ""       // numero del bus I2C del primer monitor que responde
    property bool brilloBuscado: false
    property real brillo: -1            // 0..1
    property int brilloMax: 100
    property int brilloPendiente: -1
    function leerBrillo() {
        if (!brilloBuscado) { brilloBuscado = true; buscarBrillo.running = true; }
        else if (brilloBus !== "") leerVcp.running = true;
    }
    Process {
        id: buscarBrillo
        command: ["ddcutil", "detect", "--brief"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/\/dev\/i2c-(\d+)/);
                if (m) { barra.brilloBus = m[1]; leerVcp.running = true; }
            }
        }
    }
    Process {
        id: leerVcp
        command: ["ddcutil", "--bus", barra.brilloBus, "getvcp", "10", "--brief"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/VCP 10 C (\d+) (\d+)/);
                if (m && Number(m[2]) > 0) { barra.brilloMax = Number(m[2]); barra.brillo = Number(m[1]) / Number(m[2]); }
                else barra.brillo = -1;
            }
        }
    }
    // DDC es lento (~0.4 s por orden): mientras se arrastra se manda a lo mas una orden cada 450 ms, y al final la ultima.
    function ponerBrillo(v) { brillo = v; brilloPendiente = Math.round(v * brilloMax); if (!envioBrillo.running) envioBrillo.start(); }
    Timer {
        id: envioBrillo; interval: 450
        onTriggered: if (barra.brilloPendiente >= 0) {
            Quickshell.execDetached(["ddcutil", "--bus", barra.brilloBus, "setvcp", "10", String(barra.brilloPendiente), "--noverify"]);
            barra.brilloPendiente = -1;
            envioBrillo.start();
        }
    }

    // ---- Color de la caratula (mismo calculo que la isla). ColorQuantizer solo lee archivos locales. ----
    readonly property string arte: reproductor ? reproductor.trackArtUrl || "" : ""
    property string arteLocal: ""
    onArteChanged: {
        arteLocal = "";
        if (!arte) return;
        if (arte.startsWith("file://")) arteLocal = arte;
        else {
            const destino = Estilo.tmp + "/menisco-arte-" + Qt.md5(arte);
            bajarArte.command = ["sh", "-c", "[ -s \"$2\" ] || curl -sfL --max-time 8 -o \"$2\" \"$1\"", "sh", arte, destino];
            bajarArte.destino = destino;
            bajarArte.running = true;
        }
    }
    Component.onCompleted: arteChanged()
    // Si la cancion cambio mientras bajaba, se baja la nueva.
    Process {
        id: bajarArte; property string destino
        onExited: code => {
            const quiere = barra.arte && !barra.arte.startsWith("file://") ? Estilo.tmp + "/menisco-arte-" + Qt.md5(barra.arte) : "";
            if (quiere && quiere !== destino) { barra.arteChanged(); return; }
            if (code === 0 && quiere) barra.arteLocal = "file://" + destino;
        }
    }
    ColorQuantizer { id: cuantizador; source: barra.arteLocal; depth: 3; rescaleSize: 64 }
    readonly property color colorCaratula: {
        let mejor = null, puntos = -1;
        for (const c of cuantizador.colors) {
            const p = c.hsvSaturation * Math.min(1, c.hsvValue * 2);
            if (p > puntos) { puntos = p; mejor = c; }
        }
        if (!mejor) return Estilo.acento;
        if (mejor.hsvSaturation < 0.08) return Qt.hsva(0, 0, 0.65, 1);
        return Qt.hsva(mejor.hsvHue, Math.min(mejor.hsvSaturation, 0.85), Math.max(mejor.hsvValue, 0.75), 1);
    }
    // La posicion de MPRIS no avanza sola: se pide una vez por segundo mientras suena y la barra esta abierta.
    Timer { interval: 1000; repeat: true; running: barra.abierta && !!barra.reproductor && barra.reproductor.isPlaying; onTriggered: barra.reproductor.positionChanged() }

    // ---- Acciones de energia (las de siempre; reiniciar y apagar piden un segundo clic) ----
    function accionEnergia(id) {
        if ((id === "reiniciar" || id === "apagar") && confirmar !== id) { confirmar = id; return; }
        menuEnergia = false; confirmar = "";
        cerrar();
        if (id === "bloquear") raiz.bloquear();
        else if (id === "salir") raiz.pedirSalir();
        else if (id === "reiniciar") ejecutar(["systemctl", "reboot"]);
        else ejecutar(["systemctl", "poweroff"]);
    }
    readonly property var accionesEnergia: [
        { id: "bloquear", icono: "lock", texto: "Bloquear" },
        { id: "salir", icono: "logout", texto: "Salir" },
        { id: "reiniciar", icono: "restart_alt", texto: "Reiniciar" },
        { id: "apagar", icono: "power_settings_new", texto: "Apagar" }
    ]

    // ---- Panel ----
    // Hombros del marco: curvas que funden el panel con el borde arriba y abajo.
    Repeater {
        model: barra.enMarco ? [0, 1] : []
        Shape {
            required property int modelData        // 0 arriba, 1 abajo
            readonly property real s: barra.hombro
            width: s; height: s
            x: barra.derecha ? barra.width - barra.g - s : barra.g
            y: modelData === 0 ? panel.y - s : panel.y + panel.height
            opacity: Math.min(1, panel.mostrar * 3)
            preferredRendererType: Shape.CurveRenderer
            transform: Scale { xScale: barra.derecha ? 1 : -1; yScale: modelData === 0 ? 1 : -1; origin.x: s / 2; origin.y: s / 2 }
            ShapePath {
                fillColor: Estilo.fondo; strokeWidth: -1
                PathSvg { path: `M${barra.hombro} 0Q${barra.hombro} ${barra.hombro} 0 ${barra.hombro}H${barra.hombro}Z` }
            }
        }
    }
    Item {
        id: recorte
        anchors { fill: parent; rightMargin: barra.derecha ? barra.g : 0; leftMargin: barra.derecha ? 0 : barra.g }
        clip: barra.enMarco
    Rectangle {
        id: panel
        // Alto = pagina visible; se anima al cambiar de pagina. Si no cabe en la pantalla, la pagina se desplaza.
        readonly property real altoPagina: [pInicio, pBt, pRed, pSonido, pClip].find(p => p.activa)?.implicitHeight ?? 0
        property real alto: 28 + (barra.flotante && barra.pagina !== "inicio" ? Math.max(altoPagina, Math.min(360, ventanaSub.pedido)) : altoPagina)
        // Solo al cambiar de pagina: al abrir, el alto ya debe ser el final (si no, se ve crecer).
        Behavior on alto { enabled: panel.mostrar > 0.99; NumberAnimation { duration: Estilo.t(300); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
        // Margenes de arriba y abajo segun la altura elegida (abajo deja sitio al dock).
        readonly property real maxAlto: barra.cfg.altura === "arriba" ? parent.height - (barra.enMarco ? 78 : 56) - 96
                                      : barra.cfg.altura === "abajo" ? parent.height - 96 - barra.holgura
                                      : parent.height - barra.holgura * 2
        width: barra.cfg.ancho + barra.tapa
        height: Math.max(0, Math.min(alto, maxAlto))
        x: barra.enMarco ? (barra.derecha ? parent.width - barra.cfg.ancho : -barra.tapa)
         : barra.derecha ? parent.width - width - (barra.holgura - 14) : barra.holgura - 14
        // Arriba: bajo la isla (con marco, bajo la esquina). Abajo: sobre el dock. Centro: al medio.
        y: barra.cfg.altura === "arriba" ? (barra.enMarco ? 78 : 56)
         : barra.cfg.altura === "abajo" ? parent.height - height - 96
         : (parent.height - height) / 2
        radius: barra.enMarco ? 0 : 22
        // Con marco: solo redondas las esquinas de dentro.
        topLeftRadius: barra.enMarco && !barra.derecha ? 0 : 22
        bottomLeftRadius: barra.enMarco && !barra.derecha ? 0 : 22
        topRightRadius: barra.enMarco && barra.derecha ? 0 : 22
        bottomRightRadius: barra.enMarco && barra.derecha ? 0 : 22
        color: Estilo.fondo
        border.color: Estilo.borde
        border.width: barra.enMarco ? 0 : 1
        clip: true
        // Apertura: llega desde el lado recorriendo solo 48 px, crece desde 0.92 con el
        // borde de fuera como eje, y aparece con fundido; el rebote cabe en la holgura de la ventana.
        // Cierre: corto y sin rebote. "mostrar" va de 0 a 1 y de ella sale todo.
        property real mostrar: 0
        states: State { name: "abierta"; when: barra.abierta; PropertyChanges { target: panel; mostrar: 1 } }
        transitions: [
            Transition { to: "abierta"; NumberAnimation { property: "mostrar"; duration: Estilo.t(560); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaRebote } },
            // Cierre: arranca de inmediato y frena al final; el fundido acompana todo el recorrido.
            Transition { from: "abierta"; NumberAnimation { property: "mostrar"; duration: Estilo.t(300); easing.type: Easing.OutCubic } }
        ]
        opacity: barra.enMarco ? (mostrar > 0.01 ? 1 : 0) : barra.abierta ? Math.min(1, mostrar * 2.2) : mostrar
        transformOrigin: barra.derecha ? Item.Right : Item.Left
        scale: barra.enMarco ? 1 : 0.92 + 0.08 * mostrar
        transform: Translate { x: (1 - panel.mostrar) * (barra.enMarco ? barra.cfg.ancho + 10 : 48) * (barra.derecha ? 1 : -1) }
        focus: barra.abierta
        Keys.onEscapePressed: {
            if (barra.menuEnergia) { barra.menuEnergia = false; barra.confirmar = ""; }
            else barra.pagina === "inicio" ? barra.cerrar() : barra.ir("inicio");
        }

        // Paginas: entran deslizandose desde el lado hacia el que se navega.
        Flickable {
            id: desplaza
            anchors { fill: parent; margins: 14; rightMargin: 14 + (barra.derecha ? barra.tapa : 0); leftMargin: 14 + (barra.derecha ? 0 : barra.tapa) }
            contentWidth: width; contentHeight: cuerpo.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick
            interactive: contentHeight > height + 1
            Item {
                id: cuerpo
                width: desplaza.width; height: panel.altoPagina

            Pagina {
                id: pInicio
                activa: barra.pagina === "inicio" || barra.flotante
                lado: -1
                spacing: 10

                // Encabezado: el dia en grande, el dia de la semana y el mes, y a la derecha Ajustes (y Energia).
                Item {
                    width: parent.width; height: 66
                    Texto {
                        id: diaGrande
                        anchors.verticalCenter: parent.verticalCenter
                        text: reloj.date.getDate()
                        font { family: Estilo.fuenteSerif; pixelSize: 60; weight: Font.Normal; letterSpacing: -1 }
                    }
                    Column {
                        anchors { left: diaGrande.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        spacing: 2
                        Texto { text: Qt.locale("es_MX").toString(reloj.date, "dddd"); font { pixelSize: 15; weight: Font.DemiBold } }
                        Texto { text: Qt.locale("es_MX").toString(reloj.date, "MMMM yyyy"); color: Estilo.texto2; font.pixelSize: 13 }
                    }
                    Row {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 8
                        BotonCuadro { icono: "tune"; onPulsado: { barra.cerrar(); barra.raiz.abrirAjustes(); } }
                        BotonCuadro { visible: barra.energiaEnBoton; icono: "power_settings_new"; onPulsado: { barra.confirmar = ""; barra.menuEnergia = true; } }
                    }
                }
                // Clima de afuera y tiempo encendido.
                Item {
                    id: linea
                    width: parent.width; height: 20
                    readonly property real reservado: iconoClima.width + temp.implicitWidth + punto.implicitWidth + encendido.implicitWidth + tiempo.implicitWidth + 7 * 6
                    Row {
                        spacing: 6
                        Simbolo { id: iconoClima; anchors.verticalCenter: parent.verticalCenter; text: barra.clima.icono; relleno: 0; font.pixelSize: 16; color: Estilo.texto2 }
                        TextoVivo { id: temp; anchors.verticalCenter: parent.verticalCenter; text: barra.clima.temp || "—"; font.pixelSize: 13 }
                        TextoVivo {
                            id: estado; anchors.verticalCenter: parent.verticalCenter
                            text: barra.clima.estado; color: Estilo.texto2; font.pixelSize: 13
                            limite: Math.max(0, linea.width - linea.reservado)
                            visible: text !== ""
                        }
                        Texto { id: punto; anchors.verticalCenter: parent.verticalCenter; text: "·"; color: Estilo.texto3; font.pixelSize: 13 }
                        Texto { id: encendido; anchors.verticalCenter: parent.verticalCenter; text: "Encendido"; color: Estilo.texto2; font.pixelSize: 13 }
                        TextoVivo { id: tiempo; anchors.verticalCenter: parent.verticalCenter; text: barra.duracion(barra.uptime); font { family: Estilo.fuenteMono; pixelSize: 13 } }
                    }
                }

                // Secciones visibles en el orden elegido en los ajustes.
                Repeater {
                    model: barra.cfg.secciones.filter(s => s.ver)
                    delegate: Loader {
                        required property var modelData
                        width: pInicio.width
                        // Oculto se sale de la columna y no deja hueco (sin musica, la tarjeta no ocupa nada).
                        visible: modelData.id === "musica" ? !!barra.reproductor : modelData.id === "energia" ? barra.cfg.energia.estilo !== "boton" : true
                        sourceComponent: ({ rapidos: cRapidos, niveles: cNiveles, equipo: cEquipo, musica: cMusica, calendario: cCalendario, energia: cEnergia })[modelData.id] ?? null
                    }
                }
            }

            Pagina {
                id: pBt
                parent: barra.flotante ? cuerpoF : cuerpo
                activa: barra.pagina === "bt"
                Volver { text: "Bluetooth" }
                Interruptor {
                    icono: "bluetooth"; titulo: "Bluetooth"; clave: "bt"
                    activa: Bluetooth.defaultAdapter ? Bluetooth.defaultAdapter.enabled : false
                    onPulsado: Estilo.bluetooth(Bluetooth.defaultAdapter, !activa)
                }
                Encabezado { text: "Mis dispositivos"; visible: Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled }
                Grupo {
                    Repeater {
                        model: Bluetooth.devices.values.filter(d => d.paired && Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled)
                        delegate: FilaBt {
                            required property var modelData
                            dispositivo: modelData
                        }
                    }
                }
                // Burbujas y chips: la ficha va debajo del grupo (cada pieza es pequena).
                FichaBt {
                    width: parent.width
                    dispositivo: Bluetooth.devices.values.find(d => d.address === barra.btInfo) ?? null
                    abierta: (barra.estiloPag === "burbujas" || barra.estiloPag === "chips") && !!dispositivo
                    onConectar: {
                        const d = dispositivo; if (!d) return;
                        if (d.state === BluetoothDeviceState.Connected) d.disconnect(); else d.connect();
                    }
                }
                Encabezado { text: "Buscando cerca…"; visible: Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled }
                Grupo {
                    Repeater {
                        model: Bluetooth.devices.values.filter(d => !d.paired && d.name && Bluetooth.defaultAdapter && Bluetooth.defaultAdapter.enabled).slice(0, 6)
                        delegate: Fila {
                            required property var modelData
                            icono: "devices_other"; titulo: modelData.name; clave: "bt"
                            detalle: modelData.pairing ? "Emparejando…" : "Toca para emparejar"
                            ocupado: modelData.pairing
                            tenue: true
                            onPulsada: { modelData.trusted = true; modelData.pair(); }
                        }
                    }
                }
            }

            Pagina {
                id: pRed
                parent: barra.flotante ? cuerpoF : cuerpo
                activa: barra.pagina === "red"
                Volver { text: "Red" }
                Grupo {
                    Repeater {
                        model: barra.cables
                        delegate: Fila {
                            required property var modelData
                            icono: "lan"; titulo: "Cable (" + modelData.dispositivo + ")"
                            detalle: modelData.conectado ? "Conectado" + (modelData.velocidad > 0 ? " · " + (modelData.velocidad >= 1000 ? modelData.velocidad / 1000 + " Gb/s" : modelData.velocidad + " Mb/s") : "") : "Desconectado"
                            marcada: modelData.conectado; clave: "red"
                        }
                    }
                }
                Encabezado { text: "Wi-Fi" }
                Texto {
                    visible: !barra.hayWifi
                    width: parent.width; wrapMode: Text.Wrap; color: Estilo.texto2; font.pixelSize: 12; leftPadding: 8; rightPadding: 8
                    text: "Este equipo no tiene Wi-Fi."
                }
                Grupo {
                    Repeater {
                        model: barra.hayWifi ? barra.redesWifi.slice(0, 10) : []
                        delegate: Fila {
                            required property var modelData
                            icono: modelData.senal > 66 ? "network_wifi" : modelData.senal > 33 ? "network_wifi_2_bar" : "network_wifi_1_bar"
                            titulo: modelData.ssid
                            detalle: modelData.activa ? "Conectada" : modelData.segura ? "Protegida" : "Abierta"
                            marcada: modelData.activa; clave: "red"
                            onPulsada: if (!modelData.activa) { if (modelData.segura) barra.redPidiendo = modelData.ssid; else barra.conectarWifi(modelData.ssid, ""); }
                        }
                    }
                }
                // La contrasena va debajo de la lista (no dentro de la fila): en burbujas y chips la fila es pequena.
                Rectangle {
                    visible: barra.redPidiendo !== ""
                    width: parent.width; height: visible ? 38 : 0; radius: 12; color: Estilo.hundido
                    TextInput {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: Estilo.texto; font { family: Estilo.fuenteSans; pixelSize: 13 }
                        focus: parent.visible
                        onAccepted: barra.conectarWifi(barra.redPidiendo, text)
                        Texto { visible: !parent.text; text: "Contraseña de " + barra.redPidiendo + " y Enter"; color: Estilo.texto3; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
            }

            Pagina {
                id: pClip
                parent: barra.flotante ? cuerpoF : cuerpo
                activa: barra.pagina === "portapapeles"
                spacing: 8
                Volver { text: "Portapapeles" }
                Texto {
                    visible: !barra.portapapeles.length
                    width: parent.width; wrapMode: Text.Wrap; color: Estilo.texto2; font.pixelSize: 13; leftPadding: 8
                    text: "Todavía no hay nada copiado."
                }
                Repeater {
                    model: barra.portapapeles
                    delegate: TarjetaClip { required property var modelData; dato: modelData }
                }
            }

            Pagina {
                id: pSonido
                parent: barra.flotante ? cuerpoF : cuerpo
                activa: barra.pagina === "sonido"
                Volver { text: "Salida de sonido" }
                Grupo {
                    Repeater {
                        model: barra.salidas
                        delegate: Fila {
                            required property var modelData
                            icono: barra.iconoSalida(modelData)
                            titulo: modelData.nickname || modelData.description || modelData.name
                            detalle: ""
                            marcada: barra.salida === modelData
                            onPulsada: Pipewire.preferredDefaultAudioSink = modelData
                        }
                    }
                }
                Encabezado { text: "Apps"; visible: barra.appsAgrupadas.length > 0 }
                Column {
                    width: parent.width
                    spacing: 8
                    Repeater {
                        model: barra.appsAgrupadas
                        delegate: Nivel {
                            required property var modelData
                            etiqueta: modelData.nombre
                            valor: modelData.nodos[0].audio ? Math.min(1, modelData.nodos[0].audio.volume) : 0
                            onCambiar: v => modelData.nodos.forEach(n => { if (n.audio) n.audio.volume = v; })
                        }
                    }
                }
            }
            }
        }

        // Ventana flotante de una subpagina: el resto de la barra se oscurece; clic fuera, la X o Escape la cierran.
        Item {
            id: capaSub
            readonly property bool abierta: barra.flotante && barra.pagina !== "inicio"
            property real salir: abierta ? 1 : 0
            Behavior on salir { NumberAnimation { duration: Estilo.t(capaSub.abierta ? 380 : 200); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
            anchors { fill: parent; rightMargin: barra.derecha ? barra.tapa : 0; leftMargin: barra.derecha ? 0 : barra.tapa }
            z: 19; visible: salir > 0.01
            Rectangle { anchors.fill: parent; radius: panel.radius; color: "#000000"; opacity: 0.6 * capaSub.salir }
            MouseArea { anchors.fill: parent; enabled: capaSub.abierta; hoverEnabled: true; onClicked: barra.ir("inicio"); onWheel: w => w.accepted = true }
            Rectangle {
                id: ventanaSub
                readonly property real pedido: 28 + (({ bt: pBt, red: pRed, sonido: pSonido, portapapeles: pClip })[barra.ventanaPag]?.implicitHeight ?? 0)
                property real alto: pedido
                Behavior on alto { enabled: capaSub.salir > 0.99; NumberAnimation { duration: Estilo.t(300); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                x: 10; width: parent.width - 20
                height: Math.min(alto, Math.max(parent.height * 0.75, Math.min(340, parent.height - 20)))      // siempre asoma la barra detras
                y: (parent.height - height) / 2      // siempre al medio de la barra
                radius: 18; color: Estilo.fondo; border.width: 1; border.color: Qt.alpha(Estilo.texto, 0.24)
                opacity: Math.min(1, capaSub.salir * 1.6)
                transform: Scale {
                    origin.x: ventanaSub.width / 2; origin.y: ventanaSub.height / 2
                    xScale: 0.88 + 0.12 * capaSub.salir; yScale: xScale
                }
                MouseArea { anchors.fill: parent }
                Flickable {
                    id: desplazaF
                    anchors { fill: parent; margins: 14 }
                    contentWidth: width; contentHeight: ventanaSub.pedido - 28
                    clip: true; boundsBehavior: Flickable.StopAtBounds
                    flickableDirection: Flickable.VerticalFlick; interactive: contentHeight > height + 1
                    Item { id: cuerpoF; width: desplazaF.width; height: desplazaF.contentHeight }
                }
            }
        }

        // Menu de Energia (estilo "boton"): el resto de la barra se oscurece; clic fuera o Escape lo cierra.
        Item {
            id: capaEnergia
            anchors.fill: parent; z: 20
            visible: opacity > 0.01
            opacity: barra.menuEnergia ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Estilo.t(180); easing.type: Easing.OutCubic } }
            Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.55 }
            MouseArea { anchors.fill: parent; enabled: barra.menuEnergia; onClicked: { barra.menuEnergia = false; barra.confirmar = ""; } }
            Rectangle {
                width: 200; height: colMenu.implicitHeight + 16; radius: 16
                color: Estilo.tarjeta; border.width: 1; border.color: Estilo.borde
                x: parent.width - width - 14 - (barra.derecha ? barra.tapa : 0)
                y: 80
                Column {
                    id: colMenu
                    x: 8; y: 8; width: parent.width - 16
                    Repeater {
                        model: barra.accionesEnergia
                        delegate: Rectangle {
                            id: filaMenu
                            required property var modelData
                            readonly property bool peligro: modelData.id === "apagar" || barra.confirmar === modelData.id
                            width: colMenu.width; height: 40; radius: 10
                            color: zonaMenu.containsMouse ? Estilo.realce : Estilo.nada
                            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                            Simbolo { id: icMenu; x: 10; anchors.verticalCenter: parent.verticalCenter; text: filaMenu.modelData.icono; font.pixelSize: 18; color: filaMenu.peligro ? Estilo.peligro : Estilo.texto }
                            Texto {
                                anchors { left: icMenu.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                text: barra.confirmar === filaMenu.modelData.id ? "¿Seguro?" : filaMenu.modelData.texto
                                color: filaMenu.peligro ? Estilo.peligro : Estilo.texto; font.pixelSize: 15
                            }
                            MouseArea { id: zonaMenu; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.accionEnergia(filaMenu.modelData.id) }
                        }
                    }
                }
            }
        }
    }
    }

    // Icono y tipo de un dispositivo Bluetooth (por el icono que anuncia BlueZ).
    function iconoBt(d) {
        const i = d && d.icon ? d.icon : "";
        return i.includes("headset") || i === "audio-headphones" ? "headphones" : i.includes("audio") ? "speaker"
             : i.includes("input-gaming") ? "sports_esports" : i.includes("input-keyboard") ? "keyboard"
             : i.includes("input-mouse") ? "mouse" : i.includes("phone") ? "smartphone" : "devices_other";
    }
    function tipoBt(d) {
        return ({ headphones: "Auriculares", speaker: "Altavoz", sports_esports: "Mando", keyboard: "Teclado",
                  mouse: "Ratón", smartphone: "Teléfono" })[iconoBt(d)] ?? "Dispositivo";
    }
    // Chips: reparte los hijos del Flow en renglones (por su ancho natural) y estira los de cada
    // renglon a partes iguales hasta llenar el ancho. El Flow los coloca; aqui solo se da el ancho
    // (medio pixel de holgura, o el ultimo saltaria de renglon por redondeo).
    function justificar(fl) {
        if (!fl || fl.width <= 0) return;
        const W = fl.width, s = fl.spacing, items = [];
        for (let i = 0; i < fl.children.length; i++) {
            const c = fl.children[i];
            if (c.natural !== undefined && c.natural > 0 && c.visible) items.push(c);
        }
        let fila = [], suma = 0;
        const cerrar = () => {
            if (!fila.length) return;
            const sobra = Math.max(0, W - suma - s * (fila.length - 1) - 0.5) / fila.length;
            fila.forEach(c => c.ancho = Math.min(c.natural, W) + sobra);
            fila = []; suma = 0;
        };
        for (const c of items) {
            const w = Math.min(c.natural, W);
            if (fila.length && suma + s * fila.length + w > W) cerrar();
            fila.push(c); suma += w;
        }
        cerrar();
    }

    // ---- Secciones de la pagina principal (se ordenan y ocultan desde los ajustes) ----
    // Que hace cada boton rapido; los ids son los que se eligen en los ajustes.
    function rapido(id) {
        const bt = Bluetooth.defaultAdapter, btOn = bt ? bt.enabled : false;
        const conectado = Bluetooth.devices.values.find(d => d.connected);
        const cable = cables.some(c => c.conectado), wifi = redesWifi.find(w => w.activa);
        const m = (s) => String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0");
        switch (id) {
        // Red no alterna: apagar la red te dejaria sin conexion; la tarjeta entera abre su subpagina.
        case "red": return { icono: cable ? "lan" : "wifi", titulo: "Red", flecha: true, activa: cable || !!wifi,
                             detalle: cable ? "Cable" + (bajada ? " · ↓ " + bajada : "") : wifi ? wifi.ssid + (bajada ? " · ↓ " + bajada : "") : "Sin conexión",
                             fn: () => ir("red"), abrir: () => ir("red") };
        case "bt": return { icono: "bluetooth", titulo: "Bluetooth", flecha: true, activa: btOn,
                            detalle: !btOn ? "Apagado" : conectado ? conectado.name + (conectado.batteryAvailable ? " · " + Math.round(conectado.battery * 100) + " %" : "") : "Encendido",
                            fn: () => Estilo.bluetooth(bt, !btOn), abrir: () => ir("bt") };
        case "dnd": return { icono: "dark_mode", titulo: "No molestar", activa: ajustes.noMolestar,
                             detalle: ajustes.noMolestar ? "Activado" : "Apagado", fn: () => Estilo.ponerNoMolestar(!ajustes.noMolestar) };
        case "cafe": return { icono: "coffee", titulo: "Modo café", activa: ajustes.cafe,
                              detalle: ajustes.cafe ? "Sin suspender" : "Apagado", fn: () => ajustes.cafe = !ajustes.cafe };
        // accion: no se enciende ni se apaga (en la lista no lleva interruptor).
        case "captura": return { icono: "screenshot_region", titulo: "Captura", activa: false, detalle: "Elegir zona", accion: true,
                                 fn: () => { cerrar(); ejecutar(["sh", "-c", "sleep 0.5; qs -p '" + Estilo.carpeta + "' ipc call captura abrir zona"]); } };
        case "isla": return { icono: "pill", titulo: "Isla", activa: raiz.islaVisible, detalle: raiz.islaVisible ? "Visible" : "Oculta",
                              fn: () => raiz.islaVisible = !raiz.islaVisible };
        case "vidrio": return { icono: "water_drop", titulo: "Liquid glass", activa: ajustes.vidrio, detalle: ajustes.vidrio ? "Activado" : "Apagado",
                                fn: () => ajustes.alternarVidrio(!ajustes.vidrio) };
        case "grabar": return { icono: raiz.grabando ? "stop_circle" : "videocam", titulo: raiz.grabando ? "Grabando" : "Grabar pantalla",
                                activa: raiz.grabando, detalle: raiz.grabando ? m(raiz.segundosGrabando) : "Con sonido",
                                fn: () => { if (!raiz.grabando) cerrar(); raiz.alternarGrabacion(); } };
        case "juego": return { icono: "sports_esports", titulo: "Modo juego", activa: raiz.modoJuego,
                               detalle: raiz.modoJuego ? "Sin animaciones" : "Apagado", fn: () => raiz.alternarModoJuego() };
        case "sonido": { const mu = !!(salida && salida.audio && salida.audio.muted);
            return { icono: mu ? "volume_off" : "volume_up", titulo: "Silenciar", activa: mu, detalle: mu ? "Sin sonido" : "Sonando",
                     fn: () => { if (salida && salida.audio) salida.audio.muted = !mu; } }; }
        case "mic": { const mu = !!(entrada && entrada.audio && entrada.audio.muted);
            return { icono: mu ? "mic_off" : "mic", titulo: "Micrófono", activa: !mu, detalle: mu ? "Silenciado" : "Escuchando",
                     fn: () => { if (entrada && entrada.audio) entrada.audio.muted = !mu; } }; }
        case "nocturna": return { icono: "nightlight", titulo: "Luz nocturna", activa: luzNocturna.running,
                                  detalle: luzNocturna.running ? "Tonos cálidos" : "Apagada", fn: () => luzNocturna.running = !luzNocturna.running };
        case "perfil": { const p = ({ performance: ["Rendimiento", "speed"], balanced: ["Equilibrado", "balance"], "power-saver": ["Ahorro", "eco"] })[perfilEnergia] || ["Energía", "bolt"];
            return { icono: p[1], titulo: "Perfil", activa: perfilEnergia === "performance", detalle: p[0],
                     fn: () => { const s = ({ balanced: "performance", performance: "power-saver" })[perfilEnergia] || "balanced";
                                 perfilEnergia = s; ejecutar(["powerprofilesctl", "set", s]); } }; }
        case "cronometro": return { icono: "timer_play", titulo: "Cronómetro", activa: raiz.cronometroInicio > 0,
                                    detalle: raiz.cronometroInicio > 0 ? m(raiz.cronometroSegundos) : "En la isla", fn: () => raiz.alternarCronometro() };
        case "color": return { icono: "colorize", titulo: "Tomar color", activa: false, detalle: "Copia el código", accion: true,
                               fn: () => { cerrar(); ejecutar(["sh", "-c", "sleep 0.5; c=$(niri msg pick-color | grep -o '#[0-9a-fA-F]\\{6\\}'); [ -n \"$c\" ] && wl-copy \"$c\""]); } };
        case "portapapeles": return { icono: "content_paste", titulo: "Portapapeles", activa: false, detalle: "Historial", flecha: true,
                                      fn: () => ir("portapapeles"), abrir: () => ir("portapapeles") };
        case "fondo": return { icono: "wallpaper", titulo: "Fondo", activa: false, detalle: "Siguiente", accion: true, fn: () => ejecutar(Estilo.comandoSiguienteFondo) };
        case "bloquear": return { icono: "lock", titulo: "Bloquear", activa: false, detalle: "Pantalla", accion: true, fn: () => { cerrar(); raiz.bloquear(); } };
        case "ajustes": return { icono: "tune", titulo: "Ajustes", activa: false, detalle: "Menisco", accion: true, fn: () => { cerrar(); raiz.abrirAjustes(); } };
        }
        return null;
    }
    // Luz nocturna: wlsunset con las dos temperaturas casi iguales, asi queda calido a cualquier hora.
    Process { id: luzNocturna; command: ["wlsunset", "-t", "4500", "-T", "4501", "-S", "06:00", "-s", "18:00"] }
    // Perfil de energia (power-profiles-daemon): se lee al abrir la barra.
    property string perfilEnergia: ""
    Process {
        id: leerPerfil
        command: ["powerprofilesctl", "get"]
        running: barra.abierta
        stdout: StdioCollector { onStreamFinished: barra.perfilEnergia = text.trim() }
    }

    // Botones rapidos: seis disenos a elegir en Ajustes > Barra lateral (rapidosDiseno). Todos leen
    // barra.rapido(id). Donde la flecha no se ve (burbujas, chips), el clic derecho abre la pagina
    // de Red o Bluetooth; en la lista, esas dos filas abren su pagina y las demas llevan interruptor.
    Component {
        id: cRapidos
        Item {
            width: parent.width
            height: disenoRapidos.item ? disenoRapidos.item.implicitHeight : 0
            Loader {
                id: disenoRapidos
                width: parent.width
                sourceComponent: ({ tarjetas: cRapTarjetas, burbujas: cRapBurbujas, pildoras: cRapPildoras, lista: cRapLista,
                                    chips: cRapChips, partidos: cRapPartidos })[barra.cfg.rapidosDiseno] ?? cRapTarjetas
            }
        }
    }
    // Tarjetas (el de siempre): cuadro de color con el icono, nombre y estado.
    Component {
        id: cRapTarjetas
        Grid {
            id: botones
            columns: 2; spacing: 8
            readonly property real ancho: (width - 8) / 2
            Repeater {
                model: barra.cfg.rapidos
                delegate: Rapido {
                    required property string modelData
                    readonly property var info: barra.rapido(modelData) || ({})
                    width: botones.ancho
                    icono: info.icono || ""; titulo: info.titulo || ""; detalle: info.detalle || ""
                    activa: !!info.activa; flecha: !!info.flecha; clave: modelData
                    onPulsado: if (info.fn) info.fn()
                    onAbrir: if (info.abrir) info.abrir()
                }
            }
        }
    }
    // A · Burbujas: circulos de 54 px con el nombre debajo; encendido, el circulo toma su color.
    Component {
        id: cRapBurbujas
        Grid {
            id: gBu
            columns: 4; columnSpacing: 6; rowSpacing: 12
            readonly property real celda: (width - 3 * columnSpacing) / 4
            Repeater {
                model: barra.cfg.rapidos
                delegate: Item {
                    id: bu
                    required property string modelData
                    readonly property var info: barra.rapido(modelData) || ({})
                    readonly property color tono: Estilo.ios(modelData)
                    width: gBu.celda; height: 54 + 7 + nombreBu.implicitHeight
                    Rectangle {
                        id: circuloBu
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 54; height: 54; radius: 27
                        color: bu.info.activa ? (zonaBu.containsMouse ? Estilo.aclarar(bu.tono) : bu.tono) : zonaBu.containsMouse ? Estilo.realce : Estilo.hover
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                        scale: zonaBu.pressed ? 0.9 : 1
                        Behavior on scale { NumberAnimation { duration: Estilo.t(zonaBu.pressed ? 80 : 360); easing.type: zonaBu.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2) } }
                        Simbolo { anchors.centerIn: parent; text: bu.info.icono || ""; relleno: bu.info.activa ? 1 : 0; font.pixelSize: 22; color: bu.info.activa ? Estilo.sobreIos(bu.modelData) : Estilo.texto }
                    }
                    Texto {
                        id: nombreBu
                        anchors { top: circuloBu.bottom; topMargin: 7 }
                        width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                        text: bu.info.titulo || ""; font.pixelSize: 12
                        color: bu.info.activa ? Estilo.texto : Estilo.texto2
                    }
                    MouseArea {
                        id: zonaBu
                        anchors.fill: circuloBu
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: m => { if (m.button === Qt.RightButton) { if (bu.info.abrir) bu.info.abrir(); } else if (bu.info.fn) bu.info.fn(); }
                    }
                }
            }
        }
    }
    // B · Pildoras: encendida, la pildora entera toma su color; Red y Bluetooth llevan un tramo
    // aparte con la flecha que abre su pagina.
    Component {
        id: cRapPildoras
        Grid {
            id: gPi
            columns: 2; spacing: 8
            readonly property real ancho: (width - 8) / 2
            Repeater {
                model: barra.cfg.rapidos
                delegate: Rectangle {
                    id: pi
                    required property string modelData
                    readonly property var info: barra.rapido(modelData) || ({})
                    readonly property color tono: Estilo.ios(modelData)
                    readonly property color tinta: info.activa ? Estilo.sobreIos(modelData) : Estilo.texto
                    width: gPi.ancho; height: 54; radius: 27
                    color: info.activa ? (zonaPi.containsMouse ? Estilo.aclarar(tono) : tono) : zonaPi.containsMouse ? Estilo.realce : Estilo.hover
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                    Simbolo { id: iconoPi; x: 15; anchors.verticalCenter: parent.verticalCenter; text: pi.info.icono || ""; relleno: pi.info.activa ? 1 : 0; font.pixelSize: 20; color: pi.tinta }
                    Column {
                        anchors { left: iconoPi.right; leftMargin: 10; right: tramoPi.visible ? tramoPi.left : parent.right; rightMargin: tramoPi.visible ? 4 : 12; verticalCenter: parent.verticalCenter }
                        Texto { width: parent.width; elide: Text.ElideRight; text: pi.info.titulo || ""; font.pixelSize: 13; font.weight: Font.DemiBold; color: pi.tinta }
                        TextoVivo { limite: parent.width; text: pi.info.detalle || ""; font.pixelSize: 12; color: pi.info.activa ? Qt.alpha(pi.tinta, 0.78) : Estilo.texto2 }
                    }
                    MouseArea { id: zonaPi; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (pi.info.fn) pi.info.fn() }
                    Item {
                        id: tramoPi
                        visible: !!pi.info.flecha
                        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                        width: 34
                        Rectangle { width: 1; height: parent.height; color: pi.info.activa ? Qt.alpha(pi.tinta, 0.25) : Estilo.linea }
                        Simbolo { anchors.centerIn: parent; text: "chevron_right"; font.pixelSize: 18; color: pi.info.activa ? pi.tinta : zonaFPi.containsMouse ? Estilo.texto : Estilo.texto2 }
                        MouseArea { id: zonaFPi; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (pi.info.abrir) pi.info.abrir() }
                    }
                }
            }
        }
    }
    // C · Lista: una tarjeta con filas, como Ajustes del iPhone. Red y Bluetooth dicen su estado y
    // abren su pagina; Captura (una accion) dice que hace; las demas llevan interruptor.
    Component {
        id: cRapLista
        ClippingRectangle {
            id: tarjetaLista
            implicitHeight: colLista.height
            radius: 16; color: Estilo.tarjeta
            Column {
                id: colLista
                width: tarjetaLista.width   // dentro de ClippingRectangle, parent no es la tarjeta
                Repeater {
                    model: barra.cfg.rapidos
                    delegate: Item {
                        id: fl
                        required property string modelData
                        required property int index
                        readonly property var info: barra.rapido(modelData) || ({})
                        readonly property bool interruptor: !info.flecha && !info.accion
                        width: colLista.width; height: 48
                        Rectangle { anchors.fill: parent; color: zonaFl.containsMouse ? Estilo.realce : "transparent"; Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } } }
                        Rectangle { visible: fl.index > 0; width: parent.width; height: 1; color: Estilo.linea }
                        Rectangle {
                            id: cuadroFl
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            width: 28; height: 28; radius: 8; color: Estilo.ios(fl.modelData)
                            Simbolo { anchors.centerIn: parent; text: fl.info.icono || ""; font.pixelSize: 17; color: Estilo.sobreIos(fl.modelData) }
                        }
                        Texto {
                            anchors { left: cuadroFl.right; leftMargin: 12; right: ladoFl.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            text: fl.info.titulo || ""; font.pixelSize: 14; font.weight: Font.Medium; elide: Text.ElideRight
                        }
                        Row {
                            id: ladoFl
                            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            spacing: 2
                            TextoVivo { visible: !fl.interruptor; anchors.verticalCenter: parent.verticalCenter; text: fl.info.detalle || ""; color: Estilo.texto2; font.pixelSize: 13 }
                            Simbolo { visible: !!fl.info.flecha; anchors.verticalCenter: parent.verticalCenter; text: "chevron_right"; font.pixelSize: 18; color: Estilo.texto3 }
                            Rectangle {   // interruptor: verde (en Onix) o el acento del tema
                                visible: fl.interruptor
                                anchors.verticalCenter: parent.verticalCenter
                                width: 40; height: 24; radius: 12
                                color: fl.info.activa ? Estilo.ios("verde") : Estilo.apagado
                                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                                Rectangle {
                                    y: 2; x: fl.info.activa ? 18 : 2
                                    width: 20; height: 20; radius: 10
                                    color: fl.info.activa ? Estilo.sobreIos("verde") : "#ffffff"
                                    Behavior on x { NumberAnimation { duration: Estilo.t(220); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                                }
                            }
                        }
                        MouseArea {
                            id: zonaFl
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { if (fl.info.flecha) { if (fl.info.abrir) fl.info.abrir(); } else if (fl.info.fn) fl.info.fn(); }
                        }
                    }
                }
            }
        }
    }
    // D · Chips: fichas con icono y nombre que se llenan de color al encenderse.
    Component {
        id: cRapChips
        Flow {
            id: gCh
            spacing: 8
            // Cada renglon se estira hasta llenar el ancho (barra.justificar).
            onPositioningComplete: barra.justificar(gCh)
            Repeater {
                model: barra.cfg.rapidos
                delegate: Rectangle {
                    id: ch
                    required property string modelData
                    readonly property var info: barra.rapido(modelData) || ({})
                    readonly property color tono: Estilo.ios(modelData)
                    readonly property color tinta: info.activa ? Estilo.sobreIos(modelData) : Estilo.texto
                    readonly property real natural: filaCh.implicitWidth + 27
                    property real ancho: -1
                    width: ancho > 0 ? ancho : natural; height: 38; radius: 19
                    color: info.activa ? (zonaCh.containsMouse ? Estilo.aclarar(tono) : tono) : zonaCh.containsMouse ? Estilo.realce : Estilo.tarjeta
                    border.width: 1; border.color: info.activa ? tono : Estilo.borde
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                    scale: zonaCh.pressed ? 0.94 : 1
                    Behavior on scale { NumberAnimation { duration: Estilo.t(zonaCh.pressed ? 80 : 360); easing.type: zonaCh.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2) } }
                    Row {
                        id: filaCh
                        x: Math.max(12, (ch.width - implicitWidth) / 2); anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        Simbolo { anchors.verticalCenter: parent.verticalCenter; text: ch.info.icono || ""; relleno: ch.info.activa ? 1 : 0; font.pixelSize: 18; color: ch.tinta }
                        Texto { anchors.verticalCenter: parent.verticalCenter; text: ch.info.titulo || ""; font.pixelSize: 13; font.weight: Font.Medium; color: ch.tinta }
                    }
                    MouseArea {
                        id: zonaCh
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: m => { if (m.button === Qt.RightButton) { if (ch.info.abrir) ch.info.abrir(); } else if (ch.info.fn) ch.info.fn(); }
                    }
                }
            }
        }
    }
    // E · Botones partidos (como Windows 11): botones anchos con el nombre debajo; en Red y
    // Bluetooth el icono alterna y la flecha de la derecha abre su pagina.
    Component {
        id: cRapPartidos
        Grid {
            id: gPa
            columns: 4; spacing: 8
            readonly property real celda: (width - 3 * spacing) / 4
            Repeater {
                model: barra.cfg.rapidos
                delegate: Item {
                    id: pa
                    required property string modelData
                    readonly property var info: barra.rapido(modelData) || ({})
                    readonly property color tono: Estilo.ios(modelData)
                    readonly property color tinta: info.activa ? Estilo.sobreIos(modelData) : Estilo.texto
                    width: gPa.celda; height: 46 + 6 + nombrePa.implicitHeight
                    Rectangle {
                        id: botonPa
                        width: parent.width; height: 46; radius: 10
                        color: pa.info.activa ? ((zonaPa.containsMouse || zonaFPa.containsMouse) ? Estilo.aclarar(pa.tono) : pa.tono)
                             : (zonaPa.containsMouse || zonaFPa.containsMouse) ? Estilo.realce : Estilo.hover
                        border.width: 1; border.color: pa.info.activa ? pa.tono : Estilo.linea
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                        Item {
                            anchors { left: parent.left; top: parent.top; bottom: parent.bottom; right: tramoPa.visible ? tramoPa.left : parent.right }
                            Simbolo { anchors.centerIn: parent; text: pa.info.icono || ""; relleno: pa.info.activa ? 1 : 0; font.pixelSize: 20; color: pa.tinta }
                            MouseArea { id: zonaPa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (pa.info.fn) pa.info.fn() }
                        }
                        Item {
                            id: tramoPa
                            visible: !!pa.info.flecha
                            anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                            width: 22
                            Rectangle { width: 1; height: parent.height; color: pa.info.activa ? Qt.alpha(pa.tinta, 0.3) : Estilo.linea }
                            Simbolo { anchors.centerIn: parent; text: "chevron_right"; font.pixelSize: 15; color: pa.info.activa ? pa.tinta : Estilo.texto2 }
                            MouseArea { id: zonaFPa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (pa.info.abrir) pa.info.abrir() }
                        }
                    }
                    Texto {
                        id: nombrePa
                        anchors { top: botonPa.bottom; topMargin: 6 }
                        width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                        text: pa.info.titulo || ""; font.pixelSize: 12
                        color: pa.info.activa ? Estilo.texto : Estilo.texto2
                    }
                }
            }
        }
    }

    // Niveles: volumen, microfono y brillo (este solo si el monitor lo deja cambiar por DDC) como columnas
    // con menisco, y debajo la salida de sonido.
    Component {
        id: cNiveles
        Rectangle {
            id: niveles
            width: parent.width
            height: contenido.implicitHeight + 24; radius: 16; color: Estilo.tarjeta
            readonly property int columnas: barra.brilloBus !== "" && barra.brillo >= 0 ? 3 : 2
            readonly property string diseno: (barra.cfg.nivelesDiseno ?? "") || "columnas"
            // Los otros disenos leen cada nivel por indice (0 volumen, 1 microfono, 2 brillo): el modelo
            // del Repeater es fijo y no se rehace con cada cambio de volumen.
            function icono(i) {
                if (i === 0) return barra.salida && barra.salida.audio && barra.salida.audio.muted ? "volume_off" : "volume_up";
                if (i === 1) return barra.entrada && barra.entrada.audio && barra.entrada.audio.muted ? "mic_off" : "mic";
                return "light_mode";
            }
            function tinte(i) { return Estilo.mezclar(Estilo.acento, ["#fff1d6", "#ff9f1a", "#ffc94d"][i], Estilo.mezclaIos); }
            function nivel(i) {
                if (i === 0) return barra.salida && barra.salida.audio ? Math.min(1, barra.salida.audio.volume) : 0;
                if (i === 1) return barra.entrada && barra.entrada.audio ? Math.min(1, barra.entrada.audio.volume) : 0;
                return Math.max(0, barra.brillo);
            }
            function poner(i, v) {
                v = Math.max(0, Math.min(1, v));
                const n = i === 0 ? barra.salida : i === 1 ? barra.entrada : null;
                if (i === 2) barra.ponerBrillo(v);
                else if (n && n.audio) { n.audio.muted = false; n.audio.volume = v; }
            }
            function alternar(i) {
                const n = i === 0 ? barra.salida : i === 1 ? barra.entrada : null;
                if (n && n.audio) n.audio.muted = !n.audio.muted;
            }
            readonly property var nombres: ["Volumen", "Micrófono", "Brillo"]
            Column {
                id: contenido
                x: 12; y: 12; width: parent.width - 24
                spacing: 10
                Loader {
                    width: parent.width
                    active: niveles.diseno !== "columnas" && niveles.diseno !== ""
                    visible: active
                    sourceComponent: ({ barras: cNivBarras, anillos: cNivAnillos, diales: cNivDiales, puntos: cNivPuntos })[niveles.diseno] ?? null
                    property var niv: niveles
                }
                Row {
                    id: filaNiveles
                    visible: !(niveles.diseno in ({ barras: 1, anillos: 1, diales: 1, puntos: 1 }))
                    width: parent.width; spacing: 8
                    readonly property real ancho: (width - spacing * (niveles.columnas - 1)) / niveles.columnas
                    ColumnaNivel {
                        width: filaNiveles.ancho
                        icono: barra.salida && barra.salida.audio && barra.salida.audio.muted ? "volume_off" : "volume_up"
                        relleno: Estilo.mezclar(Estilo.acento, "#fff1d6", Estilo.mezclaIos)
                        valor: barra.salida && barra.salida.audio ? Math.min(1, barra.salida.audio.volume) : 0
                        pulsable: true
                        onCambiar: v => { if (barra.salida && barra.salida.audio) { barra.salida.audio.muted = false; barra.salida.audio.volume = v; } }
                        onIconoPulsado: if (barra.salida && barra.salida.audio) barra.salida.audio.muted = !barra.salida.audio.muted
                    }
                    ColumnaNivel {
                        width: filaNiveles.ancho
                        icono: barra.entrada && barra.entrada.audio && barra.entrada.audio.muted ? "mic_off" : "mic"; clave: "mic"
                        relleno: Estilo.mezclar(Estilo.acento, "#ff9f1a", Estilo.mezclaIos)
                        valor: barra.entrada && barra.entrada.audio ? Math.min(1, barra.entrada.audio.volume) : 0
                        pulsable: true
                        onCambiar: v => { if (barra.entrada && barra.entrada.audio) { barra.entrada.audio.muted = false; barra.entrada.audio.volume = v; } }
                        onIconoPulsado: if (barra.entrada && barra.entrada.audio) barra.entrada.audio.muted = !barra.entrada.audio.muted
                    }
                    ColumnaNivel {
                        visible: niveles.columnas === 3
                        width: filaNiveles.ancho
                        icono: "light_mode"; clave: "brillo"
                        relleno: Estilo.mezclar(Estilo.acento, "#ffc94d", Estilo.mezclaIos)
                        valor: Math.max(0, barra.brillo)
                        onCambiar: v => barra.ponerBrillo(v)
                    }
                }
                Item {
                    width: parent.width; height: 26
                    Simbolo { id: icSalida; anchors.verticalCenter: parent.verticalCenter; text: barra.salida ? barra.iconoSalida(barra.salida) : "speaker"; font.pixelSize: 18; color: Estilo.texto2 }
                    Row {
                        id: filaSalida
                        anchors { left: icSalida.right; leftMargin: 8; right: flechaSalida.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                        spacing: 4
                        Texto { id: salePor; anchors.verticalCenter: parent.verticalCenter; text: "Sale por"; color: Estilo.texto2; font.pixelSize: 14 }
                        TextoVivo { anchors.verticalCenter: parent.verticalCenter; text: barra.nombreSalida; font.pixelSize: 14; limite: filaSalida.width - salePor.width - 4 }
                    }
                    Simbolo { id: flechaSalida; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "chevron_right"; font.pixelSize: 18; color: Estilo.texto2 }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: barra.ir("sonido") }
                }
            }
        }
    }

    // ---- Niveles en otros disenos (Ajustes > Barra lateral, nivelesDiseno) ----
    // Todos reciben "niv" (la tarjeta de Niveles) por el Loader y piden cada dato por indice.
    function sobre(c) { return (0.299 * c.r + 0.587 * c.g + 0.114 * c.b) > 0.6 ? "#000000" : "#ffffff"; }
    // A: barras anchas, como el Centro de control. Arrastrar en la barra la fija; clic en el icono silencia.
    Component {
        id: cNivBarras
        Column {
            readonly property var niv: parent ? parent.niv : null
            width: parent ? parent.width : 0
            spacing: 8
            Repeater {
                model: niv.columnas
                delegate: Item {
                    id: nb
                    required property int index
                    width: parent.width; height: 38
                    readonly property real v: niv.nivel(index)
                    readonly property color c: niv.tinte(index)
                    ClippingRectangle {
                        id: pistaB
                        width: parent.width - 40; height: 38; radius: 12; color: Estilo.hundido
                        Rectangle {
                            height: parent.height; color: nb.c
                            width: parent.width * nb.v
                            Behavior on width { enabled: !zonaNb.pressed; NumberAnimation { duration: Estilo.t(160); easing.type: Easing.OutCubic } }
                        }
                        Simbolo { x: 12; anchors.verticalCenter: parent.verticalCenter; text: niv.icono(nb.index); font.pixelSize: 18
                                  color: nb.v * pistaB.width > 34 ? barra.sobre(nb.c) : Estilo.texto }
                        MouseArea {
                            id: zonaNb; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onPressed: m => niv.poner(nb.index, m.x / width)
                            onPositionChanged: m => { if (pressed) niv.poner(nb.index, m.x / width); }
                            onWheel: w => niv.poner(nb.index, nb.v + (w.angleDelta.y > 0 ? 0.05 : -0.05))
                        }
                        MouseArea { visible: nb.index < 2; width: 38; height: parent.height; cursorShape: Qt.PointingHandCursor; onClicked: niv.alternar(nb.index) }
                    }
                    TextoVivo { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: String(Math.round(nb.v * 100)); font { family: Estilo.fuenteMono; pixelSize: 13 } }
                }
            }
        }
    }
    // B: anillos. Se gira con la rueda o arrastrando alrededor; clic en el centro silencia.
    Component {
        id: cNivAnillos
        Row {
            readonly property var niv: parent ? parent.niv : null
            width: parent ? parent.width : 0
            height: 104
            Repeater {
                model: niv.columnas
                delegate: Item {
                    id: na
                    required property int index
                    width: parent.width / niv.columnas; height: 104
                    readonly property real v: niv.nivel(index)
                    property real dibujado: v
                    Behavior on dibujado { enabled: !zonaNa.pressed; NumberAnimation { duration: Estilo.t(200); easing.type: Easing.OutCubic } }
                    Item {
                        id: aro
                        width: 84; height: 84; anchors.horizontalCenter: parent.horizontalCenter
                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath { strokeColor: Estilo.hundido; strokeWidth: 9; fillColor: "transparent"
                                        PathAngleArc { centerX: 42; centerY: 42; radiusX: 36; radiusY: 36; startAngle: 0; sweepAngle: 360 } }
                            ShapePath { strokeColor: niv.tinte(na.index); strokeWidth: 9; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                                        PathAngleArc { centerX: 42; centerY: 42; radiusX: 36; radiusY: 36; startAngle: -90; sweepAngle: 359.9 * na.dibujado } }
                        }
                        Column {
                            anchors.centerIn: parent
                            Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: niv.icono(na.index); font.pixelSize: 18; color: Estilo.texto2 }
                            TextoVivo { anchors.horizontalCenter: parent.horizontalCenter; text: String(Math.round(na.v * 100)); font { family: Estilo.fuenteMono; pixelSize: 14 } }
                        }
                        MouseArea {
                            id: zonaNa; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            property bool movio: false
                            function angulo(m) { let a = Math.atan2(m.x - 42, -(m.y - 42)) / (2 * Math.PI); return a < 0 ? a + 1 : a; }
                            onPressed: movio = false
                            onPositionChanged: m => { if (pressed) { movio = true; niv.poner(na.index, angulo(m)); } }
                            onClicked: if (!movio && na.index < 2) niv.alternar(na.index)
                            onWheel: w => niv.poner(na.index, na.v + (w.angleDelta.y > 0 ? 0.05 : -0.05))
                        }
                    }
                    Texto { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } text: niv.nombres[na.index]; color: Estilo.texto3; font.pixelSize: 12 }
                }
            }
        }
    }
    // C: diales finos: icono, linea de 6 px con perilla y numero. Lo mas compacto.
    Component {
        id: cNivDiales
        Column {
            readonly property var niv: parent ? parent.niv : null
            width: parent ? parent.width : 0
            topPadding: 4; bottomPadding: 4; spacing: 14
            Repeater {
                model: niv.columnas
                delegate: Item {
                    id: nd
                    required property int index
                    width: parent.width; height: 22
                    readonly property real v: niv.nivel(index)
                    readonly property color c: niv.tinte(index)
                    Simbolo { id: icNd; anchors.verticalCenter: parent.verticalCenter; text: niv.icono(nd.index); font.pixelSize: 18; color: Estilo.texto2
                              MouseArea { anchors.fill: parent; enabled: nd.index < 2; cursorShape: Qt.PointingHandCursor; onClicked: niv.alternar(nd.index) } }
                    Item {
                        id: pistaD
                        anchors { left: icNd.right; leftMargin: 14; right: numD.left; rightMargin: 14; verticalCenter: parent.verticalCenter }
                        height: 22
                        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: Estilo.hundido }
                        Rectangle { id: llenoD; anchors.verticalCenter: parent.verticalCenter; height: 6; radius: 3; color: nd.c; width: parent.width * nd.v
                                    Behavior on width { enabled: !zonaNd.pressed; NumberAnimation { duration: Estilo.t(160); easing.type: Easing.OutCubic } } }
                        Rectangle { x: llenoD.width - 9; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 9; color: nd.c }
                        MouseArea {
                            id: zonaNd; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onPressed: m => niv.poner(nd.index, m.x / width)
                            onPositionChanged: m => { if (pressed) niv.poner(nd.index, m.x / width); }
                            onWheel: w => niv.poner(nd.index, nd.v + (w.angleDelta.y > 0 ? 0.05 : -0.05))
                        }
                    }
                    TextoVivo { id: numD; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 30; horizontalAlignment: Text.AlignRight
                            text: String(Math.round(nd.v * 100)); color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 12 } }
                }
            }
        }
    }
    // D: puntos: veinte segmentos de 5 %, al estilo Nothing.
    Component {
        id: cNivPuntos
        Column {
            readonly property var niv: parent ? parent.niv : null
            width: parent ? parent.width : 0
            spacing: 10
            Repeater {
                model: niv.columnas
                delegate: Item {
                    id: np
                    required property int index
                    width: parent.width; height: 18
                    readonly property real v: niv.nivel(index)
                    readonly property int llenos: Math.round(v * 20)
                    Simbolo { id: icNp; width: 20; anchors.verticalCenter: parent.verticalCenter; text: niv.icono(np.index); font.pixelSize: 18; color: Estilo.texto2
                              MouseArea { anchors.fill: parent; enabled: np.index < 2; cursorShape: Qt.PointingHandCursor; onClicked: niv.alternar(np.index) } }
                    Row {
                        id: segs
                        anchors { left: icNp.right; leftMargin: 10; right: numP.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        spacing: 3
                        Repeater {
                            model: 20
                            Rectangle {
                                required property int index
                                width: (segs.width - 57) / 20; height: 14; radius: 7
                                color: index < np.llenos ? niv.tinte(np.index) : Estilo.realce
                                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(120) } }
                            }
                        }
                        MouseArea {
                            width: segs.width; height: segs.height; cursorShape: Qt.PointingHandCursor
                            onPressed: m => niv.poner(np.index, Math.ceil(m.x / width * 20) / 20)
                            onPositionChanged: m => { if (pressed) niv.poner(np.index, Math.ceil(m.x / width * 20) / 20); }
                            onWheel: w => niv.poner(np.index, (np.llenos + (w.angleDelta.y > 0 ? 1 : -1)) / 20)
                        }
                    }
                    TextoVivo { id: numP; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 30; horizontalAlignment: Text.AlignRight
                            text: String(Math.round(np.v * 100)); font { family: Estilo.fuenteMono; pixelSize: 12 } }
                }
            }
        }
    }

    // Equipo: CPU, RAM y GPU cada 2 s, en cuatro disenos que se eligen en Ajustes > Barra lateral.
    readonly property real ramPct: ramUsada >= 0 && ramTotal > 0 ? ramUsada / ramTotal : 0
    readonly property bool cpuCaliente: cpuUso >= 90
    readonly property bool gpuCaliente: gpuTemp >= Estilo.valor("avisoGrados")
    readonly property string tCpu: cpuUso >= 0 ? cpuUso + " %" : "—"
    readonly property string tRam: ramUsada >= 0 ? ramUsada.toFixed(1) + " GB" : "—"
    readonly property string tGpu: gpuTemp >= 0 ? Math.round(gpuTemp) + "°" : "—"
    Component {
        id: cEquipo
        Rectangle {
            width: parent.width; color: Estilo.tarjeta; radius: 16
            height: disenoEquipo.item ? disenoEquipo.item.implicitHeight : 0
            Loader {
                id: disenoEquipo
                width: parent.width
                sourceComponent: ({ anillos: cEqAnillos, barras: cEqBarras, historial: cEqHistorial, doble: cEqDoble })[barra.cfg.equipoDiseno] ?? cEqBarras
            }
        }
    }
    // A: tres anillos que se llenan.
    Component {
        id: cEqAnillos
        Item {
            implicitHeight: 100
            Row {
                anchors { fill: parent; topMargin: 14 }
                Repeater {
                    model: [["CPU", barra.cpuUso >= 0 ? barra.cpuUso / 100 : 0, barra.cpuUso >= 0 ? barra.cpuUso + "%" : "—", barra.cpuCaliente],
                            ["RAM · GB", barra.ramPct, barra.ramUsada >= 0 ? barra.ramUsada.toFixed(1) : "—", false],
                            ["GPU", barra.gpuTemp >= 0 ? barra.gpuTemp / 100 : 0, barra.tGpu, barra.gpuCaliente]]
                    delegate: Column {
                        required property var modelData
                        width: parent.width / 3; spacing: 6
                        Anillo { anchors.horizontalCenter: parent.horizontalCenter; p: modelData[1]; texto: modelData[2]; caliente: modelData[3] }
                        Texto { anchors.horizontalCenter: parent.horizontalCenter; text: modelData[0]; color: Estilo.texto3; font.pixelSize: 12 }
                    }
                }
            }
        }
    }
    // B: barras con etiqueta y numero.
    Component {
        id: cEqBarras
        Item {
            implicitHeight: filasMedida.implicitHeight + 20
            Column {
                id: filasMedida
                x: 14; y: 10; width: parent.width - 28
                FilaMedida { etiqueta: "CPU"; p: barra.cpuUso >= 0 ? barra.cpuUso / 100 : 0; texto: barra.tCpu; caliente: barra.cpuCaliente }
                FilaMedida { etiqueta: "RAM"; p: barra.ramPct; texto: barra.ramUsada >= 0 ? barra.ramUsada.toFixed(1) + " / " + barra.ramTotal.toFixed(1) : "—" }
                FilaMedida { etiqueta: "GPU"; p: barra.gpuTemp >= 0 ? barra.gpuTemp / 100 : 0; texto: barra.tGpu; caliente: barra.gpuCaliente }
            }
        }
    }
    // C: CPU grande con su ultimo minuto; RAM y GPU debajo.
    Component {
        id: cEqHistorial
        Item {
            implicitHeight: colHist.implicitHeight + 24
            Column {
                id: colHist
                x: 14; y: 12; width: parent.width - 28
                spacing: 6
                Item {
                    width: parent.width; height: 30
                    Texto { anchors.verticalCenter: parent.verticalCenter; text: "CPU · último minuto"; color: Estilo.texto3; font.pixelSize: 12 }
                    TextoVivo { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: barra.tCpu; color: barra.cpuCaliente ? Estilo.peligro : Estilo.texto; font { family: Estilo.fuenteMono; pixelSize: 22 } }
                }
                Item {
                    id: spark
                    width: parent.width; height: 34
                    readonly property var puntos: {
                        const h = barra.cpuHist, paso = width / 29, m = Math.max(20, ...h);
                        return h.map((v, i) => Qt.point(width - (h.length - 1 - i) * paso, height - 3 - (v / m) * (height - 8)));
                    }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; radius: 1; color: Estilo.hundido }
                    Shape {
                        anchors.fill: parent; visible: barra.cpuHist.length > 1
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath {
                            strokeColor: barra.cpuCaliente ? Estilo.peligro : Estilo.acento; strokeWidth: 1.5; fillColor: "transparent"
                            joinStyle: ShapePath.RoundJoin; capStyle: ShapePath.RoundCap
                            PathPolyline { path: spark.puntos }
                        }
                    }
                }
                Rectangle { width: parent.width; height: 1; color: Estilo.linea }
                Row {
                    width: parent.width
                    Repeater {
                        model: [["RAM", barra.tRam, false], ["GPU", barra.tGpu, barra.gpuCaliente]]
                        delegate: Column {
                            required property var modelData
                            width: parent.width / 2; spacing: 3
                            Texto { text: modelData[0]; color: Estilo.texto3; font.pixelSize: 12 }
                            TextoVivo { text: modelData[1]; color: modelData[2] ? Estilo.peligro : Estilo.texto; font { family: Estilo.fuenteMono; pixelSize: 15 } }
                        }
                    }
                }
            }
        }
    }
    // D: tres columnas con un segundo dato cada una (temperatura y consumo, porcentaje, uso).
    Component {
        id: cEqDoble
        Item {
            implicitHeight: 84
            Row {
                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                Repeater {
                    model: [["CPU", barra.tCpu, (barra.cpuTemp >= 0 ? barra.cpuTemp + "°" : "—") + (barra.cpuW >= 0 ? " · " + barra.cpuW.toFixed(1) + " W" : ""), barra.cpuCaliente],
                            ["RAM", barra.tRam, barra.ramTotal > 0 ? Math.round(barra.ramPct * 100) + " % de " + barra.ramTotal.toFixed(1) : "—", false],
                            ["GPU", barra.tGpu, barra.gpuUso >= 0 ? Math.round(barra.gpuUso) + " % de uso" : "—", barra.gpuCaliente]]
                    delegate: Column {
                        required property var modelData
                        width: parent.width / 3; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                        Texto { text: modelData[0]; color: Estilo.texto3; font.pixelSize: 12 }
                        TextoVivo { text: modelData[1]; color: modelData[3] ? Estilo.peligro : Estilo.texto; font { family: Estilo.fuenteMono; pixelSize: 15 } }
                        TextoVivo { text: modelData[2]; color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 11 } }
                    }
                }
            }
        }
    }

    // Reproduciendo, en cinco disenos (Ajustes > Barra lateral, musicaDiseno). Solo existe si hay reproductor.
    Component {
        id: cMusica
        Loader {
            width: parent.width
            sourceComponent: ({ grande: cMusGrande, tenido: cMusTenido, vinilo: cMusVinilo, tocadiscos: cMusTocadiscos, disco: cMusDisco, mini: cMusMini })[barra.cfg.musicaDiseno] ?? cMusCompacto
        }
    }
    readonly property bool musHayTiempo: !!reproductor && reproductor.lengthSupported && reproductor.length > 0
    readonly property real musAvance: musHayTiempo ? Math.max(0, Math.min(1, reproductor.position / reproductor.length)) : 0
    readonly property string musTitulo: reproductor ? (reproductor.trackTitle || reproductor.identity) : ""
    readonly property string musArtista: reproductor ? (reproductor.trackTitle ? reproductor.trackArtist || reproductor.identity : "Sin título") : ""
    readonly property string musArte: reproductor ? reproductor.trackArtUrl || "" : ""
    // Caratula (o una nota si no hay) recortada con el radio pedido.
    component Caratula: ClippingRectangle {
        color: Estilo.hundido
        Simbolo { anchors.centerIn: parent; visible: barra.musArte === ""; text: "music_note"; font.pixelSize: parent.width * 0.4; color: Estilo.texto2 }
        Image { anchors.fill: parent; source: barra.musArte; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(parent.width * 2, parent.height * 2) }
    }
    // A: caratula grande con el titulo encima, controles y tiempos debajo.
    Component {
        id: cMusGrande
        ClippingRectangle {
            width: parent ? parent.width : 0; height: 232; radius: 16; color: Estilo.tarjeta
            Caratula { id: portadaG; width: parent.width; height: 170; radius: 0 }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: portadaG.bottom }
                height: 54; color: "#8c000000"
                Column {
                    anchors { left: parent.left; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    Texto { width: parent.width; text: barra.musTitulo; color: "#ffffff"; font.pixelSize: 15; font.weight: Font.DemiBold; elide: Text.ElideRight }
                    Texto { width: parent.width; text: barra.musArtista; color: "#d0d0d0"; font.pixelSize: 12; elide: Text.ElideRight }
                }
            }
            Texto { x: 12; y: 170 + (59 - height) / 2; text: barra.reproductor && barra.reproductor.positionSupported ? barra.minutos(barra.reproductor.position) : "—"; color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 12 } }
            Texto { anchors.right: parent.right; anchors.rightMargin: 12; y: 170 + (59 - height) / 2; text: barra.musHayTiempo ? barra.minutos(barra.reproductor.length) : "—"; color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 12 } }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter; y: 170 + (59 - height) / 2
                spacing: 14
                BotonReproductor { icono: "skip_previous"; anchors.verticalCenter: parent.verticalCenter; onPulsado: barra.reproductor.previous() }
                BotonReproductor { icono: barra.reproductor && barra.reproductor.isPlaying ? "pause" : "play_arrow"; principal: true; onPulsado: barra.reproductor.togglePlaying() }
                BotonReproductor { icono: "skip_next"; anchors.verticalCenter: parent.verticalCenter; onPulsado: barra.reproductor.next() }
            }
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 3; color: Estilo.hundido
                Rectangle { height: 3; color: barra.colorCaratula; width: parent.width * barra.musAvance; Behavior on width { NumberAnimation { duration: Estilo.t(300) } } }
            }
        }
    }
    // B: la tarjeta entera toma el color de la caratula (oscurecido para que el texto blanco se lea).
    Component {
        id: cMusTenido
        Rectangle {
            id: tn
            width: parent ? parent.width : 0; height: 112; radius: 16
            readonly property color base: barra.colorCaratula
            color: Qt.rgba(base.r * 0.32, base.g * 0.32, base.b * 0.32, 1)
            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(450) } }
            Caratula { id: portadaT; x: 12; y: 12; width: 52; height: 52; radius: 11 }
            Column {
                anchors { left: portadaT.right; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: portadaT.verticalCenter }
                spacing: 2
                Texto { width: parent.width; text: barra.musTitulo; color: "#ffffff"; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight }
                Texto { width: parent.width; text: barra.musArtista; color: Qt.rgba(1, 1, 1, 0.65); font.pixelSize: 12; elide: Text.ElideRight }
            }
            Rectangle {
                anchors { left: parent.left; leftMargin: 12; right: ctlT.left; rightMargin: 14; verticalCenter: ctlT.verticalCenter }
                height: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.15)
                Rectangle { height: 4; radius: 2; color: "#ffffff"; width: parent.width * barra.musAvance; Behavior on width { NumberAnimation { duration: Estilo.t(300) } } }
            }
            Row {
                id: ctlT
                anchors { right: parent.right; rightMargin: 8; bottom: parent.bottom; bottomMargin: 6 }
                Repeater {
                    model: ["skip_previous", "pp", "skip_next"]
                    delegate: Item {
                        required property string modelData
                        width: 34; height: 34
                        Simbolo { anchors.centerIn: parent; color: "#ffffff"; font.pixelSize: modelData === "pp" ? 24 : 20
                                  text: modelData !== "pp" ? modelData : barra.reproductor && barra.reproductor.isPlaying ? "pause" : "play_arrow" }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: modelData === "pp" ? barra.reproductor.togglePlaying() : modelData === "skip_next" ? barra.reproductor.next() : barra.reproductor.previous() }
                    }
                }
            }
        }
    }
    // ---- Vinilo: disco negro con surcos finos, la caratula de etiqueta y un reflejo fijo ----
    // Los surcos se pintan una vez en un Canvas que gira; el reflejo (dos haces de luz conicos) NO gira,
    // como la luz de la lampara sobre un disco de verdad. Gira solo con musica sonando y la barra abierta.
    component Vinilo: Item {
        id: vin
        property real etiqueta: 0.36            // diametro de la etiqueta respecto al disco
        readonly property bool gira: !!barra.reproductor && barra.reproductor.isPlaying && barra.abierta && !Estilo.juego
        Item {
            id: giro
            anchors.fill: parent
            layer.enabled: true; layer.smooth: true
            RotationAnimator on rotation { from: 0; to: 360; duration: 4000; loops: Animation.Infinite; running: vin.gira }
            Canvas {
                anchors.fill: parent
                onWidthChanged: requestPaint()
                onPaint: {
                    const g = getContext("2d"), r = width / 2;
                    g.reset();
                    g.fillStyle = "#0e0e10"; g.beginPath(); g.arc(r, r, r, 0, 2 * Math.PI); g.fill();
                    // Surcos: un anillo cada 1 px con brillo apenas distinto (semilla fija: siempre igual).
                    let s = 7;
                    const azar = () => { s = (s * 9301 + 49297) % 233280; return s / 233280; };
                    const dentro = r * vin.etiqueta + 3;
                    for (let k = r - 2; k > dentro; k -= 1) {
                        g.strokeStyle = (k % 2 ? "rgba(255,255,255," : "rgba(0,0,0,") + (k % 2 ? 0.035 + azar() * 0.07 : 0.35 + azar() * 0.3).toFixed(3) + ")";
                        g.lineWidth = 0.8;
                        g.beginPath(); g.arc(r, r, k, 0, 2 * Math.PI); g.stroke();
                    }
                    // Separaciones entre pistas: anillos lisos y un poco mas claros.
                    for (const f of [0.93, 0.78, 0.64]) {
                        const k = dentro + (r - 2 - dentro) * f;
                        g.strokeStyle = "rgba(0,0,0,0.85)"; g.lineWidth = 1.6;
                        g.beginPath(); g.arc(r, r, k, 0, 2 * Math.PI); g.stroke();
                    }
                    // Borde del disco.
                    g.strokeStyle = "rgba(255,255,255,0.22)"; g.lineWidth = 1;
                    g.beginPath(); g.arc(r, r, r - 0.5, 0, 2 * Math.PI); g.stroke();
                }
            }
            Caratula { anchors.centerIn: parent; width: parent.width * vin.etiqueta; height: width; radius: width / 2 }
        }
        // Reflejo fijo: dos haces opuestos, como en la maqueta.
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillGradient: ConicalGradient {
                    centerX: vin.width / 2; centerY: vin.height / 2; angle: 20
                    GradientStop { position: 0.00; color: "#00ffffff" }
                    GradientStop { position: 0.08; color: "#00ffffff" }
                    GradientStop { position: 0.125; color: "#4dffffff" }
                    GradientStop { position: 0.17; color: "#00ffffff" }
                    GradientStop { position: 0.58; color: "#00ffffff" }
                    GradientStop { position: 0.625; color: "#38ffffff" }
                    GradientStop { position: 0.67; color: "#00ffffff" }
                    GradientStop { position: 1.00; color: "#00ffffff" }
                }
                PathAngleArc { centerX: vin.width / 2; centerY: vin.height / 2; radiusX: vin.width / 2 - 1; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
            }
        }
        // Agujero del eje.
        Rectangle { anchors.centerIn: parent; width: 5; height: 5; radius: 2.5; color: "#000000"; border.width: 0.5; border.color: "#40ffffff" }
    }
    // Onda de avance: barras fijas; las ya sonadas en el color de la caratula.
    component Onda: Row {
        id: onda
        property int barras: 28
        spacing: 2; height: 22
        Repeater {
            model: onda.barras
            Rectangle {
                required property int index
                anchors.verticalCenter: parent.verticalCenter
                width: 3; radius: 1.5
                height: [6, 12, 16, 9, 14, 7, 11, 17, 8, 13, 6, 15, 10, 5, 12, 8, 16, 9, 14, 6, 11, 7, 13, 9, 15, 6, 10, 14][index % 28]
                color: index < Math.round(barra.musAvance * onda.barras) ? barra.colorCaratula : Estilo.realce
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(200) } }
            }
        }
    }
    component TituloMusica: Column {
        spacing: 2
        Texto { width: parent.width; text: barra.musTitulo; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight }
        Texto { width: parent.width; text: barra.musArtista; color: Estilo.texto2; font.pixelSize: 12; elide: Text.ElideRight }
    }
    readonly property string musAhora: reproductor && reproductor.positionSupported ? minutos(reproductor.position) : "—"
    readonly property string musTotal: musHayTiempo ? minutos(reproductor.length) : "—"
    // C1 (clave "vinilo"): la caratula es la funda y el disco asoma girando por detras; sonando sale mas.
    Component {
        id: cMusVinilo
        ClippingRectangle {
            id: tarjetaFunda
            width: parent ? parent.width : 0; height: 112; radius: 16; color: Estilo.tarjeta
            readonly property bool suena: !!barra.reproductor && barra.reproductor.isPlaying
            Vinilo {
                x: tarjetaFunda.suena ? 64 : 36; y: 12; width: 88; height: 88
                Behavior on x { NumberAnimation { duration: Estilo.t(500); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
            }
            Rectangle { x: 15; y: 15; width: 88; height: 88; radius: 7; color: "#a0000000" }   // sombra de la funda
            Caratula { id: fundaV; x: 12; y: 12; width: 88; height: 88; radius: 6 }
            MouseArea { anchors.fill: fundaV; cursorShape: Qt.PointingHandCursor; onClicked: barra.reproductor.togglePlaying() }
            TituloMusica { id: titV; anchors { left: parent.left; leftMargin: 166; right: parent.right; rightMargin: 12 } y: 16 }
            Onda { id: ondaV; x: 166; anchors.top: titV.bottom; anchors.topMargin: 10; barras: Math.max(8, Math.floor((parent.width - 178 + 2) / 5)) }
            Texto { x: 166; anchors.top: ondaV.bottom; anchors.topMargin: 4; text: barra.musAhora; color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 11 } }
            Texto { anchors { right: parent.right; rightMargin: 12; top: ondaV.bottom; topMargin: 4 } text: barra.musTotal; color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 11 } }
        }
    }
    // C2: tocadiscos con brazo; la aguja avanza hacia el centro con la cancion y se levanta en pausa.
    Component {
        id: cMusTocadiscos
        Rectangle {
            width: parent ? parent.width : 0; height: 112; radius: 16; color: Estilo.tarjeta
            Vinilo { id: discoT; x: 10; y: 10; width: 92; height: 92; etiqueta: 0.38 }
            // Brazo: gira sobre su base (arriba a la derecha del disco). Afuera = 0°, centro del disco ~ 26°.
            Item {
                id: brazo
                x: discoT.x + 66; y: 2; width: 50; height: 72
                readonly property bool suena: !!barra.reproductor && barra.reproductor.isPlaying
                transformOrigin: Item.TopLeft
                Item {
                    x: 40; y: 8; width: 1; height: 1
                    rotation: brazo.suena ? 16 + barra.musAvance * 20 : -6
                    Behavior on rotation { NumberAnimation { duration: Estilo.t(700); easing.type: Easing.InOutCubic } }
                    Shape {
                        x: -40; y: -8; width: 50; height: 72
                        preferredRendererType: Shape.CurveRenderer
                        ShapePath { strokeColor: "#b8b8bd"; strokeWidth: 2.5; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                                    startX: 40; startY: 8; PathLine { x: 36; y: 48 } PathLine { x: 25; y: 59 } }
                        ShapePath { strokeWidth: -1; fillColor: "#d8d8dc"
                                    startX: 21; startY: 54; PathLine { x: 29; y: 61 } PathLine { x: 25; y: 66 } PathLine { x: 17; y: 59 } PathLine { x: 21; y: 54 } }
                    }
                }
                Rectangle { x: 34; y: 2; width: 12; height: 12; radius: 6; color: "#2a2a2e"; border.width: 1; border.color: "#3a3a3e" }
            }
            TituloMusica { id: titT; anchors { left: parent.left; leftMargin: 122; right: parent.right; rightMargin: 12 } y: 16 }
            Texto { anchors { left: titT.left; verticalCenter: ctlT2.verticalCenter } text: barra.musAhora + " / " + barra.musTotal; color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 11 } }
            Row {
                id: ctlT2
                anchors { right: parent.right; rightMargin: 8; bottom: parent.bottom; bottomMargin: 12 }
                spacing: 2
                BotonReproductor { icono: "skip_previous"; anchors.verticalCenter: parent.verticalCenter; onPulsado: barra.reproductor.previous() }
                BotonReproductor { icono: barra.reproductor && barra.reproductor.isPlaying ? "pause" : "play_arrow"; principal: true; onPulsado: barra.reproductor.togglePlaying() }
                BotonReproductor { icono: "skip_next"; anchors.verticalCenter: parent.verticalCenter; onPulsado: barra.reproductor.next() }
            }
        }
    }
    // C3: disco grande, cortado por el borde derecho de la tarjeta.
    Component {
        id: cMusDisco
        ClippingRectangle {
            width: parent ? parent.width : 0; height: 112; radius: 16; color: Estilo.tarjeta
            Vinilo { x: parent.width - 100; y: -24; width: 160; height: 160; etiqueta: 0.34 }
            TituloMusica { id: titD; anchors { left: parent.left; leftMargin: 14; right: parent.right; rightMargin: 116 } y: 16 }
            Row {
                anchors { left: parent.left; leftMargin: 8; bottom: parent.bottom; bottomMargin: 12 }
                spacing: 4
                BotonReproductor { icono: "skip_previous"; anchors.verticalCenter: parent.verticalCenter; onPulsado: barra.reproductor.previous() }
                BotonReproductor { icono: barra.reproductor && barra.reproductor.isPlaying ? "pause" : "play_arrow"; principal: true; onPulsado: barra.reproductor.togglePlaying() }
                BotonReproductor { icono: "skip_next"; anchors.verticalCenter: parent.verticalCenter; onPulsado: barra.reproductor.next() }
                Texto { anchors.verticalCenter: parent.verticalCenter; leftPadding: 6; text: barra.musAhora; color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 11 } }
            }
        }
    }
    // D: una sola linea: caratula pequena, titulo y artista, pausa y siguiente.
    Component {
        id: cMusMini
        Rectangle {
            width: parent ? parent.width : 0; height: 56; radius: 16; color: Estilo.tarjeta
            Caratula { id: portadaM; x: 10; y: 10; width: 32; height: 32; radius: 8 }
            Texto {
                anchors { left: portadaM.right; leftMargin: 10; right: ctlM.left; rightMargin: 6; verticalCenter: portadaM.verticalCenter }
                textFormat: Text.StyledText; elide: Text.ElideRight; font.pixelSize: 13
                text: "<b>" + barra.musTitulo.replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</b> <font color=\"" + Estilo.texto2 + "\">· "
                      + barra.musArtista.replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</font>"
            }
            Row {
                id: ctlM
                anchors { right: parent.right; rightMargin: 6; verticalCenter: portadaM.verticalCenter }
                BotonReproductor { icono: barra.reproductor && barra.reproductor.isPlaying ? "pause" : "play_arrow"; onPulsado: barra.reproductor.togglePlaying() }
                BotonReproductor { icono: "skip_next"; onPulsado: barra.reproductor.next() }
            }
            Rectangle {
                x: 10; y: 48; width: parent.width - 20; height: 2; radius: 1; color: Estilo.hundido
                Rectangle { height: 2; radius: 1; color: barra.colorCaratula; width: parent.width * barra.musAvance; Behavior on width { NumberAnimation { duration: Estilo.t(300) } } }
            }
        }
    }
    // Compacto: caratula de 52, titulo, controles al lado y el avance debajo.
    Component {
        id: cMusCompacto
        Rectangle {
            width: parent ? parent.width : 0
            height: 110; radius: 16; color: Estilo.tarjeta
            ClippingRectangle {
                id: caratula
                x: 12; y: 12
                width: 52; height: 52; radius: 11; color: Estilo.hundido
                Image { anchors.fill: parent; source: barra.reproductor ? barra.reproductor.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
            }
            Column {
                anchors { left: caratula.right; leftMargin: 12; right: controles.left; rightMargin: 8; verticalCenter: caratula.verticalCenter }
                spacing: 2
                Texto { width: parent.width; text: barra.reproductor ? (barra.reproductor.trackTitle || barra.reproductor.identity) : ""; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight }
                Texto { width: parent.width; text: barra.reproductor ? (barra.reproductor.trackTitle ? [barra.reproductor.trackArtist, barra.reproductor.identity].filter(s => s).join(" · ") : "Sin título") : ""; color: Estilo.texto2; font.pixelSize: 12; elide: Text.ElideRight }
            }
            Row {
                id: controles
                anchors { right: parent.right; rightMargin: 12; verticalCenter: caratula.verticalCenter }
                spacing: 4
                BotonReproductor { icono: "skip_previous"; onPulsado: barra.reproductor.previous() }
                BotonReproductor { icono: barra.reproductor && barra.reproductor.isPlaying ? "pause" : "play_arrow"; principal: true; onPulsado: barra.reproductor.togglePlaying() }
                BotonReproductor { icono: "skip_next"; onPulsado: barra.reproductor.next() }
            }
            // Progreso: 3 px, con el color dominante de la caratula. Sin duracion conocida, vacio y "—".
            readonly property bool hayTiempo: !!barra.reproductor && barra.reproductor.lengthSupported && barra.reproductor.length > 0
            Texto { id: tiempoAhora; x: 12; y: 82; text: barra.reproductor && barra.reproductor.positionSupported ? barra.minutos(barra.reproductor.position) : "—"; color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 12 } }
            Texto { id: tiempoTotal; anchors { right: parent.right; rightMargin: 12 } y: 82; text: parent.hayTiempo ? barra.minutos(barra.reproductor.length) : "—"; color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 12 } }
            Rectangle {
                anchors { left: tiempoAhora.right; leftMargin: 10; right: tiempoTotal.left; rightMargin: 10; verticalCenter: tiempoAhora.verticalCenter }
                height: 3; radius: 1.5; color: Estilo.hundido
                Rectangle {
                    height: parent.height; radius: 1.5; color: barra.colorCaratula
                    width: parent.parent.hayTiempo ? parent.width * Math.max(0, Math.min(1, barra.reproductor.position / barra.reproductor.length)) : 0
                    Behavior on width { NumberAnimation { duration: Estilo.t(300) } }
                }
            }
        }
    }

    // Calendario: el mes completo, siempre visible. Hoy lleva borde de acento, sin relleno.
    Component {
        id: cCalendario
        Calendario { width: parent.width }
    }

    // Energia dentro de la barra: el estilo elegido (fila, circulos, segmentos o deslizar).
    Component {
        id: cEnergia
        Loader {
            width: parent.width
            sourceComponent: ({ circulos: cEnCirculos, segmentos: cEnSegmentos, deslizar: cEnDeslizar })[barra.cfg.energia.estilo] ?? cEnFila
        }
    }
    // Color del icono de cada accion: apagar (y la que espera confirmacion) en rojo, reiniciar naranja.
    function tintaEnergia(id) {
        return id === "apagar" || confirmar === id ? Estilo.ios("apagar", Estilo.peligro) : id === "reiniciar" ? Estilo.ios("reiniciar", Estilo.texto) : Estilo.texto;
    }
    // A: circulos de solo icono; el nombre (o "¿Seguro?") aparece debajo al pasar el raton.
    Component {
        id: cEnCirculos
        Row {
            width: parent ? parent.width : 0; height: 80
            Repeater {
                model: barra.accionesEnergia
                delegate: Item {
                    id: ci
                    required property var modelData
                    readonly property bool lleno: modelData.id === "apagar"
                    width: parent.width / 4; height: 80
                    Rectangle {
                        id: bolaCi
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 56; height: 56; radius: 28
                        color: ci.lleno ? Estilo.ios("apagar", Estilo.peligro) : zonaCi.containsMouse ? Estilo.realce : Estilo.tarjeta
                        scale: zonaCi.pressed ? 0.92 : 1
                        Behavior on scale { NumberAnimation { duration: Estilo.t(120) } }
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                        Simbolo { anchors.centerIn: parent; text: ci.modelData.icono; font.pixelSize: 22; color: ci.lleno ? "#ffffff" : barra.tintaEnergia(ci.modelData.id) }
                        MouseArea { id: zonaCi; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.accionEnergia(ci.modelData.id) }
                    }
                    Texto {
                        anchors { horizontalCenter: parent.horizontalCenter; top: bolaCi.bottom; topMargin: 6 }
                        readonly property bool pide: barra.confirmar === ci.modelData.id
                        text: pide ? "¿Seguro?" : ci.modelData.texto
                        color: pide ? Estilo.ios("apagar", Estilo.peligro) : Estilo.texto2; font.pixelSize: 12
                        opacity: zonaCi.containsMouse || pide ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Estilo.t(140) } }
                    }
                }
            }
        }
    }
    // B: una sola pastilla partida en cuatro.
    Component {
        id: cEnSegmentos
        Rectangle {
            width: parent ? parent.width : 0; height: 52; radius: 16; color: Estilo.tarjeta
            clip: true
            Row {
                anchors.fill: parent
                Repeater {
                    model: barra.accionesEnergia
                    delegate: Rectangle {
                        id: sg
                        required property var modelData
                        required property int index
                        width: parent.width / 4; height: parent.height
                        color: zonaSg.containsMouse ? Estilo.realce : "transparent"
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                        Rectangle { visible: sg.index > 0; width: 1; height: 24; anchors.verticalCenter: parent.verticalCenter; color: Estilo.linea }
                        Simbolo { anchors.centerIn: parent; visible: barra.confirmar !== sg.modelData.id; text: sg.modelData.icono; font.pixelSize: 19; color: barra.tintaEnergia(sg.modelData.id) }
                        Texto { anchors.centerIn: parent; visible: barra.confirmar === sg.modelData.id; text: "¿Seguro?"; font.pixelSize: 12; color: Estilo.ios("apagar", Estilo.peligro) }
                        MouseArea { id: zonaSg; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.accionEnergia(sg.modelData.id) }
                    }
                }
            }
        }
    }
    // C: deslizar para apagar, como el iPhone (llegar al final apaga sin segundo clic), y debajo
    // Bloquear, Salir y Reiniciar.
    Component {
        id: cEnDeslizar
        Rectangle {
            width: parent ? parent.width : 0; height: 106; radius: 16; color: Estilo.tarjeta
            Rectangle {
                id: pistaDz
                x: 8; y: 8; width: parent.width - 16; height: 48; radius: 24; color: Estilo.hundido
                readonly property real fin: width - bolaDz.width - 8
                Texto {
                    anchors.centerIn: parent; text: "deslizar para apagar"; color: Estilo.texto2; font.pixelSize: 13
                    opacity: 1 - Math.min(1, (bolaDz.x - 4) / (pistaDz.fin * 0.6))
                }
                Rectangle {
                    id: bolaDz
                    x: 4; y: 4; width: 40; height: 40; radius: 20
                    color: Estilo.ios("apagar", Estilo.peligro)
                    Behavior on x { enabled: !zonaDz.drag.active; NumberAnimation { duration: Estilo.t(260); easing.type: Easing.OutCubic } }
                    Simbolo { anchors.centerIn: parent; text: "power_settings_new"; font.pixelSize: 20; color: "#ffffff" }
                    MouseArea {
                        id: zonaDz; anchors.fill: parent; cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        drag { target: bolaDz; axis: Drag.XAxis; minimumX: 4; maximumX: pistaDz.fin + 4 }
                        onReleased: {
                            if (bolaDz.x >= pistaDz.fin) { barra.confirmar = "apagar"; barra.accionEnergia("apagar"); }
                            bolaDz.x = 4;
                        }
                    }
                }
            }
            Row {
                x: 8; y: 64; width: parent.width - 16; spacing: 6
                Repeater {
                    model: barra.accionesEnergia.filter(a => a.id !== "apagar")
                    delegate: Rectangle {
                        id: dzb
                        required property var modelData
                        width: (parent.width - 12) / 3; height: 34; radius: 12
                        color: zonaDzb.containsMouse ? Estilo.realce : Estilo.hundido
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                        Row {
                            anchors.centerIn: parent; spacing: 5
                            Simbolo { anchors.verticalCenter: parent.verticalCenter; text: dzb.modelData.icono; font.pixelSize: 15; color: barra.tintaEnergia(dzb.modelData.id) }
                            Texto { anchors.verticalCenter: parent.verticalCenter; text: barra.confirmar === dzb.modelData.id ? "¿Seguro?" : dzb.modelData.texto; font.pixelSize: 12
                                    color: barra.confirmar === dzb.modelData.id ? Estilo.ios("apagar", Estilo.peligro) : Estilo.texto }
                        }
                        MouseArea { id: zonaDzb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.accionEnergia(dzb.modelData.id) }
                    }
                }
            }
        }
    }
    // Fila: cuatro tarjetas con texto.
    Component {
        id: cEnFila
        Row {
            id: filaEnergia
            width: parent.width
            spacing: 8
            readonly property real ancho: (width - 24) / 4
            Repeater {
                model: barra.accionesEnergia
                delegate: Rectangle {
                    id: tarjetaE
                    required property var modelData
                    readonly property bool peligro: modelData.id === "apagar" || barra.confirmar === modelData.id
                    width: filaEnergia.ancho; height: 64; radius: 16
                    color: zonaE.containsMouse ? Estilo.realce : Estilo.tarjeta
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                    Column {
                        anchors.centerIn: parent; spacing: 5
                        Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: tarjetaE.modelData.icono; font.pixelSize: 18
                            color: tarjetaE.peligro ? Estilo.ios("apagar", Estilo.peligro) : tarjetaE.modelData.id === "reiniciar" ? Estilo.ios("reiniciar", Estilo.texto) : Estilo.texto }
                        Texto {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: barra.confirmar === tarjetaE.modelData.id ? "¿Seguro?" : tarjetaE.modelData.texto
                            color: tarjetaE.peligro ? Estilo.ios("apagar", Estilo.peligro) : Estilo.texto2; font.pixelSize: 12
                        }
                    }
                    MouseArea { id: zonaE; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.accionEnergia(tarjetaE.modelData.id) }
                }
            }
        }
    }

    // ---- Piezas ----
    component Texto: Text {
        color: Estilo.texto
        font { family: Estilo.fuenteSans; pixelSize: 13 }
    }
    component Simbolo: Text {
        property real relleno: 1
        font { family: "Material Symbols Rounded"; pixelSize: 20 }
        font.variableAxes: { "FILL": relleno, "wght": 500, "opsz": 24 }
        renderType: Text.NativeRendering
    }
    component Encabezado: Texto {
        color: Estilo.texto2; font.pixelSize: 12; font.weight: Font.DemiBold
        font.capitalization: barra.estiloPag === "lista" ? Font.AllUppercase : Font.MixedCase
        leftPadding: 4; topPadding: 14; bottomPadding: 6
    }
    component Pagina: Column {
        id: pag
        property bool activa
        property int lado: 1                // -1: entra desde la izquierda (volver a inicio)
        width: parent.width
        spacing: 0
        visible: opacity > 0.01
        opacity: activa ? 1 : 0
        enabled: activa
        // La que sale se va rapido (120 ms); la que entra se desliza 18 px en 320 ms, sin rebote largo.
        Behavior on opacity { NumberAnimation { duration: Estilo.t(pag.activa ? 240 : 120); easing.type: Easing.OutCubic } }
        transform: Translate { id: corrimiento }
        onActivaChanged: if (activa) { entrar.from = barra.flotante ? 0 : 18 * pag.lado; entrar.restart(); }
        NumberAnimation { id: entrar; target: corrimiento; property: "x"; to: 0; duration: Estilo.t(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos }
    }
    // Un elemento del portapapeles: texto (hasta 4 lineas; si es mas largo, "+N caracteres") o imagen
    // con su miniatura. Un clic lo vuelve a copiar.
    component TarjetaClip: Rectangle {
        id: tc
        property var dato
        readonly property bool copiado: barra.clipCopiado === dato.id
        readonly property int mostrados: dato.img ? 0 : textoClip.text.length
        readonly property bool largo: !dato.img && (dato.largo > mostrados + 1 || textoClip.truncated)
        width: parent.width
        height: dato.img ? imagenClip.height + 16 : columnaClip.implicitHeight + 22
        radius: 14
        color: zonaClip.containsMouse ? Estilo.hover : Estilo.tarjeta
        border.width: copiado ? 1.5 : 0; border.color: Estilo.acento
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        scale: zonaClip.pressed ? 0.98 : 1
        Behavior on scale { NumberAnimation { duration: Estilo.t(zonaClip.pressed ? 80 : 300); easing.type: zonaClip.pressed ? Easing.OutQuad : Easing.OutBack } }
        Column {
            id: columnaClip
            visible: !tc.dato.img
            x: 14; y: 11; width: parent.width - 28
            spacing: 6
            Texto {
                id: textoClip
                width: parent.width
                text: tc.dato.texto || ""; textFormat: Text.PlainText
                wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight
                font.pixelSize: 13; lineHeight: 1.1
            }
            // Largo: no se muestra entero; se dice cuanto falta.
            Rectangle {
                visible: tc.largo
                width: textoMas.implicitWidth + 16; height: 20; radius: 10; color: Estilo.hundido
                Texto {
                    id: textoMas; anchors.centerIn: parent
                    text: "+ " + Math.max(0, tc.dato.largo - tc.mostrados).toLocaleString(Qt.locale("es_MX"), "f", 0) + " caracteres"
                    font.pixelSize: 11; font.weight: Font.DemiBold; color: Estilo.texto2
                }
            }
        }
        ClippingRectangle {
            id: imagenClip
            visible: tc.dato.img
            x: 8; y: 8; width: parent.width - 16
            // Sin agrandar: una imagen chica se ve a su tamano, centrada; una grande, entera hasta 160 px de alto.
            height: tc.dato.img ? Math.max(54, Math.min(160, tc.dato.alto * Math.min(1, width / Math.max(1, tc.dato.ancho)))) : 0
            radius: 10; color: Estilo.hundido
            Image {
                anchors.fill: parent
                source: tc.dato.img ? "file://" + Estilo.tmp + "/menisco-barra-clip-" + tc.dato.id : ""
                anchors.margins: 6
                sourceSize.width: 640
                fillMode: Image.PreserveAspectFit
                asynchronous: true; cache: false
            }
            Rectangle {
                anchors { left: parent.left; bottom: parent.bottom; margins: 7 }
                width: textoTam.implicitWidth + 14; height: 20; radius: 10; color: Qt.alpha("#000000", 0.6)
                Texto { id: textoTam; anchors.centerIn: parent; text: (tc.dato.formato ? tc.dato.formato + " · " : "") + tc.dato.ancho + "×" + tc.dato.alto; font.pixelSize: 11; color: "#ffffff" }
            }
        }
        // "Copiado": aparece arriba a la derecha y se va solo.
        Rectangle {
            anchors { right: parent.right; top: parent.top; margins: 8 }
            width: filaCopiado.implicitWidth + 14; height: 22; radius: 11
            color: Estilo.acento
            opacity: tc.copiado ? 1 : 0
            scale: tc.copiado ? 1 : 0.8
            Behavior on opacity { NumberAnimation { duration: Estilo.t(180) } }
            Behavior on scale { NumberAnimation { duration: Estilo.t(260); easing.type: Easing.OutBack } }
            Row {
                id: filaCopiado; anchors.centerIn: parent; spacing: 4
                Simbolo { anchors.verticalCenter: parent.verticalCenter; text: "check"; font.pixelSize: 14; color: Estilo.sobreAcento }
                Texto { anchors.verticalCenter: parent.verticalCenter; text: "Copiado"; font.pixelSize: 11; font.weight: Font.DemiBold; color: Estilo.sobreAcento }
            }
        }
        MouseArea { id: zonaClip; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.copiarClip(tc.dato.id) }
    }

    component Volver: Item {
        property alias text: tituloVolver.text
        width: parent.width; height: 46
        // En ventana flotante no se vuelve, se cierra: titulo a la izquierda y la X a la derecha.
        Redondo { id: atras; icono: barra.flotante ? "close" : "chevron_left"; chico: true; x: barra.flotante ? parent.width - width : 0; anchors.verticalCenter: parent.verticalCenter; onPulsado: barra.ir("inicio") }
        Texto { id: tituloVolver; x: barra.flotante ? 4 : atras.width + 8; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 17; font.weight: Font.DemiBold }
    }
    component Redondo: Rectangle {
        id: red
        property string icono
        property bool chico: false
        property bool blanco: false
        property bool rojo: false
        signal pulsado()
        width: chico ? 32 : 40; height: width; radius: width / 2
        color: blanco ? Estilo.activo : (zonaR.containsMouse ? Estilo.realce : Estilo.tarjeta)
        border.width: 1; border.color: blanco ? Estilo.activoBorde : Estilo.linea
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        Simbolo { anchors.centerIn: parent; text: red.icono; color: red.blanco ? Estilo.iconoActivo : red.rojo ? Estilo.peligro : Estilo.texto; font.pixelSize: red.chico ? 20 : 19 }
        MouseArea { cursorShape: Qt.PointingHandCursor; id: zonaR; anchors.fill: parent; hoverEnabled: true; onClicked: red.pulsado() }
    }
    // Boton cuadrado del encabezado (Ajustes, Energia): 40x40, radio 12.
    component BotonCuadro: Rectangle {
        id: bc
        property string icono
        signal pulsado()
        width: 40; height: 40; radius: 12
        color: zonaBc.containsMouse ? Estilo.realce : Estilo.tarjeta
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        Simbolo { anchors.centerIn: parent; text: bc.icono; font.pixelSize: 19; color: Estilo.texto }
        MouseArea { id: zonaBc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bc.pulsado() }
    }
    // Anterior / pausa / siguiente del reproductor. La pausa es un circulo de acento.
    component BotonReproductor: Rectangle {
        id: br
        property string icono
        property bool principal: false
        signal pulsado()
        width: principal ? 36 : 32; height: width; radius: width / 2
        color: principal ? Estilo.acento : zonaBr.containsMouse ? Estilo.realce : Estilo.nada
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        Simbolo { anchors.centerIn: parent; text: br.icono; font.pixelSize: br.principal ? 20 : 19; color: br.principal ? Estilo.sobreAcento : Estilo.texto2 }
        MouseArea { id: zonaBr; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: br.pulsado() }
    }
    // Boton rapido: icono en un cuadro de 32x32; encendido = cuadro de acento y borde de acento de 1.5 px.
    // La flecha (Red, Bluetooth) abre la subpagina; el resto de la tarjeta alterna.
    component Rapido: Rectangle {
        id: rap
        property string icono
        property string titulo
        property string detalle
        property bool activa
        property bool flecha: false
        property string clave: ""           // id de la funcion: en Onix da su color de iOS (Estilo.ios)
        readonly property color tono: Estilo.ios(clave)
        signal pulsado()
        signal abrir()
        height: 62; radius: 16
        color: zonaQ.containsMouse ? Estilo.realce : Estilo.tarjeta
        border.width: activa ? 1.5 : 0; border.color: rap.tono
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
        Rectangle {
            id: cuadro
            x: 14; anchors.verticalCenter: parent.verticalCenter
            width: 32; height: 32; radius: 10
            color: rap.activa ? rap.tono : Estilo.hundido
            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
            Simbolo { anchors.centerIn: parent; text: rap.icono; relleno: rap.activa ? 1 : 0; font.pixelSize: 19; color: rap.activa ? Estilo.sobreIos(rap.clave) : Estilo.texto2
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } } }
        }
        Column {
            anchors { left: cuadro.right; leftMargin: 11; right: parent.right; rightMargin: rap.flecha ? 30 : 10; verticalCenter: parent.verticalCenter }
            spacing: 2
            Texto { text: rap.titulo; font.pixelSize: 14; font.weight: Font.DemiBold; width: parent.width; elide: Text.ElideRight }
            TextoVivo { visible: rap.detalle !== ""; text: rap.detalle; color: Estilo.texto2; font.pixelSize: 12; limite: parent.width }
        }
        MouseArea { cursorShape: Qt.PointingHandCursor; id: zonaQ; anchors.fill: parent; hoverEnabled: true; onClicked: rap.pulsado() }
        Item {
            visible: rap.flecha
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
            width: 34
            Simbolo { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: "chevron_right"; font.pixelSize: 18; color: zonaF.containsMouse ? Estilo.texto : Estilo.texto2 }
            MouseArea { id: zonaF; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: rap.abrir() }
        }
    }
    // Columna de nivel con menisco: el agua (acento) sube desde abajo y su borde es una curva concava,
    // los lados mas altos que el centro. Se controla arrastrando, con la rueda (pasos de 5) y con las
    // flechas arriba y abajo cuando tiene foco. La curva solo se usa aqui.
    component ColumnaNivel: FocusScope {
        id: cn
        property string icono
        property real valor                 // 0..1, lo que dice el sistema
        property bool pulsable: false       // el icono alterna silencio
        property string clave: ""           // en Onix: color de iOS (mic naranja, brillo amarillo)
        property color relleno: Estilo.ios(clave)   // color del agua; Onix lo pisa con la paleta ambar
        signal cambiar(real v)
        signal iconoPulsado()
        property real vivo: valor
        onValorChanged: if (!zonaC.pressed) vivo = valor
        readonly property real alto: 128
        height: alto
        activeFocusOnTab: true
        // ---- Agua ----
        // El nivel dibujado sigue a "vivo" con un resorte (se pasa un poco y se asienta); el agua se bambolea
        // con dos modos de oscilacion amortiguados: la inclinacion (la empuja el arrastre de lado) y el abultado
        // del centro (lo empuja la aceleracion del nivel). Encima, un oleaje muy suave siempre en marcha.
        // Sin movimiento (modo juego o rebote apagado) el nivel va directo a su valor y el agua queda plana.
        readonly property bool conAgua: !Estilo.juego && Estilo.valor("rebote") !== "nada"
        property real nivelPos: 0           // 0..1, lo que se dibuja
        property real nivelVel: 0
        property real inclina: 0            // px en los bordes (mas arriba un lado que el otro)
        property real inclinaVel: 0
        property real abulta: 0             // px entre bordes y centro
        property real abultaVel: 0
        property real fase: 0
        property real ultimoX: -1
        property string ruta: ""
        readonly property real cima: alto * (1 - nivelPos)       // altura del agua desde arriba, sin la curva
        Component.onCompleted: { nivelPos = vivo; ruta = trazar(); }
        onWidthChanged: ruta = trazar()
        // Curva base (menisco): y = alto - valor*alto; c = min(6, valor*0.5, (100-valor)*0.5 + 1.5), valor en 0..100.
        // Es el cubico del diseno, muestreado en 24 puntos para sumarle el oleaje.
        function trazar() {
            const W = width, H = alto;
            if (W <= 0) return "";
            const pct = nivelPos * 100, y = H - nivelPos * H;
            const c = Math.min(6, pct * 0.5, (100 - pct) * 0.5 + 1.5);
            const yE = y - c, yC = y + 0.55 * c;
            // Casi vacia o casi llena, el agua apenas se mueve: no hay donde.
            const f = conAgua ? Math.max(0, Math.min(1, pct / 12, (100 - pct) / 12 + 0.3)) : 0;
            let d = "";
            for (let i = 0; i <= 24; i++) {
                const t = i / 24, m = 1 - t;
                const x = 3 * m * m * t * 0.22 * W + 3 * m * t * t * 0.78 * W + t * t * t * W;
                const u = x / W;
                const ola = f * (inclina * (2 * u - 1) + abulta * Math.cos(2 * Math.PI * u)
                                 + 0.9 * Math.sin(2 * Math.PI * 1.3 * u + fase * 1.7) + 0.5 * Math.sin(2 * Math.PI * 2.1 * u - fase * 2.6));
                d += (i === 0 ? "M " : " L ") + x.toFixed(1) + "," + ((m * m * m + t * t * t) * yE + 3 * m * t * yC + ola).toFixed(1);
            }
            return d + " L " + W + "," + H + " L 0," + H + " Z";
        }
        FrameAnimation {
            running: barra.abierta && cn.visible
            onTriggered: {
                const dt = Math.min(frameTime, 0.033);
                if (dt <= 0) return;
                if (!cn.conAgua) { cn.nivelPos = cn.vivo; cn.ruta = cn.trazar(); return; }
                cn.fase += dt;
                // Nivel: resorte (poco pasado, se asienta en ~0.5 s).
                const acc = 240 * (cn.vivo - cn.nivelPos) - 22 * cn.nivelVel;
                cn.nivelVel += acc * dt;
                cn.nivelPos = Math.max(0, Math.min(1, cn.nivelPos + cn.nivelVel * dt));
                // Velocidad del cursor de lado, solo mientras se arrastra.
                let vx = 0;
                if (zonaC.pressed) { vx = cn.ultimoX >= 0 ? (zonaC.mouseX - cn.ultimoX) / dt : 0; cn.ultimoX = zonaC.mouseX; }
                else cn.ultimoX = -1;
                // Modos: inclinacion (~2 Hz) y abultado (~3.5 Hz), ambos poco amortiguados.
                cn.inclinaVel += (-190 * cn.inclina - 3.4 * cn.inclinaVel + 2.2 * vx) * dt;
                cn.inclina = Math.max(-13, Math.min(13, cn.inclina + cn.inclinaVel * dt));
                cn.abultaVel += (-480 * cn.abulta - 9 * cn.abultaVel - 25 * acc) * dt;
                cn.abulta = Math.max(-8, Math.min(8, cn.abulta + cn.abultaVel * dt));
                cn.ruta = cn.trazar();
            }
        }
        function paso(d) { vivo = Math.max(0, Math.min(1, Math.round((vivo + d) * 20) / 20)); cambiar(vivo); }
        Keys.onUpPressed: paso(0.05)
        Keys.onDownPressed: paso(-0.05)
        ClippingRectangle {
            anchors.fill: parent; radius: 14; color: Estilo.hundido
            Shape {
                width: cn.width; height: cn.alto
                preferredRendererType: Shape.CurveRenderer
                ShapePath { fillColor: cn.relleno; strokeWidth: -1; PathSvg { path: cn.ruta } }
            }
        }
        TextoVivo {
            x: 12; y: 10
            text: String(Math.round(cn.vivo * 100))
            color: cn.cima < 26 ? Estilo.sobreIos(cn.clave) : Estilo.texto
            font { family: Estilo.fuenteMono; pixelSize: 15 }
            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
        }
        Simbolo {
            x: 12; y: cn.alto - height - 10
            text: cn.icono; font.pixelSize: 17
            color: cn.cima < cn.alto - 36 ? Estilo.sobreIos(cn.clave) : Estilo.texto2
            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
        }
        Rectangle { anchors.fill: parent; radius: 14; color: "transparent"; border.width: 1.5; border.color: Estilo.acento; visible: cn.activeFocus }
        MouseArea {
            id: zonaC
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function mover(m) { cn.vivo = Math.max(0, Math.min(1, 1 - m.y / height)); cn.cambiar(cn.vivo); }
            onPressed: m => { cn.forceActiveFocus(); mover(m); }
            onPositionChanged: m => { if (pressed) mover(m); }
            onWheel: w => cn.paso(w.angleDelta.y > 0 ? 0.05 : -0.05)
        }
        // El icono alterna silencio (volumen y microfono); queda encima del area de arrastre.
        MouseArea {
            enabled: cn.pulsable
            x: 0; y: cn.alto - 40; width: 44; height: 40
            cursorShape: Qt.PointingHandCursor
            onClicked: cn.iconoPulsado()
        }
    }
    // Deslizador horizontal de la pagina de sonido (volumen por app).
    component Nivel: Rectangle {
        id: niv
        property string icono: ""
        property string etiqueta: ""
        property real valor
        property bool flecha: false
        signal cambiar(real v)
        signal icono_pulsado()
        signal flecha_pulsada()
        property real vivo: valor
        onValorChanged: if (!zonaN.pressed) vivo = valor
        width: parent.width; height: 40; radius: 14; color: Estilo.tarjeta
        Simbolo { id: inv; visible: niv.icono !== ""; x: 10; anchors.verticalCenter: parent.verticalCenter; text: niv.icono; font.pixelSize: 19; color: Estilo.texto2
            MouseArea { cursorShape: Qt.PointingHandCursor; id: zIcoN; hoverEnabled: true; anchors.fill: parent; anchors.margins: -6; onClicked: niv.icono_pulsado() } }
        Texto { id: etq; visible: niv.etiqueta !== ""; x: 12; width: 76; anchors.verticalCenter: parent.verticalCenter; text: niv.etiqueta; font.pixelSize: 12; elide: Text.ElideRight }
        Rectangle {
            id: pista
            anchors { left: niv.etiqueta ? etq.right : inv.right; leftMargin: 10; right: valorTxt.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
            height: 20; radius: 10; color: Estilo.hundido
            Rectangle { height: parent.height; radius: 10; color: Estilo.acento; width: Math.max(height, parent.width * niv.vivo) }
            MouseArea { cursorShape: Qt.PointingHandCursor
                id: zonaN
                anchors.fill: parent
                function mover(m) { niv.vivo = Math.max(0, Math.min(1, m.x / width)); niv.cambiar(niv.vivo); }
                onPressed: m => mover(m)
                onPositionChanged: m => mover(m)
            }
        }
        TextoVivo { id: valorTxt; anchors { right: niv.flecha ? fl.left : parent.right; rightMargin: niv.flecha ? 2 : 10; verticalCenter: parent.verticalCenter } text: String(Math.round(niv.vivo * 100)); color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 11 } }
        Simbolo { id: fl; visible: niv.flecha; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: "chevron_right"; font.pixelSize: 18; color: zFlechaN.containsMouse ? Estilo.texto : Estilo.texto2
            MouseArea { cursorShape: Qt.PointingHandCursor; id: zFlechaN; hoverEnabled: true; anchors.fill: parent; anchors.margins: -6; onClicked: niv.flecha_pulsada() } }
    }
    // Dispositivo Bluetooth con su estado: conectando y desconectando llevan una ruedita al lado; el
    // conectado lleva tarjeta + borde de acento de 1.5 px + palomita de acento; si falla, borde rojo y
    // "Reintentar". Falla = pasa de Conectando a Desconectado, o 15 s sin conectar.
    // Fila de las subpaginas (dispositivos Bluetooth, redes, salidas de sonido). Su aspecto sigue el
    // estilo de los botones rapidos (barra.estiloPag): tarjetas (el de siempre), burbujas, pildoras,
    // lista (Ajustes del iPhone), chips o botones partidos. La logica de cada pagina no cambia.
    // `extra`: "delete" en tarjetas (papelera, borra al momento); en los demas estilos "info", que abre
    // la ficha del dispositivo (la pone FilaBt debajo de la fila, o la pagina debajo del grupo en
    // burbujas y chips, donde se abre con clic derecho).
    component Fila: Item {
        id: f
        property string icono
        property string titulo
        property string detalle
        property string detalleCorto: detalle  // la lista lo pone a la derecha del nombre: cabe poco
        property string insignia: ""        // bateria (sin %): burbujas y chips la muestran aparte
        property bool marcada: false
        property string clave: ""
        property bool tenue: false          // dispositivos cercanos sin emparejar
        property bool fallo: false
        property bool ocupado: false        // ruedita (conectando, emparejando)
        property color tintaOcupado: tono
        property bool caja: false           // tarjetas: icono dentro de un cuadro (Bluetooth)
        property string extra: ""
        property bool abierto: false        // su ficha de informacion esta abierta
        property real bajo: 0               // alto de lo que va debajo de la fila (la ficha)
        signal pulsada()
        signal extraPulsado()
        readonly property string estilo: barra.estiloPag
        readonly property color tono: Estilo.ios(clave)
        readonly property color sobre: Estilo.sobreIos(clave)
        readonly property bool primera: Positioner.isFirstItem
        readonly property real maximo: parent ? parent.width : 0
        readonly property real altoFila: vista.item ? vista.item.height : 0
        // Chips: ancho natural; el grupo los estira para que cada renglon llene el ancho (barra.justificar).
        readonly property real natural: estilo === "chips" && vista.item ? Math.min(vista.item.implicitWidth, maximo) : -1
        property real ancho: -1
        function clic(boton) {
            if (boton === Qt.RightButton) { if (extra !== "") extraPulsado(); }
            else pulsada();
        }

        width: estilo === "burbujas" ? (maximo - 18) / 4
             : estilo === "chips" ? (ancho > 0 ? ancho : Math.max(0, natural))
             : maximo
        height: altoFila + bajo
        opacity: tenue && estilo === "tarjetas" ? 0.75 : 1
        Loader {
            id: vista
            width: f.width
            sourceComponent: ({ tarjetas: cFTarjetas, burbujas: cFBurbujas, pildoras: cFPildoras, lista: cFLista,
                                chips: cFChips, partidos: cFPartidos })[f.estilo] ?? cFTarjetas
        }

        // Tarjetas: la de siempre. Marcada = tarjeta + borde de 1.5 px + palomita.
        Component {
            id: cFTarjetas
            Rectangle {
                height: (f.caja || f.detalle !== "") ? 52 : 44; radius: 14
                color: (f.marcada || f.fallo || (f.ocupado && !f.tenue)) ? Estilo.tarjeta : (zT.containsMouse ? Estilo.realce : Estilo.nada)
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                border.width: f.marcada || f.fallo ? 1.5 : 0; border.color: f.fallo ? Estilo.peligro : f.tono
                Item {
                    id: icT
                    x: f.caja ? 10 : 6; width: 32; height: 32; anchors.verticalCenter: parent.verticalCenter
                    Rectangle { anchors.fill: parent; radius: 10; visible: f.caja; color: Estilo.hundido }
                    Simbolo {
                        anchors.centerIn: parent; text: f.icono; font.pixelSize: 19
                        color: f.fallo ? Estilo.peligro : f.marcada ? f.tono : Estilo.texto2
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                    }
                }
                Column {
                    anchors { left: icT.right; leftMargin: f.caja ? 11 : 4; right: ladoT.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 1
                    Texto { text: f.titulo; width: parent.width; elide: Text.ElideRight; font { pixelSize: 14; weight: Font.DemiBold } }
                    TextoVivo { visible: f.detalle !== ""; text: f.detalle; limite: parent.width; font.pixelSize: 12; color: f.fallo ? Estilo.peligro : Estilo.texto2 }
                }
                // Al lado: ruedita, palomita o "Reintentar".
                Item {
                    id: ladoT
                    anchors { right: parent.right; rightMargin: f.extra !== "" ? 46 : 12; verticalCenter: parent.verticalCenter }
                    width: f.fallo ? reintentarT.implicitWidth : 20; height: 20
                    Ruedita { anchors.centerIn: parent; visible: f.ocupado; tinta: f.tintaOcupado }
                    Simbolo {
                        anchors.centerIn: parent; text: "check"; font.pixelSize: 19; color: f.tono
                        opacity: f.marcada && !f.ocupado ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Estilo.t(180) } }
                    }
                    Texto { id: reintentarT; anchors.centerIn: parent; visible: f.fallo; text: "Reintentar"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Estilo.peligro }
                }
                MouseArea { id: zT; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.pulsada() }
                Rectangle {
                    visible: f.extra !== ""
                    width: 30; height: 30; radius: 10; anchors { right: parent.right; rightMargin: 9; verticalCenter: parent.verticalCenter }
                    color: zExT.containsMouse ? Estilo.hundido : Estilo.nada
                    Simbolo { anchors.centerIn: parent; text: f.extra; font.pixelSize: 18; color: zExT.containsMouse && f.extra === "delete" ? Estilo.peligro : Estilo.texto2 }
                    MouseArea { id: zExT; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.extraPulsado() }
                }
            }
        }

        // Burbujas: circulo de 48 px con el nombre debajo; conectado, el circulo toma su color.
        // Los cercanos son circulos punteados mas chicos. Clic derecho: ficha del dispositivo.
        Component {
            id: cFBurbujas
            Item {
                readonly property real lado: f.tenue ? 40 : 48
                height: lado + 6 + nombreB.implicitHeight + 6
                Rectangle {
                    id: circuloB
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: parent.lado; height: width; radius: width / 2
                    color: f.marcada ? (zB.containsMouse ? Estilo.aclarar(f.tono) : f.tono) : f.tenue ? (zB.containsMouse ? Estilo.realce : "transparent") : zB.containsMouse ? Estilo.realce : Estilo.hover
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                    border.width: f.fallo ? 1.5 : f.abierto ? 2 : 0; border.color: f.fallo ? Estilo.peligro : f.marcada ? Estilo.texto : f.tono
                    scale: zB.pressed ? 0.9 : 1
                    Behavior on scale { NumberAnimation { duration: Estilo.t(zB.pressed ? 80 : 360); easing.type: zB.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2) } }
                    Punteado { visible: f.tenue && !f.fallo; anchors.fill: parent; radio: width / 2 }
                    Simbolo {
                        anchors.centerIn: parent; visible: !f.ocupado
                        text: f.fallo ? "error" : f.icono; relleno: f.marcada ? 1 : 0; font.pixelSize: f.tenue ? 19 : 21
                        color: f.fallo ? Estilo.peligro : f.marcada ? f.sobre : f.tenue ? Estilo.texto2 : Estilo.texto
                    }
                    Ruedita { anchors.centerIn: parent; visible: f.ocupado; tinta: f.marcada ? f.sobre : f.tintaOcupado }
                    Rectangle {   // bateria
                        visible: f.insignia !== ""
                        anchors { right: parent.right; bottom: parent.bottom; rightMargin: -4; bottomMargin: -3 }
                        width: textoInsignia.implicitWidth + 8; height: 16; radius: 8; color: Estilo.fondo
                        Texto { id: textoInsignia; anchors.centerIn: parent; text: f.insignia; font.pixelSize: 10; font.weight: Font.DemiBold }
                    }
                    MouseArea {
                        id: zB
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: m => f.clic(m.button)
                    }
                }
                Texto {
                    id: nombreB
                    anchors { top: circuloB.bottom; topMargin: 6 }
                    width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                    wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.95
                    text: f.titulo; font.pixelSize: 12
                    color: f.fallo ? Estilo.peligro : (f.marcada || f.abierto) ? Estilo.texto : Estilo.texto2
                }
            }
        }

        // Pildoras: conectada, la pildora entera toma su color. El tramo de la derecha abre la ficha
        // (flecha que gira); en los cercanos es un "+".
        Component {
            id: cFPildoras
            Rectangle {
                id: pP
                readonly property color tinta: f.marcada ? f.sobre : Estilo.texto
                readonly property bool conTramo: f.extra !== "" || f.tenue
                height: f.tenue ? 40 : 46; radius: height / 2
                color: f.marcada ? ((zP.containsMouse || zExP.containsMouse) ? Estilo.aclarar(f.tono) : f.tono)
                     : (zP.containsMouse || zExP.containsMouse) ? Estilo.realce : f.tenue ? "transparent" : Estilo.hover
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                border.width: f.fallo ? 1.5 : f.tenue ? 1 : 0; border.color: f.fallo ? Estilo.peligro : Estilo.linea
                Simbolo {
                    id: icP; x: 15; anchors.verticalCenter: parent.verticalCenter; visible: !f.ocupado
                    text: f.fallo ? "error" : f.icono; relleno: f.marcada ? 1 : 0; font.pixelSize: 19
                    color: f.fallo ? Estilo.peligro : f.tenue ? Estilo.texto2 : pP.tinta
                }
                Ruedita { anchors.centerIn: icP; visible: f.ocupado; tinta: f.marcada ? f.sobre : f.tintaOcupado }
                Column {
                    anchors { left: icP.right; leftMargin: 10; right: tramoP.visible ? tramoP.left : parent.right; rightMargin: tramoP.visible ? 6 : 14; verticalCenter: parent.verticalCenter }
                    Texto { width: parent.width; elide: Text.ElideRight; text: f.titulo; font.pixelSize: 13; font.weight: f.tenue ? Font.Medium : Font.DemiBold; color: pP.tinta }
                    TextoVivo {
                        visible: f.detalle !== "" && !f.tenue
                        limite: parent.width; text: f.detalle; font.pixelSize: 12
                        color: f.fallo ? Estilo.peligro : f.marcada ? Qt.alpha(pP.tinta, 0.78) : Estilo.texto2
                    }
                }
                MouseArea { id: zP; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.pulsada() }
                Item {
                    id: tramoP
                    visible: pP.conTramo
                    anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                    width: 40
                    Rectangle { width: 1; height: parent.height; color: f.marcada ? Qt.alpha(pP.tinta, 0.25) : Estilo.linea }
                    Simbolo {
                        anchors.centerIn: parent
                        text: f.tenue ? "add" : "expand_more"; font.pixelSize: 19
                        rotation: f.abierto ? 180 : 0
                        Behavior on rotation { NumberAnimation { duration: Estilo.t(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                        color: f.marcada ? pP.tinta : zExP.containsMouse || f.abierto ? Estilo.texto : Estilo.texto2
                    }
                    MouseArea {
                        id: zExP; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: f.extra !== "" ? f.extraPulsado() : f.pulsada()
                    }
                }
            }
        }

        // Lista: filas dentro de una tarjeta (la pone Grupo), separadas por una linea, como Ajustes del
        // iPhone. El estado va a la derecha; la "i" abre la ficha debajo.
        Component {
            id: cFLista
            Item {
                height: 46
                Rectangle { anchors.fill: parent; color: zL.containsMouse ? Estilo.realce : "transparent"; Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } } }
                Rectangle { visible: !f.primera; x: 14; width: parent.width - 14; height: 1; color: Estilo.linea }
                Texto {
                    anchors { left: parent.left; leftMargin: 14; right: ladoL.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: f.titulo; font.pixelSize: 14; font.weight: f.marcada ? Font.DemiBold : Font.Medium; elide: Text.ElideRight
                    color: f.fallo ? Estilo.peligro : Estilo.texto
                }
                MouseArea { id: zL; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.pulsada() }
                Row {
                    id: ladoL
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 10
                    // Conectado: pastilla con el color del ajuste, se ve sin leer.
                    Rectangle {
                        visible: !f.tenue && f.detalle !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        width: textoEstL.implicitWidth + (f.marcada ? 18 : 0); height: f.marcada ? 24 : textoEstL.implicitHeight; radius: 12
                        color: f.marcada ? Qt.alpha(f.tono, 0.2) : "transparent"
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                        TextoVivo {
                            id: textoEstL
                            anchors.centerIn: parent
                            text: f.detalleCorto; font.pixelSize: 13; font.weight: f.marcada ? Font.DemiBold : Font.Normal
                            color: f.fallo ? Estilo.peligro : f.marcada ? f.tono : Estilo.texto2
                        }
                    }
                    Ruedita { anchors.verticalCenter: parent.verticalCenter; visible: f.ocupado; tinta: f.tintaOcupado }
                    Simbolo { visible: f.marcada && f.extra === ""; anchors.verticalCenter: parent.verticalCenter; text: "check"; font.pixelSize: 19; color: f.tono }
                    BotonInfo { visible: f.extra !== ""; anchors.verticalCenter: parent.verticalCenter; tono: f.tono; abierto: f.abierto; onPulsado: f.extraPulsado() }
                }
            }
        }

        // Chips: fichas con icono y nombre que se llenan de color al conectarse; los cercanos punteados
        // y con "+". Cada renglon se estira hasta llenar el ancho; el contenido va centrado.
        Component {
            id: cFChips
            Rectangle {
                id: pC
                readonly property color tinta: f.marcada ? f.sobre : Estilo.texto
                implicitWidth: filaC.implicitWidth + 26
                height: 36; radius: 18
                color: f.marcada ? (zC.containsMouse ? Estilo.aclarar(f.tono) : f.tono) : zC.containsMouse ? Estilo.realce : f.tenue ? "transparent" : Estilo.tarjeta
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                border.width: f.tenue && !f.fallo && !f.abierto ? 0 : f.abierto ? 2 : 1
                border.color: f.fallo ? Estilo.peligro : f.abierto ? (f.marcada ? Estilo.texto : f.tono) : f.marcada ? f.tono : Estilo.borde
                scale: zC.pressed ? 0.94 : 1
                Behavior on scale { NumberAnimation { duration: Estilo.t(zC.pressed ? 80 : 360); easing.type: zC.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2) } }
                Punteado { visible: f.tenue && !f.fallo; anchors.fill: parent; radio: height / 2 }
                Row {
                    id: filaC
                    x: Math.max(13, (pC.width - implicitWidth) / 2); anchors.verticalCenter: parent.verticalCenter
                    spacing: 7
                    Item {
                        width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter
                        Simbolo { anchors.centerIn: parent; visible: !f.ocupado; text: f.fallo ? "error" : f.tenue ? "add" : f.icono; relleno: f.marcada ? 1 : 0; font.pixelSize: 17
                                  color: f.fallo ? Estilo.peligro : f.tenue ? Estilo.texto2 : pC.tinta }
                        Ruedita { anchors.centerIn: parent; visible: f.ocupado; tinta: f.marcada ? f.sobre : f.tintaOcupado }
                    }
                    Texto {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, f.maximo - 90); elide: Text.ElideRight
                        text: f.titulo
                        font.pixelSize: 13; font.weight: Font.Medium
                        color: f.fallo ? Estilo.peligro : pC.tinta
                    }
                    Texto {
                        visible: f.insignia !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        text: f.insignia + " %"; font.pixelSize: 11; color: f.marcada ? Qt.alpha(pC.tinta, 0.8) : Estilo.texto2
                    }
                }
                MouseArea {
                    id: zC
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: m => f.clic(m.button)
                }
            }
        }

        // Botones partidos (Windows 11): boton ancho con el estado; el tramo "···" de la derecha abre la
        // ficha. Los cercanos llevan un boton "Emparejar".
        Component {
            id: cFPartidos
            Rectangle {
                id: pW
                readonly property color tinta: f.marcada ? f.sobre : Estilo.texto
                height: f.tenue ? 40 : 46; radius: 10
                color: f.marcada ? ((zW.containsMouse || zExW.containsMouse) ? Estilo.aclarar(f.tono) : f.tono)
                     : (zW.containsMouse || zExW.containsMouse) ? Estilo.realce : f.tenue ? "transparent" : Estilo.hover
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                border.width: 1; border.color: f.fallo ? Estilo.peligro : f.marcada ? f.tono : Estilo.linea
                Simbolo {
                    id: icW; x: 12; anchors.verticalCenter: parent.verticalCenter; visible: !f.ocupado
                    text: f.fallo ? "error" : f.icono; relleno: f.marcada ? 1 : 0; font.pixelSize: 19
                    color: f.fallo ? Estilo.peligro : f.tenue ? Estilo.texto2 : pW.tinta
                }
                Ruedita { anchors.centerIn: icW; visible: f.ocupado; tinta: f.marcada ? f.sobre : f.tintaOcupado }
                Column {
                    anchors { left: icW.right; leftMargin: 10; right: tramoW.visible ? tramoW.left : emparejarW.visible ? emparejarW.left : parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    Texto { width: parent.width; elide: Text.ElideRight; text: f.titulo; font.pixelSize: 13; font.weight: f.tenue ? Font.Medium : Font.DemiBold; color: pW.tinta }
                    TextoVivo {
                        visible: f.detalle !== "" && !f.tenue
                        limite: parent.width; text: f.detalle; font.pixelSize: 12
                        color: f.fallo ? Estilo.peligro : f.marcada ? Qt.alpha(pW.tinta, 0.8) : Estilo.texto2
                    }
                }
                MouseArea { id: zW; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.pulsada() }
                Rectangle {
                    id: emparejarW
                    visible: f.tenue && !f.ocupado
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    width: textoEmp.implicitWidth + 16; height: 24; radius: 6; color: Estilo.hover
                    Texto { id: textoEmp; anchors.centerIn: parent; text: "Emparejar"; font.pixelSize: 11 }
                }
                Item {
                    id: tramoW
                    visible: f.extra !== ""
                    anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                    width: 34
                    Rectangle { width: 1; height: parent.height; color: f.marcada ? Qt.alpha(pW.tinta, 0.3) : Estilo.linea }
                    Rectangle {
                        anchors.centerIn: parent; width: 26; height: 26; radius: 6
                        color: f.abierto ? (f.marcada ? Qt.alpha(pW.tinta, 0.22) : Estilo.realce) : "transparent"
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                        Simbolo { anchors.centerIn: parent; text: "more_horiz"; font.pixelSize: 17; color: f.marcada ? pW.tinta : f.abierto ? Estilo.texto : Estilo.texto2 }
                    }
                    MouseArea { id: zExW; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.extraPulsado() }
                }
            }
        }
    }

    // Boton "i" de la lista, dibujado como el de iOS: aro fino con la "i"; abierta la ficha, se rellena.
    component BotonInfo: Item {
        id: bi
        property color tono
        property bool abierto: false
        signal pulsado()
        width: 22; height: 22
        Rectangle {
            anchors.centerIn: parent
            width: 20; height: 20; radius: 10
            color: bi.abierto ? bi.tono : zBi.containsMouse ? Qt.alpha(bi.tono, 0.15) : "transparent"
            border.width: 1.5; border.color: bi.tono
            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
            scale: zBi.pressed ? 0.88 : 1
            Behavior on scale { NumberAnimation { duration: Estilo.t(zBi.pressed ? 80 : 300); easing.type: zBi.pressed ? Easing.OutQuad : Easing.OutBack } }
            // La "i": punto y palo dibujados (con la letra de la fuente quedaba torcida).
            Rectangle { x: 9; y: 4.5; width: 2.2; height: 2.2; radius: 1.1; color: bi.abierto ? "#ffffff" : bi.tono; anchors.horizontalCenter: parent.horizontalCenter }
            Rectangle { y: 8.2; width: 2; height: 7.4; radius: 1; color: bi.abierto ? "#ffffff" : bi.tono; anchors.horizontalCenter: parent.horizontalCenter }
        }
        MouseArea { id: zBi; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bi.pulsado() }
    }

    // Dispositivo Bluetooth emparejado: la logica de conectar (ruedita, error a los 15 s, reintentar)
    // y olvidar; el aspecto lo pone Fila. En pildoras, lista y partidos su ficha se abre debajo.
    component FilaBt: Fila {
        id: fb
        property var dispositivo
        readonly property int st: dispositivo ? dispositivo.state : BluetoothDeviceState.Disconnected
        readonly property bool conectando: st === BluetoothDeviceState.Connecting || (intentando && st !== BluetoothDeviceState.Connected)
        readonly property bool desconectando: st === BluetoothDeviceState.Disconnecting
        readonly property bool conectado: st === BluetoothDeviceState.Connected
        readonly property bool fichaAbajo: ["pildoras", "lista", "partidos"].includes(estilo)
        property bool intentando: false
        property int antes: st
        onStChanged: {
            if (st === BluetoothDeviceState.Connected) { intentando = false; fallo = false; espera.stop(); }
            else if (st === BluetoothDeviceState.Disconnected && antes === BluetoothDeviceState.Connecting) { intentando = false; fallo = true; espera.stop(); }
            antes = st;
        }
        Timer { id: espera; interval: 15000; onTriggered: { if (!fb.conectado) { fb.intentando = false; fb.fallo = true; } } }
        function pulsar() {
            if (conectado) { dispositivo.disconnect(); return; }
            fallo = false; intentando = true; espera.restart(); dispositivo.connect();
        }

        icono: barra.iconoBt(dispositivo)
        titulo: dispositivo ? dispositivo.name : ""
        detalle: fallo ? "No se pudo conectar"
               : dispositivo && dispositivo.pairing ? "Emparejando…"
               : desconectando ? "Desconectando…"
               : conectando ? "Conectando…"
               : conectado ? "Conectado" + (dispositivo.batteryAvailable ? " · " + Math.round(dispositivo.battery * 100) + " %" : "")
               : "Toca para conectar"
        detalleCorto: fallo ? "Error" : dispositivo && dispositivo.pairing ? "Emparejando…" : desconectando ? "Desconectando…"
                    : conectando ? "Conectando…" : conectado ? detalle : "No conectado"
        insignia: conectado && dispositivo.batteryAvailable ? String(Math.round(dispositivo.battery * 100)) : ""
        marcada: conectado
        ocupado: conectando || desconectando
        tintaOcupado: desconectando ? Estilo.texto2 : tono
        clave: "bt"; caja: true
        extra: estilo === "tarjetas" ? "delete" : "info"
        abierto: !!dispositivo && barra.btInfo === dispositivo.address
        bajo: fichaAbajo ? fichaFila.height : 0
        opacity: desconectando ? 0.6 : 1
        Behavior on opacity { NumberAnimation { duration: Estilo.t(180) } }
        onPulsada: pulsar()
        onExtraPulsado: {
            if (estilo === "tarjetas") { if (dispositivo) dispositivo.forget(); }
            else barra.btInfo = abierto ? "" : dispositivo.address;
        }
        FichaBt {
            id: fichaFila
            y: fb.altoFila
            width: fb.width
            dispositivo: fb.dispositivo
            abierta: fb.fichaAbajo && fb.abierto
            dentroDeLista: fb.estilo === "lista"
            onConectar: fb.pulsar()
        }
    }

    // Ficha de un dispositivo Bluetooth: se despliega (alto y contenido animados, sin rebote) con su
    // estado, bateria y direccion, y los botones Conectar/Desconectar y Olvidar.
    component FichaBt: Item {
        id: fi
        property var dispositivo
        property bool abierta: false
        property bool dentroDeLista: false  // en la tarjeta de la lista: sin fondo propio, con su linea
        signal conectar()
        property var visto: null            // el ultimo dispositivo: sigue escrito mientras se cierra
        onDispositivoChanged: if (dispositivo) visto = dispositivo
        Component.onCompleted: if (dispositivo) visto = dispositivo
        readonly property var d: visto
        readonly property bool conectado: !!d && d.state === BluetoothDeviceState.Connected
        // Se anima un valor de 0 a 1 y el alto sale de el (animar pixeles que dependen de otro
        // tamano animado hace que peleen).
        property real apertura: abierta ? 1 : 0
        Behavior on apertura { NumberAnimation { duration: Estilo.t(380); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
        height: (contenidoF.implicitHeight + (fi.dentroDeLista ? 0 : 8)) * apertura
        visible: apertura > 0.001
        clip: true
        Rectangle {
            id: contenidoF
            y: fi.dentroDeLista ? 0 : 8
            width: parent.width
            implicitHeight: colF.implicitHeight + 24
            height: implicitHeight
            radius: fi.dentroDeLista ? 0 : 14
            color: fi.dentroDeLista ? Qt.alpha(Estilo.hundido, 0.55) : Estilo.tarjeta
            border.width: fi.dentroDeLista ? 0 : 1; border.color: Estilo.linea
            opacity: Math.min(1, fi.apertura * 1.4 - 0.2)
            transform: Translate { y: (1 - fi.apertura) * -10 }
            Rectangle { visible: fi.dentroDeLista; x: 14; width: parent.width - 14; height: 1; color: Estilo.linea }
            Column {
                id: colF
                x: 14; y: 12; width: parent.width - 28
                spacing: 10
                Row {
                    spacing: 11
                    width: parent.width
                    Rectangle {
                        width: 38; height: 38; radius: 19
                        color: fi.conectado ? Estilo.ios("bt") : Estilo.hundido
                        Simbolo { anchors.centerIn: parent; text: barra.iconoBt(fi.d); relleno: fi.conectado ? 1 : 0; font.pixelSize: 20; color: fi.conectado ? Estilo.sobreIos("bt") : Estilo.texto2 }
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 49
                        Texto { width: parent.width; elide: Text.ElideRight; text: fi.d ? fi.d.name : ""; font.pixelSize: 14; font.weight: Font.DemiBold }
                        Texto { text: barra.tipoBt(fi.d) + " · " + (fi.conectado ? "Conectado" : "No conectado"); font.pixelSize: 12; color: Estilo.texto2 }
                    }
                }
                // Bateria: barra fina (verde, ambar por debajo del 20 %).
                Column {
                    visible: !!fi.d && fi.d.batteryAvailable && fi.conectado
                    width: parent.width
                    spacing: 5
                    Item {
                        width: parent.width; height: etiquetaBat.implicitHeight
                        Texto { id: etiquetaBat; text: "Batería"; font.pixelSize: 12; color: Estilo.texto2 }
                        TextoVivo { anchors.right: parent.right; text: fi.d && fi.d.batteryAvailable ? Math.round(fi.d.battery * 100) + " %" : ""; font.pixelSize: 12; font.weight: Font.DemiBold }
                    }
                    Rectangle {
                        width: parent.width; height: 5; radius: 2.5; color: Estilo.hundido
                        Rectangle {
                            readonly property real p: fi.d && fi.d.batteryAvailable ? Math.max(0, Math.min(1, fi.d.battery)) : 0
                            width: parent.width * p * fi.apertura; height: parent.height; radius: 2.5
                            color: p < 0.2 ? Estilo.ios("cafe") : Estilo.ios("verde")
                        }
                    }
                }
                Item {
                    width: parent.width; height: etiquetaDir.implicitHeight
                    Texto { id: etiquetaDir; text: "Dirección"; font.pixelSize: 12; color: Estilo.texto2 }
                    Texto { anchors.right: parent.right; text: fi.d ? fi.d.address : ""; font { family: Estilo.fuenteMono; pixelSize: 12 } color: Estilo.texto2 }
                }
                Row {
                    width: parent.width
                    spacing: 8
                    BotonFicha {
                        width: (parent.width - 8) / 2
                        texto: fi.conectado ? "Desconectar" : "Conectar"
                        icono: fi.conectado ? "link_off" : "link"
                        onPulsado: fi.conectar()
                    }
                    BotonFicha {
                        width: (parent.width - 8) / 2
                        texto: "Olvidar"; icono: "delete"; peligro: true
                        onPulsado: { const d = fi.d; barra.btInfo = ""; if (d) d.forget(); }
                    }
                }
            }
        }
    }
    component BotonFicha: Rectangle {
        id: bf
        property string texto
        property string icono
        property bool peligro: false
        signal pulsado()
        height: 34; radius: 10
        color: peligro ? Qt.alpha(Estilo.peligro, zBf.containsMouse ? 0.26 : 0.16) : zBf.containsMouse ? Estilo.realce : Estilo.hover
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        scale: zBf.pressed ? 0.96 : 1
        Behavior on scale { NumberAnimation { duration: Estilo.t(zBf.pressed ? 80 : 300); easing.type: zBf.pressed ? Easing.OutQuad : Easing.OutBack } }
        Row {
            anchors.centerIn: parent
            spacing: 6
            Simbolo { anchors.verticalCenter: parent.verticalCenter; text: bf.icono; relleno: 0; font.pixelSize: 16; color: bf.peligro ? Estilo.peligro : Estilo.texto }
            Texto { anchors.verticalCenter: parent.verticalCenter; text: bf.texto; font.pixelSize: 13; font.weight: Font.DemiBold; color: bf.peligro ? Estilo.peligro : Estilo.texto }
        }
        MouseArea { id: zBf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bf.pulsado() }
    }

    // Grupo de filas de una subpagina: un Flow, asi las burbujas van de cuatro en fila, los chips
    // corren (y se estiran hasta llenar cada renglon) y el resto apila filas de ancho completo.
    // En "lista" el grupo es la tarjeta.
    component Grupo: ClippingRectangle {
        id: gr
        default property alias contenido: flujo.data
        readonly property string estilo: barra.estiloPag
        width: parent ? parent.width : 0
        height: flujo.height
        radius: 14
        color: estilo === "lista" ? Estilo.tarjeta : "transparent"
        Flow {
            id: flujo
            width: gr.width
            spacing: ({ tarjetas: 0, burbujas: 6, pildoras: 6, lista: 0, chips: 7, partidos: 6 })[gr.estilo] ?? 0
            // Tras cada acomodo del Flow se reparten los anchos; si no cambian, no vuelve a acomodar.
            onPositioningComplete: barra.justificar(flujo)
        }
    }

    // Interruptor de arriba de una subpagina (Bluetooth encendido o apagado), en el estilo de los botones
    // rapidos.
    component Interruptor: Item {
        id: it
        property string icono
        property string titulo
        property bool activa
        property string clave: ""
        signal pulsado()
        readonly property color tono: Estilo.ios(clave)
        readonly property color sobre: Estilo.sobreIos(clave)
        readonly property string estado: activa ? "Encendido" : "Apagado"
        width: parent ? parent.width : 0
        height: vistaI.item ? vistaI.item.height : 0
        Loader {
            id: vistaI
            width: it.width
            sourceComponent: ({ tarjetas: cITarjetas, burbujas: cIBurbujas, pildoras: cIPildoras, lista: cILista,
                                chips: cIChips, partidos: cIPartidos })[barra.estiloPag] ?? cITarjetas
        }
        Component {
            id: cITarjetas
            Rapido { icono: it.icono; titulo: it.estado; detalle: ""; clave: it.clave; activa: it.activa; onPulsado: it.pulsado() }
        }
        Component {
            id: cIBurbujas
            Item {
                height: 54
                Rectangle {
                    id: circuloI
                    width: 54; height: 54; radius: 27
                    color: it.activa ? (zIB.containsMouse ? Estilo.aclarar(it.tono) : it.tono) : zIB.containsMouse ? Estilo.realce : Estilo.hover
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                    scale: zIB.pressed ? 0.9 : 1
                    Behavior on scale { NumberAnimation { duration: Estilo.t(zIB.pressed ? 80 : 360); easing.type: zIB.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2) } }
                    Simbolo { anchors.centerIn: parent; text: it.icono; relleno: it.activa ? 1 : 0; font.pixelSize: 24; color: it.activa ? it.sobre : Estilo.texto }
                    MouseArea { id: zIB; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: it.pulsado() }
                }
                Column {
                    anchors { left: circuloI.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    Texto { text: it.titulo; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Texto { text: it.estado; font.pixelSize: 12; color: Estilo.texto2 }
                }
            }
        }
        Component {
            id: cIPildoras
            Rectangle {
                height: 50; radius: 25
                color: it.activa ? (zIP.containsMouse ? Estilo.aclarar(it.tono) : it.tono) : zIP.containsMouse ? Estilo.realce : Estilo.hover
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                Simbolo { id: icIP; x: 17; anchors.verticalCenter: parent.verticalCenter; text: it.icono; relleno: it.activa ? 1 : 0; font.pixelSize: 20; color: it.activa ? it.sobre : Estilo.texto }
                Texto { anchors { left: icIP.right; leftMargin: 10; verticalCenter: parent.verticalCenter } text: it.estado; font.pixelSize: 14; font.weight: Font.DemiBold; color: it.activa ? it.sobre : Estilo.texto }
                MouseArea { id: zIP; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: it.pulsado() }
            }
        }
        Component {
            id: cILista
            Rectangle {
                height: 48; radius: 14
                color: zIL.containsMouse ? Estilo.realce : Estilo.tarjeta
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                Rectangle {
                    id: cuadroIL
                    x: 12; anchors.verticalCenter: parent.verticalCenter
                    width: 28; height: 28; radius: 8; color: it.tono
                    Simbolo { anchors.centerIn: parent; text: it.icono; font.pixelSize: 17; color: it.sobre }
                }
                Texto { anchors { left: cuadroIL.right; leftMargin: 12; verticalCenter: parent.verticalCenter } text: it.titulo; font.pixelSize: 14; font.weight: Font.Medium }
                Llave { anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } encendida: it.activa; tono: Estilo.ios("verde"); sobre: Estilo.sobreIos("verde") }
                MouseArea { id: zIL; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: it.pulsado() }
            }
        }
        Component {
            id: cIChips
            Item {
                height: 36
                Rectangle {
                    width: filaIC.implicitWidth + 28; height: 36; radius: 18
                    color: it.activa ? (zIC.containsMouse ? Estilo.aclarar(it.tono) : it.tono) : zIC.containsMouse ? Estilo.realce : Estilo.tarjeta
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                    border.width: 1; border.color: it.activa ? it.tono : Estilo.borde
                    scale: zIC.pressed ? 0.94 : 1
                    Behavior on scale { NumberAnimation { duration: Estilo.t(zIC.pressed ? 80 : 360); easing.type: zIC.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2) } }
                    Row {
                        id: filaIC
                        x: 14; anchors.verticalCenter: parent.verticalCenter
                        spacing: 7
                        Simbolo { anchors.verticalCenter: parent.verticalCenter; text: it.icono; relleno: it.activa ? 1 : 0; font.pixelSize: 18; color: it.activa ? it.sobre : Estilo.texto }
                        Texto { anchors.verticalCenter: parent.verticalCenter; text: it.estado; font.pixelSize: 13; font.weight: Font.DemiBold; color: it.activa ? it.sobre : Estilo.texto }
                    }
                    MouseArea { id: zIC; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: it.pulsado() }
                }
            }
        }
        Component {
            id: cIPartidos
            Rectangle {
                height: 44; radius: 10
                color: zIW.containsMouse ? Estilo.realce : Estilo.tarjeta
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                border.width: 1; border.color: Estilo.linea
                Texto { x: 14; anchors.verticalCenter: parent.verticalCenter; text: it.titulo; font.pixelSize: 14; font.weight: Font.DemiBold }
                Row {
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 10
                    Texto { anchors.verticalCenter: parent.verticalCenter; text: it.activa ? "Activado" : "Desactivado"; font.pixelSize: 13 }
                    Llave { anchors.verticalCenter: parent.verticalCenter; encendida: it.activa; tono: it.tono; sobre: it.sobre; chica: true }
                }
                MouseArea { id: zIW; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: it.pulsado() }
            }
        }
    }
    // Interruptor pequeno (lista: verde como iOS; partidos: el color de la funcion, mas fino).
    component Llave: Rectangle {
        id: ll
        property bool encendida
        property color tono
        property color sobre
        property bool chica: false
        width: chica ? 40 : 44; height: chica ? 20 : 26; radius: height / 2
        color: encendida ? tono : Estilo.apagado
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
        Rectangle {
            readonly property real m: ll.chica ? 3 : 2
            y: m; x: ll.encendida ? ll.width - width - m : m
            width: ll.height - 2 * m; height: width; radius: width / 2
            color: ll.encendida ? ll.sobre : "#ffffff"
            Behavior on x { NumberAnimation { duration: Estilo.t(220); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
        }
    }
    // Borde punteado redondeado (cercanos en burbujas y chips).
    component Punteado: Shape {
        id: pu
        property real radio: 0
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Estilo.borde; strokeWidth: 1.5; fillColor: "transparent"
            strokeStyle: ShapePath.DashLine; dashPattern: [2.5, 2.5]
            PathRectangle { x: 0.75; y: 0.75; width: pu.width - 1.5; height: pu.height - 1.5; radius: Math.max(0, pu.radio - 0.75) }
        }
    }
    // Ruedita de espera: ocho rayitas que se apagan en circulo.
    component Ruedita: Item {
        id: rd
        property color tinta: Estilo.texto
        width: 18; height: 18
        property int paso: 0
        Timer { running: rd.visible; repeat: true; interval: 90; onTriggered: rd.paso = (rd.paso + 1) % 8 }
        Repeater {
            model: 8
            Rectangle {
                required property int index
                x: rd.width / 2 - 1; y: 0; width: 2; height: 5; radius: 1
                color: rd.tinta
                opacity: 0.25 + 0.75 * (((index - rd.paso + 8) % 8) === 0 ? 1 : Math.max(0, 1 - ((rd.paso - index + 8) % 8) / 7))
                transform: Rotation { origin.x: 1; origin.y: rd.height / 2; angle: index * 45 }
            }
        }
    }
    // Anillo de medida: el arco se llena con 260 ms; en rojo solo en estado critico.
    component Anillo: Item {
        id: an
        property real p: 0
        property string texto
        property bool caliente: false
        width: 56; height: 56
        property real pm: p
        Behavior on pm { NumberAnimation { duration: Estilo.t(260); easing.type: Easing.OutCubic } }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Estilo.hundido; strokeWidth: 5; fillColor: "transparent"
                PathAngleArc { centerX: 28; centerY: 28; radiusX: 22; radiusY: 22; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                strokeColor: an.caliente ? Estilo.peligro : Estilo.acento; strokeWidth: 5; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 28; centerY: 28; radiusX: 22; radiusY: 22; startAngle: -90; sweepAngle: 360 * Math.max(0.001, Math.min(1, an.pm)) }
            }
        }
        TextoVivo { anchors.centerIn: parent; text: an.texto; font { family: Estilo.fuenteMono; pixelSize: 13 } }
    }
    // Fila de medida: etiqueta, barra y numero.
    component FilaMedida: Item {
        id: fm
        property string etiqueta
        property real p: 0
        property string texto
        property bool caliente: false
        width: parent.width; height: 26
        property real pm: p
        Behavior on pm { NumberAnimation { duration: Estilo.t(260); easing.type: Easing.OutCubic } }
        Texto { id: etFm; width: 34; anchors.verticalCenter: parent.verticalCenter; text: fm.etiqueta; color: Estilo.texto3; font.pixelSize: 12 }
        Item { id: valFm; width: 84; height: 18; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            TextoVivo { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: fm.texto; font { family: Estilo.fuenteMono; pixelSize: 13 } } }
        Rectangle {
            anchors { left: etFm.right; right: valFm.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            height: 6; radius: 3; color: Estilo.hundido
            Rectangle { height: parent.height; radius: 3; color: fm.caliente ? Estilo.peligro : Estilo.acento; width: parent.width * Math.max(0, Math.min(1, fm.pm)) }
        }
    }
    // Boton pequeno del encabezado del calendario (mes anterior, siguiente, desplegar).
    component BotonNav: Rectangle {
        id: bn
        property string icono
        signal pulsado()
        width: 28; height: 28; radius: 9
        color: zonaNav.containsMouse ? Estilo.realce : "transparent"
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        Simbolo { anchors.centerIn: parent; text: bn.icono; font.pixelSize: 18; color: Estilo.texto2 }
        MouseArea { id: zonaNav; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bn.pulsado() }
    }
    // Calendario, en tres disenos (Ajustes > Barra lateral):
    //   semana: semana de hoy resaltada, numeros de semana, fines de semana atenuados y cambio de mes.
    //   progreso: barra de avance del mes y dias pasados atenuados.
    //   tira: solo la semana de hoy; al desplegar, el mes completo.
    // Hoy lleva borde de acento de 1.5 px, sin relleno, en todos.
    component Calendario: Rectangle {
        id: cal
        readonly property date hoy: reloj.date
        readonly property bool lunes: barra.cfg.semanaLunes
        readonly property string diseno: barra.cfg.calendarioDiseno
        property int desplaz: 0                 // meses respecto al actual (solo en "semana")
        property bool abierto: false            // "tira" desplegada
        readonly property date vista: new Date(hoy.getFullYear(), hoy.getMonth() + desplaz, 1)
        readonly property int anio: vista.getFullYear()
        readonly property int mes: vista.getMonth()
        readonly property bool esActual: desplaz === 0
        readonly property int primerDia: (vista.getDay() + (lunes ? 6 : 0)) % 7
        readonly property int dias: new Date(anio, mes + 1, 0).getDate()
        readonly property int filas: Math.ceil((primerDia + dias) / 7)
        readonly property bool conSemanas: diseno === "semana"
        readonly property bool mostrarMes: diseno !== "tira" || abierto
        readonly property real lead: conSemanas ? 26 : 0
        readonly property var letras: lunes ? ["L", "M", "M", "J", "V", "S", "D"] : ["D", "L", "M", "M", "J", "V", "S"]
        readonly property int diaDelAnio: Math.round((Date.UTC(hoy.getFullYear(), hoy.getMonth(), hoy.getDate()) - Date.UTC(hoy.getFullYear(), 0, 0)) / 86400000)
        // Semana ISO de una fecha (la del jueves de esa semana).
        function semISO(d) {
            const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
            t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
            return Math.ceil(((t - new Date(Date.UTC(t.getUTCFullYear(), 0, 1))) / 86400000 + 1) / 7);
        }
        function numSemana(fila) { return semISO(new Date(anio, mes, 1 - primerDia + fila * 7 + (lunes ? 3 : 4))); }
        Connections { target: barra; function onAbiertaChanged() { if (barra.abierta) { cal.desplaz = 0; cal.abierto = false; } } }
        height: col.y + col.implicitHeight + 10; radius: 16; color: Estilo.tarjeta
        Column {
            id: col
            x: 7; y: 12; width: parent.width - 14
            Item {
                width: parent.width; height: 30
                Texto { x: 7; anchors.verticalCenter: parent.verticalCenter; text: Qt.locale("es_MX").toString(cal.vista, "MMMM yyyy"); font { pixelSize: 15; weight: Font.DemiBold } }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Rectangle {
                        visible: cal.diseno === "semana" && !cal.esActual
                        anchors.verticalCenter: parent.verticalCenter
                        width: textoHoy.implicitWidth + 20; height: 24; radius: 9; color: Estilo.hundido
                        Texto { id: textoHoy; anchors.centerIn: parent; text: "Hoy"; font.pixelSize: 12 }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cal.desplaz = 0 }
                    }
                    BotonNav { visible: cal.diseno === "semana"; icono: "chevron_left"; onPulsado: cal.desplaz--; }
                    BotonNav { visible: cal.diseno === "semana"; icono: "chevron_right"; onPulsado: cal.desplaz++; }
                    Texto { visible: cal.diseno === "progreso"; anchors.verticalCenter: parent.verticalCenter; rightPadding: 7
                            text: "día " + cal.diaDelAnio + " · " + cal.hoy.getDate() + " de " + cal.dias; color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 12 } }
                    Texto { visible: cal.diseno === "tira"; anchors.verticalCenter: parent.verticalCenter
                            text: "semana " + cal.semISO(cal.hoy); color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 12 } }
                    BotonNav { visible: cal.diseno === "tira"; icono: cal.abierto ? "expand_less" : "expand_more"; onPulsado: cal.abierto = !cal.abierto; }
                }
            }
            Item { width: 1; height: 6 }
            // Progreso del mes
            Item {
                visible: cal.diseno === "progreso"
                width: parent.width; height: 11
                Rectangle {
                    x: 7; width: parent.width - 14; height: 3; radius: 1.5; color: Estilo.hundido
                    Rectangle { height: parent.height; radius: 1.5; color: Estilo.acento; width: parent.width * cal.hoy.getDate() / cal.dias }
                }
            }
            // Tira: la semana de hoy en grande
            Row {
                visible: cal.diseno === "tira" && !cal.abierto
                x: 7; width: parent.width - 14; spacing: 4
                readonly property real celda: (width - 24) / 7
                Repeater {
                    model: 7
                    delegate: Rectangle {
                        id: chipDia
                        required property int index
                        readonly property date fecha: new Date(cal.hoy.getFullYear(), cal.hoy.getMonth(), cal.hoy.getDate() - ((cal.hoy.getDay() + (cal.lunes ? 6 : 0)) % 7) + index)
                        readonly property bool esHoy: fecha.getDate() === cal.hoy.getDate() && fecha.getMonth() === cal.hoy.getMonth()
                        width: parent.celda; height: 58; radius: 12
                        // En Onix hoy va relleno de rojo, como el calendario de iOS
                        color: esHoy ? Qt.alpha(Estilo.tonos.hoy, Estilo.mezclaIos) : "transparent"
                        border.width: esHoy && Estilo.mezclaIos < 1 ? 1.5 : 0; border.color: Qt.alpha(Estilo.acento, 1 - Estilo.mezclaIos)
                        Column {
                            anchors.centerIn: parent; spacing: 5
                            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: cal.letras[chipDia.index]; color: chipDia.esHoy ? Estilo.mezclar(Estilo.texto3, "#ffffff", Estilo.mezclaIos) : Estilo.texto3; font.pixelSize: 12 }
                            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: chipDia.fecha.getDate(); color: chipDia.esHoy ? Estilo.mezclar(Estilo.texto, "#ffffff", Estilo.mezclaIos) : Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 15 } }
                        }
                    }
                }
            }
            Item { visible: cal.diseno === "tira" && !cal.abierto; width: 1; height: 4 }
            // Mes completo
            Column {
                id: mesCol
                visible: cal.mostrarMes
                width: parent.width
                readonly property real celda: (width - cal.lead) / 7
                Row {
                    height: 26
                    Item { width: cal.lead; height: 1 }
                    Repeater {
                        model: cal.letras
                        Texto { required property string modelData; width: mesCol.celda; height: 26; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: modelData; color: Estilo.texto3; font.pixelSize: 12 }
                    }
                }
                Repeater {
                    model: cal.filas
                    delegate: Item {
                        id: fila
                        required property int index
                        width: mesCol.width; height: 33
                        readonly property int inicio: index * 7 - cal.primerDia + 1      // numero del dia en la primera columna
                        Rectangle {
                            visible: cal.diseno === "semana" && cal.esActual && cal.hoy.getDate() >= fila.inicio && cal.hoy.getDate() < fila.inicio + 7
                            anchors.fill: parent; radius: 10; color: Estilo.hundido
                        }
                        Texto { visible: cal.conSemanas; width: cal.lead; height: parent.height; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                text: cal.numSemana(fila.index); color: Estilo.texto3; font { family: Estilo.fuenteMono; pixelSize: 11 } }
                        Repeater {
                            model: 7
                            delegate: Item {
                                id: celda
                                required property int index
                                x: cal.lead + index * mesCol.celda; width: mesCol.celda; height: 33
                                readonly property int dia: fila.inicio + index
                                readonly property bool valido: dia >= 1 && dia <= cal.dias
                                readonly property bool esHoy: valido && cal.esActual && dia === cal.hoy.getDate()
                                readonly property bool finde: cal.lunes ? index >= 5 : (index === 0 || index === 6)
                                Rectangle {
                                    visible: celda.esHoy
                                    anchors.centerIn: parent; width: Math.min(parent.width - 4, 40); height: 30; radius: 10
                                    color: Qt.alpha(Estilo.tonos.hoy, Estilo.mezclaIos); border.width: 1.5; border.color: Qt.alpha(Estilo.acento, 1 - Estilo.mezclaIos)
                                }
                                Texto {
                                    anchors.centerIn: parent; visible: celda.valido; text: celda.dia
                                    font { family: Estilo.fuenteMono; pixelSize: 13 }
                                    color: celda.esHoy ? Estilo.mezclar(Estilo.texto, "#ffffff", Estilo.mezclaIos)
                                         : (cal.diseno === "semana" && celda.finde) || (cal.diseno === "progreso" && cal.esActual && celda.dia < cal.hoy.getDate()) ? Estilo.texto3
                                         : Estilo.texto2
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
