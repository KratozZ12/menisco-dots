import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire

// Botones de arriba, a la altura de la isla (Ajustes > Botones de arriba). Cuatro sitios:
// las dos esquinas y los dos lados de la isla (lado "izquierdaIsla" / "derechaIsla").
// La lista va de izquierda a derecha tal como se ve; "bandeja" deja el hueco donde se
// pone la ventana de Bandeja.qml. En las esquinas, con marco, dibuja la oreja que los guarda;
// junto a la isla, una pildora del color de la isla que se aparta cuando la isla crece.
PanelWindow {
    id: esq

    required property var raiz
    required property var ajustes
    required property string lado                       // izquierda | izquierdaIsla | derechaIsla | derecha
    readonly property bool junto: lado.endsWith("Isla")
    // "derecha": la fila crece hacia la izquierda (pegada a su borde derecho): la esquina derecha
    // y el lado izquierdo de la isla.
    readonly property bool derecha: lado === "derecha" || lado === "izquierdaIsla"
    readonly property var lista: Estilo.botones[lado] || []

    visible: mostrada.some(b => b !== "bandeja" || Estilo.anchoBandeja > 0)
    // Junto a la isla la ventana ocupa todo el ancho: la pildora se mueve por dentro siguiendo a la
    // isla, sin cambiar el tamaño de la ventana en cada cuadro.
    anchors { top: true; left: junto || !derecha; right: junto || derecha }
    readonly property var isla: junto ? raiz.islaEn(esq.screen) : null
    readonly property real mitadIsla: isla ? isla.mitadVisible : 0
    // La ventana empieza en la esquina de la pantalla (sin margenes: niri no aplica un margen
    // que cambia antes de mostrarse) y los botones van dentro, a 10 px del borde.
    readonly property bool conMarco: Estilo.grosorMarco > 0 && !raiz.modoJuego && !junto
    readonly property real anchoFila: anchoVisible + faltaGota
    implicitWidth: conMarco ? anchoFila + 20 + oreja.s : anchoFila + 10
    implicitHeight: conMarco ? oreja.height : junto ? 42 + Estilo.grosorMarco : 38
    mask: Region { item: fila }
    exclusionMode: ExclusionMode.Ignore                 // la isla ya reserva esta franja
    color: "transparent"
    WlrLayershell.namespace: "esquina"
    Gelatina { objetivo: esq.contentItem; origenY: 0; ventana: esq }  // se va con la vista general

    Oreja {
        id: oreja
        visible: esq.conMarco
        espejo: esq.derecha
        x: esq.derecha ? esq.width - width : 0      // pegada a su borde aunque la ventana mida mas
        ancho: esq.anchoVisible + 20
    }

    // Lo que se dibuja: la lista elegida mas los botones que se estan yendo (en su sitio viejo hasta
    // que terminan de subir). ScriptModel compara por contenido: solo el boton nuevo o el quitado
    // se crea o se destruye, no la fila entera cada vez que cambia cualquier ajuste.
    property var mostrada: []
    Component.onCompleted: mostrada = lista.slice()
    property var saliendo: []
    onListaChanged: {
        const fuera = mostrada.filter(k => !lista.includes(k));
        if (!fuera.length && mostrada.length === lista.length && mostrada.every((k, i) => k === lista[i])) return;
        const r = lista.slice();
        mostrada.forEach((k, i) => { if (fuera.includes(k)) r.splice(Math.min(i, r.length), 0, k); });
        saliendo = fuera;
        mostrada = r;
        if (fuera.length) limpiar.restart();
    }
    Timer { id: limpiar; interval: Estilo.t(560) + 20; onTriggered: { esq.saliendo = []; esq.mostrada = esq.lista.slice(); } }
    // Al arrancar los botones ya estan; solo cae lo que se añade despues.
    property bool listo: false
    Timer { running: true; interval: 800; onTriggered: esq.listo = true }

    // El espacio entre botones va dentro de cada uno (a la derecha en la esquina izquierda, a la
    // izquierda en la derecha), asi crece y se encoge con el boton. La fila mide 8 de mas.
    readonly property real anchoVisible: Math.max(0, fila.width - 8)
    // Lo que les falta a los botones que entran o salen: la ventana mide ya lo de abierto y cambia
    // de tamaño una vez, no en cada cuadro (como el mini reproductor).
    readonly property real faltaGota: {
        let f = 0;
        for (let i = 0; i < repBotones.count; i++) { const d = repBotones.itemAt(i); if (d && d.visible) f += d.falta; }
        return f;
    }
    // Pildora de fondo junto a la isla. En la fila cada boton lleva 8 px de aire de su lado de afuera.
    Rectangle {
        visible: esq.junto && esq.anchoVisible > 0
        x: esq.derecha ? fila.x + 4 : fila.x - 4
        y: fila.y - 2
        width: esq.anchoVisible + 8; height: 38; radius: 19
        color: Estilo.fondo
    }
    Row {
        id: fila
        // Junto a la isla: 8 px entre la pildora y los hombros de la isla.
        x: !esq.junto ? (esq.derecha ? esq.width - 10 - width : 10)
            : esq.derecha ? esq.width / 2 - esq.mitadIsla - 8 - 4 - width
            : esq.width / 2 + esq.mitadIsla + 8 + 4
        y: 4 + Estilo.grosorMarco
        Repeater {
            id: repBotones
            model: ScriptModel { values: esq.mostrada }
            delegate: Item {
                id: gota
                required property string modelData
                readonly property alias item: carga.item
                readonly property bool fuera: esq.saliendo.includes(modelData)
                readonly property real lleno: (item ? item.implicitWidth : 0) + 8
                // 0 = sin sitio y arriba, fuera de la pantalla; 1 = en su sitio. La bandeja es otra
                // ventana que se pone encima del hueco: no cae.
                property real abre: 1          // sin enlace: se fija una vez al crearse
                property real cae: 1
                readonly property real falta: fuera ? 0 : lleno * (1 - abre)
                width: lleno * abre; height: 34
                visible: !item || item.mostrar === undefined || item.mostrar
                Component.onCompleted: if (esq.listo && modelData !== "bandeja") { abre = 0; cae = 0; entra.start(); }
                onFueraChanged: if (fuera) { entra.stop(); sale.start(); }
                // Entra: se abre el hueco y el boton cae desde arriba con rebote, un poco estirado.
                ParallelAnimation {
                    id: entra
                    NumberAnimation { target: gota; property: "abre"; to: 1; duration: Estilo.t(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos }
                    NumberAnimation { target: gota; property: "cae"; to: 1; duration: Estilo.t(520); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(1.7) }
                }
                // Sale: sube y se va por arriba; despues se cierra el hueco.
                SequentialAnimation {
                    id: sale
                    NumberAnimation { target: gota; property: "cae"; to: 0; duration: Estilo.t(260); easing.type: Easing.InBack; easing.overshoot: Estilo.o(1.4) }
                    NumberAnimation { target: gota; property: "abre"; to: 0; duration: Estilo.t(280); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos }
                }
                Loader {
                    id: carga
                    sourceComponent: gota.modelData === "bandeja" ? hueco : gota.modelData === "reproductor" ? reproductor : gota.modelData === "minidock" ? miniDock : boton
                    property string clave: gota.modelData
                    // Medida del Loader = la implicita de lo cargado. Sin esto el Loader crecia con el mini
                    // reproductor pero no se encogia al cerrarse (y empujaba lo de al lado).
                    width: item ? item.implicitWidth : 0; height: 34
                    x: (esq.derecha ? 8 : 0) + (gota.width - gota.lleno) / 2   // centrado en el hueco que se abre
                    y: -(38 + Estilo.grosorMarco) * (1 - gota.cae)
                    transform: Scale { origin.x: carga.width / 2; origin.y: 34; yScale: 1 + 0.25 * (1 - gota.cae); xScale: 1 - 0.12 * (1 - gota.cae) }
                    // no item.visible: hereda el del Loader y, una vez apagado, no vuelve a encenderse
                }
            }
        }
    }

    // Hueco de la bandeja: la pildora es otra ventana, encima.
    Component {
        id: hueco
        Item {
            id: h
            readonly property bool mostrar: width > 0
            implicitWidth: Estilo.anchoBandeja; width: implicitWidth; height: 34; visible: mostrar
            // La bandeja se pone sola encima: le dice cuanto hay entre el borde y este hueco.
            // Se cuenta con los anchos, no con posiciones (la Row las acomoda tarde y la bandeja quedaba
            // donde no era).
            Binding {
                when: !esq.junto
                target: Estilo; property: "sepBandeja"
                value: {
                    const idx = esq.mostrada.indexOf("bandeja");
                    let x = 10;
                    for (let i = 0; i < esq.mostrada.length; i++) {
                        if (esq.derecha ? i <= idx : i >= idx) continue;
                        const l = repBotones.count > i ? repBotones.itemAt(i) : null;
                        if (!l || !l.visible || !l.item) continue;
                        x += l.item.implicitWidth + 8;
                    }
                    return x;
                }
            }
            // Junto a la isla: x del hueco desde el borde izquierdo de la pantalla (sigue a la isla).
            Binding {
                when: esq.junto
                target: Estilo; property: "xBandeja"
                value: {
                    let x = fila.x;
                    for (let i = 0; i < esq.mostrada.length; i++) {
                        const l = repBotones.count > i ? repBotones.itemAt(i) : null;
                        if (esq.mostrada[i] === "bandeja") return x + (esq.derecha ? 8 : 0);
                        if (l && l.visible) x += l.width;
                    }
                    return x;
                }
            }
            Component.onDestruction: Estilo.sepBandeja = -1   // la bandeja se quito o cambio de esquina
        }
    }

    // ---- Audio: microfono y volumen ----
    PwObjectTracker { objects: [Pipewire.defaultAudioSource, Pipewire.defaultAudioSink] }
    readonly property bool micMudo: !!Pipewire.defaultAudioSource?.audio?.muted
    readonly property bool volMudo: !!Pipewire.defaultAudioSink?.audio?.muted

    // ---- Mini reproductor: caratula y pausa; con el cursor encima baja una tarjeta con la cancion ----
    readonly property var musica: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property bool pildora: Estilo.valor("reproductorForma") === "pildora"
    readonly property string modoTinte: Estilo.valor("reproductorTinte")
    // Color de la caratula (mismo calculo que la isla). ColorQuantizer solo lee archivos locales.
    readonly property string arte: musica && modoTinte !== "nada" ? musica.trackArtUrl || "" : ""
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
    // Si la cancion cambio mientras bajaba, se baja la nueva (si no, quedaba la vieja o ninguna).
    Process {
        id: bajarArte; property string destino
        onExited: code => {
            const quiere = esq.arte && !esq.arte.startsWith("file://") ? Estilo.tmp + "/menisco-arte-" + Qt.md5(esq.arte) : "";
            if (quiere && quiere !== destino) { esq.arteChanged(); return; }
            if (code === 0 && quiere) esq.arteLocal = "file://" + destino;
        }
    }
    ColorQuantizer { id: cuantizador; source: esq.arteLocal; depth: 3; rescaleSize: 64 }
    property color tinte: Estilo.fondo
    readonly property color tinteNuevo: {
        let mejor = null, puntos = -1;
        for (const c of cuantizador.colors) {
            const p = c.hsvSaturation * Math.min(1, c.hsvValue * 2);
            if (p > puntos) { puntos = p; mejor = c; }
        }
        if (!mejor || mejor.hsvSaturation < 0.08) return mejor ? Qt.hsva(0, 0, 0.3, 1) : Estilo.fondo;
        return Qt.hsva(mejor.hsvHue, Math.min(mejor.hsvSaturation, 0.7), 0.45, 1);
    }
    onTinteNuevoChanged: tinte = tinteNuevo
    Behavior on tinte { ColorAnimation { duration: Estilo.t(600) } }

    Component {
        id: reproductor
        Item {
            id: rp
            readonly property bool mostrar: !!esq.musica
            visible: mostrar
            // Siempre mide lo mismo: caratula y pausa. Lo demas (cancion, avance, controles) va en la
            // tarjeta que baja con el cursor encima. Asi la pausa nunca se mueve bajo el cursor.
            implicitWidth: 64; width: implicitWidth; height: 34
            // Junto a la isla la fila lleva detras una pildora negra 2 px mas alta y 4 px mas ancha por
            // lado: el fondo del reproductor la cubre entera (si no, su tinte quedaba con un aro negro).
            readonly property real extX: esq.junto ? 4 : 0
            readonly property real extY: esq.junto ? 2 : 0
            Rectangle {
                id: fondoRp
                x: -rp.extX; y: -rp.extY
                width: rp.width + 2 * rp.extX; height: rp.height + 2 * rp.extY
                radius: (esq.pildora ? 17 : 12) + rp.extY
                color: Estilo.fondo
                // Tinte de la caratula: desde ella hacia el centro, o subiendo desde abajo.
                Rectangle {
                    id: tinteRp
                    anchors.fill: parent; radius: parent.radius
                    visible: esq.modoTinte !== "nada"
                    readonly property bool abajo: esq.modoTinte === "abajo"
                    gradient: Gradient {
                        orientation: tinteRp.abajo ? Gradient.Vertical : Gradient.Horizontal
                        GradientStop { position: 0; color: tinteRp.abajo ? Qt.alpha(esq.tinte, 0) : esq.tinte }
                        GradientStop { position: tinteRp.abajo ? 0.3 : 0.45; color: Qt.alpha(esq.tinte, tinteRp.abajo ? 0 : 0.35) }
                        GradientStop { position: 1; color: tinteRp.abajo ? esq.tinte : Qt.alpha(esq.tinte, 0) }
                    }
                }
            }
            HoverHandler { id: hoverRp }
            ClippingRectangle {
                x: 5; anchors.verticalCenter: parent.verticalCenter
                width: 24; height: 24; radius: esq.pildora ? 12 : 7; color: Estilo.hover
                Text { anchors.centerIn: parent; text: "music_note"; font { family: "Material Symbols Rounded"; pixelSize: 15 } renderType: Text.NativeRendering; color: Estilo.texto2; visible: !arteRp.source.toString() }
                Image { id: arteRp; anchors.fill: parent; source: esq.musica ? esq.musica.trackArtUrl || "" : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(64, 64) }
            }
            BotonMini { x: rp.width - 30; icono: esq.musica && esq.musica.isPlaying ? "pause" : "play_arrow"; tam: 20; onPulsado: if (esq.musica) esq.musica.togglePlaying() }

            // ---- Tarjeta: baja con el cursor encima de la pildora y sigue mientras este en ella ----
            // Un retraso corto para abrir (pasar de largo hacia la isla no la saca) y otro para cerrar
            // (el cursor cruza los 8 px que hay entre la pildora y la tarjeta).
            readonly property bool quiere: hoverRp.hovered || hoverTarjeta.hovered
            onQuiereChanged: if (quiere) { cierra.stop(); abre.restart(); } else { abre.stop(); cierra.restart(); }
            Timer { id: abre; interval: 140; onTriggered: tarjeta.abierta = true }
            Timer { id: cierra; interval: 260; onTriggered: tarjeta.abierta = false }
            onMostrarChanged: if (!mostrar) tarjeta.abierta = false
            PopupWindow {
                id: tarjeta
                property bool abierta: false
                // 0 = arriba y transparente; 1 = en su sitio. Al cerrarse sigue visible hasta irse.
                property real t: abierta ? 1 : 0
                Behavior on t { NumberAnimation { duration: Estilo.t(tarjeta.abierta ? 260 : 150); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                visible: abierta || t > 0.01
                anchor.item: rp
                // Pegada al lado fijo de la fila (el de la isla, o el borde de la pantalla) y 8 px por
                // debajo de la pildora; la ventana mide 6 px mas porque la tarjeta baja esos 6 al entrar.
                anchor.rect: Qt.rect(-rp.extX, rp.height + rp.extY + 2, rp.width + 2 * rp.extX, 0)
                anchor.edges: Edges.Top | (esq.derecha ? Edges.Right : Edges.Left)
                anchor.gravity: Edges.Bottom | (esq.derecha ? Edges.Left : Edges.Right)
                implicitWidth: 250; implicitHeight: 96 + 6
                color: "transparent"
                // Avance: Mpris no lo actualiza solo.
                Timer { interval: 1000; repeat: true; running: tarjeta.visible; triggeredOnStart: true; onTriggered: esq.musica?.positionChanged() }
                Rectangle {
                    id: caja
                    y: 6 * tarjeta.t
                    width: 250; height: 96; radius: 18
                    color: Estilo.fondo
                    border.width: 1; border.color: Estilo.borde
                    opacity: tarjeta.t
                    scale: 0.96 + 0.04 * tarjeta.t
                    transformOrigin: esq.derecha ? Item.TopRight : Item.TopLeft
                    HoverHandler { id: hoverTarjeta }
                    ClippingRectangle {
                        id: portada
                        x: 12; y: 12; width: 40; height: 40; radius: 10; color: Estilo.hover
                        Text { anchors.centerIn: parent; text: "music_note"; font { family: "Material Symbols Rounded"; pixelSize: 20 } renderType: Text.NativeRendering; color: Estilo.texto2; visible: !arteGrande.source.toString() }
                        Image { id: arteGrande; anchors.fill: parent; source: arteRp.source; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(96, 96) }
                    }
                    Column {
                        anchors { left: portada.right; leftMargin: 10; right: parent.right; rightMargin: 12; verticalCenter: portada.verticalCenter }
                        Text { width: parent.width; elide: Text.ElideRight; text: esq.musica ? esq.musica.trackTitle : ""; color: Estilo.texto; font { family: Estilo.letra; pixelSize: 13; weight: Font.DemiBold } }
                        Text { width: parent.width; elide: Text.ElideRight; text: esq.musica ? esq.musica.trackArtist : ""; color: Qt.alpha(Estilo.texto, 0.65); font { family: Estilo.letra; pixelSize: 12 } }
                    }
                    Row {
                        id: controles
                        anchors { right: parent.right; rightMargin: 12; bottom: parent.bottom; bottomMargin: 8 }
                        BotonTarjeta { icono: "skip_previous"; onPulsado: if (esq.musica) esq.musica.previous() }
                        BotonTarjeta { icono: esq.musica && esq.musica.isPlaying ? "pause" : "play_arrow"; onPulsado: if (esq.musica) esq.musica.togglePlaying() }
                        BotonTarjeta { icono: "skip_next"; onPulsado: if (esq.musica) esq.musica.next() }
                    }
                    // Barra de avance, a la izquierda de los controles
                    Rectangle {
                        readonly property real largo: esq.musica && esq.musica.lengthSupported ? esq.musica.length : 0
                        anchors { left: parent.left; leftMargin: 12; right: controles.left; rightMargin: 8; verticalCenter: controles.verticalCenter }
                        height: 3; radius: 1.5
                        color: Qt.alpha(Estilo.texto, 0.18)
                        Rectangle {
                            width: parent.largo > 0 ? parent.width * Math.max(0, Math.min(1, esq.musica.position / parent.largo)) : 0
                            height: parent.height; radius: parent.radius
                            color: Estilo.texto
                        }
                    }
                }
            }
        }
    }
    // Boton redondo de la tarjeta: al pasar el cursor solo se aclara el fondo (no crece, no se mueve).
    component BotonTarjeta: Rectangle {
        id: bt
        property string icono
        signal pulsado()
        width: 26; height: 26; radius: 13
        color: zonaBt.containsMouse ? Estilo.realce : "transparent"
        Behavior on color { ColorAnimation { duration: Estilo.t(120) } }
        Text {
            anchors.centerIn: parent
            text: bt.icono
            font { family: "Material Symbols Rounded"; pixelSize: 18 }
            font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 24 }
            renderType: Text.NativeRendering   // sin esto el relleno no se aplica y salen huecos
            color: Estilo.texto
        }
        MouseArea { id: zonaBt; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bt.pulsado() }
    }
    component BotonMini: Text {
        id: bm
        property string icono
        property int tam: 18
        signal pulsado()
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        width: 20
        horizontalAlignment: Text.AlignHCenter
        text: icono
        font { family: "Material Symbols Rounded"; pixelSize: tam }
        font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 24 }
        renderType: Text.NativeRendering   // sin esto el relleno no se aplica y salen huecos
        color: zonaBm.containsMouse ? Estilo.texto : Qt.alpha(Estilo.texto, 0.85)
        MouseArea { id: zonaBm; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bm.pulsado() }
    }

    // ---- Mini dock: lanzadores de las apps que se eligen en Ajustes > Botones (ids de .desktop) ----
    readonly property var appsDock: Estilo.valor("miniDockApps") || []
    Component {
        id: miniDock
        Rectangle {
            readonly property bool mostrar: esq.appsDock.length > 0
            visible: mostrar
            implicitWidth: filaDock.width + 10; width: implicitWidth; height: 34; radius: esq.pildora ? 17 : 12
            color: Estilo.fondo
            Row {
                id: filaDock
                x: 5; anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                Repeater {
                    model: esq.appsDock
                    delegate: Item {
                        id: app
                        required property string modelData
                        readonly property var entrada: DesktopEntries.applications.values.find(e => e.id === modelData) ?? null
                        width: 26; height: 26
                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 22
                            source: Quickshell.iconPath(app.entrada ? app.entrada.icon : app.modelData, "application-x-executable")
                            scale: zonaApp.pressed ? 0.85 : zonaApp.containsMouse ? 1.12 : 1
                            Behavior on scale { NumberAnimation { duration: Estilo.t(260); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2) } }
                        }
                        MouseArea {
                            id: zonaApp
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: if (app.entrada) app.entrada.execute()   // solo lanza: no sigue ventanas abiertas
                        }
                    }
                }
            }
        }
    }

    Component {
        id: boton
        Rectangle {
            id: b
            readonly property string clave: parent ? parent.clave : ""
            readonly property bool encendido: clave === "menisco" ? esq.ajustes.abierta
                : clave === "barra" ? esq.raiz.barraAbierta
                : clave === "lanzador" ? esq.raiz.lanzadorAbierto
                : clave === "nomolestar" ? Estilo.noMolestar
                : clave === "juego" ? esq.raiz.modoJuego
                : clave === "flotante" ? esq.raiz.flotanteAqui
                : clave === "vista" ? Estilo.vistaGeneral : false
            // Grabando, el boton se estira para mostrar el tiempo.
            readonly property bool grabando: clave === "grabar" && esq.raiz.grabando
            implicitWidth: grabando ? tiempoGrab.implicitWidth + 32 : 34; width: implicitWidth; height: 34; radius: 12
            Behavior on width { NumberAnimation { duration: Estilo.t(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaRebote } }
            color: encendido ? Estilo.activo : zona.containsMouse ? Estilo.realce : Estilo.fondo
            Behavior on color { ColorAnimation { duration: Estilo.t(220) } }
            scale: zona.pressed ? 0.86 : 1
            Behavior on scale { NumberAnimation { duration: Estilo.t(zona.pressed ? 80 : 420); easing.type: zona.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2.6) } }
            readonly property color tinta: encendido ? Estilo.iconoActivo
                : (clave === "micro" && esq.micMudo) || clave === "grabar" ? Estilo.peligro : Estilo.texto
            readonly property real crece: zona.containsMouse && !encendido ? 1.12 : 1

            // Menisco: los tres tubos del logo (assets/menisco-logo-white.svg, lienzo de 100x100)
            Shape {
                visible: b.clave === "menisco"
                anchors.centerIn: parent
                width: 100; height: 100
                scale: b.crece * 0.42
                Behavior on scale { NumberAnimation { duration: Estilo.t(300); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2) } }
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: -1
                    fillColor: Qt.alpha(b.tinta, 0.45)
                    PathSvg { path: "M23.5 44Q31 49.25 38.5 44V67A5 5 0 0 1 33.5 72H28.5A5 5 0 0 1 23.5 67ZM61.5 44Q69 49.25 76.5 44V67A5 5 0 0 1 71.5 72H66.5A5 5 0 0 1 61.5 67Z" }
                }
                ShapePath {
                    strokeWidth: -1
                    fillColor: b.tinta
                    PathSvg { path: "M42.5 28Q50 33.25 57.5 28V67A5 5 0 0 1 52.5 72H47.5A5 5 0 0 1 42.5 67Z" }
                }
            }
            // Barra lateral: destello de cuatro puntas; gira un cuarto de vuelta al abrir.
            Shape {
                visible: b.clave === "barra"
                anchors.centerIn: parent
                width: 18; height: 18
                preferredRendererType: Shape.CurveRenderer
                rotation: b.encendido ? 90 : 0
                Behavior on rotation { NumberAnimation { duration: Estilo.t(560); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaRebote } }
                scale: b.crece
                Behavior on scale { NumberAnimation { duration: Estilo.t(300); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2) } }
                ShapePath {
                    fillColor: b.tinta
                    strokeWidth: -1
                    startX: 9; startY: 0
                    PathQuad { x: 18; y: 9; controlX: 10.2; controlY: 7.8 }
                    PathQuad { x: 9; y: 18; controlX: 10.2; controlY: 10.2 }
                    PathQuad { x: 0; y: 9; controlX: 7.8; controlY: 10.2 }
                    PathQuad { x: 9; y: 0; controlX: 7.8; controlY: 7.8 }
                }
            }
            // El resto: icono de Material Symbols
            Text {
                visible: b.clave !== "menisco" && b.clave !== "barra" && !b.grabando
                anchors.centerIn: parent
                text: b.clave === "micro" && esq.micMudo ? "mic_off" : b.clave === "volumen" && esq.volMudo ? "volume_off"
                    : (Estilo.botonesCatalogo.find(c => c[0] === b.clave) || ["", "", "help"])[2]
                font { family: "Material Symbols Rounded"; pixelSize: 19 }
                font.variableAxes: { "FILL": b.encendido ? 1 : 0, "wght": 500, "opsz": 24 }
                renderType: Text.NativeRendering
                color: b.tinta
                scale: b.crece
                Behavior on scale { NumberAnimation { duration: Estilo.t(300); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2) } }
            }

            Row {   // grabando: punto rojo que late y el tiempo
                visible: b.grabando
                anchors.centerIn: parent
                spacing: 6
                Rectangle {
                    width: 8; height: 8; radius: 4; color: Estilo.peligro; anchors.verticalCenter: parent.verticalCenter
                    SequentialAnimation on opacity { running: b.grabando; loops: Animation.Infinite
                        NumberAnimation { to: 0.3; duration: 700; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine } }
                }
                Text {
                    id: tiempoGrab
                    text: String(Math.floor(esq.raiz.segundosGrabando / 60)).padStart(2, "0") + ":" + String(esq.raiz.segundosGrabando % 60).padStart(2, "0")
                    color: Estilo.texto; font { family: Estilo.fuenteMono; pixelSize: 13; weight: Font.DemiBold } font.features: { "tnum": 1 }
                }
            }

            MouseArea {
                id: zona
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: esq.pulsar(b.clave)
                // Volumen: la rueda sube y baja de 5 en 5 (hasta 150 %, como la tecla).
                onWheel: w => {
                    if (b.clave !== "volumen" || w.angleDelta.y === 0) return;
                    Quickshell.execDetached(["wpctl", "set-volume", "-l", "1.5", "@DEFAULT_AUDIO_SINK@", w.angleDelta.y > 0 ? "5%+" : "5%-"]);
                }
            }
        }
    }

    function pulsar(clave) {
        if (clave === "menisco") ajustes.abierta ? ajustes.cerrar() : raiz.abrirAjustes();
        else if (clave === "barra") raiz.barraAbierta = !raiz.barraAbierta;
        else if (clave === "micro") Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]);
        else if (clave === "volumen") Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]);
        else if (clave === "color") Quickshell.execDetached(["qs", "-p", Estilo.carpeta, "ipc", "call", "gota_" + (esq.screen ? esq.screen.name : ""), "elegirColor"]);
        else if (clave === "grabar") raiz.alternarGrabacion();
        else if (clave === "captura") raiz.abrirCaptura();
        else if (clave === "nomolestar") Estilo.ponerNoMolestar(!Estilo.noMolestar);
        else if (clave === "juego") raiz.alternarModoJuego();
        else if (clave === "vista") Quickshell.execDetached(["niri", "msg", "action", "toggle-overview"]);
        else if (clave === "flotante") raiz.alternarFlotante();
        else if (clave === "bloquear") raiz.bloquear();
        else if (clave === "fondo") Quickshell.execDetached(Estilo.comandoSiguienteFondo);
    }
}
