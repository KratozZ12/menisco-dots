pragma Singleton
import QtQuick
import QtCore
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs
import "ios/ciudades.js" as Ciudades

// Datos de los widgets de escritorio, compartidos por todos (y por las vistas previas del modo
// edicion). Cada fuente solo se consulta si hay un widget que la usa, y nada en modo juego.
// Reutiliza lo que ya existe: wttr.in (el clima de la isla y la barra, aqui en JSON para tener
// horas y dias), rendimiento.py (el de la isla), df de / (como Inicio de Ajustes) y MPRIS.
Singleton {
    id: d

    readonly property var lista: Estilo.valor("widgets") || []
    property bool vistaPrevia: false          // el modo edicion esta abierto (dibuja todos)
    property bool isla: false                 // la isla grande muestra su vista Widgets (clima, calendario, rendimiento)
    function usa(t) { return !Estilo.juego && (vistaPrevia || (isla && ["clima", "calendario", "rendimiento"].includes(t)) || lista.some(w => w.tipo === t)); }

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
            viento: +c.windspeedKmph,
            vientoDir: d.rumbo(c.winddir16Point),
            lluvia: d.resumenLluvia(j.weather, ahoraMin),
            dias: j.weather.map((w, i) => {
                const f = new Date(w.date + "T12:00:00");
                return { nombre: i === 0 ? "Hoy" : d.dias[f.getDay()].slice(0, 3), min: +w.mintempC, max: +w.maxtempC, codigo: +(w.hourly[4] || w.hourly[0]).weatherCode };
            })
        };
        d.climaHora = Date.now();
    }
    // Rumbo del viento de wttr (en ingles) a castellano: W -> O.
    function rumbo(r) { return (r || "").replace(/W/g, "O"); }
    // Como el widget de Apple: "Se esperan lluvias hoy" o "Sin lluvias en N días" (probabilidad >= 50 %).
    function resumenLluvia(w, ahoraMin) {
        const llueve = (dia, desde) => dia.hourly.some(x => +x.time / 100 * 60 >= desde - 180 && +x.chanceofrain >= 50);
        if (!w.length) return "";
        if (llueve(w[0], ahoraMin)) return "Se esperan lluvias hoy";
        let n = 1;
        while (n < w.length && !llueve(w[n], 0)) n++;
        return n === 1 ? "Se esperan lluvias mañana" : "Sin lluvias en " + n + " días";
    }
    // Codigo de wttr (WWO) -> iconos del clima de Apple (widgets/ios/recursos/clima)
    function iconoApple(c, noche) {
        if (c === 113) return noche ? "clearnight" : "sunny";
        if (c === 116) return noche ? "partlycloudynight" : "partlysunny";
        if ([119, 122].includes(c)) return "cloudy";
        if ([143, 248, 260].includes(c)) return "fog";
        if ([200, 386, 389, 392, 395].includes(c)) return "thunderbolt";
        if ([263, 266, 293, 296, 353].includes(c)) return noche ? "nightdrizzle" : "drizzle";
        if ([305, 308, 356, 359].includes(c)) return "heavyrain";
        if ([182, 185, 281, 284, 311, 314, 317, 320, 350, 362, 365, 374, 377].includes(c)) return "sleet";
        if ([179, 323, 326, 368].includes(c)) return "scatteredsnow";
        if ([227, 230, 329, 332, 335, 338, 371].includes(c)) return "snow";
        return "rain";
    }
    // Categoria del degradado del clima en solido (weatherGradientCategory de la referencia)
    function categoriaClima(c, noche) {
        if (c === 113) return noche ? "nightclear" : "clear";
        if ([200, 386, 389, 392, 395].includes(c)) return "storm";
        if ([143, 248, 260].includes(c)) return "fog";
        if ([179, 227, 230, 323, 326, 329, 332, 335, 338, 368, 371].includes(c)) return "snow";
        if ([116, 119, 122].includes(c)) return noche ? "nightcloudy" : "cloudy";
        return noche ? "nightcloudy" : "rain";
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

    // ---- Husos horarios (relojes del mundo de Reloj iOS) ----
    // Desfase de cada zona de ios/ciudades.js en minutos al este de UTC, con date (QML no sabe de husos).
    // Se pide de una vez para todas (0,1 s) al arrancar y cada 30 min, por los cambios de horario.
    property var zonas: ({})
    function horaEn(zona, ahora) {
        const o = zonas[zona];
        return o === undefined ? ahora : new Date(ahora.getTime() + (o + ahora.getTimezoneOffset()) * 60000);
    }
    Process {
        id: husos
        command: ["sh", "-c", "for z; do printf '%s %s\\n' \"$z\" \"$(TZ=$z date +%z)\"; done", "sh"].concat(Ciudades.zonas())
        stdout: StdioCollector {
            onStreamFinished: {
                const m = {};
                for (const l of text.trim().split("\n")) {
                    const p = l.split(" ");
                    if (p.length !== 2 || !/^[+-]\d{4}$/.test(p[1])) continue;
                    const sg = p[1][0] === "-" ? -1 : 1;
                    m[p[0]] = sg * (Number(p[1].slice(1, 3)) * 60 + Number(p[1].slice(3)));
                }
                d.zonas = m;
            }
        }
    }
    Timer { interval: 1800000; repeat: true; triggeredOnStart: true; running: d.usa("reloj"); onTriggered: husos.running = true }

    // ---- Musica (MPRIS: el que suena, o el primero) ----
    readonly property var reproductor: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    Timer { interval: 1000; repeat: true; running: d.usa("musica") && !!d.reproductor && d.reproductor.isPlaying; onTriggered: d.reproductor.positionChanged() }
    // ---- Temporizador iOS: lo comparten la copia que se ve y la invisible que recibe los clics ----
    // tempEstado: 0 reposo, 1 corre, 2 en pausa, 3 terminado. Las ruedas guardan su posicion (en
    // unidades, con decimales mientras se arrastran) y el valor elegido es la mas cercana.
    property int tempEstado: 0
    property real tempPosMin: 0
    property real tempPosSeg: 0
    readonly property int tempMin: Math.round(tempPosMin)
    readonly property int tempSeg: Math.round(tempPosSeg)
    property real tempRestante: 0       // ms
    property real tempTotal: 0
    property real tempObjetivo: 0       // Date.now() en que llega a cero
    readonly property int tempVeMin: Math.floor(tempRestante / 60000)
    readonly property int tempVeSeg: Math.floor((tempRestante % 60000) / 1000)
    function tempIniciar() {
        const ms = (tempMin * 60 + tempSeg) * 1000;
        if (ms <= 0) return;
        tempTotal = ms; tempRestante = ms;
        tempObjetivo = Date.now() + ms + 1000;     // 1 s de gracia: deja rodar las cifras de entrada
        tempEstado = 1;
    }
    function tempPausar() { tempRestante = Math.max(0, Math.min(tempTotal, tempObjetivo - Date.now())); tempEstado = 2; }
    function tempReanudar() { tempObjetivo = Date.now() + tempRestante; tempEstado = 1; }
    function tempCancelar() { tempEstado = 0; tempRestante = 0; }
    Timer {
        interval: 100; repeat: true; running: d.tempEstado === 1
        onTriggered: {
            d.tempRestante = Math.max(0, Math.min(d.tempTotal, d.tempObjetivo - Date.now()));
            if (d.tempRestante === 0) {
                d.tempEstado = 3;
                Quickshell.execDetached(["notify-send", "-a", "Temporizador", "Temporizador", "Se acabó el tiempo"]);
            }
        }
    }
    // ---- Fotos iOS: la carpeta de imagenes del usuario, una foto cada 15 min (como la referencia) ----
    property var fotos: []
    property int fotoIdx: -1
    readonly property string foto: fotoIdx >= 0 && fotoIdx < fotos.length ? fotos[fotoIdx] : ""
    function fotoSiguiente() { if (fotos.length > 1) { fotoIdx = (fotoIdx + 1) % fotos.length; ciclo.restart(); } }
    Timer { id: ciclo; interval: 15 * 60 * 1000; repeat: true; running: d.fotos.length > 1 && d.usa("fotos"); onTriggered: d.fotoSiguiente() }
    FolderListModel {
        id: carpetaFotos
        folder: d.usa("fotos") ? StandardPaths.writableLocation(StandardPaths.PicturesLocation) : ""
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.JPG", "*.JPEG", "*.PNG", "*.WEBP"]
        showDirs: false; showHidden: false
        sortField: FolderListModel.Name
        onStatusChanged: if (status === FolderListModel.Ready) d.reconstruirFotos()
        onCountChanged: if (status === FolderListModel.Ready) d.reconstruirFotos()
    }
    function reconstruirFotos() {
        const l = [];
        for (let i = 0; i < carpetaFotos.count; i++) l.push(carpetaFotos.get(i, "filePath"));
        for (let j = l.length - 1; j > 0; j--) { const k = Math.floor(Math.random() * (j + 1)); [l[j], l[k]] = [l[k], l[j]]; }
        const actual = foto;
        fotos = l;
        const en = l.indexOf(actual);
        fotoIdx = en >= 0 ? en : (l.length ? 0 : -1);
    }
    function fotoAbrir() { if (foto) Quickshell.execDetached(["xdg-open", foto]); }

    // Musica iOS: lo que comparten la copia que se ve y la invisible que recibe los clics
    // (CapaWidgets.qml): hacia donde gira la caratula y si se ve la letra.
    property int sentidoMusica: 1
    property bool letraMusica: false
    // Letra sincronizada para Musica iOS: la busca letra.sh (LRCLIB y NetEase, como la isla) solo
    // con la letra abierta. estado: 0 nada, 1 buscando, 2 hay, 3 no hay.
    property var letra: []                  // [[segundos, linea], ...]
    property int letraEstado: 0
    property string letraDe: ""
    readonly property string cancion: reproductor && reproductor.trackTitle ? reproductor.trackTitle + "|" + (reproductor.trackArtist || "") : ""
    function buscarLetra() {
        if (!letraMusica || !cancion || cancion === letraDe || buscaLetra.running) return;
        letraDe = cancion; letra = []; letraEstado = 1;
        buscaLetra.command = [Estilo.carpeta + "/letra.sh", reproductor.trackTitle, reproductor.trackArtist || "", String(Math.round(reproductor.length || 0)), Estilo.valor("letraNetease") ? "1" : "0"];
        buscaLetra.running = true;
    }
    onCancionChanged: buscarLetra()
    onLetraMusicaChanged: buscarLetra()
    Process {
        id: buscaLetra
        stdout: StdioCollector {
            onStreamFinished: {
                let lrc = "";
                try { lrc = JSON.parse(text).syncedLyrics || ""; } catch (e) {}
                const out = [];
                for (const l of lrc.split("\n")) {
                    const m = l.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/);
                    if (!m || !m[3]) continue;
                    if (/^\[.*\]$/.test(m[3]) || (out.length === 0 && /\s[:：]\s/.test(m[3]))) continue;
                    out.push([Number(m[1]) * 60 + Number(m[2]), m[3]]);
                }
                d.letra = out;
                d.letraEstado = out.length ? 2 : 3;
            }
        }
        onExited: if (d.cancion !== d.letraDe) d.buscarLetra()
    }
    // Con la letra abierta la posicion se refresca cada cuarto de segundo, como en la isla.
    Timer { interval: 250; repeat: true; running: d.letraMusica && d.letraEstado === 2 && !!d.reproductor && d.reproductor.isPlaying; onTriggered: d.reproductor.positionChanged() }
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
    readonly property var coloresCaratula: cuantizador.colors || []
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
