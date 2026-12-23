import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// Lo que acompana a la vista general de niri (esquina de arriba a la izquierda o Super+O):
// - fondo de pantalla borroso detras de los escritorios (capa en el backdrop, ver layer-rule
//   "menisco-fondo-vista" en config.kdl),
// - minimapa en la esquina: una fila por pagina, una casilla por columna; clic = ir, arrastrar = mover
//   (la app a cualquier casilla; la pagina, por el numero que sale a la izquierda),
// - debajo, las ultimas notificaciones (Avisos.qml); clic = ir a la app, × = quitar.
// La isla, el dock y los botones se van solos con una ola de colores (Gelatina).
Variants {
    id: vg
    property var raiz: null     // shell.qml pasa raizShell (ventanas y escritorios de niri)
    model: Quickshell.screens
    Scope {
        id: v
        required property var modelData
        readonly property bool abierta: Estilo.vistaGeneral

        // ---------- Fondo borroso ----------
        PanelWindow {
            screen: v.modelData
            visible: v.abierta || borroso.opacity > 0.01
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "menisco-fondo-vista"
            mask: Region {}
            Item {
                id: borroso
                anchors.fill: parent
                opacity: v.abierta ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Estilo.t(500); easing.type: Easing.OutCubic } }
                Image {
                    id: foto
                    anchors.fill: parent
                    source: Estilo.fondoPantalla ? "file://" + Estilo.fondoPantalla : ""
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 960          // se desenfoca igual: media resolucion basta
                    asynchronous: true
                    visible: false
                }
                MultiEffect {
                    anchors.fill: parent
                    source: foto
                    blurEnabled: true; blur: 1; blurMax: 64
                    brightness: -0.18
                }
            }
        }

        // ---------- Minimapa ----------
        PanelWindow {
            id: mapa
            screen: v.modelData
            visible: v.abierta || caja.opacity > 0.01
            anchors { top: true; left: true }
            margins { top: 18 + Estilo.grosorMarco; left: 6 + Estilo.grosorMarco }      // 12 de aire para el numero de pagina
            exclusionMode: ExclusionMode.Ignore
            implicitWidth: lienzo.width
            implicitHeight: lienzo.height + 440     // fija: hueco para las tarjetas (la mascara limita el raton)
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "menisco-minimapa"
            mask: Region { item: lienzo; Region { item: avisos } }

            // Vidrio esmerilado: el compositor desenfoca justo debajo de la caja y de cada tarjeta
            // (layer-rule "menisco-minimapa" en config.kdl). Entra con el fundido, no antes.
            readonly property bool vidrio: v.abierta && caja.opacity > 0.6      // al cerrar se quita ya
            property int tarjetas: 0          // cambia al crear o quitar tarjetas
            function tarjeta(i) { tarjetas; return vidrio ? repetidor.itemAt(i) : null; }
            BackgroundEffect.blurRegion: Region {
                item: mapa.vidrio ? caja : null; radius: 20
                Region { item: mapa.tarjeta(0); radius: 16 }
                Region { item: mapa.tarjeta(1); radius: 16 }
                Region { item: mapa.tarjeta(2); radius: 16 }
                Region { item: mapa.tarjeta(3); radius: 16 }
            }

            readonly property var raiz: vg.raiz
            // Escritorios de este monitor, en orden, con sus ventanas agrupadas por columna.
            readonly property var filas: {
                const todas = Object.values(raiz?.ventanas ?? {});
                // Los tres fijos (con nombre en config.kdl) siempre; el vacio extra que niri deja al final, no.
                const ws = (raiz?.escritorios ?? []).filter(e => e.output === v.modelData.name
                    && (e.name || e.is_active || todas.some(w => w.workspace_id === e.id))).sort((a, b) => a.idx - b.idx);
                return ws.map(e => {
                    const suyas = todas.filter(w => w.workspace_id === e.id);
                    const cols = {};
                    for (const w of suyas.filter(w => !w.is_floating && w.layout?.pos_in_scrolling_layout)) {
                        const c = w.layout.pos_in_scrolling_layout[0];
                        (cols[c] = cols[c] || []).push(w);
                    }
                    const columnas = Object.keys(cols).sort((a, b) => a - b).map(c => {
                        const lista = cols[c].sort((a, b) => a.layout.pos_in_scrolling_layout[1] - b.layout.pos_in_scrolling_layout[1]);
                        return { ancho: Math.max(...lista.map(w => w.layout.tile_size[0])), ventanas: lista };
                    });
                    return { id: e.id, idx: e.idx, ref: e.name ? "'" + e.name + "'" : String(e.idx), activo: e.is_active, ventanaActiva: e.active_window_id, columnas: columnas, sueltas: suyas.filter(w => w.is_floating) };
                });
            }
            // Cuadricula: una fila por escritorio y una casilla por columna (minimo 3, y siempre una libre).
            readonly property int nCols: filas.reduce((n, f) => Math.max(n, f.columnas.length + f.sueltas.length + 1), 3)
            readonly property int activa: filas.findIndex(f => f.activo)
            readonly property int alto: 68                                   // alto de una casilla
            readonly property real ancho: Math.min(alto, 408 / nCols)
            readonly property int orilla: 7
            readonly property int lado: Math.min(ancho, alto) - 12          // diametro de los circulos
            // Columna donde esta usted: la de la ventana con el foco (en un escritorio vacio, la primera).
            readonly property int aqui: {
                const f = filas[activa];
                if (!f) return 0;
                const casillas = casillasDe(f);
                let i = casillas.findIndex(l => l.some(w => w.is_focused));
                if (i < 0) i = casillas.findIndex(l => l.some(w => w.id === f.ventanaActiva));
                return Math.max(0, i);
            }

            function casillasDe(f) { return f ? f.columnas.map(c => c.ventanas).concat(f.sueltas.map(w => [w])) : []; }
            function niri(ordenes) { Quickshell.execDetached(["sh", "-c", ordenes.map(o => "niri msg action " + o).join(" && ")]); }
            // Casilla libre: va a ese escritorio y abre el lanzador ahi.
            function abrirEn(f) {
                niri(["focus-monitor '" + v.modelData.name + "'", "focus-workspace " + f.idx, "focus-column-last", "close-overview"]);
                if (raiz) raiz.lanzadorAbierto = true;
            }
            // Soltar una app en la casilla (fila, col): cambia de pagina y/o de columna. La vista sigue
            // en la pagina en la que estaba.
            function moverVentana(w, fila, col) {
                const f = filas[fila], misma = f.id === w.workspace_id, n = f.columnas.length;
                const ordenes = misma ? [] : ["move-window-to-workspace --window-id " + w.id + " --focus false " + f.ref];
                if (!w.is_floating && (misma || n > 0)) {          // pagina vacia: no hay columna que elegir
                    const origen = misma ? f.columnas.findIndex(c => c.ventanas.some(x => x.id === w.id)) : -1;
                    const apilada = origen >= 0 && f.columnas[origen].ventanas.length > 1;
                    const destino = Math.min(col, misma && !apilada ? n - 1 : n) + 1;
                    if (misma && !apilada && destino === origen + 1) return;
                    ordenes.push("focus-window --id " + w.id);
                    if (apilada) ordenes.push("consume-or-expel-window-right --id " + w.id);
                    ordenes.push("move-column-to-index " + destino);
                    if (filas[activa]) ordenes.push("focus-workspace " + filas[activa].ref);
                }
                if (ordenes.length) niri(ordenes);
            }

            // Notificacion: a la ventana de esa app, si tiene una abierta.
            function irA(a) {
                const claves = [a.entrada, a.app].filter(x => x).map(x => x.toLowerCase());
                const w = Object.values(raiz?.ventanas ?? {}).find(w => {
                    const id = (w.app_id ?? "").toLowerCase();
                    return id && claves.some(c => id === c || id.endsWith("." + c) || c.endsWith("." + id));
                });
                if (!w) return;
                Avisos.quitar(a.id);
                niri(["focus-window --id " + w.id, "close-overview"]);
            }

            // ---- Raton: un solo sitio para toda la cuadricula (las fichas se rehacen cuando cambia
            // el titulo de una ventana y un arrastre agarrado a ellas se perderia) ----
            property var arrastre: null         // { tipo: "ventana" | "fila" | "libre", fila, col, ventana, desde }
            property bool movido: false
            property point inicio: Qt.point(0, 0)
            property point mano: Qt.point(0, 0)        // cursor, en coordenadas de la caja
            property int encimaFila: -1
            property int encimaCol: -1
            property int encimaParte: 0                // cual de las apiladas
            function centroX(c) { return orilla + (c + 0.5) * ancho; }
            function centroY(i) { return orilla + (i + 0.5) * alto; }
            function senalar(p) {
                const i = Math.floor((p.y - orilla) / alto);
                encimaFila = p.x >= -12 && p.x <= caja.width && i >= 0 && i < filas.length ? i : -1;
                encimaCol = encimaFila < 0 || p.x <= 11 ? -1 : Math.min(nCols - 1, Math.floor((p.x - orilla) / ancho));
                const n = casillasDe(filas[encimaFila])[encimaCol]?.length ?? 1;
                encimaParte = Math.max(0, Math.min(n - 1, Math.floor((p.y - centroY(i) + (lado - 8) / 2) / ((lado - 8) / n))));
            }
            function pulsar(p) {
                senalar(p); inicio = p; mano = p; movido = false;
                const i = encimaFila, c = encimaCol;
                if (i < 0) { arrastre = null; return; }
                if (c < 0) { arrastre = { tipo: "fila", fila: i, desde: Qt.point(0, centroY(i)) }; return; }
                const hay = casillasDe(filas[i])[c];
                arrastre = hay ? { tipo: "ventana", fila: i, col: c, ventana: hay[encimaParte], desde: Qt.point(centroX(c), centroY(i)) }
                               : { tipo: "libre", fila: i, col: c };
            }
            function seguir(p, pulsado) {
                senalar(p);
                if (!pulsado || !arrastre || arrastre.tipo === "libre") return;
                mano = Qt.point(Math.max(0, Math.min(caja.width, p.x)), Math.max(0, Math.min(caja.height, p.y)));
                if (!movido && Math.hypot(p.x - inicio.x, p.y - inicio.y) > 8) movido = true;
            }
            function soltar(p) {
                const a = arrastre, fueArrastre = movido;
                arrastre = null; movido = false;
                senalar(p);
                if (!a || encimaFila < 0) return;
                if (!fueArrastre) {
                    if (encimaFila !== a.fila) return;
                    if (a.tipo === "fila") niri(["focus-workspace " + filas[a.fila].ref]);
                    else if (encimaCol !== a.col) return;
                    else if (a.tipo === "libre") abrirEn(filas[a.fila]);
                    else niri(["focus-window --id " + a.ventana.id, "close-overview"]);
                } else if (a.tipo === "fila") {
                    if (encimaFila !== a.fila) niri(["move-workspace-to-index --reference " + filas[a.fila].ref + " " + filas[encimaFila].idx]);
                } else if (encimaCol >= 0) moverVentana(a.ventana, encimaFila, encimaCol);
            }
            Connections { target: v; function onAbiertaChanged() { mapa.arrastre = null; mapa.movido = false; mapa.encimaFila = -1; } }

            Item {
                id: todo
                width: lienzo.width; height: lienzo.height + 8 + avisos.height
                Item {
                    id: lienzo
                    width: caja.width + 12; height: caja.height
                    Rectangle {
                        id: caja
                        x: 12
                        width: rejilla.width + mapa.orilla * 2
                        height: rejilla.height + mapa.orilla * 2
                        radius: 20
                        color: Qt.alpha(Estilo.fondo, 0.6)
                        border.width: 1; border.color: Estilo.borde
                        opacity: 0
                        scale: 0.92
                        transformOrigin: Item.TopLeft
                        // Entra con pausa, se va al instante: con un Behavior de duracion condicional la
                        // pausa de entrada se colaba tambien al cerrar.
                        states: State { name: "abierta"; when: v.abierta; PropertyChanges { caja.opacity: 1; caja.scale: 1 } }
                        transitions: [
                            Transition { to: "abierta"; SequentialAnimation {
                                PauseAnimation { duration: Estilo.t(250) }
                                ParallelAnimation {
                                    NumberAnimation { property: "opacity"; duration: Estilo.t(380); easing.type: Easing.OutCubic }
                                    NumberAnimation { property: "scale"; duration: Estilo.t(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos }
                                }
                            } },
                            Transition { from: "abierta"; NumberAnimation { properties: "opacity,scale"; duration: Estilo.t(120); easing.type: Easing.OutCubic } }
                        ]

                        // Banda del escritorio en el que esta: se desliza al cambiar.
                        Rectangle {
                            visible: mapa.activa >= 0
                            x: mapa.orilla - 3; y: mapa.orilla - 3 + Math.max(0, mapa.activa) * mapa.alto + 1
                            width: rejilla.width + 6; height: mapa.alto + 4
                            radius: 15
                            color: Qt.alpha(Estilo.texto, 0.07)
                            Behavior on y { NumberAnimation { duration: Estilo.t(360); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                        }

                        // Circulo relleno: donde esta usted. Se desliza de casilla en casilla.
                        Rectangle {
                            visible: mapa.activa >= 0
                            width: mapa.lado; height: width; radius: width / 2
                            x: mapa.orilla + mapa.aqui * mapa.ancho + (mapa.ancho - width) / 2
                            y: mapa.orilla + Math.max(0, mapa.activa) * mapa.alto + (mapa.alto - height) / 2
                            color: Qt.alpha(Estilo.texto, 0.1)
                            Behavior on x { NumberAnimation { duration: Estilo.t(360); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                            Behavior on y { NumberAnimation { duration: Estilo.t(360); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                        }

                        Grid {
                            id: rejilla
                            x: mapa.orilla; y: mapa.orilla
                            columns: mapa.nCols
                            Repeater {
                                model: mapa.filas.length * mapa.nCols      // indice fijo: las casillas no se recrean al moverse
                                delegate: Item {
                                    id: casilla
                                    required property int index
                                    readonly property var f: mapa.filas[Math.floor(index / mapa.nCols)]
                                    readonly property int c: index % mapa.nCols
                                    readonly property var ventanas: !f ? [] : c < f.columnas.length ? f.columnas[c].ventanas
                                        : f.sueltas[c - f.columnas.length] ? [f.sueltas[c - f.columnas.length]] : []
                                    readonly property bool libre: ventanas.length === 0
                                    readonly property int fila: Math.floor(index / mapa.nCols)
                                    readonly property bool senalada: mapa.encimaFila === fila && mapa.encimaCol === c && !mapa.movido
                                    readonly property bool encima: libre && senalada
                                    width: mapa.ancho; height: mapa.alto

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 5; height: 5; radius: 2.5
                                        color: Estilo.texto
                                        opacity: casilla.libre && !casilla.encima && !(Math.floor(casilla.index / mapa.nCols) === mapa.activa && casilla.c === mapa.aqui) ? 0.28 : 0
                                        Behavior on opacity { NumberAnimation { duration: Estilo.t(160) } }
                                    }
                                    // Al pasar el cursor por una casilla libre, el punto se abre en un "+".
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: mapa.lado; height: width; radius: width / 2
                                        color: Qt.alpha(Estilo.texto, mapa.arrastre && casilla.encima ? 0.16 : 0.08)
                                        border.width: 1; border.color: Qt.alpha(Estilo.texto, 0.18)
                                        opacity: casilla.encima ? 1 : 0
                                        visible: opacity > 0.01
                                        scale: casilla.encima ? (mapa.arrastre ? 0.92 : 1) : 0.4
                                        Behavior on opacity { NumberAnimation { duration: Estilo.t(160) } }
                                        Behavior on scale { NumberAnimation { duration: Estilo.t(260); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(1.8) } }
                                        Rectangle { anchors.centerIn: parent; width: 16; height: 2; radius: 1; color: Estilo.texto; opacity: 0.75 }
                                        Rectangle { anchors.centerIn: parent; width: 2; height: 16; radius: 1; color: Estilo.texto; opacity: 0.75 }
                                    }
                                    // Casilla ocupada: un aro fino con el icono dentro (las apiladas, una sobre otra).
                                    Rectangle {
                                        anchors.centerIn: parent
                                        visible: !casilla.libre
                                        width: mapa.lado; height: width; radius: width / 2
                                        color: "transparent"
                                        border.width: 1; border.color: Qt.alpha(Estilo.texto, 0.13)
                                    }
                                    Column {
                                        anchors.centerIn: parent
                                        Repeater {
                                            model: casilla.ventanas
                                            delegate: Ficha {
                                                required property var modelData
                                                required property int index
                                                ventana: modelData
                                                encima: casilla.senalada && (casilla.ventanas.length === 1 || mapa.encimaParte === index)
                                                llevada: mapa.movido && mapa.arrastre?.ventana?.id === modelData.id
                                                width: casilla.width
                                                height: (casilla.ventanas.length > 1 ? mapa.lado - 8 : casilla.height) / casilla.ventanas.length
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Donde va a caer lo que se arrastra.
                        Rectangle {
                            readonly property bool pagina: mapa.arrastre?.tipo === "fila"
                            visible: mapa.movido && mapa.encimaFila >= 0 && (pagina || mapa.encimaCol >= 0)
                            width: pagina ? rejilla.width + 6 : mapa.lado; height: pagina ? mapa.alto + 4 : mapa.lado
                            radius: pagina ? 15 : width / 2
                            x: pagina ? mapa.orilla - 3 : mapa.centroX(Math.max(0, mapa.encimaCol)) - width / 2
                            y: mapa.centroY(Math.max(0, mapa.encimaFila)) - height / 2
                            color: "transparent"; border.width: 1.5; border.color: Qt.alpha(Estilo.texto, 0.55)
                        }
                        // Flecha larga desde donde salio hasta lo que lleva en la mano.
                        Shape {
                            id: flecha
                            readonly property point de: mapa.arrastre?.desde ?? Qt.point(0, 0)
                            readonly property real largo: Math.hypot(mapa.mano.x - de.x, mapa.mano.y - de.y)
                            visible: mapa.movido && largo > 34
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeColor: Qt.alpha(Estilo.texto, 0.55); strokeWidth: 2.5; fillColor: "transparent"
                                capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                                PathSvg {
                                    path: {
                                        const a = flecha.de, b = mapa.mano, l = Math.max(1, flecha.largo);
                                        const ux = (b.x - a.x) / l, uy = (b.y - a.y) / l;
                                        const px = b.x - ux * 20, py = b.y - uy * 20;          // la punta, antes del icono
                                        const ala = s => `${px - ux * 8 - s * uy * 6} ${py - uy * 8 + s * ux * 6}`;
                                        return `M${a.x} ${a.y}L${px} ${py}M${ala(1)}L${px} ${py}L${ala(-1)}M${a.x - 2} ${a.y}a2 2 0 1 0 4 0a2 2 0 1 0 -4 0`;
                                    }
                                }
                            }
                        }
                        // Numero de cada pagina: sale al pasar por su fila; arrastrandolo se reordenan.
                        Repeater {
                            model: mapa.filas.length
                            delegate: Rectangle {
                                id: numero
                                required property int index
                                readonly property bool agarrado: mapa.arrastre?.tipo === "fila" && mapa.arrastre.fila === index
                                readonly property bool ver: agarrado || (mapa.encimaFila === index && !mapa.movido)
                                x: -11
                                y: (agarrado && mapa.movido ? mapa.mano.y : mapa.centroY(index)) - 11
                                width: 22; height: 22; radius: 11
                                color: agarrado ? Estilo.texto : Estilo.tarjeta
                                border.width: 1; border.color: Qt.alpha(Estilo.texto, 0.25)
                                opacity: ver ? 1 : 0
                                visible: opacity > 0.01
                                scale: ver ? 1 : 0.5
                                Behavior on opacity { NumberAnimation { duration: Estilo.t(150) } }
                                Behavior on scale { NumberAnimation { duration: Estilo.t(240); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(1.8) } }
                                Text {
                                    anchors.centerIn: parent
                                    text: mapa.filas[numero.index]?.idx ?? ""
                                    color: numero.agarrado ? Estilo.fondo : Estilo.texto
                                    font { family: Estilo.fuenteMono; pixelSize: 11; weight: Font.DemiBold }
                                }
                            }
                        }
                        // El icono que va en la mano.
                        Rectangle {
                            visible: mapa.movido && mapa.arrastre?.tipo === "ventana"
                            width: 40; height: 40; radius: 20
                            x: mapa.mano.x - 20; y: mapa.mano.y - 20
                            color: Estilo.tarjeta; border.width: 1; border.color: Qt.alpha(Estilo.texto, 0.3)
                            Ficha { anchors.fill: parent; ventana: mapa.arrastre?.ventana ?? null }
                        }
                        MouseArea {
                            id: zona
                            x: -12; width: caja.width + 12; height: caja.height
                            hoverEnabled: true
                            cursorShape: mapa.movido ? Qt.ClosedHandCursor : mapa.encimaFila >= 0 && mapa.encimaCol < 0 ? Qt.OpenHandCursor
                                : mapa.encimaFila >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                            function punto(m) { return Qt.point(m.x - 12, m.y); }
                            onPressed: m => mapa.pulsar(punto(m))
                            onPositionChanged: m => mapa.seguir(punto(m), pressed)
                            onReleased: m => mapa.soltar(punto(m))
                            onCanceled: { mapa.arrastre = null; mapa.movido = false; }
                            onExited: if (!pressed) mapa.encimaFila = -1
                        }
                    }
                }

                Column {
                    id: avisos
                    x: 12; y: lienzo.height + 8
                    width: caja.width
                    spacing: 8
                    opacity: caja.opacity
                    Repeater {
                        model: Avisos.lista.slice(0, 4)
                            id: repetidor
                            onItemAdded: mapa.tarjetas++
                            onItemRemoved: mapa.tarjetas++
                        delegate: Rectangle {
                            id: t
                            required property var modelData
                            readonly property var entrada: { DesktopEntries.applications.values.length; return DesktopEntries.heuristicLookup(modelData.entrada || modelData.app) }
                            readonly property bool encima: raton.containsMouse || equis.containsMouse
                            width: avisos.width; height: textos.implicitHeight + 22
                            radius: 16
                            color: Qt.alpha(Estilo.fondo, 0.6)
                            border.width: 1; border.color: Estilo.borde
                            MouseArea {
                                id: raton
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mapa.irA(t.modelData)
                            }
                            Image {
                                x: 12; y: 12; width: 22; height: 22
                                sourceSize.width: 64; sourceSize.height: 64
                                source: {
                                    const i = t.modelData.icono;
                                    if (i.startsWith("file:")) return i;
                                    if (i.startsWith("/")) return "file://" + i;
                                    return Quickshell.iconPath(t.entrada?.icon ?? i, "application-x-executable");
                                }
                            }
                            Column {
                                id: textos
                                x: 44; y: 11
                                width: t.width - 56
                                spacing: 2
                                Item {
                                    width: parent.width; height: 13
                                    Text {
                                        width: parent.width - 38
                                        text: t.entrada?.name ?? t.modelData.app
                                        color: Estilo.texto2; elide: Text.ElideRight; textFormat: Text.PlainText
                                        font { family: Estilo.fuenteSans; pixelSize: 10 }
                                    }
                                    Text {
                                        anchors.right: parent.right
                                        visible: !t.encima
                                        text: t.modelData.hora
                                        color: Estilo.texto2
                                        font { family: Estilo.fuenteMono; pixelSize: 10 }
                                    }
                                }
                                Text {
                                    width: parent.width
                                    text: t.modelData.titulo
                                    color: Estilo.texto; elide: Text.ElideRight; textFormat: Text.PlainText
                                    font { family: Estilo.fuenteSans; pixelSize: 12; weight: Font.DemiBold }
                                }
                                Text {
                                    width: parent.width
                                    visible: text !== ""
                                    text: t.modelData.cuerpo
                                    color: Estilo.texto2; textFormat: Text.PlainText
                                    wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                                    font { family: Estilo.fuenteSans; pixelSize: 11 }
                                }
                            }
                            Rectangle {
                                anchors { top: parent.top; right: parent.right; margins: 7 }
                                width: 18; height: 18; radius: 9
                                visible: t.encima
                                color: Qt.alpha(Estilo.texto, equis.containsMouse ? 0.2 : 0.1)
                                Text { anchors.centerIn: parent; text: "×"; color: Estilo.texto; font { family: Estilo.fuenteSans; pixelSize: 13 } }
                                MouseArea {
                                    id: equis
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Avisos.quitar(t.modelData.id)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    component Ficha: Item {
        id: b
        property var ventana: null
        property bool encima: false
        property bool llevada: false      // esta en la mano: aqui queda apagada
        readonly property var entrada: { DesktopEntries.applications.values.length; return ventana ? DesktopEntries.heuristicLookup(ventana.app_id ?? "") : null }
        Image {
            anchors.centerIn: parent
            width: Math.min(24, parent.height - 3); height: width
            sourceSize.width: 64; sourceSize.height: 64       // nitido al tamano de la ficha
            source: Quickshell.iconPath(b.entrada ? b.entrada.icon : (b.ventana?.app_id ?? ""), "application-x-executable")
            opacity: b.llevada ? 0.25 : 1
            scale: b.encima ? 1.18 : 1
            Behavior on scale { NumberAnimation { duration: Estilo.t(220); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(1.8) } }
        }
    }
}
