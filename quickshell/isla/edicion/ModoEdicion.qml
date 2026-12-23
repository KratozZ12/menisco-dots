import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.widgets
import qs.widgets.ios as IOS
import "../widgets/Catalogo.js" as Catalogo
import "../widgets/ios/ciudades.js" as Ciudades

// Modo edicion del escritorio (clic derecho en el fondo > Editar escritorio, o IPC "edicion toggle").
// La pantalla se encoge al 66 % sobre el fondo desenfocado; debajo, el selector (Widgets / Dock).
// La pantalla pequeña es un dibujo en vivo con los mismos tokens y medidas que las piezas reales
// (como las vistas previas de Ajustes): la isla y los botones de arriba solo se ven; el dock se edita.
// El dock se guarda en el mismo dock.json que lee Dock.qml (y la pagina Dock de Ajustes): cada
// cambio se aplica al momento. Deshacer = pila de esta sesion; Restablecer = como estaba al entrar.
PanelWindow {
    id: ed
    required property var raiz

    property bool abierta: false
    // Una sola animacion: 0 = pantalla completa, 1 = pantalla pequeña con el selector.
    property real t: abierta ? 1 : 0
    Behavior on t { NumberAnimation { duration: Estilo.t(220); easing.type: Easing.OutCubic } }

    visible: abierta || t > 0.001
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "menisco-edicion"
    WlrLayershell.keyboardFocus: abierta && !Estilo.capturando ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // ---- Abrir y cerrar ----
    function abrir() {
        // visible sin abierta = todavia cerrandose: la foto de la barra saldria con este modo encima
        if (raiz.modoJuego || abierta || visible) return;
        monitor.running = true;
    }
    function cerrar() { abierta = false; seleccion = ""; arrastre = null; destino = -1; }
    function alternar() { if (abierta) cerrar(); else abrir(); }
    // En el monitor con el foco, como Ajustes. Antes de mostrarse se fotografia la barra de arriba
    // de ese monitor y la pantalla pequeña la enseña tal cual (isla, botones, bandeja, reproductor):
    // dibujarla aparte la dejaba distinta de la real. Las ventanas empiezan debajo de la franja que
    // reserva la isla, asi que en la foto no salen.
    readonly property string fotoBarra: Estilo.tmp + "/menisco-edicion-barra.png"
    readonly property int altoBarra: Math.ceil(42 + Estilo.grosorMarco)
    property int vezBarra: 0           // cambia la url de la foto para que no salga la anterior; 0 = sin foto
    Process {
        id: monitor
        command: ["niri", "msg", "-j", "focused-output"]
        stdout: StdioCollector {
            onStreamFinished: {
                let o = null;
                try { o = JSON.parse(text); } catch (e) {}
                ed.screen = Quickshell.screens.find(s => s.name === (o?.name ?? "")) ?? Quickshell.screens[0];
                const l = o?.logical;
                if (!l) { ed.vezBarra = 0; ed.mostrar(); return; }
                fotografiar.command = ["grim", "-g", `${l.x},${l.y} ${l.width}x${ed.altoBarra}`, ed.fotoBarra];
                fotografiar.running = true;
            }
        }
    }
    Process {
        id: fotografiar
        onExited: code => { ed.vezBarra = code === 0 ? ed.vezBarra + 1 : 0; ed.mostrar(); }
    }
    function mostrar() {
        antes = ({});
        inicial = { dock: lista.slice(), widgets: widgets.slice(), estilo: widgetsEstilo };
        pila = [];
        seleccion = "";
        selector.pestana = "widgets";
        abierta = true;
        foco.forceActiveFocus();
        encajado = false;
        encajarTodo();
    }
    // Los widgets de antes de la rejilla fija pasan a su hueco, una vez y fuera de Deshacer. Hace
    // falta el tamaño de la ventana, que solo lo tiene ya visible: si aun es 0, se espera a el.
    property bool encajado: true
    function encajarTodo() {
        // Solo con el tamaño final (el de la pantalla): por el camino pasa por tamaños intermedios.
        if (encajado || !abierta || !screen || width !== screen.width || height !== screen.height) return;
        encajado = true;
        const r = Catalogo.recolocar(widgets, nombrePantalla, width * 1080 / height, 1080);
        if (igual(r, widgets)) return;
        Estilo.poner("widgets", r);
        inicial = Object.assign({}, inicial, { widgets: r });
    }
    onWidthChanged: encajarTodo()
    onHeightChanged: encajarTodo()
    Connections { target: ed.raiz; function onModoJuegoChanged() { if (ed.raiz.modoJuego) ed.cerrar(); } }

    // ---- Medidas (1920x1080 de referencia; todo escala con la pantalla) ----
    readonly property real k: height / 1080
    readonly property real escala: 0.66
    readonly property real anchoMini: width * escala
    readonly property real altoMini: height * escala
    readonly property real xMini: (width - anchoMini) / 2
    readonly property real yMini: 70 * k
    readonly property real s: 1 - (1 - escala) * t          // escala de la pantalla en este momento

    // ---- Dock: las fijadas, en dock.json (lo mismo que Dock.qml) ----
    readonly property var porDefecto: [
        { escritorio: "helium", ventana: "helium" },
        { escritorio: "claude-desktop-unofficial", ventana: "com.anthropic.Claude" },
        { escritorio: "org.gnome.Nautilus", ventana: "org.gnome.Nautilus" }
    ]
    property var lista: porDefecto
    FileView {
        id: archivoDock
        path: Estilo.carpeta + "/dock.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { ed.lista = JSON.parse(text()); } catch (e) {} }
    }
    // ---- Estado editable: el dock (dock.json) y los widgets (clave "widgets" de menisco.json) ----
    // Deshacer = pila de estados de esta sesion; Restablecer = el estado al entrar.
    readonly property var widgets: Estilo.valor("widgets") || []
    readonly property var widgetsEstilo: Estilo.valor("widgetsEstilo") || ({ estilo: "menisco", iosMaterial: "vidrio", materialSemilla: "fondo" })
    property var fundirEstilo: function() {}      // lo pone el fundido de la capa (fotoEstilo)
    property var inicial: ({ dock: [], widgets: [], estilo: null })
    property var pila: []
    function estado() { return { dock: lista, widgets: widgets, estilo: widgetsEstilo }; }
    function igual(a, b) { return JSON.stringify(a) === JSON.stringify(b); }
    function escribir(l) { lista = l; archivoDock.setText(JSON.stringify(l, null, 2)); }
    function aplicar(e) {
        if (!igual(e.dock, lista)) escribir(e.dock);
        if (!igual(e.widgets, widgets)) { fotoWidgets(); Estilo.poner("widgets", e.widgets); }
        if (e.estilo && !igual(e.estilo, widgetsEstilo)) Estilo.poner("widgetsEstilo", e.estilo);
    }
    function estiloDe(w) { return Catalogo.estiloDe(w, widgetsEstilo.estilo); }
    // Estilo con el que llegan los widgets nuevos (botones del selector). Solo cambia la galeria: los
    // ya puestos no se tocan. Cada widget nuevo se guarda con su estilo y variantes propios.
    property var estiloCatalogo: Object.assign({ estilo: "menisco", iosMaterial: "vidrio", iosAspecto: "oscuro", materialSemilla: "fondo" }, widgetsEstilo)
    function elegirEstiloCatalogo(campos) { estiloCatalogo = Object.assign({}, estiloCatalogo, campos); }
    // Lo que cada widget tiene de propio en estilo y variantes: al cambiar, el fundido de la capa.
    readonly property string firmaEstilos: JSON.stringify(widgets.filter(w => w.estilo || w.iosMaterial || w.iosAspecto || w.materialSemilla)
        .map(w => [w.id, w.estilo, w.iosMaterial, w.iosAspecto, w.materialSemilla]))
    // Solo con el modo abierto: tras una recarga "inicial" esta vacio y Restablecer vaciaria el dock.
    function cambiar(l) {
        if (!abierta || igual(l, lista)) return;
        pila = pila.concat([estado()]);
        escribir(l);
    }
    // Donde se veia cada widget justo antes de un cambio: las piezas nuevas se transforman desde ahi
    // (cambiar los widgets recrea todas las piezas). En px de 1080p.
    property var antes: ({})
    function fotoWidgets() {
        const r = {};
        for (const w of widgetsAqui) {
            const rc = recortes[w.id], m = Catalogo.medida(w.tamano);
            r[w.id] = { x: w.x, y: rc ? rc.y : w.y, w: m.ancho, h: rc ? rc.alto : m.alto };
        }
        antes = r;
    }
    // quieto: el widget que ya esta en su sitio nuevo (soltado tras deslizarse); ese no se transforma.
    function cambiarWidgets(w, quieto) {
        if (!abierta || igual(w, widgets)) return;
        fotoWidgets();
        if (quieto) { const a = Object.assign({}, antes); delete a[quieto]; a[quieto + ":quieto"] = true; antes = a; }
        pila = pila.concat([estado()]);
        Estilo.poner("widgets", w);
    }
    function deshacer() {
        if (!abierta || !pila.length) return;
        const p = pila[pila.length - 1];
        pila = pila.slice(0, -1);
        aplicar(p);
    }
    function restablecer() {
        if (!abierta || igual(estado(), inicial)) return;
        pila = pila.concat([estado()]);
        aplicar(inicial);
    }
    readonly property bool cambiado: !igual(estado(), inicial)

    // ---- Widgets en la pantalla pequeña (medidas a 1080p, como la capa real) ----
    readonly property real kW: height > 0 ? height / 1080 : 1     // sin guarda: 0/0 al aparecer y Qt se cuelga (ver CapaWidgets.qml)
    readonly property real anchoRef: width / kW
    readonly property real altoRef: height / kW
    readonly property string nombrePantalla: screen ? screen.name : ""
    readonly property var widgetsAqui: widgets.filter(w => w.monitor === nombrePantalla)
    readonly property var recortes: Catalogo.recortes(widgetsAqui)
    Binding { target: Datos; property: "vistaPrevia"; value: ed.abierta }
    function cabeWidget(w) { return Catalogo.cabe(w, widgets, anchoRef, altoRef); }
    function ponerWidget(w, quieto) { cambiarWidgets(widgets.filter(x => x.id !== w.id).concat([w]), quieto ? w.id : ""); }
    function quitarWidget(id) { if (seleccion === "w:" + id) seleccion = ""; cambiarWidgets(widgets.filter(x => x.id !== id)); }
    function nuevoWidget(tipo, tamano) {
        const e = estiloCatalogo;
        return { id: "w" + Date.now().toString(36) + Math.floor(Math.random() * 1296).toString(36), tipo: tipo, monitor: nombrePantalla,
                 tamano: tamano || Catalogo.tamanoInicial(tipo), x: 0, y: 0,
                 estilo: e.estilo, iosMaterial: e.iosMaterial, iosAspecto: e.iosAspecto, materialSemilla: e.materialSemilla };
    }
    // Tocar en el catalogo: al primer hueco libre.
    function anadirWidget(tipo, tamano) {
        const w = Catalogo.primerHueco(nuevoWidget(tipo, tamano), widgets, anchoRef, altoRef);
        if (w) { ponerWidget(w); seleccion = "w:" + w.id; }
    }
    // Soltar del catalogo en el punto p (coordenadas de la ventana): al hueco de la rejilla mas cercano.
    function soltarWidget(tipo, p, tamano) {
        const w = nuevoWidget(tipo, tamano), m = Catalogo.medida(w.tamano);
        w.x = (p.x - pantalla.x) / (s * kW) - m.ancho / 2;
        w.y = (p.y - pantalla.y) / (s * kW) - m.alto / 2;
        const e = Catalogo.encajar(w, anchoRef, altoRef);
        if (cabeWidget(e)) { ponerWidget(e); seleccion = "w:" + e.id; }
    }
    property point vivo: Qt.point(0, 0)   // donde esta ahora el widget elegido (sigue al arrastre), en px de 1080p
    readonly property var malla: Catalogo.malla(anchoRef, altoRef)
    readonly property var widgetElegido: seleccion.startsWith("w:") ? widgets.find(w => "w:" + w.id === seleccion) ?? null : null
    function entradaDe(a) {
        return DesktopEntries.applications.values.find(e => e.id === a.escritorio) ?? DesktopEntries.heuristicLookup(a.ventana);
    }
    function iconoDe(e, respaldo) { return Quickshell.iconPath(e ? e.icon : respaldo, "application-x-executable"); }
    // dock.json lleva apps y carpetas en la misma lista; el dock las muestra en dos grupos.
    readonly property var apps: lista.filter(a => !a.carpeta)
    readonly property var carpetas: lista.filter(a => !!a.carpeta)
    function grupo(g) { return g === "carpetas" ? carpetas : apps; }
    function juntar(g, l) { return g === "carpetas" ? apps.concat(l) : l.concat(carpetas); }
    function iconoCarpeta(c) { return Quickshell.iconPath(c.icono || "folder", "folder"); }
    // Fijar desde el selector: el id del .desktop y la clase de sus ventanas (StartupWMClass).
    function fijada(e) { return apps.some(a => a.escritorio === e.id); }
    function fijarAlFinal(e) { if (!fijada(e)) cambiar(juntar("apps", apps.concat([{ escritorio: e.id, ventana: e.startupClass || e.id }]))); }
    function carpetaPuesta(c) { return carpetas.some(a => a.carpeta === c.carpeta); }
    function ponerCarpeta(c) { if (!carpetaPuesta(c)) cambiar(juntar("carpetas", carpetas.concat([c]))); }
    // Carpetas que ofrece el selector: las de usuario (xdg-user-dir) y la personal.
    property var carpetasDisponibles: []
    Process {
        running: true
        command: ["sh", "-c", "for d in DOWNLOAD DOCUMENTS PICTURES MUSIC VIDEOS DESKTOP; do printf '%s\\t%s\\n' $d \"$(xdg-user-dir $d)\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const iconos = { DOWNLOAD: "folder-download", DOCUMENTS: "folder-documents", PICTURES: "folder-pictures", MUSIC: "folder-music", VIDEOS: "folder-videos", DESKTOP: "user-desktop" };
                const casa = Quickshell.env("HOME"), l = [];
                for (const fila of text.trim().split("\n")) {
                    const [k, ruta] = fila.split("\t");
                    if (ruta && ruta !== casa) l.push({ carpeta: ruta, nombre: ruta.split("/").pop(), icono: iconos[k] });
                }
                l.push({ carpeta: casa, nombre: "Carpeta personal", icono: "user-home" });
                ed.carpetasDisponibles = l;
            }
        }
    }

    // ---- Seleccion ----
    property string seleccion: ""      // "" | "dock"
    function elegirDock() { seleccion = "dock"; selector.pestana = "dock"; }
    function navegar(r) { elegirDock(); selector.rutaNav = r; selector.navegando = true; }   // pruebas por IPC

    // ---- Arrastre (iconos del dock y piezas del selector) ----
    // grupo: "apps" o "carpetas" (cada cual solo entra en su grupo del dock). origen: indice en
    // ese grupo (-1 = viene del selector). destino: hueco del grupo bajo el cursor (-1 = fuera del
    // dock: soltar ahi un icono del dock lo quita).
    property var arrastre: null        // { grupo, origen, entrada, icono }
    property point punto: Qt.point(0, 0)
    property int destino: -1
    function empezar(g, origen, entrada, icono, p) {
        arrastre = { grupo: g, origen: origen, entrada: entrada, icono: icono };
        punto = p;
        destino = g === "widget" ? -1 : huecoEn(p);
        if (origen >= 0) elegirDock();
    }
    function mover(p) { punto = p; destino = arrastre && arrastre.grupo === "widget" ? -1 : huecoEn(p); }
    function soltar() {
        const a = arrastre, d = destino;
        arrastre = null; destino = -1;
        if (!a) return;
        if (a.grupo === "widget") { soltarWidget(a.entrada.tipo, punto, a.entrada.tamano); return; }
        const l = grupo(a.grupo).slice();
        if (a.origen >= 0) {
            l.splice(a.origen, 1);
            if (d >= 0) l.splice(d, 0, a.entrada);
        } else {
            if (d < 0) return;
            let dd = d;
            const j = l.findIndex(x => a.grupo === "carpetas" ? x.carpeta === a.entrada.carpeta : x.escritorio === a.entrada.escritorio);
            if (j >= 0) { l.splice(j, 1); if (j < dd) dd--; }
            l.splice(dd, 0, a.entrada);
        }
        cambiar(juntar(a.grupo, l));
    }
    // Hueco del grupo bajo el punto p (coordenadas de la ventana), o -1 fuera del dock.
    readonly property int pasoIcono: dock.icono + 10
    function huecoEn(p) {
        const margen = 40;   // en px reales del dock (ya dentro de la escala)
        const c = cuerpo.mapFromItem(raizEd, p.x, p.y);
        if (c.x < -margen || c.x > cuerpo.width + margen || c.y < -margen || c.y > cuerpo.height + margen) return -1;
        const g = arrastre ? arrastre.grupo : "apps";
        const q = (g === "carpetas" ? filaCarpetas : filaFijadas).mapFromItem(raizEd, p.x, p.y);
        const n = grupo(g).length - (arrastre && arrastre.origen >= 0 ? 1 : 0);
        return Math.max(0, Math.min(n, Math.round(q.x / pasoIcono)));
    }
    // Posicion de un icono del grupo g mientras se arrastra: se salta el levantado y abre el hueco.
    function huecoDe(g, i) {
        const a = arrastre && arrastre.grupo === g ? arrastre : null;
        let h = i - (a && a.origen >= 0 && i > a.origen ? 1 : 0);
        if (a && destino >= 0 && h >= destino) h++;
        return h;
    }
    function anchoGrupo(g) {
        const a = arrastre && arrastre.grupo === g ? arrastre : null;
        const n = grupo(g).length - (a && a.origen >= 0 ? 1 : 0) + (a && destino >= 0 ? 1 : 0);
        return Math.max(0, n * pasoIcono - 10);
    }

    Item {
        id: raizEd
        anchors.fill: parent

        // ---- Fondo: el mismo wallpaper, muy desenfocado, con negro al 50 % ----
        // (negro detras y la imagen un poco mas grande: el desenfoque se vuelve transparente en los bordes)
        Item {
            anchors.fill: parent
            opacity: ed.t
            Rectangle { anchors.fill: parent; color: "#000000" }
            Image {
                anchors { fill: parent; margins: -80 }
                source: Estilo.fondoPantalla ? "file://" + Estilo.fondoPantalla : ""
                fillMode: Image.PreserveAspectCrop; sourceSize.width: 960; asynchronous: true
                layer.enabled: ed.visible
                layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 48 }
            }
            Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.5) }
        }
        MouseArea { anchors.fill: parent; onClicked: ed.seleccion = "" }

        // Teclas: Esc sale, Ctrl+Z deshace.
        Item {
            id: foco
            focus: true
            Keys.onPressed: e => {
                if (e.key === Qt.Key_Escape) { ed.cerrar(); e.accepted = true; }
                else if (e.key === Qt.Key_Z && (e.modifiers & Qt.ControlModifier)) { ed.deshacer(); e.accepted = true; }
            }
        }

        // ---- Encabezado ----
        Item {
            x: ed.xMini; width: ed.anchoMini
            y: (ed.yMini - height) / 2; height: 34
            opacity: ed.t
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12
                Texto { text: "Modo edición"; font { pixelSize: 16; weight: Font.DemiBold } anchors.verticalCenter: parent.verticalCenter }
                Texto { text: "Arrastra para mover. Toca algo para editarlo."; color: Estilo.texto2; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 8
                Pildora { texto: "Deshacer"; activa: ed.pila.length > 0; onPulsada: ed.deshacer() }
                Pildora { texto: "Restablecer"; activa: ed.cambiado; onPulsada: ed.restablecer() }
                Pildora { texto: "Listo"; acento: true; onPulsada: ed.cerrar() }
            }
        }

        // ---- Sombra y contorno de la pantalla pequeña ----
        RectangularShadow {
            x: pantalla.x; y: pantalla.y + 8 * ed.k
            width: ed.width * ed.s; height: ed.height * ed.s
            radius: 18 * ed.t; blur: 40; spread: 0
            color: Qt.rgba(0, 0, 0, 0.45 * ed.t)
        }

        // ---- La pantalla: a tamaño real, encogida con una escala ----
        ClippingRectangle {
            id: pantalla
            x: ed.xMini * ed.t; y: ed.yMini * ed.t
            width: ed.width; height: ed.height
            radius: 18 / ed.escala * ed.t
            color: "#000000"
            transform: Scale { xScale: ed.s; yScale: ed.s }
            readonly property real px1: 1 / ed.s            // un pixel de pantalla en coordenadas reales

            Image {
                id: fondoNitido
                anchors.fill: parent
                source: Estilo.fondoPantalla ? "file://" + Estilo.fondoPantalla : ""
                fillMode: Image.PreserveAspectCrop; sourceSize.width: 1920; asynchronous: true
            }
            MouseArea { anchors.fill: parent; onClicked: ed.seleccion = "" }

            // ---- Barra de arriba: la foto de la real, tomada al abrir (solo se ve; se edita en Ajustes) ----
            Image {
                width: parent.width; height: ed.altoBarra
                source: ed.vezBarra ? "file://" + ed.fotoBarra + "?" + ed.vezBarra : ""
                cache: false
                mipmap: true    // se ve al 66 %: sin mipmap el texto y los iconos salen dentados
            }

            // ---- Widgets (a 1080p y escalados, como la capa real) ----
            Item {
                id: lienzoW
                width: Math.max(1, pantalla.width / ed.kW); height: Math.max(1, pantalla.height / ed.kW)
                transform: Scale { xScale: ed.kW; yScale: ed.kW }
                // El wallpaper desenfocado del Velo: visible y oculto con hideSource (con visible: false el
                // hilo de dibujo se atascaba; ver CapaWidgets.qml).
                MultiEffect {
                    id: fondoBlurMini
                    anchors.fill: parent
                    source: fondoNitido
                    blurEnabled: true; blur: 1; blurMax: 32
                    saturation: 0.4
                }
                ShaderEffectSource { sourceItem: fondoBlurMini; hideSource: true; width: 1; height: 1; opacity: 0.01; live: false }
                Loader {
                    id: fondosIosMini
                    anchors.fill: parent
                    active: ed.widgets.some(w => ed.estiloDe(w) === "ios")
                    sourceComponent: IOS.Fondos { fuente: fondoNitido }
                }
                // Los huecos de la rejilla, como los canales vacios de la Wii; el de destino se marca al arrastrar.
                Repeater {
                    model: ed.malla.cols * ed.malla.filas
                    Rectangle {
                        required property int index
                        x: ed.malla.x0 + (index % ed.malla.cols) * Catalogo.paso
                        y: ed.malla.y0 + Math.floor(index / ed.malla.cols) * Catalogo.paso
                        width: 208; height: 208; radius: 26
                        color: Qt.rgba(1, 1, 1, 0.05)
                        border.width: 1.5; border.color: Qt.rgba(1, 1, 1, 0.10)
                        opacity: ed.t
                    }
                }
                Rectangle {
                    id: destinoW
                    property var w: null          // donde caeria el widget que se arrastra
                    property bool libre: true
                    property bool mostrar: false  // aparece y se va con un fundido, ya en su sitio
                    opacity: mostrar ? 1 : 0
                    scale: mostrar ? 1 : 0.94
                    visible: !!w && opacity > 0
                    Behavior on opacity { NumberAnimation { duration: Estilo.t(160); easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: Estilo.t(200); easing.type: Easing.OutCubic } }
                    x: w ? w.x : 0; y: w ? w.y : 0
                    readonly property var med: w ? Catalogo.medida(w.tamano) : null
                    width: med ? med.ancho : 0; height: med ? med.alto : 0
                    radius: 26
                    color: Qt.alpha(libre ? Estilo.acento : "#ff453a", 0.18)
                    border.width: 2.5; border.color: libre ? Estilo.acento : "#ff453a"
                    // Solo se desliza de hueco en hueco ya visible; al aparecer sale directamente en el suyo.
                    Behavior on x { enabled: destinoW.mostrar; NumberAnimation { duration: Estilo.t(140); easing.type: Easing.OutCubic } }
                    Behavior on y { enabled: destinoW.mostrar; NumberAnimation { duration: Estilo.t(140); easing.type: Easing.OutCubic } }
                }
                Item {
                    id: capaPiezas
                    anchors.fill: parent
                Repeater {
                    model: ed.widgetsAqui
                    delegate: Item {
                        id: wi
                        required property var modelData
                        readonly property var med: Catalogo.medida(modelData.tamano)
                        readonly property bool elegido: ed.seleccion === "w:" + modelData.id
                        property real dx: 0
                        property real dy: 0
                        property bool soltando: false
                        Behavior on dx { enabled: wi.soltando; NumberAnimation { duration: Estilo.t(180); easing.type: Easing.OutCubic } }
                        Behavior on dy { enabled: wi.soltando; NumberAnimation { duration: Estilo.t(180); easing.type: Easing.OutCubic } }
                        readonly property var rc: zW.arrastrando || guardar.running ? null : ed.recortes[modelData.id] || null
                        x: modelData.x + dx; y: (rc ? rc.y : modelData.y) + dy
                        width: med.ancho; height: rc ? rc.alto : med.alto
                        z: zW.pressed ? 2 : wi.elegido ? 1.5 : 1   // el elegido encima: su asa sobresale
                        Binding { when: wi.elegido; target: ed; property: "vivo"; value: Qt.point(wi.x, wi.y) }
                        // Sostenido: se levanta un poco y tiembla (como los iconos en el modo edicion de iOS).
                        // Al moverlo se mece hacia el lado contrario, colgando del punto por donde se agarro.
                        scale: zW.pressed ? 1.05 : 1
                        Behavior on scale { NumberAnimation { duration: Estilo.t(160); easing.type: Easing.OutBack } }
                        property real inclina: 0
                        Behavior on inclina { SpringAnimation { spring: 3.5; damping: 0.18; epsilon: 0.05 } }
                        property real temblor: 0
                        SequentialAnimation on temblor {
                            running: zW.pressed
                            loops: Animation.Infinite
                            alwaysRunToEnd: true
                            NumberAnimation { to: 1.4; duration: 70; easing.type: Easing.InOutSine }
                            NumberAnimation { to: -1.4; duration: 140; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 0; duration: 70; easing.type: Easing.InOutSine }
                        }
                        Timer { id: quieto; interval: 90; onTriggered: wi.inclina = 0 }
                        // Transformacion desde como estaba antes del cambio (tamaño, recorte, deshacer...):
                        // empieza estirada y movida hasta su rect anterior y vuelve a la suya.
                        property real kx: 1
                        property real ky: 1
                        property real tx: 0
                        property real ty: 0
                        ParallelAnimation {
                            id: transformar
                            NumberAnimation { target: wi; property: "kx"; to: 1; duration: Estilo.t(320); easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                            NumberAnimation { target: wi; property: "ky"; to: 1; duration: Estilo.t(320); easing.type: Easing.OutBack; easing.overshoot: 1.2 }
                            NumberAnimation { target: wi; property: "tx"; to: 0; duration: Estilo.t(320); easing.type: Easing.OutCubic }
                            NumberAnimation { target: wi; property: "ty"; to: 0; duration: Estilo.t(320); easing.type: Easing.OutCubic }
                        }
                        Component.onCompleted: {
                            const a = ed.antes[modelData.id];
                            if (ed.antes[modelData.id + ":quieto"]) return;
                            if (a) {
                                if (a.x === x && a.y === y && a.w === width && a.h === height) return;
                                kx = a.w / width; ky = a.h / height; tx = a.x - x; ty = a.y - y;
                            } else if (Object.keys(ed.antes).length) { kx = 0.85; ky = 0.85; tx = width * 0.075; ty = height * 0.075; }   // nuevo: aparece creciendo
                            else return;
                            transformar.start();
                        }
                        transform: [
                            Scale { xScale: wi.kx; yScale: wi.ky },
                            Translate { x: wi.tx; y: wi.ty },
                            Rotation { origin.x: zW.agarre.x; origin.y: zW.agarre.y; angle: wi.inclina + wi.temblor }
                        ]
                        Pieza {
                            tipo: wi.modelData.tipo; tamano: wi.modelData.tamano; opciones: wi.modelData
                            alto: wi.rc ? wi.rc.alto : 0
                            fondo: fondoBlurMini; gx: wi.x; gy: wi.y
                            vidrio: fondosIosMini.item ? fondosIosMini.item.suave : null
                            vidrioFuerte: fondosIosMini.item ? fondosIosMini.item.fuerte : null
                            interactivo: false
                        }
                        Rectangle {   // seleccion: borde de acento de 1.5 px, 3 px por fuera (en px de pantalla)
                            readonly property real u: 1 / (ed.s * ed.kW)
                            visible: wi.elegido && !zW.arrastrando && !guardar.running   // al arrastrar solo se ve el hueco de destino
                            anchors { fill: parent; margins: -3 * u }
                            radius: (wi.modelData.tipo === "reloj" ? 12 : 26) + 3 * u
                            color: "transparent"
                            border.width: 1.5 * u; border.color: Estilo.acento
                        }
                        MouseArea {
                            id: zW
                            anchors.fill: parent
                            preventStealing: true
                            cursorShape: arrastrando ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            property point inicio
                            property point agarre: Qt.point(wi.width / 2, wi.height / 2)
                            property bool arrastrando: false
                            function hueco() { return Catalogo.encajar(Object.assign({}, wi.modelData, { x: wi.modelData.x + wi.dx, y: wi.modelData.y + wi.dy }), ed.anchoRef, ed.altoRef); }
                            onPressed: m => { inicio = mapToItem(lienzoW, m.x, m.y); agarre = Qt.point(m.x, m.y); arrastrando = false; wi.soltando = false; }
                            onPositionChanged: m => {
                                const p = mapToItem(lienzoW, m.x, m.y);
                                if (!arrastrando && Math.hypot(p.x - inicio.x, p.y - inicio.y) > 6 / (ed.s * ed.kW)) { arrastrando = true; ed.seleccion = "w:" + wi.modelData.id; }
                                if (!arrastrando) return;
                                const mx = p.x - inicio.x;
                                wi.dx += mx; wi.dy += p.y - inicio.y; inicio = p;
                                wi.inclina = Math.max(-12, Math.min(12, mx * 0.35));
                                quieto.restart();
                                const h = hueco();
                                destinoW.w = h;
                                destinoW.libre = ed.cabeWidget(h);
                                destinoW.mostrar = true;
                            }
                            onCanceled: { destinoW.mostrar = false; arrastrando = false; wi.inclina = 0; wi.soltando = true; wi.dx = 0; wi.dy = 0; }
                            onReleased: {
                                destinoW.mostrar = false;
                                wi.inclina = 0;
                                if (!arrastrando) { ed.seleccion = "w:" + wi.modelData.id; selector.pestana = "widgets"; return; }
                                arrastrando = false;
                                // Al hueco mas cercano, deslizandose hasta el; si esta ocupado, vuelve a su sitio.
                                const w = hueco();
                                wi.soltando = true;
                                if (ed.cabeWidget(w)) {
                                    wi.dx = w.x - wi.modelData.x; wi.dy = w.y - wi.modelData.y;
                                    guardar.w = w; guardar.restart();
                                } else { wi.dx = 0; wi.dy = 0; }
                            }
                        }
                        // Asa para estirar, en la esquina de abajo a la derecha (como los widgets del movil):
                        // al arrastrarla se marca el tamaño mas cercano de los que tiene ese widget y al
                        // soltar se queda con el, si cabe.
                        Rectangle {
                            id: asa
                            readonly property real u: 1 / (ed.s * ed.kW)
                            readonly property var tams: Catalogo.tamanosDe(wi.modelData.tipo, ed.estiloDe(wi.modelData))
                            visible: wi.elegido && !zW.pressed && !guardar.running && tams.length > 1
                            width: 26 * u; height: width; radius: width / 2
                            x: wi.width - width * 0.6; y: wi.height - height * 0.6
                            color: zAsa.pressed ? Estilo.acento : "#ffffff"
                            border.width: 1 * u; border.color: Qt.rgba(0, 0, 0, 0.25)
                            scale: zAsa.containsMouse || zAsa.pressed ? 1.15 : 1
                            Behavior on scale { NumberAnimation { duration: Estilo.t(120); easing.type: Easing.OutCubic } }
                            Simbolo { anchors.centerIn: parent; text: "open_in_full"; rotation: 90; font.pixelSize: 15 * asa.u; color: "#000000" }
                            MouseArea {
                                id: zAsa
                                anchors { fill: parent; margins: -6 * asa.u }
                                hoverEnabled: true
                                preventStealing: true
                                cursorShape: Qt.SizeFDiagCursor
                                function elegir(m) {
                                    const p = mapToItem(lienzoW, m.x, m.y);
                                    const qw = p.x - wi.modelData.x, qh = p.y - wi.modelData.y;
                                    let mejor = wi.modelData.tamano, d = Infinity;
                                    for (const t of asa.tams) {
                                        const md = Catalogo.medida(t), e = Math.hypot(md.ancho - qw, md.alto - qh);
                                        if (e < d) { d = e; mejor = t; }
                                    }
                                    return Catalogo.encajar(Object.assign({}, wi.modelData, { tamano: mejor }), ed.anchoRef, ed.altoRef);
                                }
                                onPositionChanged: m => {
                                    if (!pressed) return;
                                    const w = elegir(m);
                                    destinoW.w = w;
                                    destinoW.libre = ed.cabeWidget(w);
                                    destinoW.mostrar = true;
                                }
                                onReleased: m => {
                                    destinoW.mostrar = false;
                                    const w = elegir(m);
                                    if (w.tamano !== wi.modelData.tamano && ed.cabeWidget(w)) ed.ponerWidget(w);
                                }
                                onCanceled: destinoW.mostrar = false
                            }
                        }
                        // Se guarda cuando termina de deslizarse (guardar recrea las piezas).
                        Timer { id: guardar; property var w: null; interval: Estilo.t(180) + 20; onTriggered: ed.ponerWidget(w, true) }
                    }
                }
                }
                // Al cambiar de estilo o de material: la foto de como estaba se desvanece sobre lo nuevo.
                ShaderEffectSource {
                    id: fotoEstilo
                    anchors.fill: parent
                    sourceItem: ed.abierta && width >= 1 && height >= 1 ? capaPiezas : null
                    live: true
                    opacity: 0.01
                    NumberAnimation on opacity { id: desvanecer; running: false; from: 1; to: 0.01; duration: Estilo.t(450); easing.type: Easing.InOutQuad; onFinished: fotoEstilo.live = true }
                }
                Component.onCompleted: ed.fundirEstilo = function() {
                    if (!ed.abierta || !fotoEstilo.sourceItem) return;
                    fotoEstilo.live = false;      // se queda con el ultimo cuadro, el de antes del cambio
                    desvanecer.restart();
                }
                Connections {
                    target: ed
                    function onWidgetsEstiloChanged() { ed.fundirEstilo(); }
                    function onFirmaEstilosChanged() { ed.fundirEstilo(); }
                }
            }

            // ---- El dock (editable) ----
            Item {
                id: dock
                readonly property int icono: Math.max(40, Math.min(64, Estilo.valor("dockIcono")))
                readonly property int relleno: Math.round(icono * 0.19)
                readonly property int radioIcono: Math.round(icono * 0.225)
                readonly property int radio: radioIcono + relleno
                readonly property int alto: icono + relleno * 2 + 6
                readonly property string material: Estilo.valor("dockMaterial")
                readonly property bool vidrio: Estilo.dockConVidrio(material)
                readonly property var aspecto: Estilo.aspectoDock(material, Estilo.tonoDock)
                // Abiertas sin fijar (las ventanas no se ven, pero el dock real las muestra).
                readonly property var sueltas: {
                    if (!Estilo.valor("dockSinFijar")) return [];
                    const l = [];
                    for (const tl of ToplevelManager.toplevels.values) {
                        if (!tl.appId || ed.lista.some(a => a.ventana === tl.appId) || l.some(x => x.clave === tl.appId)) continue;
                        l.push({ clave: tl.appId, entrada: DesktopEntries.heuristicLookup(tl.appId) });
                    }
                    return l;
                }
                anchors.fill: parent
            }
            Rectangle {   // seleccion: borde de acento de 1.5 px, 3 px por fuera
                visible: ed.seleccion === "dock"
                x: cuerpo.x - 3 * pantalla.px1; y: cuerpo.y - 3 * pantalla.px1
                width: cuerpo.width + 6 * pantalla.px1; height: cuerpo.height + 6 * pantalla.px1
                radius: dock.radio + 3 * pantalla.px1
                color: "transparent"
                border.width: 1.5 * pantalla.px1; border.color: Estilo.acento
            }
            Rectangle {
                id: cuerpo
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 }
                width: filaDock.width + dock.relleno * 2 + 6
                height: dock.alto
                radius: dock.radio
                color: "transparent"
                Behavior on width { NumberAnimation { duration: Estilo.t(180); easing.type: Easing.OutCubic } }

                // Vidrio: el fondo de detras desenfocado, solo dentro del cuerpo.
                ClippingRectangle {
                    anchors.fill: parent; radius: dock.radio; color: "transparent"
                    visible: dock.vidrio
                    Image {
                        x: -cuerpo.x; y: -cuerpo.y; width: pantalla.width; height: pantalla.height
                        source: fondoNitido.source; fillMode: Image.PreserveAspectCrop; sourceSize.width: 960; asynchronous: true
                        layer.enabled: dock.vidrio
                        layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 32; saturation: 0.05 }
                    }
                }
                Rectangle {
                    anchors.fill: parent; radius: dock.radio
                    color: dock.aspecto.relleno
                    border.width: dock.aspecto.ancho || 1
                    border.color: dock.aspecto.color !== undefined ? dock.aspecto.color : Qt.rgba(1, 1, 1, dock.aspecto.filo ? dock.aspecto.filo[0] : 0.1)
                    gradient: dock.aspecto.reflejo > 0 ? reflejo : null
                    Gradient {
                        id: reflejo
                        GradientStop { position: 0; color: Qt.tint(dock.aspecto.relleno, Qt.rgba(1, 1, 1, dock.aspecto.reflejo)) }
                        GradientStop { position: 0.4; color: dock.aspecto.relleno }
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ed.elegirDock() }

                Row {
                    id: filaDock
                    x: dock.relleno + 3; y: dock.relleno
                    spacing: 10

                    // Fijadas: cada una en su hueco; durante un arrastre se abre el hueco de destino.
                    Item {
                        id: filaFijadas
                        width: ed.anchoGrupo("apps"); height: dock.icono
                        Behavior on width { NumberAnimation { duration: Estilo.t(180); easing.type: Easing.OutCubic } }
                        Repeater {
                            model: ed.apps
                            delegate: Item {
                                id: ic
                                required property var modelData
                                required property int index
                                readonly property var entrada: ed.entradaDe(modelData)
                                readonly property bool levantado: !!ed.arrastre && ed.arrastre.grupo === "apps" && ed.arrastre.origen === index
                                x: ed.huecoDe("apps", index) * ed.pasoIcono
                                Behavior on x { NumberAnimation { duration: Estilo.t(180); easing.type: Easing.OutCubic } }
                                width: dock.icono; height: dock.icono
                                opacity: levantado ? 0 : 1
                                Image {
                                    anchors.fill: parent
                                    source: ed.iconoDe(ic.entrada, ic.modelData.ventana)
                                    sourceSize: Qt.size(dock.icono * 1.25, dock.icono * 1.25); smooth: true; mipmap: true
                                }
                                Arrastrable {
                                    anchors.fill: parent
                                    onTocado: ed.elegirDock()
                                    onEmpezado: p => ed.empezar("apps", ic.index, ic.modelData, ed.iconoDe(ic.entrada, ic.modelData.ventana), p)
                                }
                            }
                        }
                    }
                    Separador { visible: dock.sueltas.length > 0 }
                    Repeater {
                        model: dock.sueltas
                        delegate: Image {
                            required property var modelData
                            width: dock.icono; height: dock.icono
                            source: ed.iconoDe(modelData.entrada, modelData.clave)
                            sourceSize: Qt.size(dock.icono * 1.25, dock.icono * 1.25)
                        }
                    }
                    Separador {}
                    // Carpetas, junto al lanzador (como en el dock real).
                    Item {
                        id: filaCarpetas
                        visible: width > 0
                        width: ed.anchoGrupo("carpetas"); height: dock.icono
                        Behavior on width { NumberAnimation { duration: Estilo.t(180); easing.type: Easing.OutCubic } }
                        Repeater {
                            model: ed.carpetas
                            delegate: Item {
                                id: ca
                                required property var modelData
                                required property int index
                                readonly property bool levantado: !!ed.arrastre && ed.arrastre.grupo === "carpetas" && ed.arrastre.origen === index
                                x: ed.huecoDe("carpetas", index) * ed.pasoIcono
                                Behavior on x { NumberAnimation { duration: Estilo.t(180); easing.type: Easing.OutCubic } }
                                width: dock.icono; height: dock.icono
                                opacity: levantado ? 0 : 1
                                Image {
                                    anchors.fill: parent
                                    source: ed.iconoCarpeta(ca.modelData)
                                    sourceSize: Qt.size(dock.icono * 1.25, dock.icono * 1.25); smooth: true; mipmap: true
                                }
                                Arrastrable {
                                    anchors.fill: parent
                                    onTocado: ed.elegirDock()
                                    onEmpezado: p => ed.empezar("carpetas", ca.index, ca.modelData, ed.iconoCarpeta(ca.modelData), p)
                                }
                            }
                        }
                    }
                    // "+" punteado: solo en este modo, tras las carpetas; abre la pestaña Dock.
                    Item {
                        width: dock.icono; height: dock.icono
                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                fillColor: zMas.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                                strokeColor: Qt.rgba(1, 1, 1, 0.5); strokeWidth: 1.5 * pantalla.px1
                                strokeStyle: ShapePath.DashLine; dashPattern: [3, 3]
                                PathRectangle { x: 1; y: 1; width: dock.icono - 2; height: dock.icono - 2; radius: dock.radioIcono }
                            }
                        }
                        Simbolo { anchors.centerIn: parent; text: "add"; color: Estilo.texto; font.pixelSize: Math.round(dock.icono * 0.45) }
                        MouseArea { id: zMas; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ed.elegirDock() }
                    }
                    Rectangle {   // boton de todas las apps, como el real
                        width: dock.icono; height: dock.icono; radius: dock.radioIcono
                        color: Qt.rgba(1, 1, 1, 0.12)
                        Simbolo { anchors.centerIn: parent; text: "apps"; color: "#ffffff"; font.pixelSize: Math.round(dock.icono * 0.55) }
                    }
                }
            }
        }
        // Contorno de 1 px blanco al 10 %
        Rectangle {
            x: pantalla.x; y: pantalla.y
            width: ed.width * ed.s; height: ed.height * ed.s
            radius: 18 * ed.t
            color: "transparent"
            border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.10 * ed.t)
        }

        // ---- Selector de abajo ----
        SelectorEdicion {
            id: selector
            ed: ed
            x: ed.xMini; width: ed.anchoMini
            y: ed.yMini + ed.altoMini + 20 * ed.k
            height: Math.min(258 * ed.k, ed.height - y - 12 * ed.k)
            opacity: ed.t
            enabled: ed.abierta
        }

        // ---- Capsula del widget elegido: esfera del reloj iOS y quitar (el tamaño se cambia con el asa) ----
        Rectangle {
            id: capsula
            readonly property var w: ed.widgetElegido
            readonly property var cat: w ? Catalogo.de(w.tipo) : null
            readonly property bool esReloj: !!w && w.tipo === "reloj" && ed.estiloDe(w) === "ios"
            readonly property bool conCiudades: esReloj && ["mundo", "mundo2", "ciudad"].includes(w.esfera)
            property bool ciudadesAbierto: false
            onWChanged: if (!conCiudades) ciudadesAbierto = false
            visible: !!w && ed.abierta && !ed.arrastre
            // Centrada sobre el widget, sea del tamaño que sea.
            x: w ? pantalla.x + (ed.vivo.x + Catalogo.medida(w.tamano).ancho / 2) * ed.kW * ed.s - width / 2 : 0
            y: w ? pantalla.y + ed.vivo.y * ed.kW * ed.s - height - 8 : 0
            width: filaCap.width + 8; height: 30; radius: 15
            color: "#000000"
            border.width: 1; border.color: Estilo.borde
            Row {
                id: filaCap
                anchors.centerIn: parent
                spacing: 2
                // Esfera: ‹ nombre ›, recorre las de los relojes de la referencia (ver ios/Reloj.qml).
                Row {
                    id: esferas
                    visible: capsula.esReloj
                    anchors.verticalCenter: parent.verticalCenter
                    readonly property var lista: [["", "Automática"], ["digital", "Digital"], ["clasico", "Clásica"], ["sencillo", "Sencilla"], ["cuartos", "Cuartos"], ["vidrio", "Vidrio"], ["mundo", "Mundo"], ["mundo2", "Mundo lisa"], ["ciudad", "Ciudad"]]
                    readonly property int i: Math.max(0, lista.findIndex(x => x[0] === ((capsula.w && capsula.w.esfera) || "")))
                    function ir(d) { ed.ponerWidget(Object.assign({}, capsula.w, { esfera: lista[(i + d + lista.length) % lista.length][0] })); }
                    Repeater {
                        model: ["chevron_left", "", "chevron_right"]
                        Item {
                            required property string modelData
                            required property int index
                            width: modelData ? 22 : 76; height: 22
                            Rectangle { visible: !!parent.modelData; anchors.fill: parent; radius: 11; color: zEs.containsMouse ? Estilo.realce : "transparent" }
                            Simbolo { visible: !!parent.modelData; anchors.centerIn: parent; text: parent.modelData; font.pixelSize: 16; color: Estilo.texto }
                            Text { visible: !parent.modelData; anchors.centerIn: parent; text: esferas.lista[esferas.i][1]; color: Estilo.texto; font { family: Estilo.fuenteSans; pixelSize: 11; weight: Font.Medium } }
                            MouseArea { id: zEs; anchors.fill: parent; enabled: !!parent.modelData; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: esferas.ir(parent.index === 0 ? -1 : 1) }
                        }
                    }
                }
                Rectangle {
                    visible: capsula.conCiudades
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22; height: 22; radius: 11
                    color: capsula.ciudadesAbierto ? Estilo.acento : zCi.containsMouse ? Estilo.realce : "transparent"
                    Simbolo { anchors.centerIn: parent; text: "public"; font.pixelSize: 14; color: capsula.ciudadesAbierto ? "#000000" : Estilo.texto }
                    MouseArea { id: zCi; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: capsula.ciudadesAbierto = !capsula.ciudadesAbierto }
                }
                // Cuenta regresiva: "25/12 Navidad" (fecha dd/mm o dd/mm/aaaa, y el nombre)
                Rectangle {
                    visible: !!capsula.w && capsula.w.tipo === "cuenta"
                    anchors.verticalCenter: parent.verticalCenter
                    width: 170; height: 22; radius: 11
                    color: campoCuenta.activeFocus ? Estilo.realce : Qt.rgba(1, 1, 1, 0.1)
                    TextInput {
                        id: campoCuenta
                        x: 10; width: parent.width - 20; anchors.verticalCenter: parent.verticalCenter
                        color: Estilo.texto; clip: true
                        font { family: Estilo.fuenteSans; pixelSize: 11 }
                        readonly property var w: capsula.w
                        onWChanged: if (w && w.tipo === "cuenta") text = ((w.cuentaFecha || "25/12") + " " + (w.cuentaNombre || "Navidad")).trim()
                        function guardar() {
                            const m = /^\s*(\d{1,2}\/\d{1,2}(?:\/\d{4})?)\s*(.*)$/.exec(text);
                            if (m) ed.ponerWidget(Object.assign({}, capsula.w, { cuentaFecha: m[1], cuentaNombre: m[2].trim() }));
                            focus = false;
                        }
                        Keys.onReturnPressed: guardar()
                        Keys.onEnterPressed: guardar()
                        onActiveFocusChanged: if (!activeFocus && capsula.w && capsula.w.tipo === "cuenta") guardar()
                    }
                }
                Rectangle { visible: capsula.esReloj || (!!capsula.w && capsula.w.tipo === "cuenta"); anchors.verticalCenter: parent.verticalCenter; width: 1; height: 14; color: Estilo.borde }
                Rectangle {
                    width: 22; height: 22; radius: 11
                    color: zQuitar.containsMouse ? Estilo.realce : Qt.rgba(1, 1, 1, 0.1)
                    Simbolo { anchors.centerIn: parent; text: "close"; font.pixelSize: 14; color: Estilo.texto }
                    MouseArea { id: zQuitar; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ed.quitarWidget(capsula.w.id) }
                }
            }
            // Ciudades de los relojes del mundo: hasta cuatro, en el orden en que se marcan (la
            // primera es la de la esfera Ciudad). Se guardan en la clave "ciudades" del widget.
            Rectangle {
                id: listaCiudades
                visible: capsula.ciudadesAbierto && capsula.conCiudades
                anchors { top: parent.bottom; topMargin: 6; left: parent.left }
                width: 236; height: 300; radius: 16
                color: "#000000"
                border.width: 1; border.color: Estilo.borde
                readonly property var elegidas: capsula.w && capsula.w.ciudades && capsula.w.ciudades.length ? capsula.w.ciudades : ["America/Los_Angeles", "Europe/London", "Asia/Tokyo", "Australia/Sydney"]
                readonly property bool una: !!capsula.w && capsula.w.esfera === "ciudad"
                function tocar(z) {
                    let l = elegidas.slice();
                    if (una) l = [z].concat(l.filter(x => x !== z));                    // pasa a ser la primera
                    else if (l.includes(z)) { if (l.length > 1) l = l.filter(x => x !== z); }
                    else if (l.length < 4) l.push(z);
                    else return;
                    ed.ponerWidget(Object.assign({}, capsula.w, { ciudades: l.slice(0, 4) }));
                }
                MouseArea { anchors.fill: parent }          // que el clic no llegue al escritorio de abajo
                Text {
                    id: tituloCi
                    x: 14; y: 10
                    text: listaCiudades.una ? "Ciudad" : "Ciudades · hasta 4"
                    color: Estilo.texto2
                    font { family: Estilo.fuenteSans; pixelSize: 11; weight: Font.Medium }
                }
                ListView {
                    anchors { top: tituloCi.bottom; topMargin: 6; left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6 }
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: Ciudades.lista()
                    delegate: Rectangle {
                        id: fc
                        required property string modelData
                        readonly property int orden: listaCiudades.elegidas.indexOf(modelData)
                        readonly property bool marcada: listaCiudades.una ? orden === 0 : orden >= 0
                        readonly property bool llena: !listaCiudades.una && !marcada && listaCiudades.elegidas.length >= 4
                        width: ListView.view.width; height: 28; radius: 9
                        color: zFc.containsMouse && !llena ? Estilo.realce : "transparent"
                        opacity: llena ? 0.4 : 1
                        Text {
                            anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
                            text: Ciudades.buscar(fc.modelData).nombre
                            color: Estilo.texto
                            font { family: Estilo.fuenteSans; pixelSize: 12 }
                        }
                        Text {
                            anchors { right: marca.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            text: Ciudades.buscar(fc.modelData).codigo
                            color: Estilo.texto2
                            font { family: Estilo.fuenteSans; pixelSize: 10 }
                        }
                        Rectangle {
                            id: marca
                            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                            width: 18; height: 18; radius: 9
                            color: fc.marcada ? Estilo.acento : "transparent"
                            border.width: fc.marcada ? 0 : 1; border.color: Estilo.borde
                            Text {
                                anchors.centerIn: parent
                                visible: fc.marcada
                                text: listaCiudades.una ? "✓" : fc.orden + 1
                                color: "#000000"
                                font { family: Estilo.fuenteSans; pixelSize: 10; weight: Font.DemiBold }
                            }
                        }
                        MouseArea { id: zFc; anchors.fill: parent; hoverEnabled: true; enabled: !fc.llena; cursorShape: Qt.PointingHandCursor; onClicked: listaCiudades.tocar(fc.modelData) }
                    }
                }
            }
        }

        // ---- Lo que se arrastra, sobre todo ----
        Item {   // un widget del catalogo: el mismo widget, a la escala de la pantalla pequeña
            readonly property bool es: !!ed.arrastre && ed.arrastre.grupo === "widget"
            readonly property string tam: es ? ed.arrastre.entrada.tamano || Catalogo.tamanoInicial(ed.arrastre.entrada.tipo) : "P"
            readonly property var med: Catalogo.medida(tam)
            visible: es
            width: med.ancho * ed.kW * ed.escala; height: med.alto * ed.kW * ed.escala
            x: ed.punto.x - width / 2; y: ed.punto.y - height / 2
            opacity: 0.85
            Loader {
                active: parent.es
                anchors.centerIn: parent
                sourceComponent: Pieza {
                    tipo: ed.arrastre.entrada.tipo
                    tamano: parent.parent.tam
                    opciones: ed.estiloCatalogo
                    muestra: true
                    scale: parent.parent.width / width
                }
            }
        }
        Image {
            visible: !!ed.arrastre && ed.arrastre.grupo !== "widget"
            width: dock.icono * ed.escala; height: width
            x: ed.punto.x - width / 2; y: ed.punto.y - height / 2
            source: ed.arrastre ? ed.arrastre.icono : ""
            sourceSize: Qt.size(96, 96)
            opacity: ed.destino < 0 && ed.arrastre && ed.arrastre.origen >= 0 ? 0.5 : 1   // fuera del dock: se va a quitar
            scale: 1.08
        }
    }

    // Zona que distingue un toque de un arrastre (6 px de margen). p en coordenadas de la ventana.
    component Arrastrable: MouseArea {
        id: ar
        signal tocado()
        signal empezado(point p)
        property point inicio
        property bool arrastrando: false
        cursorShape: arrastrando ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        preventStealing: true
        onPressed: m => { inicio = Qt.point(m.x, m.y); arrastrando = false; }
        onPositionChanged: m => {
            const p = mapToItem(raizEd, m.x, m.y);
            if (!arrastrando && Math.hypot(m.x - inicio.x, m.y - inicio.y) > 6 / ed.s) { arrastrando = true; ar.empezado(p); }
            else if (arrastrando) ed.mover(p);
        }
        onReleased: { if (arrastrando) ed.soltar(); else ar.tocado(); arrastrando = false; }
        onCanceled: { if (arrastrando) { ed.arrastre = null; ed.destino = -1; } arrastrando = false; }
    }
    component Separador: Rectangle { width: 1; height: dock.icono - 12; y: 6; color: Estilo.borde }
    component Pildora: Rectangle {
        id: pi
        property string texto
        property bool acento: false
        property bool activa: true
        signal pulsada()
        width: tPi.implicitWidth + 32; height: 34; radius: 17
        color: zPi.containsMouse && activa ? Estilo.realce : Qt.alpha(Estilo.fondo, 0.6)
        border.width: acento ? 1.5 : 1; border.color: acento ? Estilo.acento : Estilo.borde
        opacity: activa ? 1 : 0.4
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        Texto { id: tPi; anchors.centerIn: parent; text: pi.texto; font.pixelSize: 13 }
        MouseArea { id: zPi; anchors.fill: parent; hoverEnabled: true; enabled: pi.activa; cursorShape: Qt.PointingHandCursor; onClicked: pi.pulsada() }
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
