import QtQuick
import QtQuick.Effects
import Qt5Compat.GraphicalEffects as GE
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam
import Quickshell.Services.Mpris
import "formas.js" as Formas

// Pantalla de bloqueo (aprobada la opcion "como el iPhone"): el fondo desenfocado, la hora arriba,
// en el centro lo que suena (portada a la izquierda, letra a la derecha) y abajo la Gota, el
// usuario y una pildora para la contrasena.
// - Cada tecla: la Gota cambia de forma y color y en la pildora aparece esa misma forma. Solo al
//   pulsar Enter pone la cara de acierto (capsula verde) o de error (trebol).
// - Al entrar: la pantalla sube sola como si se arrastrara; su borde de abajo es liquid glass
//   (vidrio-bloqueo.frag) y detras queda el fondo desenfocado. Luego aparece el escritorio con
//   un fundido: es una foto tomada justo antes de bloquear, asi no salta nada al desbloquear.
// Usa el bloqueo de sesion de Wayland (ext-session-lock): si Quickshell se cae con la pantalla
// bloqueada, niri la deja bloqueada. La contrasena la comprueba PAM con /etc/pam.d/swaylock.
// IPC: "bloqueo bloquear"; "bloqueo ensayo" muestra lo mismo sin bloquear (Esc lo cierra).
Scope {
    id: bloqueo

    property string clave: ""
    property string estado: "escribiendo"          // escribiendo | comprobando | error | dentro
    property bool ensayo: false
    readonly property bool bloqueado: cerrojo.locked
    property string fondo: ""
    property int foto: 0                            // cambia con cada bloqueo: recarga las fotos
    property int fotoLista: 0                       // la foto ya escrita (antes no se puede cargar)
    readonly property string carpetaFotos: Quickshell.env("XDG_RUNTIME_DIR")

    // Desbloqueo, en dos tiempos: la hoja sube (0 -> 1) y luego aparece el escritorio (0 -> 1).
    property bool animando: false
    property real subida: 0
    property real aparicion: 0

    // La Gota: forma y color nuevos con cada tecla.
    readonly property var colores: ["#ff3b30", "#ff6a00", "#ff9f0a", "#00c96f", "#14b8a6", "#1186ff", "#a26bff", "#ff2d92", "#94653a"]
    property var gota: Estilo.gota
    function gotaNueva() {
        let f = gota.forma, c = gota.color;
        while (f === gota.forma) f = Formas.LISTA[Math.floor(Math.random() * Formas.LISTA.length)];
        while (c === gota.color) c = colores[Math.floor(Math.random() * colores.length)];
        gota = { forma: f, color: c, cambia: true };
    }

    function preparar() {
        clave = ""; estado = "escribiendo"; animando = false; subida = 0; aparicion = 0;
        formas.clear(); gota = Estilo.gota;
    }
    // Antes de bloquear: cierra lo abierto, espera a que se vaya y saca una foto de cada pantalla.
    function bloquear() {
        if (cerrojo.locked || fotografiar.running) return;
        preparar(); foto++; destino = "bloquear"; esperaFoto.restart();
    }
    function ensayar() { preparar(); foto++; destino = "ensayo"; esperaFoto.restart(); }
    // Solo en el ensayo: hace como si la contrasena fuera buena, para ver la salida.
    function ensayarSalida() { if (ensayo && !animando) { estado = "dentro"; clave = ""; entrar.restart(); } }
    property string destino: ""
    Timer { id: esperaFoto; interval: 320; onTriggered: { leerFondo.running = true; fotografiar.running = true; } }
    Process {
        id: fotografiar
        command: ["sh", "-c", "rm -f \"$1\"/menisco-bloqueo-*.png; for o in $(niri msg -j outputs | jq -r 'keys[]'); do grim -o \"$o\" \"$1/menisco-bloqueo-$o-$2.png\"; done",
                  "sh", bloqueo.carpetaFotos, String(bloqueo.foto)]
        // Pase lo que pase con la foto, se bloquea igual.
        onExited: { bloqueo.fotoLista = bloqueo.foto; if (bloqueo.destino === "bloquear") cerrojo.locked = true; else bloqueo.ensayo = true; }
    }
    Process {
        id: leerFondo
        command: ["sh", "-c", "awww query 2>/dev/null | sed -n 's/.*image: //p' | head -1"]
        stdout: StdioCollector { onStreamFinished: bloqueo.fondo = text.trim() }
    }

    // ---- Contrasena ----
    ListModel { id: formas }       // una forma por letra: { forma, tinte }
    function teclear(ev) {
        if (estado === "comprobando" || estado === "dentro" || animando) return;
        if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) { comprobar(); return; }
        if (ev.key === Qt.Key_Escape) {
            if (ensayo && !clave) { ensayo = false; return; }
            clave = ""; formas.clear(); estado = "escribiendo"; gota = Estilo.gota; return;
        }
        if (ev.key === Qt.Key_Backspace) {
            if (!clave) return;
            clave = clave.slice(0, -1); if (formas.count > clave.length) formas.remove(formas.count - 1);
            estado = "escribiendo"; gotaNueva(); return;
        }
        if (ev.text && ev.text.length === 1 && ev.text.charCodeAt(0) >= 32) {
            if (estado === "error") formas.clear();
            clave += ev.text; estado = "escribiendo"; gotaNueva();
            if (formas.count < 16) formas.append({ forma: gota.forma, tinte: gota.color });
        }
    }
    function comprobar() {
        if (!clave) return;
        estado = "comprobando";
        pam.start();
    }
    PamContext {
        id: pam
        config: "swaylock"
        onResponseRequiredChanged: if (responseRequired) respond(bloqueo.clave)
        onCompleted: result => {
            if (result === PamResult.Success) { bloqueo.estado = "dentro"; bloqueo.clave = ""; entrar.restart(); }
            else bloqueo.fallo();
        }
        onError: bloqueo.fallo()
    }
    function fallo() { clave = ""; estado = "error"; borrarFormas.restart(); }
    Timer { id: borrarFormas; interval: 650; onTriggered: formas.clear() }

    SequentialAnimation {
        id: entrar
        PauseAnimation { duration: 380 }                  // que se vea la cara de acierto
        ScriptAction { script: bloqueo.animando = true }
        // A la vez, como el iPhone: mientras la hoja sube, el escritorio de debajo se asienta.
        ParallelAnimation {
            NumberAnimation { target: bloqueo; property: "subida"; from: 0; to: 1; duration: Estilo.t(820); easing.type: Easing.InOutCubic }
            NumberAnimation { target: bloqueo; property: "aparicion"; from: 0; to: 1; duration: Estilo.t(940); easing.type: Easing.InOutCubic }
        }
        ScriptAction {
            script: {
                if (bloqueo.ensayo) bloqueo.ensayo = false; else cerrojo.locked = false;
                Quickshell.execDetached(["sh", "-c", "rm -f \"$1\"/menisco-bloqueo-*.png", "sh", bloqueo.carpetaFotos]);
            }
        }
    }

    WlSessionLock {
        id: cerrojo
        WlSessionLockSurface {
            id: superficie
            color: "black"
            Pantalla { anchors.fill: parent; nombre: superficie.screen ? superficie.screen.name : "" }
        }
    }

    // Ensayo: lo mismo en una ventana comun, sin bloquear la sesion.
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: ventanaEnsayo
            required property var modelData
            screen: modelData
            visible: bloqueo.ensayo
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "bloqueo-ensayo"
            WlrLayershell.keyboardFocus: bloqueo.ensayo ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            color: "black"
            Pantalla { anchors.fill: parent; nombre: ventanaEnsayo.modelData.name }
        }
    }

    // ---------------- Una pantalla ----------------
    component Pantalla: Item {
        id: pan
        property string nombre
        focus: true
        Keys.onPressed: ev => { bloqueo.teclear(ev); ev.accepted = true; }
        Component.onCompleted: forceActiveFocus()

        Image {
            id: imagen
            anchors.fill: parent
            source: bloqueo.fondo ? "file://" + bloqueo.fondo : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 1280
            asynchronous: true
            visible: false
        }

        // Lo de detras: el escritorio (la foto de antes de bloquear), ya puesto desde que empieza a subir
        // la hoja: algo ampliado, oscuro y desenfocado, y se asienta a la vez que la hoja se va.
        // El fondo desenfocado queda solo por si la foto no llego a cargarse.
        Item {
            id: detras
            anchors.fill: parent
            visible: bloqueo.animando
            clip: true
            MultiEffect {
                anchors.fill: parent
                source: imagen
                blurEnabled: true; blur: 1; blurMax: 64
                brightness: -0.22
            }
            Image {
                id: fotoEscritorio
                anchors.fill: parent
                source: pan.nombre && bloqueo.fotoLista > 0 ? "file://" + bloqueo.carpetaFotos + "/menisco-bloqueo-" + pan.nombre + "-" + bloqueo.fotoLista + ".png" : ""
                cache: false; asynchronous: true
                visible: false
            }
            MultiEffect {
                anchors.fill: parent
                source: fotoEscritorio
                visible: fotoEscritorio.status === Image.Ready
                scale: 1.07 - 0.07 * bloqueo.aparicion
                blurEnabled: true; blur: 0.7 * (1 - bloqueo.aparicion); blurMax: 48
                brightness: -0.35 * (1 - bloqueo.aparicion)
            }
        }

        // La pantalla de bloqueo en si.
        Item {
            id: hoja
            anchors.fill: parent
            Item {
                id: fondoHoja
                anchors.fill: parent
                MultiEffect {
                    anchors.fill: parent
                    source: imagen
                    blurEnabled: true; blur: 1; blurMax: 64
                    saturation: 0.15; brightness: -0.22
                }
                Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.25 }
            }
            // Lo que ve el vidrio del boton de encendido: este mismo fondo, asi la luz coincide.
            ShaderEffectSource { id: texFondoHoja; sourceItem: fondoHoja; visible: false }

            // Fecha y hora
            SystemClock { id: reloj; precision: SystemClock.Seconds }
            Column {
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.08 }
                spacing: -6
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: reloj.date.toLocaleDateString(Qt.locale("es_MX"), "dddd d 'de' MMMM")
                    color: "#ffffff"; opacity: 0.85
                    font { family: Estilo.letra; pixelSize: 22; weight: Font.DemiBold }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatTime(reloj.date, Estilo.valor("reloj12") ? "h:mm" : "H:mm")
                    color: "#ffffff"
                    font { family: Estilo.fuenteSerif; pixelSize: 148; weight: Font.Normal; letterSpacing: -2 }
                }
            }

            Musica { anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: parent.height * 0.02 } }

            // La isla, en reposo: con la forma que tenga en Ajustes, sin widgets, solo un candado
            IslaCandado {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
            }

            // Abajo: la Gota, el usuario y la contrasena
            Column {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: parent.height * 0.1 }
                spacing: 12
                Rectangle {
                    id: nido
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 64; height: 64; radius: 32; color: "#000000"
                    border.width: 1; border.color: zonaGota.containsMouse ? "#66ffffff" : "#33ffffff"
                    Behavior on border.color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(160) } }
                    scale: zonaGota.pressed ? 0.88 : zonaGota.containsMouse ? 1.06 : 1
                    Behavior on scale { NumberAnimation { duration: Estilo.t(zonaGota.pressed ? 90 : 420); easing.type: zonaGota.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2.6) } }
                    Asistente {
                        anchors.centerIn: parent
                        width: 56; height: 56
                        fondoNegro: true
                        gota: bloqueo.gota
                        emocion: bloqueo.estado === "error" ? "confuso" : bloqueo.estado === "dentro" ? "feliz" : "normal"
                    }
                    // Un toque: otra forma, por gusto.
                    MouseArea { id: zonaGota; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { pan.forceActiveFocus(); if (bloqueo.estado !== "comprobando" && bloqueo.estado !== "dentro") bloqueo.gotaNueva(); } }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Quickshell.env("USER")
                    color: "#ffffff"; font { family: Estilo.fuenteSerif; pixelSize: 30; weight: Font.Normal }
                }
                Pildora { anchors.horizontalCenter: parent.horizontalCenter; foco: pan }
            }
            Text {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 28 }
                text: bloqueo.ensayo ? "Ensayo · Esc para salir" : "Escriba su contraseña y pulse Enter"
                color: "#ffffff"; opacity: 0.5
                font { family: Estilo.letra; pixelSize: 12 }
            }
            Energia {
                anchors { right: parent.right; bottom: parent.bottom; rightMargin: 30; bottomMargin: 24 }
                fuente: texFondoHoja; foco: pan
            }
        }

        // Desbloqueo: el shader dibuja la hoja subiendo con su borde de vidrio sobre lo de detras.
        ShaderEffectSource { id: texHoja; sourceItem: hoja; hideSource: bloqueo.animando; live: true; visible: false }
        ShaderEffectSource { id: texDetras; sourceItem: detras; hideSource: bloqueo.animando; live: true; visible: false }
        ShaderEffect {
            anchors.fill: parent
            visible: bloqueo.animando
            property var hoja: texHoja
            property var detras: texDetras
            property size tam: Qt.size(width, height)
            property real borde: height * (1 - bloqueo.subida)
            property real radio: 56
            property real banda: 150
            property real fuerza: 70
            property real croma: 0.45
            fragmentShader: Qt.resolvedUrl("vidrio-bloqueo.frag.qsb")
        }
    }

    // ---------------- La isla con un candado ----------------
    // Misma forma que la isla de verdad (la elegida en Ajustes > Isla), pero sin nada dentro salvo un
    // candado como el de Apple. Con la contrasena mal, se sacude; al acertar, se abre.
    component IslaCandado: Item {
        id: ic
        readonly property real ancho: 150
        readonly property real alto: 42
        readonly property string tipo: Estilo.valor("islaForma")
        readonly property var ajuste: Estilo.ajusteForma(tipo)
        width: ancho + 80; height: alto + 20
        // Un temblor lateral (contrasena incorrecta), como el candado del iPhone
        transform: Translate { id: sacudida }
        SequentialAnimation {
            running: bloqueo.estado === "error"
            NumberAnimation { target: sacudida; property: "x"; to: -12; duration: 50 }
            NumberAnimation { target: sacudida; property: "x"; to: 10; duration: 70 }
            NumberAnimation { target: sacudida; property: "x"; to: -6; duration: 60 }
            NumberAnimation { target: sacudida; property: "x"; to: 0; duration: 60 }
        }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: Estilo.fondo
                strokeWidth: -1
                PathSvg {
                    path: {
                        const x0 = ic.width / 2 - ic.ancho / 2;
                        return Estilo.trazoForma(Estilo.mitadForma(ic.tipo, x0 - ic.ajuste[0], ic.alto, 20, 18), ic.width / 2);
                    }
                }
            }
        }
        // Candado: cuerpo redondeado y asa. Abierto, el asa sube y se separa del lado derecho.
        Item {
            id: candado
            width: 13; height: 16
            x: (parent.width - width) / 2
            y: ic.ajuste[1] + (ic.alto - height) / 2 + 1
            readonly property bool abierto: bloqueo.estado === "dentro"
            Rectangle {
                id: cuerpo
                anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                width: 11.8; height: 9; radius: 2.4
                color: "#ffffff"
            }
            Shape {
                id: asa
                width: 13; height: 8
                x: 0; y: 0
                preferredRendererType: Shape.CurveRenderer
                // Cerrada: el asa llega al cuerpo por los dos lados. Abierta: sube y el lado derecho queda suelto.
                property real subida: candado.abierto ? 2.6 : 0
                Behavior on subida { NumberAnimation { duration: Estilo.t(380); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(1.8) } }
                ShapePath {
                    strokeColor: "#ffffff"; strokeWidth: 1.7; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    startX: 3.4; startY: 8
                    PathLine { x: 3.4; y: 4.6 - asa.subida }
                    PathArc { x: 9.6; y: 4.6 - asa.subida; radiusX: 3.1; radiusY: 3.1; direction: PathArc.Clockwise }
                    PathLine { x: 9.6; y: candado.abierto ? 5.6 - asa.subida : 8 }
                }
            }
        }
    }

    // Vidrio del boton y del menu: el liquid glass de los widgets iOS (widgets/ios/vidrio.frag):
    // filo fino con brillo, refraccion en una banda junto al borde y un tinte negro del 10 %.
    // fuente: textura del fondo de la pantalla de bloqueo; gx/gy: donde cae el vidrio en ella.
    component VidrioBloqueo: ShaderEffect {
        id: vd
        property Item fuente
        property real gx: 0
        property real gy: 0
        property real radio: 20
        property real redondez: 4
        property real bandaVidrio: 24
        property real escalaVidrio: 50
        readonly property real anchoF: fuente && fuente.sourceItem ? Math.max(1, fuente.sourceItem.width) : 1
        readonly property real altoF: fuente && fuente.sourceItem ? Math.max(1, fuente.sourceItem.height) : 1
        fragmentShader: Qt.resolvedUrl("widgets/ios/vidrio.frag.qsb")
        property variant backdrop: fuente
        property size size: Qt.size(Math.max(1, width), Math.max(1, height))
        property real radius: radio
        property real roundness: redondez
        property real refractThickness: bandaVidrio
        property real refractIOR: 1.7
        property real refractScale: escalaVidrio
        property real chromaStrength: 0.3
        property vector4d tint: Qt.vector4d(0, 0, 0, 0.10)
        property vector4d tintBottom: Qt.vector4d(0, 0, 0, 0)
        property vector2d uvOffset: Qt.vector2d(gx / anchoF, gy / altoF)
        property vector2d uvScale: Qt.vector2d(width / anchoF, height / altoF)
        property vector2d mousePos: Qt.vector2d(-1, -1)
        property real mouseFade: 0
        property real specStrength: 0.7
        property vector4d overlayDarken: Qt.vector4d(0, 0, 0, 0)
    }

    // ---------------- Boton de encendido (abajo a la derecha) ----------------
    // Un boton de liquid glass (el mismo vidrio que el dock). Al pasar el raton, o con un clic, sale
    // encima un menu de vidrio con Suspender, Reiniciar y Apagar. No pide contrasena, como en el Mac.
    // En el ensayo no hace nada: solo avisa de lo que habria hecho.
    component Energia: Item {
        id: en
        property Item fuente            // textura del fondo del bloqueo (la dobla el vidrio)
        property Item foco
        property bool abierto: false
        property string aviso: ""
        width: 200; height: boton.height + menu.height + 10
        function accion(id) {
            abierto = false;
            if (foco) foco.forceActiveFocus();
            if (bloqueo.ensayo) {
                aviso = ({ suspender: "Ensayo: se suspendería", reiniciar: "Ensayo: se reiniciaría", apagar: "Ensayo: se apagaría" })[id];
                quitarAviso.restart(); return;
            }
            Quickshell.execDetached(["systemctl", ({ suspender: "suspend", reiniciar: "reboot", apagar: "poweroff" })[id]]);
        }
        Timer { id: cerrar; interval: 280; onTriggered: en.abierto = false }
        Timer { id: quitarAviso; interval: 1800; onTriggered: en.aviso = "" }
        function dentro(h) { if (h) cerrar.stop(); else cerrar.restart(); }

        // ---- Menu ----
        Item {
            id: menu
            width: 196; height: 3 * 44 + 12
            anchors { right: parent.right; bottom: boton.top; bottomMargin: 10 }
            opacity: en.abierto ? 1 : 0
            visible: opacity > 0.01
            scale: en.abierto ? 1 : 0.92
            transformOrigin: Item.BottomRight
            Behavior on opacity { NumberAnimation { duration: Estilo.t(200) } }
            Behavior on scale { NumberAnimation { duration: Estilo.t(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
            HoverHandler { onHoveredChanged: en.dentro(hovered) }
            VidrioBloqueo { anchors.fill: parent; fuente: en.fuente; radio: 22; redondez: 4; bandaVidrio: 26; escalaVidrio: 55; gx: en.x + menu.x; gy: en.y + menu.y }
            Column {
                x: 6; y: 6; width: parent.width - 12
                Repeater {
                    model: [["suspender", "bedtime", "Suspender"], ["reiniciar", "restart_alt", "Reiniciar"], ["apagar", "power_settings_new", "Apagar"]]
                    delegate: Rectangle {
                        id: op
                        required property var modelData
                        readonly property bool rojo: modelData[0] === "apagar"
                        width: parent.width; height: 44; radius: 14
                        color: zOp.containsMouse ? (rojo ? "#4dff453a" : "#26ffffff") : "transparent"
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                        Row {
                            x: 12; anchors.verticalCenter: parent.verticalCenter
                            spacing: 12
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: op.modelData[1]; color: op.rojo && zOp.containsMouse ? "#ff8a80" : "#ffffff"
                                font { family: "Material Symbols Rounded"; pixelSize: 20 }
                                font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 24 }
                                renderType: Text.NativeRendering
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: op.modelData[2]; color: "#ffffff"
                                font { family: Estilo.letra; pixelSize: 14; weight: Font.Medium }
                            }
                        }
                        MouseArea { id: zOp; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: en.accion(op.modelData[0]) }
                    }
                }
            }
        }

        // ---- Boton ----
        Item {
            id: boton
            width: 50; height: 50
            anchors { right: parent.right; bottom: parent.bottom }
            scale: zBoton.pressed ? 0.92 : zBoton.containsMouse || en.abierto ? 1.06 : 1
            Behavior on scale { NumberAnimation { duration: Estilo.t(240); easing.type: Easing.OutCubic } }
            VidrioBloqueo { anchors.fill: parent; fuente: en.fuente; radio: 25; redondez: 2; bandaVidrio: 16; escalaVidrio: 40; gx: en.x + boton.x; gy: en.y + boton.y }
            Text {
                anchors.centerIn: parent
                text: "power_settings_new"; color: "#ffffff"
                font { family: "Material Symbols Rounded"; pixelSize: 22 }
                font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 24 }
                renderType: Text.NativeRendering
            }
            MouseArea {
                id: zBoton
                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onContainsMouseChanged: { en.dentro(containsMouse); if (containsMouse) en.abierto = true; }
                onClicked: en.abierto = true
            }
        }
        Text {
            anchors { right: boton.left; rightMargin: 14; verticalCenter: boton.verticalCenter }
            text: en.aviso; color: "#ffffff"
            opacity: en.aviso ? 0.75 : 0
            Behavior on opacity { NumberAnimation { duration: Estilo.t(200) } }
            font { family: Estilo.letra; pixelSize: 12 }
        }
    }

    // ---------------- Contrasena (diseno "Linea") ----------------
    // Sin caja: las formas arriba, la etiqueta en versalitas y una raya fina debajo.
    component Pildora: Rectangle {
        id: pil
        property Item foco
        width: 260; height: 54
        readonly property bool mal: bloqueo.estado === "error"
        color: "transparent"
        scale: zonaPil.pressed ? 0.97 : 1
        Behavior on scale { NumberAnimation { duration: Estilo.t(zonaPil.pressed ? 80 : 380); easing.type: zonaPil.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2.4) } }
        transform: Translate { id: temblor }
        SequentialAnimation {
            running: pil.mal
            NumberAnimation { target: temblor; property: "x"; to: -14; duration: 50 }
            NumberAnimation { target: temblor; property: "x"; to: 12; duration: 70 }
            NumberAnimation { target: temblor; property: "x"; to: -8; duration: 60 }
            NumberAnimation { target: temblor; property: "x"; to: 5; duration: 50 }
            NumberAnimation { target: temblor; property: "x"; to: 0; duration: 60 }
        }
        MouseArea { id: zonaPil; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: if (pil.foco) pil.foco.forceActiveFocus() }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 30
            opacity: pil.mal ? 1 : 0.55
            Behavior on opacity { NumberAnimation { duration: Estilo.t(160) } }
            text: pil.mal ? "CONTRASEÑA INCORRECTA" : "CONTRASEÑA"
            color: pil.mal ? "#ff6961" : "#ffffff"
            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
            font { family: Estilo.letra; pixelSize: 11; weight: Font.Medium; letterSpacing: 1.8 }
        }
        // La raya: mas clara al pasar el raton o al escribir; roja si falla.
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width; height: 1
            color: pil.mal ? "#ff6961" : "#ffffff"
            opacity: pil.mal ? 0.9 : formas.count || zonaPil.containsMouse ? 0.75 : 0.4
            Behavior on opacity { NumberAnimation { duration: Estilo.t(200) } }
            Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
        }
        // Ancho de la fila de formas, sacado de la cuenta (14 + 6 de hueco cada una) y no de contentWidth:
        // el de ListView se calcula tarde y el cursor quedaba en medio de las formas.
        readonly property real anchoFormas: Math.min(formas.count ? formas.count * 20 - 6 : 0, width - 36)
        // Mientras comprueba, las formas hacen una ola.
        property real fase: 0
        NumberAnimation on fase { running: bloqueo.estado === "comprobando"; from: 0; to: Math.PI * 2; duration: 900; loops: Animation.Infinite }
        ListView {
            id: lista
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0
            width: pil.anchoFormas; height: 20
            orientation: ListView.Horizontal
            interactive: false
            spacing: 6
            model: formas
            delegate: Item {
                id: f
                required property string forma
                required property string tinte
                required property int index
                width: 14; height: 20
                Shape {
                    id: dibujo
                    anchors.centerIn: parent
                    width: 14; height: 14
                    preferredRendererType: Shape.CurveRenderer
                    readonly property real ola: bloqueo.estado === "comprobando" ? Math.max(0, Math.sin(pil.fase - f.index * 0.55)) : 0
                    y: -ola * 4
                    // La forma nace del color que tomo la Gota y se queda blanca; si falla, roja.
                    property color pintura: f.tinte
                    Timer { running: true; interval: 420; onTriggered: dibujo.pintura = "#ffffff" }
                    ShapePath {
                        fillColor: pil.mal ? "#ff6961" : dibujo.pintura
                        Behavior on fillColor { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(380) } }
                        strokeWidth: -1
                        PathPolyline {
                            path: {
                                const r = Formas.radios(f.forma), n = r.length, pts = [];
                                for (let i = 0; i <= n; i += 4) {
                                    const j = i % n, t = j / n * Math.PI * 2;
                                    pts.push(Qt.point(7 + Math.cos(t) * r[j] * 7, 7 - Math.sin(t) * r[j] * 7));
                                }
                                return pts;
                            }
                        }
                    }
                }
            }
            // Nace girando desde nada y se pasa un poco; al borrar se encoge.
            add: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "scale"; from: 0; to: 1; duration: Estilo.t(420); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(3) }
                    NumberAnimation { property: "rotation"; from: -120; to: 0; duration: Estilo.t(480); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(1.6) }
                    NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Estilo.t(140) }
                }
            }
            remove: Transition {
                ParallelAnimation {
                    NumberAnimation { property: "scale"; to: 0; duration: Estilo.t(200); easing.type: Easing.InBack }
                    NumberAnimation { property: "opacity"; to: 0; duration: Estilo.t(200) }
                }
            }
            displaced: Transition { NumberAnimation { property: "x"; duration: Estilo.t(300); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaRebote } }
            Behavior on width { NumberAnimation { duration: Estilo.t(300); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
        }
        // Cursor que parpadea: dice que la pildora escucha.
        Rectangle {
            width: 2; height: 18; radius: 1; color: "#ffffff"
            y: 1
            x: formas.count ? (pil.width + pil.anchoFormas) / 2 + 6 : pil.width / 2 - 1
            Behavior on x { NumberAnimation { duration: Estilo.t(300); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
            visible: bloqueo.estado === "escribiendo"
            SequentialAnimation on opacity { running: parent.visible; loops: Animation.Infinite
                NumberAnimation { to: 0; duration: 500; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 500; easing.type: Easing.InOutSine } }
        }
    }

    // ---------------- Lo que suena: portada y letra ----------------
    component Musica: Row {
        id: mu
        // Lo que suena; si nada suena, el ultimo reproductor de musica (los navegadores, al final).
        readonly property var r: Mpris.players.values.find(p => p.isPlaying)
            ?? Mpris.players.values.find(p => p.trackTitle && !/chrom|firefox|helium|zen|brave/i.test(p.identity + p.desktopEntry))
            ?? Mpris.players.values.find(p => p.trackTitle) ?? null
        visible: !!r && !!r.trackTitle
        spacing: 56
        Timer { interval: 250; repeat: true; running: mu.visible && mu.r && mu.r.isPlaying; onTriggered: mu.r.positionChanged() }

        // Letra sincronizada (letra.sh: LRCLIB y NetEase), igual que en la isla.
        property var letra: []
        property string letraDe: ""
        readonly property string cancion: r && r.trackTitle ? r.trackTitle + "|" + (r.trackArtist || "") : ""
        readonly property int actual: {
            let i = -1;
            const pos = r ? r.position + 0.3 : 0;
            for (let k = 0; k < letra.length && letra[k][0] <= pos; k++) i = k;
            return i;
        }
        function buscar() {
            if (!cancion || cancion === letraDe || buscador.running) return;
            letraDe = cancion; letra = [];
            buscador.command = [Estilo.carpeta + "/letra.sh", r.trackTitle, r.trackArtist || "", String(Math.round(r.length || 0)), Estilo.valor("letraNetease") ? "1" : "0"];
            buscador.running = true;
        }
        onCancionChanged: buscar()
        Component.onCompleted: buscar()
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
                    mu.letra = out;
                }
            }
            onExited: if (mu.cancion !== mu.letraDe) mu.buscar()
        }

        // Portada (un toque: pausa o sigue)
        Rectangle {
            id: portada
            width: 300; height: 300; radius: 26; color: "#22ffffff"
            clip: true
            scale: zonaPortada.pressed ? 0.95 : 1
            Behavior on scale { NumberAnimation { duration: Estilo.t(zonaPortada.pressed ? 90 : 420); easing.type: zonaPortada.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2.2) } }
            Image {
                anchors.fill: parent
                source: mu.r ? mu.r.trackArtUrl : ""
                fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(600, 600)
                layer.enabled: true
                layer.effect: MultiEffect { maskEnabled: true; maskSource: mascara }
            }
            Rectangle { id: mascara; anchors.fill: parent; radius: 26; visible: false; layer.enabled: true }
            MouseArea { id: zonaPortada; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (mu.r && mu.r.canTogglePlaying) mu.r.togglePlaying() }
        }

        // Letra al estilo de Apple Music (la misma de la isla): la que suena, grande y blanca, centrada a lo
        // alto; las que pasaron y las que vienen, desenfocadas y mas tenues cuanto mas lejos, y arriba y
        // abajo se funden con el fondo. Al cambiar, las lineas suben en ola. Un toque salta a esa linea.
        Item {
            id: columnaLetra
            width: 620; height: portada.height
        Item {
            id: zonaLetra
            // Mas grande que la portada: el desenfoque necesita sitio para esparcirse sin cortarse
            y: -40
            width: 620; height: portada.height + 80
            readonly property real margen: 24
            readonly property real separacion: 16
            property var alturas: []
            function posicion(i) {
                const c = Math.max(0, mu.actual), h = k => (alturas[k] || 34) + separacion;
                let y = (height - (alturas[c] || 34)) / 2;
                if (i >= c) for (let k = c; k < i; k++) y += h(k);
                else for (let k = i; k < c; k++) y -= h(k);
                return y;
            }
            function medir() { const a = []; for (let k = 0; k < mu.letra.length; k++) { const it = repLetra.itemAt(k); a[k] = it ? it.height : 34; } alturas = a; }
            Connections { target: mu; function onLetraChanged() { Qt.callLater(zonaLetra.medir); } }
            visible: mu.letra.length > 0
            layer.enabled: visible
            layer.effect: GE.OpacityMask { maskSource: fundidoLetra }
            Rectangle {
                id: fundidoLetra
                anchors.fill: parent; visible: false; layer.enabled: true
                gradient: Gradient {
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 0.25; color: "white" }
                    GradientStop { position: 0.75; color: "white" }
                    GradientStop { position: 1; color: "transparent" }
                }
            }
            Repeater {
                id: repLetra
                model: mu.letra.length
                delegate: Item {
                    id: linea
                    required property int index
                    readonly property int distancia: index - mu.actual
                    visible: distancia >= -3 && distancia <= 3 && opacity > 0.01
                    x: zonaLetra.margen; width: zonaLetra.width - 2 * zonaLetra.margen; height: textoLinea.height
                    y: zonaLetra.posicion(index)
                    opacity: distancia === 0 ? 1 : Math.max(0.35, 0.75 - 0.2 * (Math.abs(distancia) - 1))
                    scale: distancia === 0 ? 1 : 0.94
                    transformOrigin: Item.Left
                    Behavior on y {
                        SequentialAnimation {
                            PauseAnimation { duration: Estilo.t(Math.max(0, linea.distancia + 3) * 45) }
                            NumberAnimation { duration: Estilo.t(720); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos }
                        }
                    }
                    Behavior on opacity { NumberAnimation { duration: Estilo.t(560); easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: Estilo.t(720); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                    Text {
                        id: textoLinea
                        width: parent.width
                        wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                        lineHeight: 0.95
                        text: mu.letra[linea.index][1]
                        color: "#ffffff"
                        font { family: Estilo.letra; pixelSize: 32; weight: Font.Bold; letterSpacing: -0.6 }
                        opacity: linea.distancia === 0 ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Estilo.t(560); easing.type: Easing.OutCubic } }
                        onHeightChanged: { const a = zonaLetra.alturas.slice(); a[linea.index] = height; zonaLetra.alturas = a; }
                    }
                    // Copia desenfocada (gaussiano real): se funde con la nitida al entrar o salir de la linea que suena
                    Text {
                        width: parent.width
                        wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                        lineHeight: 0.95
                        text: textoLinea.text
                        color: "#ffffff"
                        font: textoLinea.font
                        opacity: 1 - textoLinea.opacity
                        layer.enabled: linea.visible && opacity > 0.01
                        layer.effect: GE.GaussianBlur { radius: 14; samples: 29; transparentBorder: true }
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: !!(mu.r && mu.r.canSeek)
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mu.r.position = mu.letra[linea.index][0]
                    }
                }
            }
        }
            // Sin letra: titulo y artista, centrados.
            Column {
                visible: mu.letra.length === 0
                anchors.centerIn: parent
                width: parent.width
                spacing: 6
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: mu.r ? mu.r.trackTitle : ""; color: "#ffffff"; font { family: Estilo.letra; pixelSize: 28; weight: Font.DemiBold } }
                Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: mu.r ? mu.r.trackArtist || "" : ""; color: "#ffffff"; opacity: 0.6; font { family: Estilo.letra; pixelSize: 18 } }
            }
        }
    }
}
