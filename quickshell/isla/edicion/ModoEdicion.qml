import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs
import qs.widgets
import "../widgets/Catalogo.js" as Catalogo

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
    WlrLayershell.keyboardFocus: abierta ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // ---- Abrir y cerrar ----
    function abrir() {
        if (raiz.modoJuego || abierta) return;
        monitor.running = true;
    }
    function cerrar() { abierta = false; seleccion = ""; arrastre = null; destino = -1; }
    function alternar() { if (abierta) cerrar(); else abrir(); }
    // En el monitor con el foco, como Ajustes.
    Process {
        id: monitor
        command: ["niri", "msg", "-j", "focused-output"]
        stdout: StdioCollector {
            onStreamFinished: {
                let nombre = "";
                try { nombre = JSON.parse(text)?.name ?? ""; } catch (e) {}
                ed.screen = Quickshell.screens.find(s => s.name === nombre) ?? Quickshell.screens[0];
                ed.inicial = { dock: ed.lista.slice(), widgets: ed.widgets.slice(), estilo: ed.widgetsEstilo };
                ed.pila = [];
                ed.seleccion = "";
                selector.pestana = "widgets";
                ed.abierta = true;
                foco.forceActiveFocus();
            }
        }
    }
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
    property var inicial: ({ dock: [], widgets: [], estilo: null })
    property var pila: []
    function estado() { return { dock: lista, widgets: widgets, estilo: widgetsEstilo }; }
    function igual(a, b) { return JSON.stringify(a) === JSON.stringify(b); }
    function escribir(l) { lista = l; archivoDock.setText(JSON.stringify(l, null, 2)); }
    function aplicar(e) {
        if (!igual(e.dock, lista)) escribir(e.dock);
        if (!igual(e.widgets, widgets)) Estilo.poner("widgets", e.widgets);
        if (e.estilo && !igual(e.estilo, widgetsEstilo)) Estilo.poner("widgetsEstilo", e.estilo);
    }
    // Estilo de los widgets (Menisco · iOS · Material) y sus sub-opciones; entra en Deshacer.
    function cambiarEstilo(campos) {
        const e = Object.assign({}, widgetsEstilo, campos);
        if (!abierta || igual(e, widgetsEstilo)) return;
        pila = pila.concat([estado()]);
        Estilo.poner("widgetsEstilo", e);
    }
    // Solo con el modo abierto: tras una recarga "inicial" esta vacio y Restablecer vaciaria el dock.
    function cambiar(l) {
        if (!abierta || igual(l, lista)) return;
        pila = pila.concat([estado()]);
        escribir(l);
    }
    function cambiarWidgets(w) {
        if (!abierta || igual(w, widgets)) return;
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
    Binding { target: Datos; property: "vistaPrevia"; value: ed.abierta }
    function cabeWidget(w) { return Catalogo.cabe(w, widgets, anchoRef, altoRef); }
    function ponerWidget(w) { cambiarWidgets(widgets.filter(x => x.id !== w.id).concat([w])); }
    function quitarWidget(id) { if (seleccion === "w:" + id) seleccion = ""; cambiarWidgets(widgets.filter(x => x.id !== id)); }
    function nuevoWidget(tipo) { return { id: "w" + Date.now().toString(36) + Math.floor(Math.random() * 1296).toString(36), tipo: tipo, monitor: nombrePantalla, tamano: Catalogo.tamanoInicial(tipo), x: 0, y: 0 }; }
    // Tocar en el catalogo: al primer hueco libre.
    function anadirWidget(tipo) {
        const w = Catalogo.primerHueco(nuevoWidget(tipo), widgets, anchoRef, altoRef);
        if (w) { ponerWidget(w); seleccion = "w:" + w.id; }
    }
    // Soltar del catalogo en el punto p (coordenadas de la ventana): centrado ahi y a la rejilla.
    function soltarWidget(tipo, p) {
        const w = nuevoWidget(tipo), m = Catalogo.medida(w.tamano);
        w.x = Catalogo.ajustar((p.x - pantalla.x) / (s * kW) - m.ancho / 2);
        w.y = Catalogo.ajustar((p.y - pantalla.y) / (s * kW) - m.alto / 2);
        if (cabeWidget(w)) { ponerWidget(w); seleccion = "w:" + w.id; }
    }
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
        if (a.grupo === "widget") { soltarWidget(a.entrada.tipo, punto); return; }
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

            // Cuadricula de puntos: cada 40 px de la miniatura, blanco al 16 %.
            Canvas {
                anchors.fill: parent
                opacity: ed.t
                readonly property real paso: 40 / ed.escala
                onPasoChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d");
                    c.reset();
                    c.fillStyle = "rgba(255,255,255,0.16)";
                    const r = 1.1 / ed.escala;
                    for (let x = paso / 2; x < width; x += paso)
                        for (let y = paso / 2; y < height; y += paso) { c.beginPath(); c.arc(x, y, r, 0, 2 * Math.PI); c.fill(); }
                }
            }

            // ---- Barra de arriba: la isla y los botones (solo se ven; se editan en Ajustes) ----
            Item {
                id: barraArriba
                width: parent.width; height: 60
                readonly property real g: Estilo.grosorMarco
                readonly property real anchoIsla: 300
                readonly property real hombro: 18
                readonly property string forma: Estilo.valor("islaForma")
                readonly property var ajuste: Estilo.ajusteForma(forma)
                Shape {
                    id: islaMini
                    x: (parent.width - width) / 2; y: barraArriba.g
                    width: barraArriba.anchoIsla + 4 * barraArriba.hombro; height: 42
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1; fillColor: Estilo.fondo
                        PathSvg { path: Estilo.trazoForma(Estilo.mitadForma(barraArriba.forma, (islaMini.width - barraArriba.anchoIsla) / 2 - barraArriba.ajuste[0], 42, 20, 18), islaMini.width / 2) }
                    }
                    Text {
                        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: barraArriba.ajuste[1] / 2 }
                        text: Qt.formatTime(reloj.date, Estilo.valor("reloj12") ? "h:mm AP" : "H:mm")
                        color: Estilo.texto; font { family: Estilo.fuenteMono; pixelSize: 15; weight: Font.DemiBold }
                    }
                }
                SystemClock { id: reloj; precision: SystemClock.Minutes }
                Repeater {
                    model: Estilo.zonasBotones
                    delegate: Rectangle {
                        id: zonaB
                        required property string modelData
                        required property int index
                        readonly property var botones: Estilo.botones[modelData] || []
                        visible: botones.length > 0
                        y: barraArriba.g + 4
                        width: filaB.width + 8; height: 34; radius: 17
                        color: Estilo.fondo
                        x: index === 0 ? 10 + barraArriba.g : index === 3 ? barraArriba.width - width - 10 - barraArriba.g
                            : index === 1 ? islaMini.x + barraArriba.hombro - 8 - width : islaMini.x + islaMini.width - barraArriba.hombro + 8
                        Row {
                            id: filaB
                            anchors.centerIn: parent
                            Repeater {
                                model: zonaB.botones
                                delegate: Item {
                                    required property string modelData
                                    width: 30; height: 30
                                    Simbolo {
                                        anchors.centerIn: parent; font.pixelSize: 17; color: Estilo.texto
                                        text: (Estilo.botonesCatalogo.find(x => x[0] === parent.modelData) || ["", "", "circle"])[2]
                                    }
                                }
                            }
                        }
                    }
                }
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
                        x: modelData.x + dx; y: modelData.y + dy
                        width: med.ancho; height: med.alto
                        z: zW.arrastrando ? 2 : 1
                        Pieza {
                            tipo: wi.modelData.tipo; tamano: wi.modelData.tamano
                            fondo: fondoBlurMini; gx: wi.x; gy: wi.y
                            interactivo: false
                        }
                        Rectangle {   // seleccion: borde de acento de 1.5 px, 3 px por fuera (en px de pantalla)
                            readonly property real u: 1 / (ed.s * ed.kW)
                            visible: wi.elegido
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
                            property bool arrastrando: false
                            onPressed: m => { inicio = mapToItem(lienzoW, m.x, m.y); arrastrando = false; wi.soltando = false; }
                            onPositionChanged: m => {
                                const p = mapToItem(lienzoW, m.x, m.y);
                                if (!arrastrando && Math.hypot(p.x - inicio.x, p.y - inicio.y) > 6 / (ed.s * ed.kW)) { arrastrando = true; ed.seleccion = "w:" + wi.modelData.id; }
                                if (arrastrando) { wi.dx += p.x - inicio.x; wi.dy += p.y - inicio.y; inicio = p; }
                            }
                            onReleased: {
                                if (!arrastrando) { ed.seleccion = "w:" + wi.modelData.id; selector.pestana = "widgets"; return; }
                                arrastrando = false;
                                // A la rejilla; si choca o se sale, vuelve a su sitio.
                                const w = Object.assign({}, wi.modelData, { x: Catalogo.ajustar(wi.modelData.x + wi.dx), y: Catalogo.ajustar(wi.modelData.y + wi.dy) });
                                wi.soltando = true;
                                if (ed.cabeWidget(w)) { wi.soltando = false; wi.dx = 0; wi.dy = 0; ed.ponerWidget(w); }
                                else { wi.dx = 0; wi.dy = 0; }
                            }
                        }
                    }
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

        // ---- Capsula del widget elegido: tamaños (solo si tiene varios) y quitar ----
        Rectangle {
            id: capsula
            readonly property var w: ed.widgetElegido
            readonly property var cat: w ? Catalogo.de(w.tipo) : null
            visible: !!w && ed.abierta && !ed.arrastre
            x: w ? pantalla.x + w.x * ed.kW * ed.s : 0
            y: w ? pantalla.y + w.y * ed.kW * ed.s - height - 8 : 0
            width: filaCap.width + 8; height: 30; radius: 15
            color: "#000000"
            border.width: 1; border.color: Estilo.borde
            Row {
                id: filaCap
                anchors.centerIn: parent
                spacing: 2
                Repeater {
                    model: capsula.cat && capsula.cat.tamanos.length > 1 ? capsula.cat.tamanos : []
                    delegate: Rectangle {
                        id: bt
                        required property string modelData
                        readonly property bool actual: capsula.w && capsula.w.tamano === modelData
                        readonly property bool cabe: actual || (capsula.w && ed.cabeWidget(Object.assign({}, capsula.w, { tamano: modelData })))
                        width: 26; height: 22; radius: 11
                        color: actual ? Estilo.acento : zBt.containsMouse && cabe ? Estilo.realce : "transparent"
                        opacity: cabe ? 1 : 0.3
                        Text { anchors.centerIn: parent; text: bt.modelData; color: bt.actual ? "#000000" : Estilo.texto; font { family: Estilo.fuenteSans; pixelSize: 11; weight: Font.Medium } }
                        MouseArea { id: zBt; anchors.fill: parent; hoverEnabled: true; enabled: bt.cabe && !bt.actual; cursorShape: Qt.PointingHandCursor
                            onClicked: ed.ponerWidget(Object.assign({}, capsula.w, { tamano: bt.modelData })) }
                    }
                }
                Rectangle {
                    width: 22; height: 22; radius: 11
                    color: zQuitar.containsMouse ? Estilo.realce : Qt.rgba(1, 1, 1, 0.1)
                    Simbolo { anchors.centerIn: parent; text: "close"; font.pixelSize: 14; color: Estilo.texto }
                    MouseArea { id: zQuitar; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ed.quitarWidget(capsula.w.id) }
                }
            }
        }

        // ---- Lo que se arrastra, sobre todo ----
        Rectangle {   // un widget del catalogo: su contorno, a escala
            readonly property var med: ed.arrastre && ed.arrastre.grupo === "widget" ? Catalogo.medida(Catalogo.tamanoInicial(ed.arrastre.entrada.tipo)) : null
            visible: !!med
            width: med ? med.ancho * ed.kW * ed.escala : 0; height: med ? med.alto * ed.kW * ed.escala : 0
            x: ed.punto.x - width / 2; y: ed.punto.y - height / 2
            radius: 18; color: Qt.alpha(Estilo.tarjeta, 0.7)
            border.width: 1.5; border.color: Estilo.acento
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
        Behavior on color { ColorAnimation { duration: Estilo.t(140) } }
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
