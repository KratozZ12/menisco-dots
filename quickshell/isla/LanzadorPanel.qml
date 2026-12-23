import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Mejor resultado vivo (Ajustes > Lanzador > Resultados: "Panel"): el primer resultado se vuelve
// un mini panel con el color de Apple de ese ajuste y sus propios controles. Solo para Bluetooth,
// Wi-Fi, sonido, microfono, apps y temporizador (Lanzador.conPanelPara); el resto va como fila.
Rectangle {
    id: p
    required property var lz
    property var datos: null
    property bool marcada: false

    readonly property string clase: !datos ? "" : datos.tipo === "app" ? "app" : datos.tipo === "timer" ? "timer" : datos.tipo === "accion" ? datos.accion.id : ""
    readonly property bool esApp: clase === "app"
    readonly property color tono: esApp ? Estilo.texto2 : Estilo.tono(clase === "timer" ? "temporizador" : clase)
    readonly property bool conInterruptor: !!datos && datos.tipo === "accion" && !!datos.accion.interruptor
    readonly property bool encendido: conInterruptor && datos.accion.encendido()
    readonly property var nodo: clase === "sonido" ? lz.salida : clase === "mic" ? lz.entrada : null
    readonly property var dispositivos: clase === "bt" ? Bluetooth.devices.values.filter(d => d.paired).slice(0, 4) : []

    implicitHeight: cuerpo.implicitHeight + 28
    radius: 20
    color: esApp ? Estilo.tarjeta : Qt.alpha(tono, 0.10)
    border.width: 1
    border.color: esApp ? (marcada ? Estilo.activoBorde : Estilo.borde) : Qt.alpha(tono, marcada ? 0.6 : 0.4)
    Behavior on border.color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }

    // Entrada: baja un poco y se asienta, como las filas.
    opacity: 0
    transform: Translate { id: bajada; y: -6 }
    onDatosChanged: if (datos && opacity < 1) entrada.restart()
    ParallelAnimation {
        id: entrada
        NumberAnimation { target: p; property: "opacity"; to: 1; duration: Estilo.t(200); easing.type: Easing.OutCubic }
        NumberAnimation { target: bajada; property: "y"; from: -6; to: 0; duration: Estilo.t(380); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaRebote }
    }

    // Clic en la cabecera = lo mismo que Enter.
    MouseArea { anchors { left: parent.left; right: parent.right; top: parent.top } height: 76; cursorShape: Qt.PointingHandCursor; onClicked: p.lz.activar(p.datos) }

    Column {
        id: cuerpo
        x: 14; y: 14; width: parent.width - 28
        spacing: 10

        // ---- Cabecera ----
        Item {
            width: parent.width; height: 52
            Item {
                id: icono
                width: 52; height: 52
                Image {
                    anchors.fill: parent; visible: p.esApp
                    sourceSize: Qt.size(104, 104)
                    source: p.esApp ? Quickshell.iconPath(p.datos.entrada.icon, "application-x-executable") : ""
                }
                Rectangle {
                    anchors.fill: parent; visible: !p.esApp
                    radius: 15; color: p.tono
                    Simbolo {
                        anchors.centerIn: parent; font.pixelSize: 28; color: "#ffffff"
                        text: p.clase === "timer" ? "timer" : p.datos && p.datos.accion ? p.datos.accion.icono : ""
                    }
                }
            }
            Column {
                anchors { left: icono.right; leftMargin: 14; right: lado.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                spacing: 2
                Texto { width: parent.width; elide: Text.ElideRight; text: p.datos ? (p.lz.confirmar === p.datos.titulo ? p.datos.titulo + ": pulse Enter otra vez" : p.datos.titulo) : ""; font { pixelSize: 18; weight: Font.DemiBold } }
                Texto {
                    width: parent.width; elide: Text.ElideRight
                    text: p.datos ? p.datos.sub || "" : ""
                    color: p.esApp ? Estilo.texto2 : Qt.lighter(p.tono, 1.35); font.pixelSize: 12
                }
            }
            Item {
                id: lado
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: p.conInterruptor ? 46 : teclaEnter.width; height: 26
                z: 1
                Interruptor { visible: p.conInterruptor; encendido: p.encendido; tono: p.tono; onCambiar: p.datos.accion.fn() }
                Rectangle {
                    id: teclaEnter
                    visible: !p.conInterruptor
                    anchors.verticalCenter: parent.verticalCenter
                    width: tEnter.implicitWidth + 12; height: 20; radius: 6
                    color: Estilo.hundido; border.width: 1; border.color: Estilo.borde
                    Text { id: tEnter; anchors.centerIn: parent; text: "Enter"; color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 10 } }
                }
            }
        }

        // ---- Bluetooth: dispositivos emparejados ----
        Column {
            visible: p.clase === "bt" && p.encendido
            width: parent.width; spacing: 2
            Repeater {
                model: p.dispositivos
                delegate: Fila {
                    id: fbt
                    required property var modelData
                    readonly property bool conectando: modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting
                    simbolo: { const i = modelData.icon || ""; return i.includes("headset") || i.includes("headphone") ? "headphones" : i.includes("gaming") ? "sports_esports" : i.includes("phone") ? "smartphone" : i.includes("keyboard") ? "keyboard" : i.includes("mouse") ? "mouse" : i.includes("audio") ? "speaker" : "bluetooth"; }
                    texto: modelData.name
                    estado: conectando ? "…" : modelData.connected ? "Conectado" : ""
                    boton: conectando ? "" : modelData.connected ? "Desconectar" : "Conectar"
                    onPulsar: modelData.connected ? modelData.disconnect() : modelData.connect()
                }
            }
            Texto { visible: !p.dispositivos.length; leftPadding: 12; text: "No hay dispositivos emparejados."; color: Estilo.texto3; font.pixelSize: 12 }
        }

        // ---- Wi-Fi: red actual y redes conocidas cerca ----
        Column {
            visible: p.clase === "wifi" && p.encendido
            width: parent.width; spacing: 2
            Repeater {
                model: p.lz.redesCerca
                delegate: Fila {
                    required property var modelData
                    simbolo: modelData.senal > 66 ? "network_wifi" : modelData.senal > 33 ? "network_wifi_2_bar" : "network_wifi_1_bar"
                    texto: modelData.ssid
                    estado: modelData.activa ? "Conectada" : ""
                    boton: modelData.activa ? "" : "Conectar"
                    onPulsar: { p.lz.ejecutar(["nmcli", "connection", "up", "id", modelData.ssid]); }
                }
            }
            Texto { visible: !p.lz.redesCerca.length; leftPadding: 12; text: "No hay redes conocidas cerca."; color: Estilo.texto3; font.pixelSize: 12 }
        }

        // ---- Sonido / micrófono: volumen ----
        Item {
            visible: !!p.nodo && !!p.nodo.audio
            width: parent.width; height: 40
            Simbolo { id: icoVol; x: 10; anchors.verticalCenter: parent.verticalCenter; text: p.clase === "mic" ? "mic" : "volume_up"; color: Estilo.texto2 }
            Rectangle {
                id: pista
                anchors { left: icoVol.right; leftMargin: 12; right: pct.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                height: 8; radius: 4; color: Estilo.apagado
                readonly property real nivel: p.nodo && p.nodo.audio ? Math.min(1, p.nodo.audio.volume) : 0
                Rectangle { width: Math.max(height, parent.width * parent.nivel); height: parent.height; radius: 4; color: p.tono }
                Rectangle {
                    x: parent.width * parent.nivel - width / 2; anchors.verticalCenter: parent.verticalCenter
                    width: 18; height: 18; radius: 9; color: "#ffffff"
                }
                MouseArea {
                    anchors { fill: parent; topMargin: -10; bottomMargin: -10 }
                    cursorShape: Qt.PointingHandCursor
                    function poner(x) { if (p.nodo && p.nodo.audio) p.nodo.audio.volume = Math.max(0, Math.min(1, x / width)); }
                    onPressed: m => poner(m.x)
                    onPositionChanged: m => poner(m.x)
                }
            }
            Text {
                id: pct
                anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                width: 44; horizontalAlignment: Text.AlignRight
                text: Math.round(pista.nivel * 100) + " %"; color: Estilo.texto2
                font { family: Estilo.fuenteMono; pixelSize: 12 }
            }
        }

        // ---- App: sus acciones de escritorio reales ----
        Column {
            visible: p.esApp && acciones.count > 0
            width: parent.width; spacing: 2
            Repeater {
                id: acciones
                model: p.esApp ? (p.datos.entrada.actions || []).slice(0, 6) : []
                delegate: Fila {
                    required property var modelData
                    required property int index
                    simbolo: "bolt"; texto: modelData.name
                    estado: "Ctrl " + (index + 1)
                    onPulsar: p.lz.abrirApp(p.datos.entrada, modelData)
                    clicFila: true
                }
            }
        }

        // ---- Temporizador: duraciones de siempre ----
        Row {
            visible: p.clase === "timer"
            spacing: 8
            Repeater {
                model: [1, 5, 10, 25]
                delegate: Rectangle {
                    required property int modelData
                    width: (cuerpo.width - 24) / 4; height: 40; radius: 12
                    color: zMin.containsMouse ? Qt.alpha(p.tono, 0.28) : Qt.alpha(p.tono, 0.16)
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                    Texto { anchors.centerIn: parent; text: modelData + " min"; font { pixelSize: 14; weight: Font.DemiBold } color: Qt.lighter(p.tono, 1.3) }
                    MouseArea { id: zMin; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { p.lz.raiz.iniciarTemporizador(modelData * 60); p.lz.cerrar(); } }
                }
            }
        }
    }

    // Fila de un dispositivo, red o accion: icono, nombre, estado y boton a la derecha.
    component Fila: Rectangle {
        id: f
        property string simbolo
        property string texto
        property string estado: ""
        property string boton: ""
        property bool clicFila: false     // toda la fila es el boton (acciones de una app)
        signal pulsar()
        width: parent ? parent.width : 0; height: 42; radius: 12
        color: zF.containsMouse ? Qt.alpha(Estilo.texto, 0.06) : Qt.alpha(Estilo.fondo, 0.35)
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        Simbolo { x: 12; anchors.verticalCenter: parent.verticalCenter; text: f.simbolo; font.pixelSize: 18; color: p.esApp ? Estilo.texto2 : Qt.lighter(p.tono, 1.3) }
        Texto { x: 42; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 220; elide: Text.ElideRight; text: f.texto; font.pixelSize: 14 }
        Row {
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 14
            Texto {
                visible: f.estado !== ""; anchors.verticalCenter: parent.verticalCenter
                text: f.estado; font.pixelSize: 12
                font.family: f.clicFila ? Estilo.fuenteMono : Estilo.letra
                color: f.clicFila ? Estilo.texto3 : "#30d158"
            }
            Texto {
                id: tBoton
                visible: f.boton !== ""; anchors.verticalCenter: parent.verticalCenter
                text: f.boton; font.pixelSize: 12
                color: zB.containsMouse ? Estilo.texto : Estilo.texto2
                MouseArea { id: zB; anchors { fill: parent; margins: -8 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: f.pulsar() }
            }
        }
        MouseArea { id: zF; z: -1; anchors.fill: parent; hoverEnabled: true; cursorShape: f.clicFila ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: if (f.clicFila) f.pulsar() }
    }
    component Interruptor: Rectangle {
        id: it
        property bool encendido
        property color tono
        signal cambiar()
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        width: 46; height: 26; radius: 13
        color: encendido ? tono : Estilo.apagado
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(200) } }
        Rectangle {
            y: 3; width: 20; height: 20; radius: 10
            color: it.encendido ? "#ffffff" : Estilo.texto2
            x: it.encendido ? 23 : 3
            Behavior on x { NumberAnimation { duration: Estilo.t(320); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(1.6) } }
        }
        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: it.cambiar() }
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
