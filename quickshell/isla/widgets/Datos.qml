pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs

// Datos de los widgets de escritorio, compartidos por todos (y por las vistas previas del modo
// edicion). Cada fuente solo se consulta si hay un widget que la usa, y nada en modo juego.
// Reutiliza lo que ya existe: wttr.in (el clima de la isla y la barra, aqui en JSON para tener
// horas y dias), rendimiento.py (el de la isla), df de / (como Inicio de Ajustes) y MPRIS.
Singleton {
    id: d

    readonly property var lista: Estilo.valor("widgets") || []
    property bool vistaPrevia: false          // el modo edicion esta abierto (dibuja todos)
    function usa(t) { return !Estilo.juego && (vistaPrevia || lista.some(w => w.tipo === t)); }

    // ---- Hora ----
    SystemClock { id: reloj; precision: SystemClock.Minutes }
    readonly property date ahora: reloj.date
    readonly property var dias: ["Domingo", "Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado"]
    readonly property var diasCortos: ["DOM", "LUN", "MAR", "MIÉ", "JUE", "VIE", "SÁB"]
    readonly property var letrasDia: ["D", "L", "M", "M", "J", "V", "S"]
    readonly property var meses: ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
    // 12 h a mano: en Qt "h:mm" sin "AP" sigue dando 24 h.
    function hora(f) {
        if (!Estilo.valor("reloj12")) return Qt.formatTime(f, "H:mm");
        return (f.getHours() % 12 || 12) + ":" + String(f.getMinutes()).padStart(2, "0");
    }
    readonly property bool semanaLunes: Estilo.barra.semanaLunes
    // Fracción del dia que ya paso (0..1), para el "agua" de algunos relojes.
    readonly property real fraccionDia: (ahora.getHours() * 60 + ahora.getMinutes()) / 1440

    // ---- Clima (wttr.in, ubicacion por IP) ----
    property var clima: null    // { ciudad, temp, estado, codigo, noche, max, min, horas: [{h, t}], dias: [{nombre, min, max}], amanecer }
    readonly property bool usaClima: usa("clima") || usa("reloj")
    property double climaHora: 0
    onUsaClimaChanged: if (usaClima && Date.now() - climaHora > 1800000) leerClima.running = true
    Timer { interval: 1800000; repeat: true; running: d.usaClima; onTriggered: leerClima.running = true }
    Process {
        id: leerClima
        command: ["curl", "-sf", "--max-time", "15", "https://wttr.in/?format=j1&lang=es"]
        stdout: StdioCollector { onStreamFinished: d.leer(text) }
    }
    function hhmm(s) {          // "07:12 AM" -> minutos del dia
        const m = /(\d+):(\d+)\s*(AM|PM)/i.exec(s || "");
        if (!m) return -1;
        let h = +m[1] % 12; if (m[3].toUpperCase() === "PM") h += 12;
        return h * 60 + +m[2];
    }
    function leer(t) {
        let j;
        try { j = JSON.parse(t); } catch (e) { return; }
        const c = j.current_condition[0], hoy = j.weather[0], astro = hoy.astronomy[0];
        const ahoraMin = ahora.getHours() * 60 + ahora.getMinutes();
        const amanece = hhmm(astro.sunrise), anochece = hhmm(astro.sunset);
        // Tramos de 3 horas desde ahora: los de hoy que faltan y los de mañana.
        const horas = [{ h: "Ahora", t: +c.temp_C, codigo: +c.weatherCode }];
        for (let k = 0; k < 2 && horas.length < 6; k++)
            for (const x of j.weather[k].hourly) {
                const min = +x.time / 100 * 60 + k * 1440;
                if (min > ahoraMin && horas.length < 6) horas.push({ h: (+x.time / 100) + ":00", t: +x.tempC, codigo: +x.weatherCode, hora: +x.time / 100 });
            }
        d.clima = {
            ciudad: (j.nearest_area[0].areaName[0] || {}).value || "",
            temp: +c.temp_C,
            estado: ((c.lang_es || c.weatherDesc)[0] || {}).value || "",
            codigo: +c.weatherCode,
            noche: amanece >= 0 && (ahoraMin < amanece || ahoraMin > anochece),
            max: +hoy.maxtempC, min: +hoy.mintempC,
            amanecer: astro.sunrise.replace(/^0/, "").replace(" AM", "").replace(" PM", ""),
            horas: horas,
            dias: j.weather.map((w, i) => {
                const f = new Date(w.date + "T12:00:00");
                return { nombre: i === 0 ? "Hoy" : d.dias[f.getDay()].slice(0, 3), min: +w.mintempC, max: +w.maxtempC, codigo: +(w.hourly[4] || w.hourly[0]).weatherCode };
            })
        };
        d.climaHora = Date.now();
    }
    // Codigo de wttr (WWO) -> Material Symbols
    function iconoClima(c, noche) {
        if (c === 113) return noche ? "clear_night" : "sunny";
        if (c === 116) return noche ? "partly_cloudy_night" : "partly_cloudy_day";
        if ([119, 122].includes(c)) return "cloud";
        if ([143, 248, 260].includes(c)) return "foggy";
        if ([200, 386, 389, 392, 395].includes(c)) return "thunderstorm";
        if ([179, 182, 185, 227, 230, 281, 284, 317, 320, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377].includes(c)) return "weather_snowy";
        return "rainy";
    }

    // ---- Rendimiento (rendimiento.py, una linea JSON cada 2 s) ----
    property var equipo: ({})
    Process {
        running: d.usa("rendimiento")
        command: ["python3", Estilo.carpeta + "/rendimiento.py", "2"]
        stdout: SplitParser { onRead: l => { try { d.equipo = JSON.parse(l); } catch (e) {} } }
    }

    // ---- Disco (df de /, cada minuto) ----
    property var disco: null    // { usado, total, libre } en bytes
    Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: d.usa("almacenamiento") || d.usa("rendimiento"); onTriggered: leerDisco.running = true }
    Process {
        id: leerDisco
        command: ["sh", "-c", "df -B1 --output=used,size,avail / | tail -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/).map(Number);
                if (p.length === 3) d.disco = { usado: p[0], total: p[1], libre: p[2] };
            }
        }
    }

    // ---- Musica (MPRIS: el que suena, o el primero) ----
    readonly property var reproductor: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    Timer { interval: 1000; repeat: true; running: d.usa("musica") && !!d.reproductor && d.reproductor.isPlaying; onTriggered: d.reproductor.positionChanged() }
    // Color de la caratula (Musica iOS solido). ColorQuantizer solo lee archivos locales: las
    // caratulas de internet se bajan a $XDG_RUNTIME_DIR, como hace Esquina.qml.
    readonly property string arte: reproductor ? reproductor.trackArtUrl || "" : ""
    property string arteLocal: ""
    property int arteN: 0
    onArteChanged: {
        arteLocal = "";
        if (!arte || !usa("musica")) return;
        if (arte.startsWith("file://")) { arteLocal = arte; return; }
        arteN++;
        bajarArte.destino = Estilo.tmp + "/menisco-widget-arte-" + (arteN % 2);
        bajarArte.command = ["curl", "-sfL", "--max-time", "8", arte, "-o", bajarArte.destino];
        bajarArte.running = true;
    }
    Process {
        id: bajarArte
        property string destino: ""
        onExited: code => { if (code === 0) d.arteLocal = "file://" + destino; }
    }
    ColorQuantizer { id: cuantizador; source: d.arteLocal; depth: 3; rescaleSize: 64 }
    // El mas vivo de la caratula, oscurecido para fondo (texto blanco encima).
    readonly property color colorCaratula: {
        const l = cuantizador.colors || [];
        if (!l.length) return "#4a1d2a";
        let mejor = l[0];
        for (const c of l) if (c.hslSaturation * (1 - Math.abs(c.hslLightness - 0.5)) > mejor.hslSaturation * (1 - Math.abs(mejor.hslLightness - 0.5))) mejor = c;
        return Qt.hsla(mejor.hslHue, Math.min(0.65, mejor.hslSaturation), 0.24, 1);
    }
    function minutos(s) { s = Math.max(0, Math.floor(s || 0)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0"); }

    // ---- Notas (notas.json en la carpeta de Menisco: [{ texto, hecha }]) ----
    property var notas: []
    FileView {
        id: archivoNotas
        path: Estilo.carpeta + "/notas.json"
        printErrors: false          // no existe hasta la primera nota
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { d.notas = JSON.parse(text()); } catch (e) {} }
    }
    function guardarNotas(l) { notas = l; archivoNotas.setText(JSON.stringify(l, null, 2)); }
}
