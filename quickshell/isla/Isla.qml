// Tipografia: Geist (Estilo.letra, fuenteMono para los datos). Iconos: Material Symbols Rounded.
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Qt5Compat.GraphicalEffects as GE
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Bluetooth
import Quickshell.Services.Mpris
import qs.widgets
import qs.widgets.estilos
import qs.widgets.ios as IOS
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Isla dinamica, pegada al borde de arriba como una muesca del monitor.
// - Normal: asistente, hora y visualizador (o grabacion / temporizador a la derecha).
// - Avisos: crece unos segundos para avisar (cancion nueva, audifonos, captura,
//   temperatura alta, bateria baja, salida de audio, temporizador terminado, color copiado)
//   y vuelve sola. No molestar los calla (menos temporizador y color, que los pide usted). Las notificaciones
//   del sistema no: esas las muestra Hokum.
// - Expandida: al pasar el cursor (o fija con un clic) crece hacia abajo con el boton del
//   asistente y tres pestanas: Musica (sin el boton, a todo el ancho), Acciones y Rendimiento.
// La ventana tiene tamano fijo y solo la forma de adentro se anima (si la ventana cambiara de
// tamano en cada cuadro, niri la reconfiguraria a saltos). Reserva 42 px arriba.
PanelWindow {
    id: win
    required property var raiz
    readonly property real hombro: 18                 // curva que la funde con el borde de arriba
    // Media isla a la vista, hombros incluidos (Esquina.qml pone ahi los botones de junto a la isla).
    // Medido en pantalla: arriba del todo los hombros se abren unas dos veces su radio.
    readonly property real mitadVisible: forma.ancho / 2 + 2 * hombro

    anchors.top: true
    implicitWidth: 1000
    implicitHeight: 400
    exclusiveZone: 42 + Estilo.grosorMarco
    color: "transparent"
    visible: raiz.islaVisible
    WlrLayershell.namespace: "isla"
    Gelatina { objetivo: win.contentItem; origenY: 0 }   // se va con la vista general
    // Solo pide el teclado mientras se escribe la nota rapida o se habla con la Gota.
    WlrLayershell.keyboardFocus: expandida && (conGota || (pestana === "acciones" && vistaAcciones === "nota")) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    property bool conGota: false                      // conversacion con la Gota en vez de las pestanas
    property string vistaAcciones: "botones"          // botones | nota | portapapeles
    // Modo grande: vista elegida (musica | widgets), letra a la vista (se recuerda en menisco.json)
    property string vistaIsla: "musica"
    readonly property bool letraVisible: !!Estilo.valor("islaLetraVisible")
    readonly property real hombroAbierto: 22
    // La forma ya volvio a ser pildora (o casi): hasta entonces los miniwidgets no asoman y la hora
    // sigue al centro, para que nada cruce el contenido que se esta yendo.
    // Se marca cuando termina la animacion de cierre (pausa de 90 + 440 ms), no antes: si se mira
    // el alto, la isla todavia es mas ancha y los miniwidgets se acomodan a ese ancho y luego corren.
    property bool yaPequena: true
    Timer { id: asentar; interval: Estilo.t(560); onTriggered: win.yaPequena = true }
    readonly property var curvaIsla: [0.2, 0, 0, 1, 1, 1]   // suave al arrancar, frena largo, sin rebote           // curva concava que cuelga la isla abierta del borde
    property alias horaTexto: hora
    function elegirVista(v) { conGota = false; vistaIsla = v; Estilo.poner("islaVistaUltima", v); }
    function cerrarIsla() { fijada = false; encima = false; }
    function hacer(cmd) { Quickshell.execDetached(cmd); }
    // Color: niri deja elegir un punto con el mouse e imprime el color.
    Process {
        id: tomarColor
        command: ["niri", "msg", "pick-color"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/#[0-9a-fA-F]{6}/);
                if (!m) return;
                Quickshell.execDetached(["wl-copy", m[0]]);
                win.avisar({ tipo: "color", hex: m[0].toUpperCase(), ms: 3000 });
            }
        }
    }
    // Con marco, la forma baja lo que mide el borde pero la ventana sigue pegada arriba: el cursor
    // empujado contra el borde de la pantalla tambien la abre.
    // En la vista general esta escondida: sin mascara no se abre al pasar por arriba.
    mask: Region { x: forma.x0 - win.hombroAbierto; y: 0; width: Estilo.vistaGeneral ? 0 : forma.ancho + win.hombroAbierto * 2; height: forma.alto + Estilo.grosorMarco }

    // ---------------- Estado ----------------
    property bool fijada: false                      // abierta con clic: no se cierra al salir el cursor
    property bool encima: false
    readonly property bool expandida: fijada || encima
    onFijadaChanged: raiz.islasFijadas += fijada ? 1 : -1
    Connections { target: win.raiz; function onClicFuera() { win.conGota = false; win.fijada = false; win.encima = false; } }
    property string pestana: "acciones"
    property var aviso: null                         // { tipo, ... } mientras se muestra un aviso
    property var colaAvisos: []
    property bool calendario: false                  // clic en la hora con la isla abierta

    // Con la isla abierta los avisos esperan en fila y salen al cerrarla.
    // Interruptor de Ajustes > Notificaciones para cada tipo (temporizador y color siempre salen: los pide usted).
    readonly property var interruptorAviso: ({ musica: "avisoMusica", bt: "avisoBt", captura: "avisoCaptura", temperatura: "avisoTemp",
                                               bateria: "avisoBateria", salida: "avisoSalida", fallo: "avisoFallos" })
    function avisar(a) {
        const clave = interruptorAviso[a.tipo];
        if (clave && (!Estilo.valor(clave) || Estilo.noMolestar)) return;
        // Solo cuenta la cancion de ahora: la nueva reemplaza a la que esperaba o a la que se ve.
        if (a.tipo === "musica") {
            colaAvisos = colaAvisos.filter(x => x.tipo !== "musica");
            if (aviso?.tipo === "musica") { aviso = a; finAviso.restart(); return; }
        }
        colaAvisos = colaAvisos.concat([a]);
        // Mientras la isla termina de cerrarse (reanudar) espera: reanudar lo saca al acabar.
        if (!aviso && !expandida && !reanudar.running) siguienteAviso();
    }
    function siguienteAviso() {
        if (!colaAvisos.length) { aviso = null; return; }
        aviso = colaAvisos[0];
        colaAvisos = colaAvisos.slice(1);
        finAviso.interval = (aviso.ms || 3200) * (({ corta: 0.65, normal: 1, larga: 1.6 })[Estilo.valor("avisoDuracion")] ?? 1);
        finAviso.restart();
    }
    Timer { id: finAviso; onTriggered: win.siguienteAviso() }
    // 0 = fila de arriba, 1 = aviso. Una sola animacion: la primera mitad apaga uno y la segunda
    // enciende el otro, asi nunca se ven los dos textos encimados.
    property real fundidoAviso: aviso ? 1 : 0
    Behavior on fundidoAviso { NumberAnimation { duration: Estilo.t(320) } }
    onExpandidaChanged: {
        if (expandida) { yaPequena = false; asentar.stop(); } else asentar.restart();
        if (expandida) {
            vistaIsla = Estilo.valor("islaVista") === "ultima" ? Estilo.valor("islaVistaUltima") : Estilo.valor("islaVista");
            // el aviso que se veia vuelve a la fila (menos la musica)
            finAviso.stop();
            if (aviso && aviso.tipo !== "musica") colaAvisos = [aviso].concat(colaAvisos);
            aviso = null;
        } else {
            // Si no esta trabajando ni esperando un "Hazlo", al cerrar se vuelve a las pestanas.
            if (!Cerebro.ocupada && Cerebro.estado !== "plan") conGota = false;
            calendario = false;
            reanudar.restart();   // siempre: tambien frena los avisos que lleguen durante el cierre
        }
    }
    Timer { id: reanudar; interval: 450; onTriggered: if (!win.expandida && !win.aviso) win.siguienteAviso() }

    // Tamano de la forma segun lo que muestra
    // Con la letra a la vista la isla se ensancha, para que las lineas quepan en un renglon.
    property bool modoLetra: false
    readonly property real anchoGrande: modoLetra && !conGota ? 660 : 480
    readonly property var tamano: expandida ? [anchoGrande, conGota ? 300 : cn.alto, 26]
        : !aviso ? [anchoPequena, 42, 20]
        : [anchoPequena, 42, 20]   // avisos: del mismo tamaño que la isla pequeña, con solo lo esencial

    // Ajustar contenido (Ajustes > Isla): con uno o dos widgets a la vista, van juntos al centro
    // (en el orden de sus huecos, 14 px entre ellos) y la isla mide justo eso mas 18 px por lado.
    // Los que no se ven (microfono sin silenciar, bateria sin nada conectado) no cuentan.
    // ponytail: con grabacion o temporizador a la derecha vuelve a 360 en vez de medir esa fila.
    readonly property var lados: ["izquierda", "centro", "derecha"]
    function anchoDe(lado) {
        // El tipo que se ve, no el elegido: al quitar un widget la isla espera a que se encoja.
        const tipo = minis.count === 3 ? minis.itemAt(lados.indexOf(lado)).tipo : Estilo.huecos[lado];
        if (tipo === "nada") return 0;
        if (tipo === "asistente") return 40;
        if (tipo === "hora" || tipo === "fecha") return hora.implicitWidth;
        if (tipo === "visualizador") return Estilo.juego ? 0 : visIsla.width;
        const m = minis.count === 3 ? minis.itemAt(lados.indexOf(lado)) : null;
        return m && m.hay ? m.width : 0;
    }
    readonly property var anchos: lados.map(l => anchoDe(l))
    readonly property bool empacar: Estilo.valor("islaAjustar") && !derechaOcupada && !expandida   // abierta: cada uno a su orilla && anchos.filter(w => w > 0).length <= 2
    readonly property real totalEmpacado: anchos.filter(w => w > 0).reduce((s, w, k) => s + w + (k ? 14 : 0), 0)
    readonly property real anchoPequena: empacar ? Math.max(100, Math.ceil(totalEmpacado + 36)) : 360
    // x de un widget empacado dentro de la cabecera (que mide anchoPequena).
    function xEmpacado(lado, ancho) {
        let x = (ancho - totalEmpacado) / 2;
        for (let k = 0; k < lados.indexOf(lado); k++) if (anchos[k] > 0) x += anchos[k] + 14;
        return x;
    }

    // ---------------- Forma ----------------
    Item {
        id: forma
        property real ancho: win.tamano[0]
        property real alto: win.tamano[1]
        property real esquina: win.tamano[2]
        // Abrir y cerrar la isla grande: todo con la misma curva (arranca suave, frena largo, sin pasarse)
        // y la misma duracion, asi tamano, esquinas y forma se mueven como una sola pieza.
        // Al cerrar, la forma espera a que el contenido se vaya, para no recortarlo a medio fundido.
        readonly property bool cerrandoGrande: !win.expandida && alto > 100
        Behavior on ancho { SequentialAnimation {
            PauseAnimation { duration: forma.cerrandoGrande ? Estilo.t(90) : 0 }
            NumberAnimation { duration: Estilo.t(440); easing.type: Easing.BezierSpline; easing.bezierCurve: win.curvaIsla } } }
        // Al encogerse no rebota: el rebote la pasaba de largo por debajo de su alto normal y la
        // dejaba unos cuadros como una tira finisima con los hombros torcidos.
        Behavior on alto {
            id: animAlto
            SequentialAnimation {
                PauseAnimation { duration: forma.cerrandoGrande ? Estilo.t(90) : 0 }
                NumberAnimation { duration: Estilo.t(440); easing.type: Easing.BezierSpline; easing.bezierCurve: win.curvaIsla } }
        }
        Behavior on esquina { NumberAnimation { duration: Estilo.t(480); easing.type: Easing.BezierSpline; easing.bezierCurve: win.curvaIsla } }
        readonly property real x0: (win.width - ancho) / 2
        anchors { fill: parent; topMargin: Estilo.grosorVisto }   // sale del borde de arriba del marco, a la par de los botones
        // 0 = la forma de la isla pequena, 1 = la de la vista grande (las dos en Ajustes > Isla). Al
        // abrirse se transforma poco a poco, al mismo ritmo que crece.
        property real aClasica: win.expandida ? 1 : 0
        // La forma pasa de la pequena a la abierta al principio del recorrido: si tardara lo mismo que el
        // tamano, la isla creceria como un trapecio torcido.
        Behavior on aClasica { NumberAnimation { duration: Estilo.t(170); easing.type: Easing.OutCubic } }
        // Cambio de forma en Ajustes: de la vieja a la nueva con rebote (cambio va de 0 a 1 y se pasa un poco).
        readonly property string elegida: Estilo.valor("islaForma")
        property string vieja: elegida
        property string nueva: elegida
        property real cambio: 1
        onElegidaChanged: { vieja = nueva; nueva = elegida; animCambio.restart(); }
        NumberAnimation { id: animCambio; target: forma; property: "cambio"; from: 0; to: 1; duration: Estilo.t(640); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaRebote }
        function mezcla(a, b, t) { return a.map((q, i) => [q[0] + (b[i][0] - q[0]) * t, q[1] + (b[i][1] - q[1]) * t]); }
        readonly property var ajusteV: Estilo.ajusteForma(vieja)
        readonly property var ajusteN: Estilo.ajusteForma(nueva)
        // el contenido baja lo que pida la forma (la pildora lo centra en su capsula); abierta, nada
        readonly property string abierta: ["clasica", "recta", "octagono"].includes(Estilo.valor("islaFormaAbierta")) ? Estilo.valor("islaFormaAbierta") : "clasica"
        readonly property var ajusteA: Estilo.ajusteForma(abierta)
        readonly property real bajada: (ajusteV[1] + (ajusteN[1] - ajusteV[1]) * cambio) * (1 - aClasica) + ajusteA[1] * aClasica
        // Lo que la forma se ensancha a cada lado (octagono, pildora): el recorte del contenido y el tinte
        // tienen que ensancharse igual, o quedaba una franja negra a los lados sin el color.
        readonly property real margen: (ajusteV[0] + (ajusteN[0] - ajusteV[0]) * cambio) * (1 - aClasica) + ajusteA[0] * aClasica
        readonly property string trazo: {
            const hom = Math.min(win.hombro + (win.hombroAbierto - win.hombro) * aClasica, esquina * 0.9);
            const v = Estilo.mitadForma(vieja, x0 - ajusteV[0], alto, esquina, hom);
            const n = Estilo.mitadForma(nueva, x0 - ajusteN[0], alto, esquina, hom);
            const c = Estilo.mitadForma(abierta, x0 - ajusteA[0], alto, esquina, hom);
            return Estilo.trazoForma(mezcla(mezcla(v, n, cambio), c, aClasica), x0 + ancho / 2);
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: Estilo.fondo
                strokeWidth: -1
                PathSvg { path: forma.trazo }
            }
        }

        // Franja del marco sobre la isla: el cursor pegado al borde de arriba cuenta como encima.
        Item {
            x: forma.x0; y: -Estilo.grosorVisto; width: forma.ancho; height: Estilo.grosorVisto
            HoverHandler { id: hoverFranja; onHoveredChanged: forma.cursorCambio() }
        }
        function cursorCambio() {
            if (hoverIsla.hovered || hoverFranja.hovered) { salir.stop(); if (Estilo.valor("islaCursor")) entrar.restart(); }
            else { entrar.stop(); salir.restart(); }
        }

        // Todo el contenido, recortado a la forma
        Item {
            id: dentro
            x: forma.x0 - forma.margen; y: forma.bajada; width: forma.ancho + 2 * forma.margen; height: forma.alto
            clip: true

            HoverHandler {
                id: hoverIsla
                onHoveredChanged: forma.cursorCambio()
            }
            Timer { id: entrar; interval: ({ corta: 120, normal: 260, larga: 550 })[Estilo.valor("islaEspera")] ?? 260; onTriggered: win.encima = true }
            Timer { id: salir; interval: 420; onTriggered: win.encima = false }
            TapHandler {
                onTapped: {
                    if (win.aviso && win.aviso.tipo === "captura") { Quickshell.execDetached(["xdg-open", win.aviso.ruta]); win.siguienteAviso(); return; }
                    if (win.aviso && (win.aviso.tipo === "gota" || win.aviso.tipo === "fallo")) { win.conGota = true; win.fijada = true; return; }
                    // Un clic dentro la deja abierta; se cierra con un clic fuera (shell.clicFuera) o Esc.
                    win.fijada = true;
                }
            }

            // Tinte y fondo van recortados con la forma de la isla (mascara con el mismo trazo),
            // asi la imagen sigue cualquier forma, no un rectangulo redondeado.
            Item {
                id: mascaraForma
                anchors.fill: parent
                visible: false
                layer.enabled: true
                Shape {
                    x: -(forma.x0 - forma.margen); y: -forma.bajada; width: forma.width; height: forma.height
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath { fillColor: "white"; strokeWidth: -1; PathSvg { path: forma.trazo } }
                }
            }
            Item {
                anchors.fill: parent
                visible: tinteMusica.opacity > 0.01 || fondoAcciones.opacity > 0.01 || luzAviso.opacity > 0.01   // no .visible: hereda el de este Item y nunca se encenderia
                layer.enabled: visible
                layer.effect: MultiEffect { maskEnabled: true; maskSource: mascaraForma; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }

                // ---------- Tinte de la caratula (pestana Musica) ----------
                // Degradado del color principal del disco desde la izquierda; se apaga en las otras pestanas.
                Rectangle {
                    id: tinteMusica
                    anchors.fill: parent
                    // Solo con la letra a la vista: una luz del color del disco que sube desde abajo
                    opacity: win.modoLetra && win.expandida && !win.conGota ? 1 : 0
                    z: 1   // encima de la imagen de fondo: con imagen, el color del disco la tine mas suave
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: Estilo.t(400) } }
                    // Nunca clara: con una caratula blanca la luz salia casi blanca y el boton de pausa (blanco) se perdia
                    readonly property color luz: win.tinte.hsvSaturation < 0.12 ? Qt.hsva(0, 0, 0.4, 1) : Qt.hsva(win.tinte.hsvHue, Math.min(0.8, win.tinte.hsvSaturation * 1.1), 0.58, 1)
                    gradient: Gradient {
                        GradientStop { position: 0.35; color: Qt.rgba(tinteMusica.luz.r, tinteMusica.luz.g, tinteMusica.luz.b, 0) }
                        GradientStop { position: 0.75; color: Qt.rgba(tinteMusica.luz.r, tinteMusica.luz.g, tinteMusica.luz.b, 0.35) }
                        GradientStop { position: 1; color: Qt.rgba(tinteMusica.luz.r, tinteMusica.luz.g, tinteMusica.luz.b, 0.85) }
                    }
                }

                // ---------- Luz del aviso de una cancion nueva ----------
                // Un resplandor redondo del color de la caratula que nace en el borde de abajo, al centro, y se
                // apaga hacia los lados y arriba. Una caratula gris no da color: entonces no hay luz.
                Item {
                    id: luzAviso
                    anchors.fill: parent
                    z: 1
                    opacity: win.aviso?.tipo === "musica" && !win.expandida && win.tinte.hsvSaturation > 0.12 ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: Estilo.t(opacity > 0.5 ? 700 : 350); easing.type: Easing.OutCubic } }
                    readonly property color luz: Qt.hsva(win.tinte.hsvHue, Math.min(1, win.tinte.hsvSaturation * 1.2), 0.95, 1)
                    GE.RadialGradient {
                        anchors.fill: parent
                        horizontalRadius: width * 0.5; verticalRadius: height * 1.0
                        horizontalOffset: 0; verticalOffset: height * 0.5
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.rgba(luzAviso.luz.r, luzAviso.luz.g, luzAviso.luz.b, 0.6) }
                            GradientStop { position: 0.5; color: Qt.rgba(luzAviso.luz.r, luzAviso.luz.g, luzAviso.luz.b, 0.2) }
                            GradientStop { position: 1; color: Qt.rgba(luzAviso.luz.r, luzAviso.luz.g, luzAviso.luz.b, 0) }
                        }
                    }
                }

                // ---------- Imagen de fondo (pestana Acciones, Ajustes > Isla) ----------
                // Arriba se ve la imagen y hacia abajo se funde con el fondo, para que todo se lea.
                Item {
                    id: fondoAcciones
                    anchors.fill: parent
                    readonly property string ruta: Estilo.valor("islaImagen")
                    opacity: 0   // modo grande: fondo liso, sin imagen
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: Estilo.t(400); easing.type: Easing.OutCubic } }
                    Image {
                        anchors.fill: parent
                        source: fondoAcciones.ruta ? "file://" + fondoAcciones.ruta : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 1280
                    }
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0; color: Qt.alpha(Estilo.fondo, 0.2) }
                            GradientStop { position: 0.5; color: Qt.alpha(Estilo.fondo, 0.6) }
                            GradientStop { position: 1; color: Qt.alpha(Estilo.fondo, 0.94) }
                        }
                    }
                    Rectangle {   // y a los lados, para que no quede un marco recto contra el borde
                        anchors.fill: parent
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Qt.alpha(Estilo.fondo, 0.94) }
                            GradientStop { position: 0.14; color: Qt.alpha(Estilo.fondo, 0) }
                            GradientStop { position: 0.86; color: Qt.alpha(Estilo.fondo, 0) }
                            GradientStop { position: 1; color: Qt.alpha(Estilo.fondo, 0.94) }
                        }
                    }
                }
            }

            // ---------- Fila de arriba ----------
            Item {
                id: cabecera
                width: parent.width; height: 42
                opacity: Math.max(0, 1 - win.fundidoAviso * 2)

                SystemClock { id: reloj; precision: Estilo.valor("segundos") ? SystemClock.Seconds : SystemClock.Minutes }

                // Asistente: al expandirse se va al boton grande; al abrir el lanzador, a la busqueda.
                Asistente {
                    id: asistenteIsla
                    width: 40; height: 40
                    anchors.verticalCenter: parent.verticalCenter
                    emocion: Cerebro.emocion ? Cerebro.emocion
                        : win.raiz.emocion === "normal" && Estilo.valor("reaccionMusica") && Mpris.players.values.some(p => p.isPlaying) ? "feliz" : win.raiz.emocion
                    readonly property string lado: Estilo.ladoDe("asistente")
                    visible: lado !== "" && !(lado === "derecha" && win.derechaOcupada)
                    x: win.empacar ? win.xEmpacado(lado, parent.width) : lado === "centro" ? (parent.width - 40) / 2 : lado === "derecha" ? parent.width - 46 : 6
                    ritmo: ({ tranquilo: 1.8, normal: 1, inquieto: 0.5 })[Estilo.valor("personalidad")] ?? 1
                    fondoNegro: true
                    readonly property bool fuera: (win.raiz.lanzadorAbierto && Estilo.valor("succion")) || win.expandida
                    onFueraChanged: if (fuera) { volver.stop(); irse.restart(); } else { irse.stop(); volver.restart(); }
                    transform: [ Scale { id: succion; origin.x: 20; origin.y: 28 }, Translate { id: caida } ]
                    SequentialAnimation {
                        id: irse
                        ParallelAnimation {
                            NumberAnimation { target: succion; property: "xScale"; to: 0.85; duration: Estilo.t(90); easing.type: Easing.OutCubic }
                            NumberAnimation { target: succion; property: "yScale"; to: 1.35; duration: Estilo.t(90); easing.type: Easing.OutCubic }
                            NumberAnimation { target: caida; property: "y"; to: 3; duration: Estilo.t(90); easing.type: Easing.OutCubic }
                        }
                        ParallelAnimation {
                            NumberAnimation { target: succion; properties: "xScale,yScale"; to: 0; duration: Estilo.t(170); easing.type: Easing.InCubic }
                            NumberAnimation { target: caida; property: "y"; to: 9; duration: Estilo.t(170); easing.type: Easing.InCubic }
                        }
                    }
                    SequentialAnimation {
                        id: volver
                        PropertyAction { target: caida; property: "y"; value: 0 }
                        PauseAnimation { duration: Estilo.t(180) }
                        ParallelAnimation {
                            NumberAnimation { target: succion; property: "xScale"; to: 1; duration: Estilo.t(460); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2) }
                            SequentialAnimation {
                                NumberAnimation { target: succion; property: "yScale"; to: 1.2; duration: Estilo.t(200); easing.type: Easing.OutCubic }
                                NumberAnimation { target: succion; property: "yScale"; to: 1; duration: Estilo.t(360); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2.5) }
                            }
                        }
                    }
                }

                Text {
                    id: hora
                    // Pequena: en el hueco elegido (con fecha si asi se pidio). Abierta: siempre al centro.
                    readonly property string lado: Estilo.ladoDe("hora")
                    readonly property bool conFecha: !win.expandida && Estilo.huecos.centro === "fecha"
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: !win.yaPequena ? 0 : win.empacar ? win.xEmpacado(lado, parent.width) + implicitWidth / 2 - parent.width / 2
                        : lado === "izquierda" ? -(parent.width / 2 - 18 - implicitWidth / 2)
                        : lado === "derecha" ? parent.width / 2 - 18 - implicitWidth / 2 : 0
                    Behavior on anchors.horizontalCenterOffset { NumberAnimation { duration: Estilo.t(200) } }
                    anchors.verticalCenterOffset: win.expandida ? 4 : 1
                    Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: Estilo.t(480); easing.type: Easing.BezierSpline; easing.bezierCurve: win.curvaIsla } }
                    opacity: win.expandida || (lado !== "" && !(lado === "derecha" && win.derechaOcupada)) ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Estilo.t(200) } }
                    // Con fecha: la hora primero y la fecha detras, en gris y mas fina.
                    textFormat: conFecha ? Text.RichText : Text.PlainText
                    text: Qt.formatTime(reloj.date, (Estilo.valor("reloj12") ? "h:mm" : "H:mm") + (Estilo.valor("segundos") ? ":ss" : "") + (Estilo.valor("reloj12") ? " AP" : ""))
                        + (conFecha ? `&nbsp;&nbsp;<span style="color:${Estilo.texto2}; font-weight:500; font-size:15px">`
                            + Qt.locale("es_MX").toString(reloj.date, "ddd d MMM").replace(/\./g, "") + "</span>" : "")
                    color: conFecha ? Estilo.texto : "transparent"
                    font { family: Estilo.fuenteMono; weight: Font.DemiBold; pixelSize: conFecha ? 17 : 19; letterSpacing: -0.45 }
                    font.features: { "tnum": 1 }
                    TextoVivo {
                        visible: !hora.conFecha
                        text: hora.conFecha ? "" : hora.text
                        font: hora.font
                    }
                }
                // Abierta, tocar la hora abre la barra lateral (ahi vive el calendario). Sin fijar, el
                // primer clic solo fija la isla.
                MouseArea {
                    anchors.centerIn: hora
                    width: hora.implicitWidth + 24; height: 28
                    enabled: win.expandida
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { if (!win.fijada) { win.fijada = true; return; } win.raiz.barraAbierta = true; }
                }

                // Miniwidgets de datos (Ajustes > Isla > Isla pequena), uno por hueco. El del centro
                // se esconde con la isla abierta: ahi va el boton de la hora.
                Repeater {
                    id: minis
                    model: ["izquierda", "centro", "derecha"]
                    delegate: Item {
                        id: mini
                        required property string modelData
                        // tipo = lo que se ve; elegido = lo de Ajustes. Al cambiar, lo viejo se encoge, se
                        // cambia y lo nuevo asoma con rebote (y la isla y la hora se apartan solas).
                        readonly property string elegido: Estilo.huecos[modelData]
                        property string tipo: elegido
                        property real asoma: 1
                        onElegidoChanged: if (!win.listo) tipo = elegido; else if (elegido !== tipo) cambioMini.restart()
                        SequentialAnimation {
                            id: cambioMini
                            NumberAnimation { target: mini; property: "asoma"; to: 0; duration: mini.opacity > 0.01 ? Estilo.t(180) : 0; easing.type: Easing.InCubic }
                            ScriptAction { script: mini.tipo = mini.elegido }
                            NumberAnimation { target: mini; property: "asoma"; to: 1; duration: Estilo.t(520); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2.2) }
                        }
                        readonly property bool deDatos: ["temperatura", "cpu", "volumen", "escritorios", "caratula", "clima", "red", "ram", "micro", "bateria"].includes(tipo)
                        // Micrófono solo si esta silenciado; batería solo si hay algo conectado que la informe.
                        // Batería solo si hay algo conectado que la informe; red y clima, cuando ya tienen dato.
                        readonly property bool hay: tipo === "bateria" ? !!win.bateriaExterna : tipo === "clima" ? win.clima.temp !== ""
                            : tipo === "red" ? win.red !== "" : true
                        width: contenidoMini.implicitWidth; height: 28
                        anchors.verticalCenter: parent.verticalCenter
                        x: win.empacar ? win.xEmpacado(modelData, parent.width) : modelData === "centro" ? (parent.width - width) / 2 : modelData === "izquierda" ? 18 : parent.width - 18 - width
                        opacity: deDatos && hay && !(modelData === "derecha" && win.derechaOcupada) && win.yaPequena ? 1 : 0
                        visible: opacity > 0.01
                        Behavior on opacity { SequentialAnimation {
                            PauseAnimation { duration: mini.opacity < 0.01 ? Estilo.t(180) : 0 }
                            NumberAnimation { duration: Estilo.t(200) } } }
                        Behavior on x { enabled: win.listo && win.yaPequena && mini.opacity > 0.99; NumberAnimation { duration: Estilo.t(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                        Row {
                            id: contenidoMini
                            scale: 0.3 + 0.7 * mini.asoma
                            opacity: Math.min(1, mini.asoma * 1.5)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 5
                            // Icono + numero: temperatura, CPU, volumen
                            Simbolo {
                                visible: ["temperatura", "cpu", "volumen", "clima", "red", "ram", "micro", "bateria"].includes(mini.tipo)
                                anchors.verticalCenter: parent.verticalCenter
                                font.pixelSize: mini.tipo === "red" ? 15 : 17
                                color: (mini.tipo === "temperatura" && win.temperatura >= Estilo.valor("avisoGrados")) || (mini.tipo === "micro" && win.micMudo) ? Estilo.peligro : Estilo.texto2
                                text: ({ temperatura: "thermostat", cpu: "memory", clima: win.clima.icono, red: "arrow_downward", ram: "memory_alt",
                                         micro: win.micMudo ? "mic_off" : "mic", bateria: win.bateriaExterna ? win.bateriaExterna.icono : "battery_full" })[mini.tipo]
                                    ?? (win.volumenMudo ? "volume_off" : "volume_up")
                            }
                            TextoVivo {
                                visible: ["temperatura", "cpu", "volumen", "clima", "red", "ram", "micro", "bateria"].includes(mini.tipo) && !(mini.tipo === "micro" && !win.micMudo)
                                anchors.verticalCenter: parent.verticalCenter
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                font.family: Estilo.fuenteMono; font.features: { "tnum": 1 }
                                color: mini.tipo === "micro" ? Estilo.peligro : Estilo.texto
                                text: ({ temperatura: win.temperatura + "°", cpu: win.usoCpu + "%", clima: win.clima.temp, red: win.red,
                                         ram: win.usoRam + "%", micro: "Mudo", bateria: win.bateriaExterna ? win.bateriaExterna.pct + "%" : "" })[mini.tipo]
                                    ?? String(win.volumen)
                            }
                            // Escritorios de este monitor: el activo es una pastilla, los demas puntos
                            Repeater {
                                model: mini.tipo === "escritorios" ? win.escritoriosAqui : []
                                delegate: Rectangle {
                                    required property var modelData
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: modelData.is_active ? 16 : 6; height: 6; radius: 3
                                    color: modelData.is_active ? Estilo.texto : Estilo.texto3
                                    Behavior on width { NumberAnimation { duration: Estilo.t(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(200) } }
                                }
                            }
                            // Mini reproductor: caratula redonda, anillo de avance y el tiempo que va.
                            Item {
                                id: miniRepro
                                visible: mini.tipo === "caratula" && !!win.musica
                                anchors.verticalCenter: parent.verticalCenter
                                width: 28; height: 28
                                readonly property real largo: win.musica ? win.musica.length : 0
                                readonly property real avance: largo > 0 ? Math.min(1, win.musica.position / largo) : 0
                                Timer { interval: 1000; repeat: true; running: miniRepro.visible; triggeredOnStart: true; onTriggered: win.musica?.positionChanged() }   // pausado tambien: si no, sale 0:00
                                Shape {
                                    anchors.fill: parent
                                    preferredRendererType: Shape.CurveRenderer
                                    ShapePath {   // pista
                                        strokeColor: Estilo.hover; strokeWidth: 2; fillColor: "transparent"
                                        PathAngleArc { centerX: 14; centerY: 14; radiusX: 13; radiusY: 13; startAngle: 0; sweepAngle: 360 }
                                    }
                                    ShapePath {   // lo que va
                                        strokeColor: Estilo.texto; strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                                        PathAngleArc { centerX: 14; centerY: 14; radiusX: 13; radiusY: 13; startAngle: -90; sweepAngle: 360 * miniRepro.avance }
                                    }
                                }
                                ClippingRectangle {
                                    anchors.centerIn: parent
                                    width: 20; height: 20; radius: 10
                                    color: Estilo.hover
                                    Simbolo { anchors.centerIn: parent; text: "music_note"; font.pixelSize: 13; color: Estilo.texto2; visible: !portada.source.toString() }
                                    Image {
                                        id: portada
                                        anchors.fill: parent
                                        source: mini.tipo === "caratula" && win.musica ? win.musica.trackArtUrl || "" : ""
                                        fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(64, 64)
                                        opacity: win.musica && win.musica.isPlaying ? 1 : 0.5
                                    }
                                }
                            }
                            Texto {
                                visible: miniRepro.visible
                                anchors.verticalCenter: parent.verticalCenter
                                font.pixelSize: 13; font.weight: Font.DemiBold; font.family: Estilo.fuenteMono; font.features: { "tnum": 1 }
                                color: win.musica && win.musica.isPlaying ? Estilo.texto : Estilo.texto2
                                text: win.musica ? win.mmss(win.musica.position).replace(/^0(?=\d:)/, "") : ""
                            }
                        }
                    }
                }

                // Derecha: grabacion > temporizador > visualizador
                Row {
                    visible: win.raiz.grabando && !win.expandida
                    anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Rectangle {
                        width: 8; height: 8; radius: 4; color: "#ff453a"; anchors.verticalCenter: parent.verticalCenter
                        SequentialAnimation on opacity { running: win.raiz.grabando; loops: Animation.Infinite
                            NumberAnimation { to: 0.3; duration: 700; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine } }
                    }
                    TextoVivo { text: win.mmss(win.raiz.segundosGrabando); font.weight: Font.DemiBold; font.family: Estilo.fuenteMono; font.pixelSize: 13 }
                }
                Row {
                    visible: !win.raiz.grabando && win.raiz.temporizadorRestante > 0
                    anchors { right: parent.right; rightMargin: win.expandida ? 150 : 16; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Simbolo { text: "timer"; color: "#ff9f0a"; font.pixelSize: 17; anchors.verticalCenter: parent.verticalCenter }
                    TextoVivo { text: win.mmss(win.raiz.temporizadorRestante); color: "#ff9f0a"; font.weight: Font.DemiBold; font.family: Estilo.fuenteMono; font.pixelSize: 13 }
                }
                Row {   // cronometro (desde el lanzador), en el mismo sitio; el temporizador tiene prioridad
                    visible: !win.raiz.grabando && win.raiz.temporizadorRestante <= 0 && win.raiz.cronometroInicio > 0
                    anchors { right: parent.right; rightMargin: win.expandida ? 150 : 16; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Simbolo { text: "timer_play"; color: Estilo.tono("cronometro"); font.pixelSize: 17; anchors.verticalCenter: parent.verticalCenter }
                    TextoVivo { text: win.mmss(win.raiz.cronometroSegundos); color: Estilo.tono("cronometro"); font.weight: Font.DemiBold; font.family: Estilo.fuenteMono; font.pixelSize: 13 }
                }
                Visualizador {
                    id: visIsla
                    // En la pestana Musica se esconde: ahi ya se ve lo que suena.
                    readonly property string lado: Estilo.ladoDe("visualizador")
                    visible: opacity > 0.01 && lado !== "" && !Estilo.juego && !(lado === "derecha" && win.derechaOcupada)
                    opacity: win.expandida ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: Estilo.t(200) } }
                    x: win.empacar ? win.xEmpacado(lado, parent.width) : lado === "centro" ? (parent.width - width) / 2 : lado === "izquierda" ? 18 : parent.width - 18 - width
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // ---------- Avisos ----------
            Item {
                id: capaAviso
                anchors.fill: parent
                opacity: Math.max(0, win.fundidoAviso * 2 - 1)
                visible: opacity > 0.01
                property var a: win.aviso || capaAviso.a   // conserva el ultimo mientras se desvanece

                Loader {
                    anchors.fill: parent
                    sourceComponent: capaAviso.a ? ({ gota: avGota, fallo: avFallo, musica: avMusica, bt: avBt, captura: avCaptura, color: avColor,
                                                     temperatura: avTemp, temporizador: avTimer, modo: avModo, bateria: avBateria, salida: avSalida })[capaAviso.a.tipo] ?? null : null
                }
            }

            // ---------- Expandida ----------
            Item {
                id: cuerpo
                // Ancho fijo (el de la isla abierta) y centrado: mientras la forma crece, el contenido
                // no se aplasta; el recorte lo va descubriendo.
                width: win.anchoGrande - 40; height: parent.height
                x: (parent.width - width) / 2; y: 0
                // Al abrir, estilo Dynamic Island: el contenido sale de la pildora en el mismo gesto que la
                // forma; crece desde arriba al centro, se enfoca y se aclara mientras la isla se estira.
                // Al cerrar se va rapido.
                property real aparece: win.expandida ? 1 : 0
                Behavior on aparece {
                    NumberAnimation { duration: Estilo.t(win.expandida ? 440 : 110); easing.type: Easing.BezierSpline; easing.bezierCurve: win.curvaIsla }
                }
                opacity: Math.min(1, aparece * 1.4)
                visible: opacity > 0.01
                transformOrigin: Item.Top
                // Mide lo mismo que la isla en cada cuadro: crece con ella, nunca se recorta de lado.
                scale: Math.min(1, Math.max(0.5, (forma.ancho - 40) / width))
                layer.enabled: aparece > 0.01 && aparece < 0.99
                layer.effect: MultiEffect { blurEnabled: true; blur: Math.max(0, 1 - cuerpo.aparece * 1.6); blurMax: 24; autoPaddingEnabled: true }

                // La charla ocupa todo el ancho (el boton grande de la Gota ya no existe; BotonAsistente.qml queda sin uso).
                EncabezadoIsla { width: cuerpo.width; height: 50 }

                PaginaGota {
                    y: 46
                    width: cuerpo.width; height: cuerpo.height - 46 - 12
                    activa: win.conGota
                }

                // Isla expandida: una sola superficie (musica si suena, acciones, la Gota). Las pestanas
                // Musica/Acciones/Rendimiento y el calendario ya no se montan: sus componentes siguen
                // abajo, sin uso, para la barra lateral.
                CuerpoNuevo {
                    id: cn
                    width: cuerpo.width
                    opacity: win.conGota ? 0 : 1
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: Estilo.t(win.conGota ? 160 : 300) } }
                }
            }
        }
    }





    // ---------------- Datos que disparan avisos ----------------
    function mmss(s) { return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(Math.floor(s % 60)).padStart(2, "0"); }

    // Cancion nueva
    readonly property var reproductor: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    // Reproductor que muestra la pestana Musica: el elegido con las pastillas, si sigue abierto.
    property var elegido: null
    readonly property var musica: elegido && Mpris.players.values.includes(elegido) ? elegido : reproductor
    property string ultimaCancion: ""
    property bool listo: false
    Timer { interval: 2500; running: true; onTriggered: win.listo = true }
    // El aviso sale del primero que suene sin estar callado en Ajustes > Notificaciones.
    readonly property var reproductorAviso: Mpris.players.values.find(p => p.isPlaying && !Estilo.valor("musicaIgnorar").includes(p.identity)) ?? null
    readonly property string cancionActual: reproductorAviso ? reproductorAviso.trackTitle + "|" + reproductorAviso.trackArtist : ""
    onCancionActualChanged: {
        const r = reproductorAviso;
        // Al pausar, cancionActual se vacia: volver a la misma cancion solo avisa si se pidio.
        if (listo && cancionActual && r.trackTitle && (cancionActual !== ultimaCancion || Estilo.valor("musicaReanudar"))
                && (r.trackArtUrl || !Estilo.valor("musicaConCaratula")))
            avisarMusica({ tipo: "musica", titulo: r.trackTitle, artista: r.trackArtist, arte: r.trackArtUrl,
                           apps: [r.desktopEntry, r.identity].filter(x => x).map(x => x.toLowerCase()) });
        if (cancionActual) ultimaCancion = cancionActual;
    }
    // "No avisar si la app esta al frente": se pregunta a niri por la ventana con el foco.
    property var musicaPendiente: null
    function avisarMusica(a) {
        if (!Estilo.valor("musicaNoAlFrente")) { avisar(a); return; }
        musicaPendiente = a;
        ventanaFrente.running = true;
    }
    Process {
        id: ventanaFrente
        command: ["niri", "msg", "-j", "focused-window"]
        stdout: StdioCollector {
            onStreamFinished: {
                let id = "";
                try { id = (JSON.parse(text)?.app_id ?? "").toLowerCase(); } catch (e) {}
                const a = win.musicaPendiente;
                win.musicaPendiente = null;
                if (a && !(id && a.apps.some(x => id.includes(x) || x.includes(id)))) win.avisar(a);
            }
        }
    }

    // Color de la caratula para el tinte. ColorQuantizer solo lee archivos locales: las
    // caratulas de internet (Spotify) se bajan antes a Estilo.tmp.
    readonly property string arte: musica && Estilo.valor("musicaTinte") ? musica.trackArtUrl : ""
    property string arteLocal: ""
    onArteChanged: {
        if (!arte) arteLocal = "";
        else if (arte.startsWith("file://")) arteLocal = arte;
        else {
            const destino = Estilo.tmp + "/menisco-arte-" + Qt.md5(arte);
            bajarArte.command = ["sh", "-c", "[ -s \"$2\" ] || curl -sfL --max-time 8 -o \"$2\" \"$1\"", "sh", arte, destino];
            bajarArte.destino = destino;
            bajarArte.running = true;
        }
    }
    Process { id: bajarArte; property string destino; onExited: code => { if (code === 0) win.arteLocal = "file://" + destino; } }
    ColorQuantizer { id: cuantizador; source: win.arteLocal; depth: 3; rescaleSize: 64 }
    // El color mas vivo (con algo de brillo), oscurecido para que el texto blanco se lea encima.
    property color tinte: Estilo.fondo
    readonly property color tinteNuevo: {
        let mejor = null, puntos = -1;
        for (const c of cuantizador.colors) {
            const p = c.hsvSaturation * Math.min(1, c.hsvValue * 2);
            if (p > puntos) { puntos = p; mejor = c; }
        }
        // Caratula gris (sin color vivo): un gris un poco mas claro que la isla.
        if (!mejor || mejor.hsvSaturation < 0.08) return mejor ? Qt.hsva(0, 0, 0.3, 1) : Estilo.fondo;
        return Qt.hsva(mejor.hsvHue, Math.min(mejor.hsvSaturation, 0.7), 0.42, 1);
    }
    onTinteNuevoChanged: tinte = tinteNuevo
    Behavior on tinte { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(600) } }

    // Audifonos y bocinas que se conectan
    Instantiator {
        model: Bluetooth.devices
        delegate: Connections {
            required property var modelData
            target: modelData
            function onConnectedChanged() {
                if (win.listo && modelData.connected)
                    avisoBt.restart(), win.ultimoBt = modelData, win.ultimoBtMs = Date.now();
            }
        }
    }
    property var ultimoBt: null
    property real ultimoBtMs: 0
    // Espera un momento: la bateria llega un poco despues de conectarse.
    Timer { id: avisoBt; interval: 900; onTriggered: if (win.ultimoBt) win.avisar({ tipo: "bt", nombre: win.ultimoBt.name, bateria: win.ultimoBt.batteryAvailable ? Math.round(win.ultimoBt.battery * 100) : -1 }) }

    // Capturas nuevas (niri las guarda en ~/Pictures/Screenshots)
    FolderListModel {
        id: capturas
        folder: "file://" + Quickshell.env("HOME") + "/Pictures/Screenshots"
        nameFilters: ["*.png"]
        sortField: FolderListModel.Time
        showDirs: false
        property int anterior: -1
        // Al llegar un archivo, el modelo pasa por "cargando": se compara cuando vuelve a estar listo.
        function revisar() {
            if (status !== FolderListModel.Ready) return;
            if (anterior >= 0 && count > anterior) win.avisar({ tipo: "captura", ruta: get(0, "filePath"), ms: 4500 });
            anterior = count;
        }
        onCountChanged: revisar()
        onStatusChanged: revisar()
    }

    // Temperatura alta: se revisa cada 5 s; avisa al pasar del limite de Ajustes (80 °C de fabrica),
    // una vez hasta que baje 5 grados.
    property bool calienteAvisado: false
    property int temperatura: 0                      // la mas alta de CPU y GPU, para el miniwidget

    // ---- Datos de los miniwidgets de la isla pequena ----
    // Grabacion, temporizador y cronometro le ganan el hueco derecho a cualquier miniwidget.
    readonly property bool derechaOcupada: raiz.grabando || raiz.temporizadorRestante > 0 || raiz.cronometroInicio > 0
    PwObjectTracker { objects: [win.salidaAudio] }
    readonly property bool volumenMudo: !!salidaAudio?.audio?.muted
    readonly property int volumen: Math.round((salidaAudio?.audio?.volume ?? 0) * 100)
    // Escritorios de este monitor, sin el vacio que niri deja siempre al final.
    readonly property var escritoriosAqui: raiz.escritorios
        .filter(w => w.output === win.screen?.name && (w.name || w.active_window_id !== null || w.is_active))
        .sort((a, b) => a.idx - b.idx)
    // Uso de CPU: /proc/stat cada 2 s, solo si algun hueco lo muestra.
    property int usoCpu: 0
    property var cpuAntes: null
    Process {
        id: lecturaCpu
        command: ["head", "-1", "/proc/stat"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = text.trim().split(/\s+/).slice(1).map(Number);
                const total = n.reduce((a, b) => a + b, 0), libre = n[3] + (n[4] || 0);
                if (win.cpuAntes) {
                    const dt = total - win.cpuAntes[0];
                    if (dt > 0) win.usoCpu = Math.round(100 * (1 - (libre - win.cpuAntes[1]) / dt));
                }
                win.cpuAntes = [total, libre];
            }
        }
    }
    Timer { interval: 2000; repeat: true; triggeredOnStart: true; running: Estilo.ladoDe("cpu") !== ""; onTriggered: lecturaCpu.running = true }

    // RAM en uso y velocidad de descarga: cada 2 s, solo si algun hueco los muestra.
    property int usoRam: 0
    property string red: ""
    property var redAntes: null
    Process {
        id: lecturaRamRed
        command: ["sh", "-c", "grep -E '^(MemTotal|MemAvailable):' /proc/meminfo; echo ---; tail -n +3 /proc/net/dev"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [mem, net] = text.split("---");
                const kb = k => Number((mem.match(new RegExp(k + ":\\s+(\\d+)")) || [0, 0])[1]);
                if (kb("MemTotal") > 0) win.usoRam = Math.round(100 * (1 - kb("MemAvailable") / kb("MemTotal")));
                let rx = 0;
                for (const l of net.trim().split("\n")) {
                    const [nombre, datos] = l.split(":");
                    if (!datos || /^(lo|veth|docker|br-|virbr)/.test(nombre.trim())) continue;   // sin las virtuales: contarian doble
                    rx += Number(datos.trim().split(/\s+/)[0]);
                }
                const ahora = Date.now();
                if (win.redAntes) {
                    const bps = Math.max(0, (rx - win.redAntes[0]) / ((ahora - win.redAntes[1]) / 1000));
                    win.red = bps >= 1e6 ? (bps / 1e6).toFixed(1) + " MB/s" : Math.round(bps / 1e3) + " KB/s";
                }
                win.redAntes = [rx, ahora];
            }
        }
    }
    Timer { interval: 2000; repeat: true; triggeredOnStart: true; running: Estilo.ladoDe("ram") !== "" || Estilo.ladoDe("red") !== ""; onTriggered: lecturaRamRed.running = true }

    // Clima de afuera (wttr.in ubica por la IP): cada 30 min, solo si algun hueco lo muestra.
    property var clima: ({ temp: "", icono: "partly_cloudy_day" })
    Process {
        id: lecturaClima
        command: ["curl", "-sf", "--max-time", "10", "https://wttr.in/?format=%t|%x&m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [t, x] = text.trim().split("|");
                if (!t || !/°/.test(t)) return;
                const icono = { "o": "clear_day", "m": "partly_cloudy_day", "mm": "cloud", "mmm": "cloud", "=": "foggy",
                                "/": "rainy", "//": "rainy", "///": "rainy", ".": "rainy", "x": "weather_mix",
                                "*": "weather_snowy", "**": "weather_snowy", "*/*": "weather_snowy", "*/": "weather_snowy", "x/": "weather_mix",
                                "/!/": "thunderstorm", "!/": "thunderstorm", "*!*": "thunderstorm" }[x] || "partly_cloudy_day";
                win.clima = { temp: t.replace("+", "").replace("C", ""), icono: icono };
            }
        }
    }
    // Sin dato todavia (la red no estaba al entrar), reintenta cada minuto.
    Timer { interval: win.clima.temp ? 1800000 : 60000; repeat: true; triggeredOnStart: true; running: Estilo.ladoDe("clima") !== ""; onTriggered: lecturaClima.running = true }

    // Micrófono silenciado (el widget solo sale entonces).
    PwObjectTracker { objects: [Pipewire.defaultAudioSource] }
    readonly property bool micMudo: !!Pipewire.defaultAudioSource?.audio?.muted
    // Bateria de lo conectado por Bluetooth (audifonos) o de un mando/raton que UPower vea.
    readonly property var bateriaExterna: {
        for (const d of Bluetooth.devices.values)
            if (d.connected && d.batteryAvailable)
                return { pct: Math.round(d.battery * 100), icono: /audio|head/.test(d.icon) ? "headphones" : /game|joy/.test(d.icon) ? "sports_esports" : "bluetooth" };
        for (const d of UPower.devices.values) {
            if (d.isLaptopBattery || !d.isPresent || d.percentage <= 0) continue;
            return { pct: Math.round(d.percentage > 1 ? d.percentage : d.percentage * 100), icono: /game|joy/i.test(d.model) ? "sports_esports" : "mouse" };
        }
        return null;
    }

    Process {
        id: temperaturas
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name) in k10temp|coretemp|zenpower) cat $h/temp1_input;; esac; done | head -1; " +
                              "nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [c, g] = text.trim().split("\n").map(Number);
                const cpu = (c || 0) / 1000, gpu = g || 0, max = Math.max(cpu, gpu);
                win.temperatura = Math.round(max);
                if (max > Estilo.valor("avisoGrados") && !win.calienteAvisado) {
                    win.calienteAvisado = true;
                    win.avisar({ tipo: "temperatura", texto: (gpu >= cpu ? "GPU " : "CPU ") + Math.round(max) + " °C", ms: 4000 });
                } else if (max < Estilo.valor("avisoGrados") - 5) win.calienteAvisado = false;
            }
        }
    }
    Timer { interval: 5000; repeat: true; running: true; onTriggered: temperaturas.running = true }

    // Bateria baja de mandos, audifonos o ratones (UPower, no la de la laptop): avisa al bajar
    // de 20 %, una vez hasta que pase de 30 %.
    property var bateriasAvisadas: ({})
    Instantiator {
        model: UPower.devices
        delegate: Connections {
            required property var modelData
            target: modelData
            function onPercentageChanged() { win.revisarBateria(modelData) }
        }
    }
    function revisarBateria(d) {
        if (d.isLaptopBattery || !d.isPresent) return;
        const p = d.percentage > 1 ? d.percentage : d.percentage * 100;   // ponytail: 0..1 o 0..100 segun version de Quickshell
        if (p <= 20 && !bateriasAvisadas[d.nativePath]) {
            bateriasAvisadas[d.nativePath] = true;
            avisar({ tipo: "bateria", nombre: d.model || "Dispositivo", bateria: Math.round(p), ms: 4500 });
        } else if (p > 30) delete bateriasAvisadas[d.nativePath];
    }

    // Cambio de salida de audio. Si acaba de conectarse un Bluetooth, ese aviso ya lo dice.
    readonly property var salidaAudio: Pipewire.defaultAudioSink
    onSalidaAudioChanged: if (listo && salidaAudio && Date.now() - ultimoBtMs > 4000) avisoSalida.restart()
    Timer {
        id: avisoSalida; interval: 600
        onTriggered: if (win.salidaAudio) win.avisar({ tipo: "salida", nombre: win.salidaAudio.description || win.salidaAudio.nickname || win.salidaAudio.name })
    }

    // El fin del temporizador lo manda la raiz
    Connections {
        target: win.raiz
        function onTemporizadorTerminado() { win.avisar({ tipo: "temporizador", ms: 5000 }); }
        // Super+Alt+F: sale en la isla del monitor de ese escritorio. Pulsar de nuevo reemplaza el
        // aviso en vez de ponerlo en fila.
        function onModoCambiado(flotante, salida, numero) {
            if (win.screen && salida && win.screen.name !== salida) return;
            const a = { tipo: "modo", flotante: flotante, numero: numero, ms: 1500 };
            win.colaAvisos = win.colaAvisos.filter(x => x.tipo !== "modo");
            if (win.aviso?.tipo === "modo") { win.aviso = a; finAviso.interval = 1500; finAviso.restart(); }
            else win.avisar(a);
        }
    }

    // ---------------- Avisos (contenido) ----------------
    // Todos en una linea, del tamaño de la isla pequeña: icono a la izquierda, lo esencial al
    // centro y, si cabe (isla de 300 px o mas), un dato corto a la derecha.
    component AvisoLinea: Item {
        id: al
        default property alias icono: caja.data
        property alias extra: lado.data         // algo que se queda siempre (el boton de Arreglar)
        property string texto
        property string textoCorto: ""          // lo que se lee en la isla pequeña (menos de 200 px)
        readonly property bool angosta: width < 200
        property color tinta: Estilo.texto
        property string dato: ""
        property color tintaDato: Estilo.texto2
        readonly property bool conDato: dato !== "" && width >= 300
        Item { id: caja; x: al.angosta ? 10 : 12; width: 26; height: 26; anchors.verticalCenter: parent.verticalCenter }
        Item { id: lado; anchors { right: parent.right; rightMargin: al.angosta ? 10 : 12; verticalCenter: parent.verticalCenter } width: childrenRect.width; height: childrenRect.height }
        Texto {
            id: textoDato
            visible: al.conDato
            anchors { right: lado.left; rightMargin: lado.width > 0 ? 8 : 4; verticalCenter: parent.verticalCenter }
            text: al.dato; color: al.tintaDato; font.pixelSize: 12
        }
        Texto {
            x: caja.x + caja.width + (al.angosta ? 6 : 8)
            width: (al.conDato ? textoDato.x - 8 : lado.x - (lado.width > 0 ? 8 : 0)) - x
            anchors.verticalCenter: parent.verticalCenter
            horizontalAlignment: Text.AlignHCenter
            text: al.angosta && al.textoCorto ? al.textoCorto : al.texto; color: al.tinta; elide: Text.ElideRight
            font.weight: Font.DemiBold; font.pixelSize: al.angosta ? 13 : 14
            font.family: /^\d/.test(text) ? Estilo.fuenteMono : Estilo.letra   // cifras (bateria) en Geist Mono
        }
    }
    component IconoAviso: Simbolo { anchors.centerIn: parent; font.pixelSize: 20 }

    Component {
        id: avMusica
        AvisoLinea {
            texto: capaAviso.a.titulo; dato: capaAviso.a.artista || ""
            ClippingRectangle {
                anchors.centerIn: parent; width: 24; height: 24; radius: 7; color: Estilo.hover
                Image { anchors.fill: parent; source: capaAviso.a.arte || ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(64, 64) }
            }
        }
    }
    // qs -p ~/.config/quickshell/isla ipc call gota_HDMI-A-1 abrir | preguntar "texto" | pestana acciones
    IpcHandler {
        target: "gota_" + (win.screen ? win.screen.name : "")
        function abrir(): void { win.conGota = true; win.fijada = true; }
        function pestana(p: string): void { win.conGota = false; win.pestana = p; win.fijada = true; win.vistaIsla = p === "widgets" ? "widgets" : "musica"; }
        function vista(v: string): void { win.vistaAcciones = v; }
        // Para probar: ... ipc call gota_HDMI-A-1 calendario   (otra vez lo cierra)
        function calendario(): void { win.conGota = false; win.fijada = true; win.calendario = !win.calendario; }
        function cerrar(): void { win.conGota = false; win.fijada = false; win.encima = false; }
        function preguntar(texto: string): void { abrir(); Cerebro.preguntar(texto); }
        function elegirColor(): void { tomarColor.running = true; }
        function avisoBt(nombre: string, bateria: int): void { win.avisar({ tipo: "bt", nombre: nombre, bateria: bateria }); }
        function avisoMusica(titulo: string, artista: string): void { win.avisar({ tipo: "musica", titulo: titulo, artista: artista, arte: "" }); }
    }
    Connections {
        target: Cerebro
        function onTermino(texto) {
            if (win.expandida && win.conGota) return;
            win.avisar({ tipo: "gota", texto: Cerebro.estado === "plan" ? "Tengo un plan listo. Ábreme para verlo."
                                        : (texto || Cerebro.mensajes.length && Cerebro.mensajes[Cerebro.mensajes.length - 1].texto || "Listo.").split("\n")[0], ms: 6000 });
        }
    }
    Connections {
        target: Cerebro
        function onFallo(clave, titulo, detalle) { win.avisar({ tipo: "fallo", titulo: titulo, detalle: detalle, ms: 12000 }); }
    }
    // Fallo detectado: la Gota confundida, que es y "Arreglar" (le pasa el problema)
    Component {
        id: avFallo
        AvisoLinea {
            texto: capaAviso.a.titulo
            Asistente { anchors.centerIn: parent; width: 26; height: 26; emocion: "confuso" }
            extra: Chip {
                texto: "Arreglar"; blanco: true
                onPulsado: { const a = capaAviso.a; win.siguienteAviso(); win.conGota = true; win.fijada = true; Cerebro.arreglar(a.titulo, a.detalle); }
            }
        }
    }
    Component {
        id: avGota
        AvisoLinea {
            texto: capaAviso.a.texto
            Asistente { anchors.centerIn: parent; width: 26; height: 26; emocion: Cerebro.emocion || "feliz" }
        }
    }
    Component {
        id: avBt
        AvisoLinea {
            texto: capaAviso.a.nombre; textoCorto: capaAviso.a.bateria >= 0 ? capaAviso.a.bateria + " %" : "Conectados"
            dato: capaAviso.a.bateria >= 0 ? capaAviso.a.bateria + " %" : ""; tintaDato: "#7ee28f"
            IconoAviso { text: "headphones" }
        }
    }
    // Captura: un clic en el aviso la abre (TapHandler de "dentro").
    Component {
        id: avCaptura
        AvisoLinea {
            texto: "Captura guardada"; textoCorto: "Lista"; dato: "Copiada"
            ClippingRectangle {
                anchors.centerIn: parent; width: 34; height: 24; radius: 6; color: Estilo.hover
                Image { anchors.fill: parent; source: "file://" + capaAviso.a.ruta; sourceSize.width: 96; fillMode: Image.PreserveAspectCrop; asynchronous: true }
            }
        }
    }
    Component {
        id: avTemp
        AvisoLinea {
            texto: capaAviso.a.texto; textoCorto: (capaAviso.a.texto || "").replace(/^\S+\s/, ""); tinta: Estilo.peligro
            IconoAviso { text: "thermostat"; color: Estilo.peligro }
        }
    }
    Component {
        id: avColor
        AvisoLinea {
            texto: capaAviso.a.hex; dato: "Copiado"
            Rectangle { anchors.centerIn: parent; width: 20; height: 20; radius: 10; color: capaAviso.a.hex; border.color: Estilo.texto3 }
        }
    }
    Component {
        id: avBateria
        AvisoLinea {
            texto: capaAviso.a.nombre; textoCorto: capaAviso.a.bateria + " %"
            dato: capaAviso.a.bateria + " %"; tintaDato: Estilo.peligro
            IconoAviso { text: "battery_alert"; color: Estilo.peligro }
        }
    }
    Component {
        id: avSalida
        AvisoLinea {
            texto: capaAviso.a.nombre
            IconoAviso { text: "volume_up" }
        }
    }
    // Modo del escritorio: pastilla blanca con icono negro si flota, gris si va en fila.
    Component {
        id: avModo
        AvisoLinea {
            texto: capaAviso.a.flotante ? "Flotante" : "En fila"
            dato: capaAviso.a.numero > 0 ? "Escritorio " + capaAviso.a.numero : ""
            Rectangle {
                anchors.centerIn: parent; width: 26; height: 26; radius: 13
                color: capaAviso.a.flotante ? Estilo.texto : Estilo.realce
                Simbolo { anchors.centerIn: parent; text: capaAviso.a.flotante ? "web_asset" : "view_column"; font.pixelSize: 17; color: capaAviso.a.flotante ? Estilo.fondo : Estilo.texto }
            }
        }
    }
    Component {
        id: avTimer
        AvisoLinea {
            texto: "Temporizador terminado"; textoCorto: "Listo"; tinta: "#ff9f0a"
            IconoAviso { text: "alarm"; color: "#ff9f0a" }
        }
    }

    // ---------------- Paginas de la isla expandida ----------------
    // Calendario (clic en la hora): hoy en grande a la izquierda, el mes a la derecha.
    // Las flechas cambian de mes y "Hoy" vuelve al actual. Sin eventos por ahora.
    component PaginaCalendario: Item {
        id: pc
        property bool activa: false
        opacity: activa ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Estilo.t(activa ? 260 : 120) } }
        onActivaChanged: if (activa) desfase = 0
        property int desfase: 0                     // meses desde el actual
        readonly property date hoy: reloj.date
        readonly property date mes: new Date(hoy.getFullYear(), hoy.getMonth() + desfase, 1)
        readonly property bool lunes: Estilo.barra?.semanaLunes ?? true
        readonly property int primerDia: (mes.getDay() + (lunes ? 6 : 0)) % 7
        readonly property int dias: new Date(mes.getFullYear(), mes.getMonth() + 1, 0).getDate()
        function nombre(d, f) { const s = Qt.locale("es_ES").toString(d, f); return s.charAt(0).toUpperCase() + s.slice(1); }

        Rectangle {
            id: hoyGrande
            width: 150; height: parent.height - 6
            radius: 24; color: Estilo.tarjeta
            Column {
                anchors.centerIn: parent
                spacing: 2
                Texto { anchors.horizontalCenter: parent.horizontalCenter; text: pc.hoy.getDate(); font.pixelSize: 56; font.weight: Font.Normal; font.letterSpacing: -2.24; font.family: Estilo.fuenteMono; font.features: { "tnum": 1 } }
                Texto { anchors.horizontalCenter: parent.horizontalCenter; text: pc.nombre(pc.hoy, "dddd"); font.pixelSize: 15; font.weight: Font.DemiBold }
                Texto { anchors.horizontalCenter: parent.horizontalCenter; text: pc.nombre(pc.hoy, "MMMM"); color: Estilo.texto2; font.pixelSize: 12 }
            }
        }

        Item {
            anchors { left: hoyGrande.right; leftMargin: 18; right: parent.right; top: parent.top; bottom: parent.bottom }
            Item {
                id: cabeceraMes
                width: parent.width; height: 30
                Texto { anchors.verticalCenter: parent.verticalCenter; x: 6; text: pc.nombre(pc.mes, "MMMM yyyy"); font.pixelSize: 16; font.weight: Font.DemiBold }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 4
                    BotonMes { icono: "chevron_left"; onPulsado: pc.desfase-- }
                    BotonMes { texto: "Hoy"; apagado: pc.desfase === 0; onPulsado: pc.desfase = 0 }
                    BotonMes { icono: "chevron_right"; onPulsado: pc.desfase++ }
                }
            }
            Grid {
                id: rejillaMes
                anchors { top: cabeceraMes.bottom; topMargin: 6; left: parent.left; right: parent.right }
                columns: 7
                Repeater {
                    model: pc.lunes ? ["L", "M", "X", "J", "V", "S", "D"] : ["D", "L", "M", "X", "J", "V", "S"]
                    Texto { required property string modelData; required property int index; width: rejillaMes.width / 7; height: 24; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                            text: modelData; color: (pc.lunes ? index >= 5 : index === 0 || index === 6) ? Estilo.texto3 : Estilo.texto2; font.pixelSize: 11; font.weight: Font.DemiBold }
                }
                // 42 casillas fijas: el modelo no cambia al pasar de mes, solo lo que dice cada una.
                Repeater {
                    model: 42
                    delegate: Item {
                        required property int index
                        readonly property int dia: index - pc.primerDia + 1
                        readonly property bool valido: dia > 0 && dia <= pc.dias
                        readonly property bool esHoy: valido && pc.desfase === 0 && dia === pc.hoy.getDate()
                        readonly property bool finde: pc.lunes ? index % 7 >= 5 : index % 7 === 0 || index % 7 === 6
                        width: rejillaMes.width / 7; height: 34
                        Rectangle { anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: Estilo.texto; visible: parent.esHoy }
                        Texto {
                            anchors.centerIn: parent; visible: parent.valido; text: parent.dia
                            font.pixelSize: 13; font.family: Estilo.fuenteMono; font.features: { "tnum": 1 }
                            font.weight: parent.esHoy ? Font.DemiBold : Font.Normal
                            color: parent.esHoy ? Estilo.fondo : parent.finde ? Estilo.texto2 : Estilo.texto
                        }
                    }
                }
            }
        }
    }
    component BotonMes: Rectangle {
        id: bm
        property string icono: ""
        property string texto: ""
        property bool apagado: false
        signal pulsado()
        width: texto ? etiqueta.implicitWidth + 18 : 28; height: 26; radius: 13
        color: zonaBm.containsMouse && !apagado ? Estilo.realce : Estilo.hundido
        opacity: apagado ? 0.45 : 1
        scale: zonaBm.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: Estilo.t(140); easing.type: Easing.OutCubic } }
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(120) } }
        Simbolo { anchors.centerIn: parent; visible: !!bm.icono; text: bm.icono; font.pixelSize: 18; color: Estilo.texto }
        Texto { id: etiqueta; anchors.centerIn: parent; visible: !!bm.texto; text: bm.texto; font.pixelSize: 12; font.weight: Font.DemiBold }
        MouseArea { id: zonaBm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!bm.apagado) bm.pulsado() }
    }
    // ---------------- Isla expandida (modo grande) ----------------
    // Rectangulo ancho colgado del borde: encabezado (fecha y hora, cuatro botones; la vista Musica/Widgets
    // se cambia con los puntos de abajo), contenido de la vista y la fila de la Gota. Medidas en px desde el borde de arriba de
    // la isla: el encabezado se centra en y=36, el contenido empieza en y=74.
    component EncabezadoIsla: Item {
        id: enc
        // Izquierda: la Gota, en una pildora (abre la charla)
        Rectangle {
            id: filaGota
            y: 12; height: 26; radius: 13
            width: textoGota.x + textoGota.implicitWidth + 12
            opacity: win.conGota ? 0 : 1; visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Estilo.t(180) } }
            color: zonaGota.containsMouse ? Estilo.realce : Estilo.hundido
            border.width: 1; border.color: Estilo.linea
            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
            Item {
                x: 3; anchors.verticalCenter: parent.verticalCenter
                width: 20; height: 20
                // Halo: solo mientras la Gota responde, y es la unica luz de la isla.
                Rectangle {
                    anchors.centerIn: parent; width: 28; height: 28; radius: 14
                    color: Qt.alpha(Estilo.acento, 0.22)
                    opacity: Cerebro.ocupada ? 1 : 0; visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: Estilo.t(300) } }
                    layer.enabled: visible
                    layer.effect: MultiEffect { blurEnabled: true; blur: 1; blurMax: 20; autoPaddingEnabled: true }
                }
                Rectangle { anchors.fill: parent; radius: 10; color: Estilo.hundido; border.width: 1; border.color: Estilo.linea }
                Asistente {
                    anchors.centerIn: parent; width: 25; height: 25
                    fondoNegro: true
                    emocion: asistenteIsla.emocion
                    visible: win.expandida
                }
            }
            Texto { id: textoGota; x: 29; anchors.verticalCenter: parent.verticalCenter; text: "Gota"; font.pixelSize: 12; font.weight: Font.Medium; color: Estilo.texto2 }
            MouseArea {
                id: zonaGota
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: { win.conGota = true; win.fijada = true; }
            }
        }

        // Fecha corta, a la izquierda de la hora (la hora la pinta la fila de arriba, al centro)
        Texto {
            anchors.right: parent.horizontalCenter; anchors.rightMargin: win.horaTexto.implicitWidth / 2 + 12
            y: 25 - height / 2 + 1
            text: Qt.locale("es_MX").toString(new Date(), "ddd d MMM").replace(/\./g, "")
            color: Estilo.texto2; font.pixelSize: 13
        }

        // Derecha: cuatro botones de icono (o, con la Gota, la cancion en una linea)
        Row {
            id: botonesCab
            anchors.right: parent.right; y: 12
            spacing: 4
            opacity: win.conGota ? 0 : 1; visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Estilo.t(180) } }
            Item {
                visible: win.raiz.grabando; anchors.verticalCenter: parent.verticalCenter
                width: tGrab.width + 6; height: tGrab.height
                TextoVivo { id: tGrab; text: win.mmss(win.raiz.segundosGrabando); color: Estilo.peligro; font.pixelSize: 13; font.family: Estilo.fuenteMono }
            }
            BotonCab { icono: "screenshot_region"; tip: "Capturar zona"
                       onPulsado: { win.cerrarIsla(); win.hacer(["sh", "-c", "sleep 0.5; qs -p '" + Estilo.carpeta + "' ipc call captura abrir zona"]); } }
            BotonCab { icono: "fullscreen"; tip: "Capturar pantalla"
                       onPulsado: { win.cerrarIsla(); win.hacer(["sh", "-c", "sleep 0.6; niri msg action screenshot-screen"]); } }
            BotonCab { icono: "radio_button_checked"; tip: win.raiz.grabando ? "Detener grabación" : "Grabar pantalla"; rojo: win.raiz.grabando
                       onPulsado: { if (!win.raiz.grabando) win.cerrarIsla(); win.raiz.alternarGrabacion(); } }
            BotonCab { icono: "colorize"; tip: "Obtener color"
                       onPulsado: { win.cerrarIsla(); tomarColor.running = true; } }
        }
        Row {
            anchors.right: parent.right; y: 25 - height / 2 + 1
            spacing: 8
            opacity: win.conGota && win.musica ? 1 : 0; visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Estilo.t(180) } }
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: win.musica && win.musica.isPlaying ? Estilo.texto2 : Estilo.texto3 }
            TextoVivo {
                anchors.verticalCenter: parent.verticalCenter
                limite: 150
                text: win.musica ? [win.musica.trackTitle || win.musica.identity, win.musica.trackArtist].filter(s => s).join(" · ") : ""
                color: Estilo.texto2; font.pixelSize: 13
            }
        }
    }
    component BotonCab: Rectangle {
        id: bcab
        property string icono
        property string tip
        property bool rojo: false
        signal pulsado()
        width: 26; height: 26; radius: 13
        color: zcab.containsMouse ? Estilo.hover : Estilo.nada
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        scale: zcab.pressed ? 0.92 : 1
        Behavior on scale { NumberAnimation { duration: Estilo.t(120) } }
        Simbolo { anchors.centerIn: parent; text: bcab.icono; font.pixelSize: 15; color: bcab.rojo ? Estilo.peligro : zcab.containsMouse ? Estilo.texto : Estilo.texto2 }
        MouseArea { id: zcab; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bcab.pulsado() }
        Timer { id: esperaTip; interval: 450; running: zcab.containsMouse }
        Rectangle {
            visible: opacity > 0.01; opacity: zcab.containsMouse && !esperaTip.running ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Estilo.t(120) } }
            x: bcab.width - width; y: bcab.height + 4; z: 20
            width: textoTip.implicitWidth + 18; height: 26; radius: 9
            color: Estilo.tarjeta; border.width: 1; border.color: Estilo.linea
            Texto { id: textoTip; anchors.centerIn: parent; text: bcab.tip; font.pixelSize: 12; color: Estilo.texto }
        }
    }

    // Progreso: tiempo que va, barra de 4 px (con busqueda si el reproductor deja) y lo que falta
    component BarraProgreso: Item {
        id: bp
        property var r
        height: 16
        readonly property real largo: r && r.length > 0 ? r.length : 0
        property real arrastre: -1
        readonly property real fraccion: arrastre >= 0 ? arrastre : largo > 0 ? Math.min(1, r.position / largo) : 0
        Texto { id: tIzq; width: 40; anchors.verticalCenter: parent.verticalCenter; text: bp.r ? win.mmss(bp.fraccion * bp.largo) : ""
                color: Estilo.texto3; font.pixelSize: 11; font.family: Estilo.fuenteMono; font.features: { "tnum": 1 } }
        Item {
            id: pista
            x: tIzq.width + 8; width: parent.width - tIzq.width - tDer.width - 16; height: parent.height
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 3; radius: 1.5; color: Estilo.linea }
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * bp.fraccion; height: 3; radius: 1.5; color: Estilo.acento }
            MouseArea {
                cursorShape: Qt.PointingHandCursor
                anchors.fill: parent; anchors.margins: -4
                enabled: bp.r && bp.r.canSeek && bp.largo > 0
                function mover(m) { bp.arrastre = Math.max(0, Math.min(1, (m.x - 4) / pista.width)); }
                onPressed: m => mover(m)
                onPositionChanged: m => { if (pressed) mover(m); }
                onReleased: { bp.r.position = bp.arrastre * bp.largo; bp.arrastre = -1; }
            }
        }
        Texto { id: tDer; width: 46; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight
                text: bp.largo > 0 ? "-" + win.mmss(bp.largo - bp.fraccion * bp.largo) : ""
                color: Estilo.texto3; font.pixelSize: 11; font.family: Estilo.fuenteMono; font.features: { "tnum": 1 } }
    }
    // Aleatorio, anterior, play/pausa (circulo de acento de 46), siguiente y repetir
    component FilaControles: Row {
        id: fc
        property var r
        spacing: 8
        BotonCtl { visible: false; icono: "shuffle"; tam: 26; tenue: true; activo: !!(fc.r && fc.r.shuffle); anchors.verticalCenter: parent.verticalCenter
                   onPulsado: if (fc.r && fc.r.shuffleSupported) fc.r.shuffle = !fc.r.shuffle }
        BotonCtl { icono: "skip_previous"; tam: 30; anchors.verticalCenter: parent.verticalCenter; onPulsado: fc.r.previous() }
        BotonCtl { icono: fc.r && fc.r.isPlaying ? "pause" : "play_arrow"; tam: 34; lleno: true; anchors.verticalCenter: parent.verticalCenter; onPulsado: fc.r.togglePlaying() }
        BotonCtl { icono: "skip_next"; tam: 30; anchors.verticalCenter: parent.verticalCenter; onPulsado: fc.r.next() }
        BotonCtl { visible: false; icono: "repeat"; tam: 26; tenue: true; activo: !!(fc.r && fc.r.loopState !== MprisLoopState.None); anchors.verticalCenter: parent.verticalCenter
                   onPulsado: if (fc.r && fc.r.loopSupported) fc.r.loopState = fc.r.loopState === MprisLoopState.None ? MprisLoopState.Playlist : MprisLoopState.None }
    }
    // Boton de "Mostrar letra": marcado mientras la letra se ve, apagado si la cancion no tiene
    component BotonLetra: Rectangle {
        id: bl
        property bool activo: false
        property bool habil: true
        signal pulsado()
        width: 28; height: 28; radius: 9
        color: bl.activo ? Estilo.hover : zl.containsMouse && bl.habil ? Estilo.hover : Estilo.tarjeta
        opacity: bl.habil ? 1 : 0.35
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        Simbolo { anchors.centerIn: parent; text: "lyrics"; font.pixelSize: 16; color: bl.activo ? Estilo.texto : Estilo.texto2 }
        MouseArea { id: zl; anchors.fill: parent; hoverEnabled: true; enabled: bl.habil; cursorShape: Qt.PointingHandCursor; onClicked: bl.pulsado() }
    }
    // Caratula: un clic lleva a la ventana de la app que suena
    component CaratulaIsla: ClippingRectangle {
        id: cai
        property var r
        color: Estilo.tarjeta
        Simbolo { anchors.centerIn: parent; text: "music_note"; font.pixelSize: cai.width * 0.3; color: Estilo.texto3; visible: !cai.r || !cai.r.trackArtUrl }
        Image { anchors.fill: parent; source: cai.r ? cai.r.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(240, 240) }
        MouseArea {
            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
            onClicked: Quickshell.execDetached(["sh", "-c",
                "id=$(niri msg -j windows | jq -r --arg k \"$1\" '[.[] | select(.app_id | ascii_downcase | contains($k))][0].id // empty'); " +
                "[ -n \"$id\" ] && niri msg action focus-window --id \"$id\"", "sh", cai.r ? (cai.r.identity || "").toLowerCase() : ""])
        }
    }

    component CuerpoNuevo: Item {
        id: cn
        readonly property var r: win.musica
        readonly property bool hayMusica: !!r
        readonly property bool hayLetra: hayMusica && letra.length > 0 && Estilo.valor("musicaLetra")
        readonly property bool letraOn: hayLetra && win.letraVisible
        Binding { target: win; property: "modoLetra"; value: cn.letraOn && cn.enMusica }
        readonly property bool enMusica: win.vistaIsla === "musica"
        // Alto del contenido: lo que pide la vista. Sin musica se encoge a la altura de su recuadro.
        readonly property real y0: 44
        property real contenidoH: !enMusica ? 104 : !hayMusica ? 56 : letraOn ? 162 : 128
        readonly property real filaY: y0 + contenidoH + 14      // puntos de pagina
        readonly property real alto: filaY + 6 + 10
        implicitHeight: alto
        Behavior on contenidoH { enabled: win.expandida && cuerpo.aparece > 0.99; NumberAnimation { duration: Estilo.t(420); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }

        // Posicion fresca mientras se ve (la letra la necesita al cuarto de segundo).
        Timer { interval: 250; repeat: true; running: win.expandida && cn.r && cn.r.isPlaying; onTriggered: cn.r.positionChanged() }

        // ---- Letra sincronizada: letra.sh prueba LRCLIB y, si no esta, NetEase ----
        property var letra: []                  // [[segundos, linea], ...]
        property string letraDe: ""
        readonly property string cancion: r && r.trackTitle ? r.trackTitle + "|" + (r.trackArtist || "") : ""
        readonly property int lineaActual: {
            let i = -1;
            const pos = r ? r.position + 0.3 : 0;
            for (let k = 0; k < letra.length && letra[k][0] <= pos; k++) i = k;
            return i;
        }
        readonly property string fuentes: Estilo.valor("musicaLetra") + "|" + Estilo.valor("letraNetease")
        onFuentesChanged: { letraDe = ""; letra = []; buscarLetra(); }
        function buscarLetra() {
            if (!win.expandida || !Estilo.valor("musicaLetra") || !cancion || cancion === letraDe || buscador.running) return;
            letraDe = cancion; letra = [];
            buscador.command = [Estilo.carpeta + "/letra.sh", r.trackTitle, r.trackArtist || "", String(Math.round(r.length || 0)), Estilo.valor("letraNetease") ? "1" : "0"];
            buscador.running = true;
        }
        onCancionChanged: buscarLetra()
        Connections { target: win; function onExpandidaChanged() { cn.buscarLetra(); } }
        Process {
            id: buscador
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
                    cn.letra = out;
                }
            }
            onExited: if (cn.cancion !== cn.letraDe) cn.buscarLetra()
        }

        // ---- Datos de los widgets (solo se piden con la vista Widgets abierta) ----
        readonly property bool midiendo: win.expandida && !enMusica

        // =================== Vista Musica ===================
        Item {
            id: vMusica
            y: cn.y0; width: parent.width; height: cn.contenidoH
            opacity: cn.enMusica ? 1 : 0; visible: opacity > 0.01
            Behavior on opacity { enabled: cuerpo.aparece > 0.99; NumberAnimation { duration: Estilo.t(240); easing.type: Easing.OutCubic } }
            transform: Translate { y: (1 - vMusica.opacity) * 8 }

            // ---- Con reproductor ----
            Item {
                id: repro
                anchors.fill: parent
                opacity: cn.hayMusica ? 1 : 0; visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: Estilo.t(180) } }

                // Columna del reproductor: a todo el ancho, o de 360 px cuando se muestra la letra
                Item {
                    id: columna
                    width: cn.letraOn ? 250 : repro.width; height: parent.height
                    Behavior on width { NumberAnimation { duration: Estilo.t(460); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }

                    // Sin letra: caratula de 108, titulo, progreso y controles a su derecha
                    Item {
                        id: plano
                        width: parent.width; height: parent.height
                        opacity: cn.letraOn ? 0 : 1; visible: opacity > 0.01
                        Behavior on opacity { NumberAnimation { duration: Estilo.t(180) } }
                        CaratulaIsla { id: caratulaPlano; r: cn.r; width: 64; height: 64; radius: 12 }
                        Column {
                            x: 80; anchors.verticalCenter: caratulaPlano.verticalCenter; width: parent.width - 80 - 16
                            TextoVivo { limite: parent.width; text: cn.r ? (cn.r.trackTitle || cn.r.identity) : ""; font.pixelSize: 17; font.weight: Font.DemiBold; }
                            Texto { width: parent.width; topPadding: 2; text: cn.r ? [cn.r.trackArtist, cn.r.trackAlbum].filter(s => s).join(" · ") || cn.r.identity : ""
                                    color: Estilo.texto2; font.pixelSize: 13; elide: Text.ElideRight }
                        }
                        BarraProgreso { r: cn.r; y: 74; width: parent.width }
                        BotonLetra { x: 0; y: 99; activo: cn.letraOn; habil: cn.hayLetra; onPulsado: Estilo.poner("islaLetraVisible", !win.letraVisible) }
                        Item {
                            y: 96; width: parent.width; height: 34
                            FilaControles { r: cn.r; anchors.centerIn: parent }
                        }
                    }

                    // Con letra: columna compacta (caratula de 72, titulo, progreso, controles)
                    Item {
                        id: compacto
                        width: parent.width; height: parent.height
                        opacity: cn.letraOn ? 1 : 0; visible: opacity > 0.01
                        Behavior on opacity { NumberAnimation { duration: Estilo.t(180) } }
                        CaratulaIsla { id: caratulaCompacta; r: cn.r; width: 84; height: 84; radius: 14 }
                        Column {
                            x: 96; anchors.verticalCenter: caratulaCompacta.verticalCenter; width: parent.width - 96
                            TextoVivo { limite: parent.width; text: cn.r ? (cn.r.trackTitle || cn.r.identity) : ""; font.pixelSize: 15; font.weight: Font.DemiBold; }
                            Texto { width: parent.width; topPadding: 2; text: cn.r ? [cn.r.trackArtist, cn.r.trackAlbum].filter(s => s).join(" · ") || cn.r.identity : ""
                                    color: Estilo.texto2; font.pixelSize: 12; elide: Text.ElideRight }
                        }
                        BarraProgreso { r: cn.r; y: 96; width: parent.width }
                        BotonLetra { y: 125; activo: cn.letraOn; habil: cn.hayLetra; onPulsado: Estilo.poner("islaLetraVisible", !win.letraVisible) }
                        // Controles centrados en toda la columna (el boton de letra queda a la izquierda)
                        Item {
                            y: 122; width: parent.width; height: 34
                            FilaControles { r: cn.r; anchors.centerIn: parent }
                        }
                    }
                }

                // Separador y letra: 5 lineas, la actual grande y las demas en dos niveles de gris
                Rectangle {
                    x: 265; y: 0; width: 1; height: parent.height; color: Estilo.linea
                    opacity: cn.letraOn ? 1 : 0; visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: Estilo.t(180) } }
                }
                // Letra al estilo de Apple Music: la que suena al centro, grande y blanca; las que pasaron
                // arriba y las que vienen abajo, tenues y desenfocadas, mas cuanto mas lejos. Arriba y abajo
                // se funden con el fondo. Al cambiar, las lineas suben en ola, de arriba hacia abajo.
                // Un clic en una linea salta a ese momento.
                Item {
                    id: zonaLetra
                    // Mas grande que el texto (16 px a cada lado, 12 arriba y abajo): el desenfoque se
                    // esparce y no debe cortarse contra el borde del recuadro.
                    x: 268; y: -12; width: parent.width - 268; height: parent.height + 24
                    readonly property real margen: 16
                    opacity: cn.letraOn ? 1 : 0; visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: Estilo.t(240) } }
                    // Fundido de arriba y abajo: la letra se pierde en el fondo en vez de cortarse
                    layer.enabled: visible
                    // OpacityMask y no MultiEffect: la mascara de MultiEffect es casi de todo o nada y dejaba
                    // un corte recto donde terminaba; esta multiplica por la transparencia del degradado.
                    layer.effect: GE.OpacityMask { maskSource: fundidoLetra }
                    Rectangle {
                        id: fundidoLetra
                        anchors.fill: parent; visible: false; layer.enabled: true
                        gradient: Gradient {
                            GradientStop { position: 0; color: "transparent" }
                            GradientStop { position: 0.3; color: "white" }
                            GradientStop { position: 0.7; color: "white" }
                            GradientStop { position: 1; color: "transparent" }
                        }
                    }
                    readonly property real separacion: 10
                    // Alto de cada linea (las largas ocupan dos renglones): la posicion se suma desde la actual,
                    // que queda centrada a lo alto.
                    property var alturas: []
                    function posicion(i) {
                        const c = Math.max(0, cn.lineaActual), h = k => (alturas[k] || 22) + separacion;
                        let y = (height - (alturas[c] || 22)) / 2;
                        if (i >= c) for (let k = c; k < i; k++) y += h(k);
                        else for (let k = i; k < c; k++) y -= h(k);
                        return y;
                    }
                    // Al cambiar de cancion las alturas viejas (de otra letra) descuadraban las posiciones:
                    // se vuelven a medir de las lineas nuevas.
                    function medir() { const a = []; for (let k = 0; k < cn.letra.length; k++) { const it = repLetra.itemAt(k); a[k] = it ? it.height : 22; } alturas = a; }
                    Connections { target: cn; function onLetraChanged() { Qt.callLater(zonaLetra.medir); } }
                    Repeater {
                        id: repLetra
                        model: cn.letra.length
                        delegate: Item {
                            id: linea
                            required property int index
                            readonly property int distancia: index - cn.lineaActual
                            readonly property bool cerca: distancia >= -3 && distancia <= 3
                            visible: cerca && opacity > 0.01
                            x: zonaLetra.margen; width: zonaLetra.width - zonaLetra.margen - 18 - 16; height: textoLinea.height
                            y: zonaLetra.posicion(index)
                            opacity: distancia === 0 ? 1 : Math.max(0.35, 0.75 - 0.2 * (Math.abs(distancia) - 1))
                            scale: distancia === 0 ? 1 : 0.94
                            transformOrigin: Item.Left
                            // Ola: primero se mueven las de arriba, cada una 45 ms despues de la anterior
                            Behavior on y {
                                SequentialAnimation {
                                    PauseAnimation { duration: Estilo.t(Math.max(0, linea.distancia + 3) * 45) }
                                    NumberAnimation { duration: Estilo.t(720); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos }
                                }
                            }
                            Behavior on opacity { NumberAnimation { duration: Estilo.t(560); easing.type: Easing.OutCubic } }
                            Behavior on scale { NumberAnimation { duration: Estilo.t(720); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                            Texto {
                                id: textoLinea
                                width: parent.width
                                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                                lineHeight: 0.95
                                text: cn.letra[linea.index][1]
                                color: Estilo.texto
                                font.pixelSize: 18; font.weight: Font.Bold; font.letterSpacing: -0.4
                                onHeightChanged: { const a = zonaLetra.alturas.slice(); a[linea.index] = height; zonaLetra.alturas = a; }
                                opacity: linea.distancia === 0 ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: Estilo.t(560); easing.type: Easing.OutCubic } }
                            }
                            // Copia desenfocada (gaussiano de verdad, radio fijo): se funde con la nitida al
                            // entrar o salir de la linea que suena, asi el desenfoque nunca se recalcula.
                            Texto {
                                width: parent.width
                                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                                lineHeight: 0.95
                                text: textoLinea.text
                                color: Estilo.texto
                                font: textoLinea.font
                                opacity: 1 - textoLinea.opacity
                                layer.enabled: linea.visible && opacity > 0.01
                                layer.effect: GE.GaussianBlur { radius: 9; samples: 19; transparentBorder: true }
                            }
                            MouseArea {
                                anchors.fill: parent
                                enabled: !!(cn.r && cn.r.canSeek)
                                cursorShape: Qt.PointingHandCursor
                                onClicked: cn.r.position = cn.letra[linea.index][0]
                            }
                        }
                    }
                }
            }

            // ---- Sin reproductor ----
            Item {
                anchors.fill: parent
                opacity: cn.hayMusica ? 0 : 1; visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: Estilo.t(180) } }
                Rectangle {
                    id: recuadroNota
                    width: 56; height: 56; radius: 9; color: Estilo.tarjeta
                    Simbolo { anchors.centerIn: parent; text: "music_note"; font.pixelSize: 22; color: Estilo.texto3 }
                }
                Column {
                    x: 70; anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Texto { text: "Nada sonando"; font.pixelSize: 15; font.weight: Font.DemiBold }
                    Texto { text: "Elige algo para escuchar y aparecerá aquí."; color: Estilo.texto2; font.pixelSize: 12 }
                }
                Rectangle {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    width: filaAbrir.implicitWidth + 28; height: 30; radius: 15
                    color: zAbrir.containsMouse ? Estilo.hover : Estilo.tarjeta
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                    Row {
                        id: filaAbrir
                        anchors.centerIn: parent; spacing: 10
                        Simbolo { text: "play_arrow"; font.pixelSize: 18; anchors.verticalCenter: parent.verticalCenter }
                        Texto { text: "Abrir reproductor"; font.pixelSize: 12; font.weight: Font.Medium; anchors.verticalCenter: parent.verticalCenter }
                    }
                    MouseArea {
                        id: zAbrir; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        // El reproductor predeterminado de audio del sistema
                        onClicked: { win.cerrarIsla(); win.hacer(["sh", "-c", "f=$(xdg-mime query default audio/mpeg); [ -n \"$f\" ] && exec gtk-launch \"${f%.desktop}\""]); }
                    }
                }
            }
        }

        // =================== Vista Widgets (estilo iOS) ===================
        Row {
            id: vWidgets
            y: cn.y0; width: parent.width; height: 104
            spacing: 8
            opacity: cn.enMusica ? 0 : 1; visible: opacity > 0.01
            Behavior on opacity { enabled: cuerpo.aparece > 0.99; NumberAnimation { duration: Estilo.t(240); easing.type: Easing.OutCubic } }
            transform: Translate { y: (1 - vWidgets.opacity) * 8 }
            // En 440 px: el calendario necesita lo mas (fecha + cuadro de tres semanas), el clima lo menos.
            // Como los widgets iOS del escritorio (copia de jaxparrow07) en solido, a la medida de la isla:
            // mismos colores, letra SF e iconos del clima. Datos.isla hace que Datos los alimente mientras se ven.
            TemaIos { id: temaIsla; material: "solido"; aspecto: "oscuro" }
            Binding { target: Datos; property: "isla"; value: cn.midiendo }
            TarjetaClima { ios: temaIsla; width: 120; height: parent.height }
            TarjetaCalendario { ios: temaIsla; width: 168; height: parent.height }
            TarjetaEquipo { ios: temaIsla; width: vWidgets.width - 120 - 168 - 2 * vWidgets.spacing; height: parent.height }
        }

        // =================== Puntos de pagina: la vista activa es la pildora ===================
        Row {
            id: puntos
            anchors.horizontalCenter: parent.horizontalCenter
            y: cn.filaY; spacing: 6
            Repeater {
                model: ["musica", "widgets"]
                delegate: Rectangle {
                    id: punto
                    required property string modelData
                    readonly property bool activo: win.vistaIsla === modelData
                    width: activo ? 20 : 6; height: 6; radius: 3
                    color: activo ? Estilo.texto : Qt.alpha(Estilo.texto, 0.25)
                    Behavior on width { NumberAnimation { duration: Estilo.t(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(200) } }
                    MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: win.elegirVista(punto.modelData) }
                }
            }
        }
        // Flechas < > en el margen de la isla: llevan a la otra vista (en Musica solo >, en Widgets solo <).
        Repeater {
            model: ["widgets", "musica"]
            delegate: Item {
                id: flecha
                required property string modelData
                required property int index
                readonly property bool derecha: index === 0
                readonly property bool aqui: win.vistaIsla !== modelData
                x: derecha ? cn.width - 6 : -17; y: cn.y0 + cn.contenidoH / 2 - 14
                width: 16; height: 28
                opacity: aqui ? 1 : 0; visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: Estilo.t(200) } }
                Simbolo {
                    anchors.centerIn: parent
                    text: flecha.derecha ? "chevron_right" : "chevron_left"
                    font.pixelSize: 18
                    color: zFlecha.containsMouse ? Estilo.texto : Estilo.texto3
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                }
                MouseArea { id: zFlecha; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.elegirVista(flecha.modelData) }
            }
        }
        // La rueda del mouse sobre la isla pasa de una vista a otra (un paso cada 350 ms).
        WheelHandler {
            onWheel: e => {
                if (cambioVista.running) return;
                const v = e.angleDelta.y < 0 ? "widgets" : "musica";
                if (v !== win.vistaIsla) { win.elegirVista(v); cambioVista.start(); }
            }
        }
        Timer { id: cambioVista; interval: 350 }
    }

    // ---------------- Widgets estilo iOS (modo oscuro; colores del sistema de iOS, letra Inter) ----------------
    component TextoIos: Text {
        color: "#ffffff"
        font { family: Ios.letra; pixelSize: 13 }
    }
    // Clima: degradado segun el tiempo e icono de Apple a color, como el widget iOS en solido.
    component TarjetaClima: Rectangle {
        id: tcl
        property var ios
        readonly property var d: Datos.clima
        readonly property var g: tcl.ios.climaDegradados[d ? Datos.categoriaClima(d.codigo, d.noche) : "clear"]
        radius: 18; color: "transparent"
        IOS.Tarjeta { ios: tcl.ios; anchors.fill: parent; solido: tcl.g[0]; solidoAbajo: tcl.g[1] }
        Row {
            x: 12; y: 10; spacing: 3
            TextoIos { width: Math.min(implicitWidth, tcl.width - 24 - 34); elide: Text.ElideRight; text: tcl.d ? tcl.d.ciudad : "Clima"; font.pixelSize: 12; font.weight: Font.Medium }
            Image { visible: !!tcl.d; anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; source: tcl.ios.recurso("clima/location.png"); smooth: true; mipmap: true }
        }
        TextoIos { x: 11; y: 24; text: tcl.d ? tcl.d.temp + "°" : "--°"; font.pixelSize: 34; font.weight: Font.Thin }
        Image {
            anchors { right: parent.right; rightMargin: 10; top: parent.top; topMargin: 9 }
            width: 26; height: 26; fillMode: Image.PreserveAspectFit; smooth: true; mipmap: true
            source: tcl.ios.recurso("clima/" + tcl.ios.climaIconos + "/" + (tcl.d ? Datos.iconoApple(tcl.d.codigo, tcl.d.noche) : "cloudy") + ".png")
        }
        Column {
            x: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 10
            TextoIos { width: tcl.width - 24; elide: Text.ElideRight; text: tcl.d ? tcl.d.estado : "Sin datos"; font.pixelSize: 11; font.weight: Font.DemiBold }
            TextoIos { text: tcl.d ? "M:" + tcl.d.max + "°  m:" + tcl.d.min + "°" : ""; font.pixelSize: 10; color: "#d9ffffff" }
        }
    }
    component TarjetaCalendario: Rectangle {
        id: tca
        property var ios
        radius: 18; color: "transparent"
        IOS.Tarjeta { ios: tca.ios; anchors.fill: parent }
        SystemClock { id: relojCal; precision: SystemClock.Minutes }
        readonly property date hoy: relojCal.date
        readonly property bool lunes: Estilo.barra?.semanaLunes ?? true
        readonly property int atras: (hoy.getDay() + (lunes ? 6 : 0)) % 7       // dias desde el inicio de su semana
        readonly property date inicio: new Date(hoy.getFullYear(), hoy.getMonth(), hoy.getDate() - atras - 7)
        function mayus(s) { return s.toUpperCase(); }
        Column {
            x: 12; y: 10; spacing: 0
            TextoIos { text: tca.mayus(Qt.locale("es_MX").toString(tca.hoy, "ddd").replace(/\./g, "")); color: "#ff453a"; font.pixelSize: 11; font.weight: Font.DemiBold }
            TextoIos { text: tca.hoy.getDate(); font.pixelSize: 28; font.weight: Font.Light }
            TextoIos { width: 44; topPadding: 1; wrapMode: Text.WordWrap; lineHeight: 0.9; text: "Sin eventos"; color: "#98989d"; font.pixelSize: 9 }
        }
        Item {
            id: cuadro
            anchors { right: parent.right; rightMargin: 10; top: parent.top; topMargin: 10 }
            width: 7 * 14; height: 80
            TextoIos { x: 0; text: tca.mayus(Qt.locale("es_MX").toString(tca.hoy, "MMMM")); color: "#ff453a"; font.pixelSize: 10; font.weight: Font.DemiBold }
            Grid {
                y: 15; columns: 7
                Repeater {
                    model: tca.lunes ? ["L", "M", "X", "J", "V", "S", "D"] : ["D", "L", "M", "X", "J", "V", "S"]
                    TextoIos { required property string modelData; width: 14; height: 13; horizontalAlignment: Text.AlignHCenter; text: modelData; color: "#98989d"; font.pixelSize: 8; font.weight: Font.DemiBold }
                }
                Repeater {
                    model: 21
                    delegate: Item {
                        required property int index
                        readonly property date dia: new Date(tca.inicio.getFullYear(), tca.inicio.getMonth(), tca.inicio.getDate() + index)
                        readonly property bool esHoy: dia.getDate() === tca.hoy.getDate() && dia.getMonth() === tca.hoy.getMonth() && dia.getFullYear() === tca.hoy.getFullYear()
                        width: 14; height: 16
                        Rectangle { anchors.centerIn: parent; width: 15; height: 15; radius: 7.5; color: "#ff453a"; visible: parent.esHoy }
                        TextoIos { anchors.centerIn: parent; text: parent.dia.getDate(); font.pixelSize: 9; font.weight: parent.esHoy ? Font.DemiBold : Font.Normal
                                   color: parent.esHoy ? "#ffffff" : parent.dia.getMonth() === tca.hoy.getMonth() ? "#ffffff" : "#6c6c70" }
                    }
                }
            }
        }
    }
    // Rendimiento: anillos verdes con su icono dentro y el porcentaje debajo (widget de Baterias de Apple).
    component TarjetaEquipo: Rectangle {
        id: teq
        property var ios
        readonly property var e: Datos.equipo
        readonly property var valores: [["memory", e.cpuUso], ["memory_alt", e.ramTotal ? 100 * e.ramUsada / e.ramTotal : undefined], ["developer_board", e.gpuUso]]
        radius: 18; color: "transparent"
        IOS.Tarjeta { ios: teq.ios; anchors.fill: parent }
        Row {
            anchors.centerIn: parent
            spacing: 8
            Repeater {
                model: teq.valores
                delegate: Column {
                    id: colEq
                    required property var modelData
                    readonly property bool hay: modelData[1] !== undefined && modelData[1] !== null
                    spacing: 6
                    IOS.Anillo {
                        ios: teq.ios
                        width: 34; height: 34; grosor: 4
                        valor: colEq.hay ? colEq.modelData[1] / 100 : 0
                        pista: teq.ios.pistaSolido; tono: teq.ios.verde
                        Text {
                            anchors.centerIn: parent
                            text: colEq.modelData[0]; color: teq.ios.texto
                            font { family: "Material Symbols Rounded"; pixelSize: 15 }
                            font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 20 }
                        }
                    }
                    TextoIos { anchors.horizontalCenter: parent.horizontalCenter; text: colEq.hay ? Math.round(colEq.modelData[1]) + "%" : "–"; font.pixelSize: 12; font.weight: Font.DemiBold }
                }
            }
        }
    }
    component AnilloIos: Item {
        id: an
        property real fraccion: 0
        property color tono
        property string texto
        property string rotulo
        width: 40; height: 56
        property real f: fraccion
        Behavior on f { NumberAnimation { duration: Estilo.t(700); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
        Shape {
            x: 0; y: 0; width: 40; height: 40
            preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: "#3a3a3c"; strokeWidth: 4; fillColor: "transparent"; PathAngleArc { centerX: 20; centerY: 20; radiusX: 18; radiusY: 18; startAngle: 0; sweepAngle: 360 } }
            ShapePath { strokeColor: an.tono; strokeWidth: 4; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: 20; centerY: 20; radiusX: 18; radiusY: 18; startAngle: -90; sweepAngle: Math.max(0.5, 360 * an.f) } }
        }
        TextoIos { x: 0; y: 0; width: 40; height: 40; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; text: an.texto; font.pixelSize: 10; font.weight: Font.DemiBold }
        TextoIos { y: 43; width: 40; horizontalAlignment: Text.AlignHCenter; text: an.rotulo; color: "#98989d"; font.pixelSize: 10 }
    }

    component BotonAccion: Rectangle {
        id: ba
        property string icono
        property string texto
        property bool punto: false          // grabando: punto rojo en vez del icono
        signal pulsado()
        height: 48; radius: 14
        color: za.containsMouse ? Estilo.realce : Estilo.tarjeta
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
        scale: za.pressed ? 0.96 : 1
        Behavior on scale { NumberAnimation { duration: Estilo.t(za.pressed ? 80 : 180) } }
        Row {
            anchors.centerIn: parent
            spacing: 8
            Simbolo { visible: !ba.punto; text: ba.icono; font.pixelSize: 19; color: Estilo.texto2; anchors.verticalCenter: parent.verticalCenter }
            Rectangle { visible: ba.punto; width: 9; height: 9; radius: 4.5; color: Estilo.peligro; anchors.verticalCenter: parent.verticalCenter }
            Texto { text: ba.texto; font.pixelSize: 14; color: Estilo.texto2; font.family: ba.punto ? Estilo.fuenteMono : Estilo.letra; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ba.pulsado() }
    }
    component BotonCtl: Item {
        id: bc
        property string icono
        property real tam: 40
        property bool tenue: false          // aleatorio y repetir: texto terciario...
        property bool activo: false         // ...y acento cuando estan encendidos
        property bool lleno: false          // play/pausa: circulo de acento
        signal pulsado()
        width: tam; height: tam
        scale: zc.pressed ? 0.88 : 1
        Behavior on scale { NumberAnimation { duration: Estilo.t(zc.pressed ? 80 : 180) } }
        Rectangle {
            anchors.fill: parent; radius: width / 2
            color: bc.lleno ? Estilo.acento : zc.containsMouse ? Estilo.realce : Estilo.nada
            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
        }
        Simbolo {
            id: glifo
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: bc.icono === "skip_next" ? 0 : 0
            text: bc.icono
            font.pixelSize: bc.lleno ? 26 : bc.tenue ? 20 : 24
            color: bc.lleno ? Estilo.sobreAcento : bc.activo ? Estilo.acento : bc.tenue ? Estilo.texto3 : Estilo.texto
        }
        MouseArea { id: zc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bc.pulsado() }
    }

    component PaginaMusica: Item {
        id: pm
        property bool activa
        opacity: activa ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Estilo.t(220) } }
        readonly property var r: win.musica
        // Posicion fresca: cada 250 ms mientras se ve (la letra la necesita al cuarto de segundo).
        Timer { interval: 250; repeat: true; running: pm.visible && pm.r && pm.r.isPlaying; onTriggered: pm.r.positionChanged() }

        // ---- Letra sincronizada: letra.sh prueba LRCLIB y, si no esta, NetEase (publicas, sin cuenta) ----
        property var letra: []                  // [[segundos, linea], ...]
        property string letraDe: ""             // cancion a la que pertenece
        readonly property string cancion: r && r.trackTitle ? r.trackTitle + "|" + (r.trackArtist || "") : ""
        readonly property int lineaActual: {
            let i = -1;
            const pos = r ? r.position + 0.3 : 0;
            for (let k = 0; k < letra.length && letra[k][0] <= pos; k++) i = k;
            return i;
        }
        // Al cambiar los interruptores de letra en Ajustes se vuelve a buscar.
        readonly property string fuentes: Estilo.valor("musicaLetra") + "|" + Estilo.valor("letraNetease")
        onFuentesChanged: { letraDe = ""; letra = []; buscarLetra(); }
        function buscarLetra() {
            if (!activa || !Estilo.valor("musicaLetra") || !cancion || cancion === letraDe || buscador.running) return;
            letraDe = cancion; letra = [];
            buscador.command = [Estilo.carpeta + "/letra.sh", r.trackTitle, r.trackArtist || "", String(Math.round(r.length || 0)), Estilo.valor("letraNetease") ? "1" : "0"];
            buscador.running = true;
        }
        onCancionChanged: buscarLetra()
        onActivaChanged: buscarLetra()
        Process {
            id: buscador
            stdout: StdioCollector {
                onStreamFinished: {
                    let lrc = "";
                    try { lrc = JSON.parse(text).syncedLyrics || ""; } catch (e) {}
                    const out = [];
                    for (const l of lrc.split("\n")) {
                        const m = l.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/);
                        if (!m || !m[3]) continue;
                        // NetEase abre con creditos ("作词 : ...") y marcas de seccion ("[Intro]"): fuera.
                        if (/^\[.*\]$/.test(m[3]) || (out.length === 0 && /\s[:：]\s/.test(m[3]))) continue;
                        out.push([Number(m[1]) * 60 + Number(m[2]), m[3]]);
                    }
                    pm.letra = out;
                }
            }
            // Si la cancion cambio mientras buscaba, se busca la nueva al terminar.
            onExited: if (pm.cancion !== pm.letraDe) pm.buscarLetra()
        }

        // ---- Volumen de la app: sus flujos de PipeWire (por nombre de app o de nodo) ----
        readonly property string clave: r ? (r.identity || "").toLowerCase() : ""
        readonly property var flujos: !clave ? [] : Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio
            && [n.properties["application.name"], n.properties["application.process.binary"], n.name].some(x => (x || "").toLowerCase().includes(pm.clave)))
        PwObjectTracker { objects: pm.flujos.concat(pm.salidas) }

        // ---- Salida de audio: un clic pasa a la siguiente (audifonos, bocinas, HDMI) ----
        readonly property var salidas: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
        readonly property var salida: Pipewire.defaultAudioSink
        function siguienteSalida() {
            if (salidas.length < 2) return;
            Pipewire.preferredDefaultAudioSink = salidas[(salidas.indexOf(salida) + 1) % salidas.length];
        }

        Texto { visible: !pm.r; anchors.centerIn: parent; text: "No suena nada"; color: Estilo.texto2 }
        Row {
            visible: !!pm.r
            width: parent.width
            spacing: 18

            // Caratula grande: un clic lleva a la ventana de la app que suena.
            ClippingRectangle {
                id: caratula
                width: 150; height: 150; radius: 18; color: Estilo.hover
                scale: zonaArte.pressed ? 0.95 : zonaArte.containsMouse ? 1.02 : 1
                Behavior on scale { NumberAnimation { duration: Estilo.t(zonaArte.pressed ? 90 : 420); easing.type: zonaArte.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2) } }
                Image { anchors.fill: parent; source: pm.r ? pm.r.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(300, 300) }
                MouseArea {
                    id: zonaArte; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["sh", "-c",
                        "id=$(niri msg -j windows | jq -r --arg k \"$1\" '[.[] | select(.app_id | ascii_downcase | contains($k))][0].id // empty'); " +
                        "[ -n \"$id\" ] && niri msg action focus-window --id \"$id\"", "sh", pm.clave])
                }
            }

            Item {
                width: parent.width - caratula.width - parent.spacing
                height: caratula.height
            Column {
                width: parent.width

                // Pastillas para elegir reproductor (solo si suena mas de uno)
                Row {
                    visible: Mpris.players.values.length > 1
                    spacing: 6; bottomPadding: 8
                    Repeater {
                        model: Mpris.players
                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool elegido: modelData === pm.r
                            width: tc.implicitWidth + 18; height: 20; radius: 8
                            color: elegido ? "#ffffff" : zReprod.containsMouse ? "#40ffffff" : "#26ffffff"
                            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                            Texto { id: tc; anchors.centerIn: parent; text: modelData.identity; font.pixelSize: 10; color: parent.elegido ? Estilo.enActivo : Estilo.texto }
                            MouseArea { cursorShape: Qt.PointingHandCursor; id: zReprod; hoverEnabled: true; anchors.fill: parent; onClicked: win.elegido = modelData }
                        }
                    }
                }
                TextoVivo { limite: parent.width; text: pm.r ? (pm.r.trackTitle || pm.r.identity) : ""; font.pixelSize: 17; font.weight: Font.DemiBold; }
                Texto { width: parent.width; topPadding: 2; text: pm.r ? [pm.r.trackArtist, pm.r.identity].filter(s => s).join(" · ") : ""; color: "#b3ffffff"; font.pixelSize: 12; elide: Text.ElideRight }
            }
            // Barra, tiempos y controles pegados al borde de abajo de la caratula
            Column {
                width: parent.width
                anchors.bottom: parent.bottom

                // Barra de progreso arrastrable (si la app deja adelantar)
                Item {
                    id: barraTiempo
                    width: parent.width; height: 14
                    readonly property real largo: pm.r && pm.r.length > 0 ? pm.r.length : 0
                    property real arrastre: -1             // fraccion mientras se arrastra
                    readonly property real fraccion: arrastre >= 0 ? arrastre : largo > 0 ? Math.min(1, pm.r.position / largo) : 0
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: "#26ffffff" }
                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * barraTiempo.fraccion; height: 6; radius: 3; color: "#ffffff" }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: parent.width * barraTiempo.fraccion - width / 2
                        width: 14; height: 14; radius: 7; color: "#ffffff"
                        opacity: zonaBarra.containsMouse || zonaBarra.pressed ? 1 : 0
                        scale: zonaBarra.pressed ? 1.15 : 1
                        Behavior on opacity { NumberAnimation { duration: Estilo.t(160) } }
                        Behavior on scale { NumberAnimation { duration: Estilo.t(220); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2) } }
                    }
                    MouseArea { cursorShape: Qt.PointingHandCursor
                        id: zonaBarra
                        anchors.fill: parent; anchors.margins: -4
                        enabled: pm.r && pm.r.canSeek && barraTiempo.largo > 0
                        hoverEnabled: true
                        function mover(m) { barraTiempo.arrastre = Math.max(0, Math.min(1, (m.x - 4) / barraTiempo.width)); }
                        onPressed: m => mover(m)
                        onPositionChanged: m => { if (pressed) mover(m); }
                        onReleased: { pm.r.position = barraTiempo.arrastre * barraTiempo.largo; barraTiempo.arrastre = -1; }
                    }
                }
                Item {
                    width: parent.width; height: 16
                    Texto { text: pm.r ? win.mmss(barraTiempo.fraccion * barraTiempo.largo) : ""; color: "#88ffffff"; font.pixelSize: 10; font.family: Estilo.fuenteMono }
                    Texto { anchors.right: parent.right; text: barraTiempo.largo > 0 ? win.mmss(barraTiempo.largo) : ""; color: "#88ffffff"; font.pixelSize: 10; font.family: Estilo.fuenteMono }
                }

                // Controles a la izquierda; volumen de la app y salida a la derecha
                Item {
                    width: parent.width; height: 44
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        BotonRedondo { icono: "shuffle"; tenue: !(pm.r && pm.r.shuffle); anchors.verticalCenter: parent.verticalCenter; onPulsado: if (pm.r && pm.r.shuffleSupported) pm.r.shuffle = !pm.r.shuffle }
                        BotonRedondo { icono: "skip_previous"; grande: true; onPulsado: pm.r.previous() }
                        BotonRedondo { icono: pm.r && pm.r.isPlaying ? "pause" : "play_arrow"; grande: true; blanco: true; clave: "musica"; onPulsado: pm.r.togglePlaying() }
                        BotonRedondo { icono: "skip_next"; grande: true; onPulsado: pm.r.next() }
                        BotonRedondo { icono: "repeat"; tenue: !(pm.r && pm.r.loopState !== MprisLoopState.None); anchors.verticalCenter: parent.verticalCenter; onPulsado: if (pm.r && pm.r.loopSupported) pm.r.loopState = pm.r.loopState === MprisLoopState.None ? MprisLoopState.Playlist : MprisLoopState.None }
                    }
                    Row {
                        visible: Estilo.valor("musicaAudio")
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        spacing: 8
                        Simbolo { visible: pm.flujos.length > 0; text: "volume_up"; font.pixelSize: 17; color: Estilo.texto; anchors.verticalCenter: parent.verticalCenter }
                        Item {
                            id: volApp
                            visible: pm.flujos.length > 0
                            width: 70; height: 18; anchors.verticalCenter: parent.verticalCenter
                            readonly property real valor: pm.flujos.length && pm.flujos[0].audio ? Math.min(1, pm.flujos[0].audio.volume) : 0
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; radius: 2; color: "#26ffffff" }
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * volApp.valor; height: 4; radius: 2; color: "#ffffff" }
                            MouseArea { cursorShape: Qt.PointingHandCursor
                                anchors.fill: parent; anchors.margins: -4
                                function poner(m) { const v = Math.max(0, Math.min(1, (m.x - 4) / volApp.width)); for (const n of pm.flujos) if (n.audio) n.audio.volume = v; }
                                onPressed: m => poner(m)
                                onPositionChanged: m => { if (pressed) poner(m); }
                            }
                        }
                        Rectangle {
                            width: 30; height: 30; radius: 15
                            color: zonaSalida.containsMouse ? "#40ffffff" : "#26ffffff"
                            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                            scale: zonaSalida.pressed ? 0.88 : 1
                            Behavior on scale { NumberAnimation { duration: Estilo.t(zonaSalida.pressed ? 80 : 360); easing.type: zonaSalida.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2.2) } }
                            readonly property string nombre: pm.salida ? (pm.salida.name || "") : ""
                            Simbolo {
                                anchors.centerIn: parent; font.pixelSize: 17
                                text: parent.nombre.includes("bluez") ? "headphones" : parent.nombre.includes("hdmi") ? "tv" : "speaker"
                            }
                            MouseArea { cursorShape: Qt.PointingHandCursor; id: zonaSalida; anchors.fill: parent; hoverEnabled: true; onClicked: pm.siguienteSalida() }
                        }
                    }
                }
            }
            }
        }

        // ---- Letra abajo, a todo el ancho, al estilo de Apple Music ----
        // Todas las lineas en negrita; la que suena en blanco y las demas apagadas. Al cambiar,
        // cada linea sube a su sitio con su propio retraso (las de abajo llegan un poco despues),
        // asi el bloque se mueve como una ola en vez de saltar entero.
        Item {
            id: zonaLetra
            visible: !!pm.r && pm.letra.length > 0 && Estilo.valor("musicaLetra")
            y: caratula.height + 12
            width: parent.width; height: parent.height - y
            clip: true
            readonly property real paso: 26
            Repeater {
                model: pm.letra.length
                delegate: Texto {
                    id: linea
                    required property int index
                    readonly property int distancia: index - pm.lineaActual
                    // Solo se dibujan las cercanas; las lejanas esperan fuera de la vista.
                    visible: distancia >= -2 && distancia <= 4
                    width: zonaLetra.width
                    elide: Text.ElideRight
                    text: pm.letra[index][1]
                    font.pixelSize: 15; font.weight: Font.DemiBold
                    y: (distancia + 1) * zonaLetra.paso
                    opacity: distancia === 0 ? 1 : distancia === 1 ? 0.38 : distancia === -1 ? 0.22 : distancia === 2 ? 0.16 : 0
                    scale: distancia === 0 ? 1 : 0.94
                    transformOrigin: Item.Left
                    Behavior on y { NumberAnimation { duration: Estilo.t(620 + Math.max(0, linea.distancia) * 70); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaRebote } }
                    Behavior on opacity { NumberAnimation { duration: Estilo.t(420) } }
                    Behavior on scale { NumberAnimation { duration: Estilo.t(520); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(1.4) } }
                }
            }
        }
    }

    component PaginaAcciones: Item {
        id: pa
        property bool activa
        opacity: activa ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Estilo.t(220) } }
        onActivaChanged: if (!activa) win.vistaAcciones = "botones"
        Connections {
            target: win
            function onExpandidaChanged() { if (!win.expandida) win.vistaAcciones = "botones"; }
            function onVistaAccionesChanged() { if (win.vistaAcciones === "portapapeles") leerHistorial.running = true; }
        }

        function hacer(cmd) { Quickshell.execDetached(cmd); }
        readonly property bool micMudo: Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio ? Pipewire.defaultAudioSource.audio.muted : false
        PwObjectTracker { objects: [Pipewire.defaultAudioSource] }

        // Color: niri deja elegir un punto con el mouse e imprime el color.
        Process {
            id: tomarColor
            command: ["niri", "msg", "pick-color"]
            stdout: StdioCollector {
                onStreamFinished: {
                    const m = text.match(/#[0-9a-fA-F]{6}/);
                    if (!m) return;
                    Quickshell.execDetached(["wl-copy", m[0]]);
                    win.avisar({ tipo: "color", hex: m[0].toUpperCase(), ms: 3000 });
                }
            }
        }
        // Siguiente fondo de la carpeta, en orden.
        Process {
            id: siguienteFondo
            command: Estilo.comandoSiguienteFondo
        }

        // ---- Botones ----
        // Tres grupos: las capturas en una barra partida en cuatro, dos interruptores, y abajo el
        // temporizador con las utilidades (solo icono).
        Column {
            visible: win.vistaAcciones === "botones"
            width: parent.width
            spacing: 10

            ClippingRectangle {
                width: parent.width; height: 66; radius: 20
                color: Estilo.tarjeta
                Row {
                    anchors.fill: parent
                    Segmento { icono: "screenshot_region"; texto: "Zona"; colorIcono: Estilo.ios("captura", Estilo.texto)
                               onPulsado: { win.fijada = false; win.encima = false; pa.hacer(["sh", "-c", "sleep 0.5; qs -p '" + Estilo.carpeta + "' ipc call captura abrir zona"]); } }
                    Segmento { icono: "fullscreen"; texto: "Pantalla"; colorIcono: Estilo.ios("captura", Estilo.texto)
                               onPulsado: { win.fijada = false; win.encima = false; pa.hacer(["sh", "-c", "sleep 0.6; niri msg action screenshot-screen"]); } }
                    Segmento { icono: win.raiz.grabando ? "stop_circle" : "radio_button_checked"; colorIcono: "#ff453a"
                               texto: win.raiz.grabando ? win.mmss(win.raiz.segundosGrabando) : "Grabar"
                               onPulsado: { if (!win.raiz.grabando) { win.fijada = false; win.encima = false; } win.raiz.alternarGrabacion(); } }
                    Segmento { icono: "colorize"; texto: "Color"; ultimo: true; colorIcono: Estilo.ios("color", Estilo.texto)
                               onPulsado: { win.fijada = false; win.encima = false; tomarColor.running = true; } }
                }
            }

            Row {
                width: parent.width
                spacing: 10
                Interruptor { icono: "sports_esports"; texto: "Modo juego"; clave: "juego"; encendido: win.raiz.modoJuego; onPulsado: win.raiz.alternarModoJuego() }
                Interruptor { icono: pa.micMudo ? "mic_off" : "mic"; texto: "Micrófono"; clave: "mic"; encendido: !pa.micMudo
                              onPulsado: if (Pipewire.defaultAudioSource && Pipewire.defaultAudioSource.audio) Pipewire.defaultAudioSource.audio.muted = !pa.micMudo }
            }

            Row {
                width: parent.width
                spacing: 8
                Rectangle {
                    id: tempo
                    // Un booleano aparte: si el modelo del Repeater dependiera del tiempo restante,
                    // se recrearian los botones en cada tic.
                    readonly property bool corriendo: win.raiz.temporizadorRestante > 0
                    width: parent.width - 4 * (46 + 8); height: 46; radius: 18
                    color: Estilo.tarjeta
                    Row {
                        x: 12; anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Simbolo { text: tempo.corriendo ? "timer_off" : "timer"; font.pixelSize: 19; anchors.verticalCenter: parent.verticalCenter }
                        Texto { visible: tempo.corriendo; text: win.mmss(win.raiz.temporizadorRestante); font.pixelSize: 12; font.weight: Font.DemiBold; font.family: Estilo.fuenteMono; anchors.verticalCenter: parent.verticalCenter }
                        Repeater {
                            model: tempo.corriendo ? [["Cancelar", 0]] : [["1", 60], ["5", 300], ["10", 600], ["25", 1500]]
                            delegate: Rectangle {
                                required property var modelData
                                anchors.verticalCenter: parent.verticalCenter
                                width: tTm.implicitWidth + 18; height: 26; radius: 13
                                color: zc2.containsMouse ? Estilo.apagado : Estilo.hundido
                                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(120) } }
                                scale: zc2.pressed ? 0.9 : 1
                                Behavior on scale { NumberAnimation { duration: Estilo.t(zc2.pressed ? 80 : 360); easing.type: zc2.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2.4) } }
                                Texto { id: tTm; anchors.centerIn: parent; text: modelData[0]; font.pixelSize: 11 }
                                MouseArea { cursorShape: Qt.PointingHandCursor; id: zc2; anchors.fill: parent; hoverEnabled: true
                                    onClicked: modelData[1] > 0 ? win.raiz.iniciarTemporizador(modelData[1]) : win.raiz.cancelarTemporizador() }
                            }
                        }
                        Texto { visible: !tempo.corriendo; text: "min"; color: Estilo.texto2; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
                BotonIcono { icono: "content_paste"; onPulsado: win.vistaAcciones = "portapapeles" }
                BotonIcono { icono: "edit_note"; onPulsado: { win.fijada = true; win.vistaAcciones = "nota"; } }
                BotonIcono { icono: "wallpaper"; onPulsado: siguienteFondo.running = true }
                BotonIcono { icono: "lock"; onPulsado: { win.fijada = false; win.encima = false; win.raiz.bloquear(); } }
            }
        }

        // ---- Nota rapida: se guarda sola en nota.txt ----
        Item {
            anchors.fill: parent
            visible: win.vistaAcciones === "nota"
            Volver { id: volverNota; texto: "Nota rápida" }
            FileView {
                id: archivoNota
                path: Estilo.carpeta + "/nota.txt"
                watchChanges: false
                onLoaded: if (!nota.activeFocus) nota.text = text()
            }
            Timer { id: guardarNota; interval: 500; onTriggered: archivoNota.setText(nota.text) }
            Rectangle {
                anchors { top: volverNota.bottom; topMargin: 6; left: parent.left; right: parent.right; bottom: parent.bottom }
                radius: 14; color: Estilo.hundido
                Flickable {
                    anchors { fill: parent; margins: 12 }
                    contentHeight: nota.paintedHeight
                    clip: true
                    TextEdit {
                        id: nota
                        width: parent.width
                        wrapMode: TextEdit.Wrap
                        color: Estilo.texto; selectionColor: Estilo.texto3
                        font { family: Estilo.letra; pixelSize: 13 }
                        focus: parent.parent.parent.visible
                        onTextChanged: if (activeFocus) guardarNota.restart()
                        Keys.onEscapePressed: win.vistaAcciones = "botones"
                    }
                }
                Texto { visible: !nota.text; x: 12; y: 12; text: "Escriba aquí… se guarda solo."; color: Estilo.texto3 }
            }
        }

        // ---- Portapapeles: los ultimos 6 de cliphist; un clic los vuelve a copiar ----
        // Las imagenes se sacan a Estilo.tmp/menisco-clip-<id> para mostrar la miniatura.
        property var historial: []
        Process {
            id: leerHistorial
            command: ["sh", "-c", "rm -f $XDG_RUNTIME_DIR/menisco-clip-*; cliphist list | head -6 | while IFS=\"$(printf '\\t')\" read -r id t; do " +
                "case \"$t\" in \"[[ binary data\"*) cliphist decode \"$id\" > $XDG_RUNTIME_DIR/menisco-clip-$id;; esac; printf '%s\\t%s\\n' \"$id\" \"$t\"; done"]
            stdout: StdioCollector {
                onStreamFinished: pa.historial = text.trim().split("\n").filter(l => l).map(l => {
                    const i = l.indexOf("\t");
                    const t = l.slice(i + 1);
                    const img = /^\[\[ binary data .* (\d+x\d+) \]\]/.exec(t);
                    return { id: l.slice(0, i), texto: img ? "Imagen · " + img[1].replace("x", "×") : t, imagen: !!img };
                })
            }
        }
        Item {
            anchors.fill: parent
            visible: win.vistaAcciones === "portapapeles"
            Volver { id: volverPp; texto: "Portapapeles" }
            Column {
                anchors { top: volverPp.bottom; topMargin: 4; left: parent.left; right: parent.right }
                spacing: 2
                Texto { visible: !pa.historial.length; text: "Todavía no hay nada copiado."; color: Estilo.texto2; leftPadding: 4 }
                Repeater {
                    model: pa.historial
                    delegate: Rectangle {
                        required property var modelData
                        width: parent.width; height: 32; radius: 10
                        color: zpp.containsMouse ? Estilo.realce : Estilo.nada
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(120) } }
                        Simbolo { visible: !modelData.imagen; x: 8; anchors.verticalCenter: parent.verticalCenter; text: "content_paste"; font.pixelSize: 16; color: Estilo.texto2 }
                        ClippingRectangle {
                            id: miniatura
                            visible: modelData.imagen
                            x: 4; width: 52; height: 26; radius: 6; color: Estilo.hundido
                            anchors.verticalCenter: parent.verticalCenter
                            Image {
                                anchors.fill: parent
                                source: modelData.imagen ? "file://" + Estilo.tmp + "/menisco-clip-" + modelData.id : ""
                                sourceSize.height: 52
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true; cache: false
                            }
                        }
                        Texto { x: modelData.imagen ? 64 : 32; width: parent.width - x - 8; anchors.verticalCenter: parent.verticalCenter; text: modelData.texto; elide: Text.ElideRight; font.pixelSize: 12; textFormat: Text.PlainText }
                        MouseArea { cursorShape: Qt.PointingHandCursor; id: zpp; anchors.fill: parent; hoverEnabled: true
                            onClicked: { pa.hacer(["sh", "-c", "cliphist decode " + modelData.id + " | wl-copy"]); win.vistaAcciones = "botones"; } }
                    }
                }
            }
        }
    }

    // Piezas de la pestana Acciones. Hover gris claro, y al pulsar se encogen y rebotan.
    component Segmento: Rectangle {
        id: seg
        property string icono
        property string texto
        property color colorIcono: Estilo.texto
        property bool ultimo: false
        signal pulsado()
        width: parent.width / 4; height: parent.height
        color: zs.containsMouse ? Estilo.realce : Estilo.nada
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(200) } }
        Column {
            anchors.centerIn: parent
            spacing: 5
            scale: zs.pressed ? 0.9 : 1
            Behavior on scale { NumberAnimation { duration: Estilo.t(zs.pressed ? 80 : 400); easing.type: zs.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2.4) } }
            Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: seg.icono; font.pixelSize: 22; color: seg.colorIcono }
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: seg.texto; font.pixelSize: 11; color: Estilo.texto2 }
        }
        // Raya que separa del siguiente, del color de la isla
        Rectangle { visible: !seg.ultimo; anchors { right: parent.right; top: parent.top; bottom: parent.bottom } width: 1; color: Estilo.fondo }
        MouseArea { cursorShape: Qt.PointingHandCursor; id: zs; anchors.fill: parent; hoverEnabled: true; onClicked: seg.pulsado() }
    }
    component Interruptor: Rectangle {
        id: itr
        property string icono
        property string texto
        property bool encendido: false
        property string clave: ""           // en Onix, encendido lleva su color de iOS
        readonly property bool conTono: clave !== ""
        signal pulsado()
        width: (parent.width - 10) / 2; height: 52; radius: 18
        color: encendido ? (conTono ? Estilo.ios(clave, Estilo.activo) : Estilo.activo) : (zi.containsMouse ? Estilo.realce : Estilo.tarjeta)
        border.width: 1; border.color: encendido ? Estilo.activoBorde : Estilo.linea
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(220) } }
        scale: zi.pressed ? 0.96 : 1
        Behavior on scale { NumberAnimation { duration: Estilo.t(zi.pressed ? 80 : 400); easing.type: zi.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2.4) } }
        Simbolo { x: 12; anchors.verticalCenter: parent.verticalCenter; text: itr.icono; font.pixelSize: 21; color: itr.encendido ? (itr.conTono ? Estilo.sobreIos(itr.clave, Estilo.iconoActivo) : Estilo.iconoActivo) : Estilo.texto }
        Texto { x: 43; anchors.verticalCenter: parent.verticalCenter; text: itr.texto; font.pixelSize: 12; font.weight: Font.DemiBold; color: itr.encendido ? (itr.conTono ? Estilo.sobreIos(itr.clave, Estilo.enActivo) : Estilo.enActivo) : Estilo.texto }
        Rectangle {
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            width: 34; height: 20; radius: 10
            color: itr.encendido ? (itr.conTono ? Estilo.sobreIos(itr.clave, Estilo.enActivo) : Estilo.enActivo) : Estilo.apagado
            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(220) } }
            Rectangle {
                y: 3; width: 14; height: 14; radius: 7
                x: itr.encendido ? 17 : 3
                Behavior on x { NumberAnimation { duration: Estilo.t(300); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                color: itr.encendido ? (itr.conTono ? Estilo.ios(itr.clave, Estilo.activo) : Estilo.activo) : Estilo.texto2
            }
        }
        MouseArea { cursorShape: Qt.PointingHandCursor; id: zi; anchors.fill: parent; hoverEnabled: true; onClicked: itr.pulsado() }
    }
    component BotonIcono: Rectangle {
        id: bi
        property string icono
        signal pulsado()
        width: 46; height: 46; radius: 16
        color: zbi.containsMouse ? Estilo.realce : Estilo.tarjeta
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(200) } }
        scale: zbi.pressed ? 0.9 : 1
        Behavior on scale { NumberAnimation { duration: Estilo.t(zbi.pressed ? 80 : 400); easing.type: zbi.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2.4) } }
        Simbolo { anchors.centerIn: parent; text: bi.icono; font.pixelSize: 20 }
        MouseArea { cursorShape: Qt.PointingHandCursor; id: zbi; anchors.fill: parent; hoverEnabled: true; onClicked: bi.pulsado() }
    }

    component Volver: Item {
        property string texto
        width: parent.width; height: 32
        BotonRedondo { id: atr; icono: "chevron_left"; anchors.verticalCenter: parent.verticalCenter; onPulsado: win.vistaAcciones = "botones" }
        Texto { anchors { left: atr.right; leftMargin: 6; verticalCenter: parent.verticalCenter } text: parent.texto; font.pixelSize: 15; font.weight: Font.DemiBold }
    }

    component PaginaRendimiento: Item {
        id: pr
        property bool activa
        opacity: activa ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Estilo.t(220) } }

        property var dato: ({})
        property var histC: []; property var histG: []; property var histT: []
        function sumar(h, v) { const r = h.concat([v || 0]); return r.length > 24 ? r.slice(r.length - 24) : r; }

        // Solo mide mientras la pagina se ve
        Process {
            running: pr.activa && win.expandida
            command: ["python3", Estilo.carpeta + "/rendimiento.py", "1.2"]
            stdout: SplitParser {
                onRead: l => {
                    try { pr.dato = JSON.parse(l); } catch (e) { return; }
                    pr.histC = pr.sumar(pr.histC, pr.dato.cpuW); pr.histG = pr.sumar(pr.histG, pr.dato.gpuW);
                    pr.histT = pr.sumar(pr.histT, Math.max(pr.dato.cpuTemp || 0, pr.dato.gpuTemp || 0));
                }
            }
        }
        property string perfil: "balanced"
        Process { id: leerPerfil; running: pr.activa && win.expandida; command: ["powerprofilesctl", "get"]; stdout: StdioCollector { onStreamFinished: pr.perfil = text.trim() } }

        Column {
            width: parent.width
            spacing: 10
            Row {
                width: parent.width; spacing: 12
                Medidor { valor: pr.dato.ramUsada || 0; maximo: pr.dato.ramTotal || 16; anchors.verticalCenter: parent.verticalCenter
                          etiqueta: pr.dato.ramTotal ? "de " + pr.dato.ramTotal.toFixed(1) + " GB" : "RAM" }
                Row {
                    spacing: 7; anchors.verticalCenter: parent.verticalCenter
                    readonly property real ancho: (pr.width - 96 - 12 - 14) / 3
                    Tarjeta { width: parent.ancho; icono: "memory"; titulo: "CPU"; valor: pr.dato.cpuW != null ? Math.round(pr.dato.cpuW) : "–"; unidad: "W"; hist: pr.histC }
                    Tarjeta { width: parent.ancho; icono: "developer_board"; titulo: "GPU"; valor: pr.dato.gpuW != null ? Math.round(pr.dato.gpuW) : "–"; unidad: "W"; hist: pr.histG }
                    Tarjeta { width: parent.ancho; icono: "thermostat"; titulo: "Temp."; valor: pr.dato.cpuTemp != null ? Math.round(Math.max(pr.dato.cpuTemp, pr.dato.gpuTemp || 0)) : "–"; unidad: "°C"; hist: pr.histT }
                }
            }
            Selector {
                width: parent.width
                opciones: [["eco", "Ahorro", "power-saver"], ["balance", "Equilibrado", "balanced"], ["bolt", "Máximo", "performance"]]
                colores: ({ "power-saver": "#30d158", "performance": "#ff9f0a" })
                elegida: pr.perfil
                onElegir: c => { pr.perfil = c; Quickshell.execDetached(["powerprofilesctl", "set", c]); }
            }
            Column {
                width: parent.width
                spacing: 1
                Repeater {
                    model: pr.dato.top || []
                    delegate: Rectangle {
                        required property var modelData
                        readonly property var entrada: DesktopEntries.heuristicLookup(modelData[0])
                        readonly property string nombre: modelData[0] === "qs" ? "Menisco" : entrada ? entrada.name : modelData[0].charAt(0).toUpperCase() + modelData[0].slice(1)
                        width: parent.width; height: 30; radius: 10
                        color: zonaP.containsMouse ? Estilo.realce : Estilo.nada
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(150) } }
                        Image {
                            id: icoP
                            x: 6; width: 20; height: 20; anchors.verticalCenter: parent.verticalCenter
                            sourceSize: Qt.size(48, 48)
                            source: Quickshell.iconPath(modelData[0] === "qs" ? "preferences-desktop" : entrada ? entrada.icon : modelData[0], "application-x-executable")
                        }
                        Texto { x: 34; width: 76; anchors.verticalCenter: parent.verticalCenter; text: nombre; font.pixelSize: 12; elide: Text.ElideRight }
                        Rectangle {
                            x: 116; width: parent.width - 116 - 52; height: 6; radius: 3; color: Estilo.hundido; anchors.verticalCenter: parent.verticalCenter
                            Rectangle {
                                height: 6; radius: 3
                                width: parent.width * Math.min(1, modelData[1] / 25)
                                Behavior on width { NumberAnimation { duration: Estilo.t(900); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaRebote } }
                                gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#9a9a9a" } GradientStop { position: 1; color: "#ffffff" } }
                            }
                        }
                        Texto { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: modelData[1].toFixed(1) + " %"; color: Estilo.texto2; font.pixelSize: 12; font.family: Estilo.fuenteMono; font.features: { "tnum": 1 } }
                        MouseArea { id: zonaP; anchors.fill: parent; hoverEnabled: true }
                    }
                }
            }
        }
    }

    // ---- Gota: conversacion con el asistente (se abre con el boton grande) ----
    // Mismo marco que las pestanas: la isla no cambia de tamano. La logica vive en Cerebro.qml.
    component PaginaGota: Item {
        id: pg
        property bool activa
        opacity: activa ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: Estilo.t(activa ? 280 : 140) } }
        transform: Translate { y: pg.activa ? 0 : 8; Behavior on y { NumberAnimation { duration: Estilo.t(460); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaRebote } } }
        onActivaChanged: if (activa) {
            campo.forceActiveFocus(); medir.running = true;
            const h = new Date().getHours(), u = Quickshell.env("USER") || "";
            saludo = (h < 6 || h >= 20 ? "Buenas noches" : h < 12 ? "Buenos días" : "Buenas tardes") + (u ? ", " + u[0].toUpperCase() + u.slice(1) : "");
        }
        property string saludo: ""
        // Lo que se mide para las sugerencias: tamano y cantidad de Descargas, y lo lleno del disco
        property string descargas: ""
        property string nDescargas: ""
        property string disco: ""
        Process {
            id: medir
            command: ["sh", "-c", "d=$(xdg-user-dir DOWNLOAD); du -sh \"$d\" | cut -f1; ls -A \"$d\" | wc -l; df --output=pcent \"$HOME\" | tail -1 | tr -dc 0-9"]
            stdout: StdioCollector { onStreamFinished: {
                const l = text.trim().split("\n");
                pg.descargas = (l[0] || "").replace(/^([0-9.,]+)([KMGT])$/, "$1 $2B");
                pg.nDescargas = l[1] || ""; pg.disco = l[2] || "";
            } }
        }
        readonly property var sugerencias: [
            { icono: "folder_open", color: Estilo.tono("cafe"), titulo: "Ordenar Descargas",
              detalle: descargas ? descargas + " · " + nDescargas + " archivos" : "Agrupa por tipo", pedir: "Acomoda mis descargas" },
            { icono: win.bateriaExterna ? win.bateriaExterna.icono : "bluetooth", color: Estilo.tono("bt"),
              titulo: win.bateriaExterna ? "Batería al " + win.bateriaExterna.pct + " %" : "¿Cómo está el Bluetooth?",
              detalle: win.bateriaExterna ? "Revisa el Bluetooth" : "Tus dispositivos", pedir: "¿Cómo está el Bluetooth?" },
            { icono: "volume_up", color: Estilo.tono("musica"), titulo: "¿Por qué no suena nada?", detalle: "Revisa el audio", pedir: "¿Por qué no suena nada?" },
            { icono: "pie_chart", color: Estilo.tono("verde"), titulo: "¿Qué ocupa más espacio?",
              detalle: disco ? "Disco al " + disco + " %" : "Mide tus carpetas", pedir: "¿Qué ocupa más espacio?" }
        ]

        // Segundos pensando
        property int segundos: 0
        Timer { interval: 1000; repeat: true; running: Cerebro.ocupada && pg.visible; onTriggered: pg.segundos = Math.round((Date.now() - Cerebro.inicio) / 1000) }
        Connections { target: Cerebro; function onEstadoChanged() { pg.segundos = 0; } }

        // El plan, resumido por carpeta destino: [[icono, texto, detalle]]
        function resumen(plan) {
            if (!plan) return [];
            const casa = Quickshell.env("HOME"), grupos = {}, filas = [];
            let papelera = 0;
            for (const a of plan.acciones) {
                if (a.tipo === "mover") { const d = a.a.replace(/\/[^/]*$/, "").replace(casa, "~"); grupos[d] = (grupos[d] || 0) + 1; }
                else if (a.tipo === "papelera") papelera++;
                else if (a.tipo === "comando") filas.push(["terminal", a.cmd.join(" "), "comando"]);
            }
            const lista = Object.keys(grupos).sort().map(d => ["folder", d.replace(/^.*\//, ""), grupos[d] + (grupos[d] === 1 ? " archivo" : " archivos")]);
            if (papelera) lista.push(["delete", "A la papelera", papelera + (papelera === 1 ? " archivo" : " archivos")]);
            return lista.concat(filas);
        }

        // ---- Cabecera ----
        Item {
            id: cabGota
            width: parent.width; height: 26
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                BotonCtl { icono: "chevron_left"; tam: 28; tenue: true; anchors.verticalCenter: parent.verticalCenter; onPulsado: win.conGota = false }
                Texto { text: Estilo.gota.nombre; font { pixelSize: 15; weight: Font.DemiBold } anchors.verticalCenter: parent.verticalCenter }
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                Texto {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Cerebro.ocupada ? (Cerebro.estado === "aplicando" ? "Aplicando… " : "Pensando… ") + pg.segundos + " s" : ""
                    color: Estilo.texto2; font.pixelSize: 11
                }
                BotonTexto { visible: !Cerebro.ocupada && Cerebro.mensajes.some(m => m.de !== "yo"); anchors.verticalCenter: parent.verticalCenter; texto: "Copiar"; icono: "content_copy"
                             onPulsado: { const g = Cerebro.mensajes.filter(m => m.de !== "yo"); Quickshell.execDetached(["wl-copy", g[g.length - 1].texto]); } }
                BotonTexto { visible: !Cerebro.ocupada && Cerebro.mensajes.length > 0; anchors.verticalCenter: parent.verticalCenter; texto: "Nuevo chat"; icono: "edit_square"; onPulsado: Cerebro.nueva() }
            }
        }

        // ---- Conversacion ----
        ListView {
            id: charla
            anchors { top: cabGota.bottom; topMargin: 6; bottom: entrada.top; bottomMargin: 8; left: parent.left; right: parent.right }
            clip: true
            spacing: 8
            boundsBehavior: Flickable.StopAtBounds
            model: Cerebro.mensajes
            onCountChanged: Qt.callLater(positionViewAtEnd)
            footer: Item { width: charla.width; height: pieGota.implicitHeight + 6; Column { id: pieGota; y: 6; width: parent.width; spacing: 8
                // Pensando: lo que hace ahora
                Row {
                    visible: Cerebro.ocupada
                    spacing: 10
                    CaraGota {
                        width: 22; height: 22
                        SequentialAnimation on opacity {
                            running: Cerebro.ocupada && pg.visible; loops: Animation.Infinite
                            NumberAnimation { to: 0.45; duration: 600; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1; duration: 600; easing.type: Easing.InOutSine }
                        }
                    }
                    Column {
                        spacing: 3
                        Repeater {
                            model: Cerebro.pasos.length ? Cerebro.pasos.slice(-4) : ["Pensando"]
                            delegate: Row {
                                id: filaPaso
                                required property string modelData
                                required property int index
                                readonly property bool actual: index === Math.min(4, Math.max(1, Cerebro.pasos.length)) - 1
                                spacing: 6
                                Simbolo {
                                    text: parent.actual ? "progress_activity" : "check"
                                    color: parent.actual ? Estilo.texto : Estilo.texto3; font.pixelSize: 14
                                    anchors.verticalCenter: parent.verticalCenter
                                    RotationAnimation on rotation { running: filaPaso.actual && Cerebro.ocupada && pg.visible; from: 0; to: 360; duration: 1100; loops: Animation.Infinite }
                                }
                                Texto { text: modelData + (parent.actual ? "…" : ""); color: parent.actual ? Estilo.texto : Estilo.texto3; font.pixelSize: 12 }
                            }
                        }
                    }
                }
                // Plan: espera Hazlo / Cancelar
                Rectangle {
                    visible: Cerebro.estado === "plan"
                    width: parent.width; height: colPlan.implicitHeight + 20
                    radius: 14; color: Estilo.hundido
                    Column {
                        id: colPlan
                        x: 12; y: 10; width: parent.width - 24; spacing: 2
                        Repeater {
                            model: pg.resumen(Cerebro.plan)
                            delegate: Item {
                                required property var modelData
                                width: colPlan.width; height: 24
                                Simbolo { text: modelData[0]; color: Estilo.texto2; font.pixelSize: 15; anchors.verticalCenter: parent.verticalCenter }
                                Texto { x: 22; width: parent.width - 120; elide: Text.ElideRight; text: modelData[1]; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                                Texto { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: modelData[2]; color: Estilo.texto2; font.pixelSize: 11 }
                            }
                        }
                        Item {
                            width: colPlan.width; height: 30
                            Texto { anchors.verticalCenter: parent.verticalCenter; width: parent.width - 140; elide: Text.ElideRight; text: Cerebro.plan ? Cerebro.plan.resumen || "" : ""; color: Estilo.texto2; font.pixelSize: 11 }
                            Row {
                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                spacing: 6
                                BotonTexto { texto: "Cancelar"; onPulsado: Cerebro.cancelar() }
                                BotonTexto { texto: "Hazlo"; blanco: true; onPulsado: Cerebro.hazlo() }
                            }
                        }
                    }
                }
            } }
            delegate: Item {
                id: burbuja
                required property var modelData
                required property int index
                readonly property bool mia: modelData.de === "yo"
                readonly property bool ultima: index === Cerebro.mensajes.length - 1
                width: charla.width
                height: mia ? fondoB.height : Math.max(22, colG.implicitHeight)
                // Lo mio: burbuja clara a la derecha
                Rectangle {
                    id: fondoB
                    visible: burbuja.mia
                    anchors.right: parent.right
                    width: textoYo.width + 22; height: textoYo.height + 12
                    radius: 14; bottomRightRadius: 4
                    color: Estilo.texto
                    Texto {
                        id: textoYo
                        x: 11; y: 6
                        width: Math.min(implicitWidth, charla.width * 0.72)
                        wrapMode: Text.Wrap
                        text: burbuja.mia ? burbuja.modelData.texto : ""
                        color: Estilo.fondo; font.pixelSize: 13
                    }
                }
                // Lo de la Gota: su cara a la izquierda, el texto y quiza una tarjeta
                CaraGota { visible: !burbuja.mia; width: 22; height: 22 }
                Column {
                    id: colG
                    visible: !burbuja.mia
                    x: 32; width: charla.width - 32
                    spacing: 6
                    Texto {
                        width: parent.width; topPadding: 2
                        wrapMode: Text.Wrap
                        text: burbuja.mia ? "" : burbuja.modelData.texto
                        color: Estilo.texto; font.pixelSize: 13; lineHeight: 1.15
                    }
                    TarjetaRespuesta { visible: !!burbuja.modelData.tarjeta; width: parent.width; datos: burbuja.modelData.tarjeta }
                    // Despues de aplicar un plan: Deshacer y Abrir carpeta
                    Row {
                        visible: burbuja.modelData.extra === "hecho" && burbuja.ultima
                        spacing: 6
                        BotonTexto { visible: Cerebro.puedeDeshacer; texto: "Deshacer"; icono: "undo"; onPulsado: Cerebro.deshacer() }
                        BotonTexto { visible: Cerebro.carpetaPlan !== ""; texto: "Abrir carpeta"; onPulsado: Quickshell.execDetached(["xdg-open", Cerebro.carpetaPlan]) }
                    }
                }
            }
        }

        // Sin conversacion: saludo y sugerencias con datos del equipo
        Column {
            id: vacia
            visible: !Cerebro.mensajes.length && !Cerebro.ocupada
            anchors { left: parent.left; right: parent.right; bottom: entrada.top; bottomMargin: 10 }
            spacing: 10
            Row {
                spacing: 12
                Asistente { width: 40; height: 40; fondoNegro: true; emocion: Cerebro.emocion || "normal"; visible: !Cerebro.mensajes.length && !Cerebro.ocupada && pg.activa }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Texto { text: pg.saludo; font.pixelSize: 16; font.weight: Font.DemiBold }
                    Texto { text: "¿En qué te ayudo?"; color: Estilo.texto2; font.pixelSize: 12 }
                }
            }
            Grid {
                width: parent.width
                columns: 2; columnSpacing: 6; rowSpacing: 6
                Repeater {
                    model: pg.sugerencias
                    delegate: Rectangle {
                        required property var modelData
                        width: (vacia.width - 6) / 2; height: 40; radius: 12
                        color: zSug.containsMouse ? Estilo.hover : Estilo.tarjeta
                        border.width: 1; border.color: Estilo.linea
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                        Rectangle {
                            x: 8; anchors.verticalCenter: parent.verticalCenter
                            width: 24; height: 24; radius: 7
                            color: Qt.alpha(modelData.color, 0.18)
                            Simbolo { anchors.centerIn: parent; text: modelData.icono; color: modelData.color; font.pixelSize: 15 }
                        }
                        Column {
                            x: 40; width: parent.width - 48
                            anchors.verticalCenter: parent.verticalCenter
                            Texto { width: parent.width; elide: Text.ElideRight; text: modelData.titulo; font.pixelSize: 12 }
                            Texto { width: parent.width; elide: Text.ElideRight; text: modelData.detalle; color: Estilo.texto3; font.pixelSize: 11 }
                        }
                        MouseArea { id: zSug; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Cerebro.preguntar(modelData.pedir) }
                    }
                }
            }
        }

        // ---- Campo para escribir ----
        Rectangle {
            id: entrada
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 38; radius: 13
            color: Estilo.hundido
            border.width: 1; border.color: campo.activeFocus ? Estilo.apagado : "transparent"
            TextInput {
                id: campo
                anchors { left: parent.left; leftMargin: 13; right: enviar.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                clip: true
                color: Estilo.texto; selectionColor: Estilo.texto3
                font { family: Estilo.letra; pixelSize: 13 }
                onTextChanged: Cerebro.escribiendo = text !== ""
                onAccepted: { if (text.trim() && !Cerebro.ocupada) { Cerebro.preguntar(text); text = ""; } }
                Keys.onEscapePressed: { win.conGota = false; win.fijada = false; win.encima = false; }
                Texto { visible: !campo.text; anchors.verticalCenter: parent.verticalCenter; text: Cerebro.ocupada ? "Espera a que termine…" : "Pídele algo a " + Estilo.gota.nombre; color: Estilo.texto3 }
            }
            Rectangle {
                id: enviar
                anchors { right: parent.right; rightMargin: 5; verticalCenter: parent.verticalCenter }
                width: 28; height: 28; radius: 9
                color: Cerebro.ocupada ? Qt.alpha(Estilo.tono("rojo"), zEnviar.containsMouse ? 0.32 : 0.2)
                     : campo.text ? (zEnviar.containsMouse ? Estilo.aclarar(Estilo.acento) : Estilo.acento) : Estilo.hover
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(160) } }
                Simbolo { anchors.centerIn: parent; text: Cerebro.ocupada ? "stop" : "arrow_upward"; font.pixelSize: 18
                          color: Cerebro.ocupada ? Estilo.tono("rojo") : campo.text ? Estilo.sobreAcento : Estilo.texto3 }
                MouseArea { cursorShape: Qt.PointingHandCursor; id: zEnviar; hoverEnabled: true; anchors.fill: parent; onClicked: Cerebro.ocupada ? Cerebro.detener() : campo.accepted() }
            }
        }
    }
    // Boton con texto (y quiza icono): blanco = la accion principal
    // Cara pequena de la Gota (dibujo fijo, sin animacion por cuadro): al lado de cada respuesta
    component CaraGota: Rectangle {
        radius: width / 2
        color: Estilo.hundido; border.width: 1; border.color: Estilo.linea
        Row {
            anchors.centerIn: parent
            spacing: Math.max(2, parent.width * 0.12)
            Repeater { model: 2; Rectangle { width: Math.max(2, parent.parent.width * 0.13); height: parent.parent.height * 0.28; radius: width / 2; color: Estilo.texto } }
        }
    }
    // Tarjeta de una respuesta (bloque ```tarjeta de la Gota): filas con barra y botones
    component TarjetaRespuesta: Rectangle {
        id: tr
        property var datos
        readonly property var colores: [Estilo.tono("cafe"), Estilo.tono("azul"), Estilo.tono("verde"), Estilo.tono("musica")]
        height: colT.implicitHeight + 18; radius: 12
        color: Estilo.tarjeta; border.width: 1; border.color: Estilo.linea
        function usar(b) {
            if (b.pedir) { Cerebro.preguntar(String(b.pedir)); return; }
            // Solo carpetas o archivos de la casa, y nada que se ejecute al abrirlo
            const casa = Quickshell.env("HOME"), r = String(b.abrir || "");
            if (r.startsWith(casa + "/") && !r.includes("..") && !/\.(desktop|sh|appimage|exe|py|bin|run|jar)$/i.test(r))
                Quickshell.execDetached(["xdg-open", r]);
        }
        Column {
            id: colT
            x: 10; y: 9; width: parent.width - 20
            spacing: 7
            Repeater {
                model: tr.datos && tr.datos.filas ? Array.from(tr.datos.filas).slice(0, 4) : []
                delegate: Column {
                    required property var modelData
                    required property int index
                    width: colT.width; spacing: 4
                    Item {
                        width: parent.width; height: 16
                        Texto { width: parent.width - 80; elide: Text.ElideRight; text: modelData.texto || ""; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
                        Texto { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: modelData.valor || ""; color: Estilo.texto2; font.pixelSize: 12 }
                    }
                    Rectangle {
                        visible: modelData.parte !== undefined
                        width: parent.width; height: 4; radius: 2; color: Estilo.hundido
                        Rectangle { width: parent.width * Math.max(0, Math.min(1, Number(modelData.parte) || 0)); height: 4; radius: 2; color: tr.colores[index % 4] }
                    }
                }
            }
            Row {
                spacing: 6
                Repeater {
                    model: tr.datos && tr.datos.botones ? Array.from(tr.datos.botones).slice(0, 2) : []
                    delegate: BotonTexto { required property var modelData; required property int index; texto: modelData.texto || ""; blanco: index === 0; onPulsado: tr.usar(modelData) }
                }
            }
        }
    }
    component BotonTexto: Rectangle {
        id: bt
        property string texto
        property string icono: ""
        property bool blanco: false
        signal pulsado()
        width: filaBt.implicitWidth + 22; height: 28; radius: 9
        color: blanco ? Estilo.activo : (zbt.containsMouse ? Estilo.realce : Estilo.tarjeta)
        border.width: 1; border.color: blanco ? Estilo.activoBorde : Estilo.linea
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        scale: zbt.pressed ? 0.93 : 1
        Behavior on scale { NumberAnimation { duration: Estilo.t(zbt.pressed ? 80 : 380); easing.type: zbt.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2.2) } }
        Row {
            id: filaBt
            anchors.centerIn: parent
            spacing: 4
            Simbolo { visible: bt.icono !== ""; text: bt.icono; font.pixelSize: 15; color: bt.blanco ? Estilo.iconoActivo : Estilo.texto; anchors.verticalCenter: parent.verticalCenter }
            Texto { text: bt.texto; font.pixelSize: 12; color: bt.blanco ? Estilo.enActivo : Estilo.texto; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { cursorShape: Qt.PointingHandCursor; id: zbt; anchors.fill: parent; hoverEnabled: true; onClicked: bt.pulsado() }
    }

    // ---------------- Piezas ----------------
    component Texto: Text {
        color: Estilo.texto
        font { family: Estilo.letra; pixelSize: 13; letterSpacing: -0.08 }
    }
    component Simbolo: Text {
        font { family: "Material Symbols Rounded"; pixelSize: 18 }
        font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 24 }
        renderType: Text.NativeRendering
        color: Estilo.texto
    }
    component Chip: Rectangle {
        id: chip
        property string texto
        property bool blanco: false
        signal pulsado()
        width: tc.implicitWidth + 18; height: 22; radius: 8
        color: blanco ? Estilo.activo : (zc.containsMouse ? Estilo.apagado : Estilo.hover)
        border.width: 1; border.color: blanco ? Estilo.activoBorde : Estilo.linea
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        Texto { id: tc; anchors.centerIn: parent; text: chip.texto; font.pixelSize: 11; color: chip.blanco ? Estilo.enActivo : Estilo.texto }
        MouseArea { cursorShape: Qt.PointingHandCursor; id: zc; anchors.fill: parent; hoverEnabled: true; onClicked: chip.pulsado() }
    }
    component BotonRedondo: Rectangle {
        id: br
        property string icono
        property bool grande: false
        property bool blanco: false
        property bool tenue: false
        property string clave: ""           // en Onix, el boton blanco lleva su color de iOS
        readonly property bool conTono: clave !== ""
        signal pulsado()
        width: grande ? 44 : 32; height: width; radius: width / 2
        color: blanco ? (conTono ? Estilo.ios(clave, Estilo.activo) : Estilo.activo) : (zb.containsMouse ? Estilo.realce : Estilo.nada)
        border.width: 1; border.color: blanco ? Estilo.mezclar(Estilo.activoBorde, "transparent", conTono ? Estilo.mezclaIos : 0) : Estilo.linea
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        scale: zb.pressed ? 0.86 : 1
        Behavior on scale { NumberAnimation { duration: Estilo.t(zb.pressed ? 80 : 400); easing.type: zb.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2.4) } }
        Simbolo { anchors.centerIn: parent; text: br.icono; font.pixelSize: br.grande ? 26 : 20; color: br.blanco ? (br.conTono ? Estilo.sobreIos(br.clave, Estilo.iconoActivo) : Estilo.iconoActivo) : br.tenue ? Estilo.texto3 : Estilo.texto }
        MouseArea { cursorShape: Qt.PointingHandCursor; id: zb; anchors.fill: parent; hoverEnabled: true; onClicked: br.pulsado() }
    }
    // Selector con pastilla que se desliza (pestanas y perfil de energia)
    component Selector: Rectangle {
        id: sel
        property var opciones: []          // [[icono, texto, clave], ...]
        property var colores: ({})
        property string elegida
        signal elegir(string clave)
        height: 32; radius: 13; color: Estilo.hundido
        readonly property int indice: Math.max(0, opciones.findIndex(o => o[2] === elegida))
        readonly property bool pinta: !!colores[elegida]     // opcion con color propio (perfiles de energia)
        Rectangle {
            y: 3; height: 26; radius: 10
            width: (sel.width - 6) / Math.max(1, sel.opciones.length)
            x: 3 + width * sel.indice
            color: sel.pinta ? sel.colores[sel.elegida] : Estilo.activo
            border.width: 1; border.color: sel.pinta ? "transparent" : Estilo.activoBorde
            Behavior on x { NumberAnimation { duration: Estilo.t(460); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaRebote } }
            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(300) } }
        }
        Row {
            x: 3; y: 3
            Repeater {
                model: sel.opciones
                delegate: Item {
                    required property var modelData
                    readonly property bool on: modelData[2] === sel.elegida
                    width: (sel.width - 6) / sel.opciones.length; height: 26
                    Rectangle {
                        anchors.fill: parent; radius: height / 2
                        color: !on && zs.containsMouse ? Estilo.realce : Estilo.nada
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                    }
                    Row {
                        anchors.centerIn: parent; spacing: 5
                        Simbolo { text: modelData[0]; font.pixelSize: 15; color: on ? (sel.pinta ? "#111111" : Estilo.enActivo) : (zs.containsMouse ? Estilo.texto : Estilo.texto2); anchors.verticalCenter: parent.verticalCenter
                            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(200) } } }
                        Texto { text: modelData[1]; font.pixelSize: 12; color: on ? (sel.pinta ? "#111111" : Estilo.enActivo) : (zs.containsMouse ? Estilo.texto : Estilo.texto2); anchors.verticalCenter: parent.verticalCenter
                            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(200) } } }
                    }
                    MouseArea { cursorShape: Qt.PointingHandCursor; id: zs; anchors.fill: parent; hoverEnabled: true; onClicked: sel.elegir(modelData[2]) }
                }
            }
        }
    }
    // Medidor de la RAM en uso (GB), con marcas como un velocimetro
    component Medidor: Item {
        id: med
        property real valor
        property real maximo
        property string etiqueta
        property real visto: valor
        Behavior on visto { NumberAnimation { duration: Estilo.t(1000); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaRebote } }
        width: 96; height: 96
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {   // pista
                strokeColor: Estilo.hundido; strokeWidth: 8; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: 48; centerY: 48; radiusX: 35; radiusY: 35; startAngle: 135; sweepAngle: 270 }
            }
            ShapePath {   // valor
                strokeWidth: 8; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                strokeColor: Estilo.acento
                PathAngleArc { centerX: 48; centerY: 48; radiusX: 35; radiusY: 35; startAngle: 135; sweepAngle: Math.max(1, 270 * Math.min(1, med.visto / med.maximo)) }
            }
        }
        Repeater {   // marcas
            model: 21
            delegate: Rectangle {
                required property int index
                readonly property bool mayor: index % 5 === 0
                readonly property real ang: (135 + index * 13.5) * Math.PI / 180
                width: mayor ? 1.6 : 1; height: mayor ? 5 : 3; radius: 1
                color: mayor ? Estilo.texto3 : Estilo.apagado
                x: 48 + Math.cos(ang) * 44 - width / 2; y: 48 + Math.sin(ang) * 44 - height / 2
                rotation: (135 + index * 13.5) + 90
            }
        }
        Column {
            anchors.centerIn: parent
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: med.visto.toFixed(1); font.pixelSize: 24; font.weight: Font.DemiBold; font.family: Estilo.fuenteMono; font.features: { "tnum": 1 } }
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: med.etiqueta; color: Estilo.texto2; font.pixelSize: 9; font.family: Estilo.fuenteMono }
        }
    }
    // Tarjeta con mini grafica en vivo
    component Tarjeta: Rectangle {
        id: tar
        property string icono
        property string titulo
        property var valor
        property string unidad
        property var hist: []
        height: 76; radius: 15
        color: zt.containsMouse ? Estilo.realce : Estilo.tarjeta
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(200) } }
        transform: Translate { y: zt.containsMouse ? -2 : 0; Behavior on y { NumberAnimation { duration: Estilo.t(380); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2) } } }
        Row { x: 10; y: 8; spacing: 4
            Simbolo { text: tar.icono; font.pixelSize: 13; color: Estilo.texto2; anchors.verticalCenter: parent.verticalCenter }
            Texto { text: tar.titulo; color: Estilo.texto2; font.pixelSize: 11 } }
        Row { x: 10; y: 24; spacing: 3
            Texto { text: tar.valor; font.pixelSize: 17; font.weight: Font.DemiBold; font.family: Estilo.fuenteMono; font.features: { "tnum": 1 } }
            Texto { text: tar.unidad; color: Estilo.texto3; font.pixelSize: 10; font.family: Estilo.fuenteMono; anchors.baseline: parent.children[0].baseline } }
        Canvas {
            id: graf
            x: 10; y: 50; width: parent.width - 20; height: 20
            renderStrategy: Canvas.Cooperative
            onPaint: {
                const g = getContext("2d"), h = tar.hist; g.reset();
                if (h.length < 2) return;
                const mn = Math.min(...h) - 2, mx = Math.max(...h) + 2, w = width;
                const pt = (v, i) => [i / (h.length - 1) * w, 18 - (v - mn) / (mx - mn) * 15];
                g.beginPath(); h.forEach((v, i) => { const [a, b] = pt(v, i); i ? g.lineTo(a, b) : g.moveTo(a, b); });
                g.strokeStyle = Estilo.texto; g.lineWidth = 1.4; g.lineJoin = "round"; g.stroke();
                g.lineTo(w, 20); g.lineTo(0, 20); g.closePath();
                const gr = g.createLinearGradient(0, 0, 0, 20); gr.addColorStop(0, "rgba(255,255,255,0.18)"); gr.addColorStop(1, "rgba(255,255,255,0)");
                g.fillStyle = gr; g.fill();
                const [lx, ly] = pt(h[h.length - 1], h.length - 1);
                g.fillStyle = Estilo.acento; g.beginPath(); g.arc(lx - 1.5, ly, 2, 0, 7); g.fill();
            }
        }
        onHistChanged: graf.requestPaint()
        MouseArea { id: zt; anchors.fill: parent; hoverEnabled: true }
    }
}
