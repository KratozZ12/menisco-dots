import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

// Menu de clic derecho en el fondo de pantalla. Una capa transparente debajo de las ventanas
// (capa Bottom, encima del fondo de awww) recibe el clic derecho donde no hay ventana; el menu
// sale en la capa de arriba, en el punto del clic. Esc o un clic fuera lo cierran.
//
// Tres estilos a elegir en Ajustes > Color y estilo > Avanzado (clave menuEscritorio):
//   compacto (264 px): fondos, cinco botones, y Editar / Personalizar > / Ajustes.
//   rejilla  (300 px): como compacto, con las seis secciones de Ajustes en una cuadricula 3x2.
//   lista    (220 px): Siguiente fondo, Fondos >, cuatro botones, Editar / Personalizar > / Ajustes.
// Los submenus (Personalizar, Fondos) se abren con el cursor encima o con un clic, junto al menu y,
// si a la derecha no caben, a su izquierda. Los botones de solo icono dicen su nombre en una etiqueta.
// Todo sale de los tokens de Estilo y de la letra Geist. Movimiento calmado: solo funden.
Scope {
    id: m
    required property var raiz
    property bool abierto: false
    property bool editarAlCerrar: false     // "Editar escritorio": abre el modo edicion al terminar de irse
    property var pantalla: null
    property real px: 0
    property real py: 0

    readonly property string estilo: ["compacto", "rejilla", "lista"].includes(Estilo.valor("menuEscritorio")) ? Estilo.valor("menuEscritorio") : "compacto"
    readonly property real anchoMenu: ({ compacto: 264, rejilla: 300, lista: 220 })[estilo]

    // Botones de solo icono. "fondo" (Siguiente) solo va en compacto y rejilla; la lista lo lleva como fila.
    readonly property var rapidos: [
        { id: "fondo", texto: "Siguiente fondo", icono: "shuffle" },
        { id: "flotante", texto: "Flotante", icono: "web_asset" },
        { id: "dnd", texto: "No molestar", icono: "do_not_disturb_on" },
        { id: "juego", texto: "Modo juego", icono: "sports_esports" },
        { id: "bloquear", texto: "Bloquear", icono: "lock" }
    ]
    readonly property var personalizar: [
        { id: "apariencia", texto: "Temas", icono: "palette" },
        { id: "ventanas", texto: "Ventanas", icono: "view_column" },
        { id: "vidrio", texto: "Liquid glass", icono: "water_drop" },
        { id: "dock", texto: "Dock", icono: "dock_to_bottom" },
        { id: "barra", texto: "Barra lateral", icono: "dock_to_right" },
        { id: "pantallas", texto: "Pantallas", icono: "desktop_windows" }
    ]
    function encendido(id) {
        return id === "flotante" ? raiz.flotanteAqui : id === "dnd" ? Estilo.noMolestar : id === "juego" ? raiz.modoJuego : false;
    }

    function abrir(pant, x, y) { pantalla = pant; px = x; py = y; sub = ""; filasSobre = 0; abierto = true; leer.running = true; caja.entrar(); }
    // Los interruptores y "Siguiente" dejan el menu abierto para ver el cambio; lo demas lo cierra.
    function elegir(id) {
        if (id === "fondo") { Quickshell.execDetached(Estilo.comandoSiguienteFondo); releer.restart(); return; }
        if (id === "flotante") { raiz.alternarFlotante(); return; }
        if (id === "dnd") { Estilo.ponerNoMolestar(!Estilo.noMolestar); return; }
        if (id === "juego") { raiz.alternarModoJuego(); return; }
        abierto = false;
        if (id === "editar") editarAlCerrar = true;   // el modo edicion se abre cuando este menu ya se fue
        else if (id === "bloquear") raiz.bloquear();
        else if (id === "ajustes") raiz.abrirAjustes();
        else raiz.abrirAjustesEn(id);
    }
    function ponerFondo(ruta) {
        Quickshell.execDetached(["awww", "img", ruta, "--transition-type", "grow", "--transition-fps", "144"]);
        actual = ruta;
    }
    onAbiertoChanged: if (!abierto) { sub = ""; tipFuera(tipItem); }

    // ---- Submenu abierto: "personalizar" | "fondos" | "" ----
    property string sub: ""
    property string subVisto: ""        // el ultimo abierto: su contenido se queda mientras el panel se desvanece
    property real subY: 0               // y (de la ventana) de la fila que lo abrio
    onSubChanged: if (sub !== "") subVisto = sub
    function abrirSub(id, fila) {
        cierraSub.stop();
        subY = fila.mapToItem(capa.contentItem, 0, 0).y;
        sub = id;
    }
    // Al salir de la fila o del panel se cierra pasado un momento: el cursor cruza el hueco entre los dos.
    function soltarSub() { if (sub !== "") cierraSub.restart(); }
    // No se cierra si el cursor esta sobre el panel o sobre una fila que abre submenu: al pasar de una cosa a
    // otra, la salida de una y la entrada de la otra llegan juntas y su orden no esta garantizado (por eso
    // las filas se cuentan en vez de guardar un si/no).
    property int filasSobre: 0
    Timer { id: cierraSub; interval: 300; onTriggered: if (!hoverSub.hovered && m.filasSobre <= 0) m.sub = "" }

    // ---- Etiqueta de los botones de solo icono: sale tras un instante con el cursor encima ----
    property var tipItem: null
    property string tipTexto: ""
    property bool tipVisible: false
    function tipEn(item, texto) { tipItem = item; tipTexto = texto; tipVisible = false; tipRetraso.restart(); }
    function tipFuera(item) { if (item && tipItem === item) { tipItem = null; tipVisible = false; tipRetraso.stop(); } }
    Timer { id: tipRetraso; interval: 450; onTriggered: m.tipVisible = m.tipItem !== null }

    // Fondo actual y los dos que siguen, en el mismo orden que "Siguiente fondo".
    readonly property string carpetaFondos: Quickshell.env("HOME") + "/Imágenes/Wallpapers"
    property string actual: ""
    property var lista: []
    readonly property var miniaturas: {
        if (!lista.length) return [];
        const i = Math.max(0, lista.indexOf(actual.split("/").pop()));
        return [0, 1, 2].map(k => carpetaFondos + "/" + lista[(i + k) % lista.length]).filter((v, k, a) => a.indexOf(v) === k);
    }
    Process {
        id: leer
        command: ["sh", "-c", "awww query 2>/dev/null | sed -n 's/.*image: //p' | head -1; ls \"$HOME/Imágenes/Wallpapers\" | grep -iE '\\.(jpe?g|png|webp)$'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n").filter(x => x);
                m.actual = l[0] ?? "";
                m.lista = l.slice(1);
            }
        }
    }
    Timer { id: releer; interval: 400; onTriggered: leer.running = true }

    // Recibe el clic derecho sobre el fondo, uno por monitor.
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: fondo
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "menisco-escritorio"
            visible: !m.raiz.modoJuego
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.RightButton
                onClicked: e => m.abrir(fondo.modelData, e.x, e.y)
            }
        }
    }

    PanelWindow {
        id: capa
        screen: m.pantalla ?? Quickshell.screens[0]
        visible: m.abierto || caja.opacity > 0.01
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "menu-escritorio"
        WlrLayershell.keyboardFocus: m.abierto && !Estilo.capturando ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        // El modo edicion fotografia la barra de arriba al abrirse: se abre cuando este menu ya se
        // fue del todo, o salia en la foto a medio desvanecer.
        onVisibleChanged: if (!visible && m.editarAlCerrar) { m.editarAlCerrar = false; m.raiz.abrirEdicion(); }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: m.abierto = false }
        Item { id: foco; focus: m.abierto; Keys.onEscapePressed: m.abierto = false }

        // ---- El menu ----
        Rectangle {
            id: caja
            // Junto al cursor; si no cabe a la derecha o abajo, sale hacia el otro lado (y nunca se sale de la pantalla).
            x: Math.max(8, Math.min(capa.width - width - 8, m.px + width + 8 > capa.width ? m.px - width : m.px))
            y: Math.max(8, Math.min(capa.height - height - 8, m.py + height + 8 > capa.height ? m.py - height : m.py))
            width: m.anchoMenu
            height: carga.item ? carga.item.implicitHeight + 16 : 0
            radius: 22
            color: Estilo.fondo
            border.color: Estilo.borde
            border.width: 1
            opacity: m.abierto ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Estilo.t(m.abierto ? 140 : 100); easing.type: Easing.OutCubic } }
            function entrar() { foco.forceActiveFocus(); }
            MouseArea { anchors.fill: parent }   // un clic en el borde no lo cierra
            Loader {
                id: carga
                x: 8; y: 8
                width: caja.width - 16
                sourceComponent: m.estilo === "rejilla" ? cRejilla : m.estilo === "lista" ? cLista : cCompacto
            }
        }

        // ---- Submenu: Personalizar (compacto y lista) o Fondos (lista) ----
        Rectangle {
            id: panelSub
            // A la derecha del menu; si no cabe, a su izquierda.
            readonly property bool aDerecha: caja.x + caja.width + 6 + width <= capa.width - 8
            x: aDerecha ? caja.x + caja.width + 6 : caja.x - 6 - width
            y: Math.max(8, Math.min(capa.height - height - 8, m.subY - 8))
            width: 188
            height: cargaSub.item ? cargaSub.item.implicitHeight + 16 : 0
            radius: 18
            color: Estilo.fondo
            border.color: Estilo.borde
            border.width: 1
            opacity: m.abierto && m.sub !== "" ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Estilo.t(m.sub !== "" ? 120 : 90); easing.type: Easing.OutCubic } }
            HoverHandler { id: hoverSub; onHoveredChanged: if (hovered) cierraSub.stop(); else m.soltarSub() }
            MouseArea { anchors.fill: parent }
            Loader {
                id: cargaSub
                x: 8; y: 8
                width: panelSub.width - 16
                sourceComponent: m.subVisto === "fondos" ? cSubFondos : cSubPersonalizar
            }
        }

        // ---- Etiqueta de un boton de solo icono ----
        Rectangle {
            id: etiqueta
            readonly property point p: m.tipItem ? m.tipItem.mapToItem(capa.contentItem, 0, 0) : Qt.point(0, 0)
            readonly property real anchoItem: m.tipItem ? m.tipItem.width : 0
            readonly property real altoItem: m.tipItem ? m.tipItem.height : 0
            width: textoEtiqueta.implicitWidth + 20; height: 26; radius: 8
            x: Math.max(8, Math.min(capa.width - width - 8, p.x + anchoItem / 2 - width / 2))
            y: p.y - height - 6 >= 8 ? p.y - height - 6 : p.y + altoItem + 6
            color: Estilo.fondo
            border.color: Estilo.borde; border.width: 1
            opacity: m.tipVisible && m.abierto ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: Estilo.t(100); easing.type: Easing.OutCubic } }
            Text {
                id: textoEtiqueta
                anchors.centerIn: parent
                text: m.tipTexto; color: Estilo.texto
                font { family: Estilo.letra; pixelSize: 12; weight: Font.Medium }
            }
        }
    }

    // ================= Disenos =================
    Component {
        id: cCompacto
        Column {
            width: parent.width
            spacing: 6
            FilaFondos { width: parent.width; alto: 38 }
            FilaRapidos { width: parent.width; conSiguiente: true }
            Separador {}
            Column {
                width: parent.width; spacing: 2
                FilaMenu { icono: "edit"; texto: "Editar escritorio"; visible: !m.raiz.modoJuego; onPulsado: m.elegir("editar") }
                FilaMenu { icono: "tune"; texto: "Personalizar"; submenu: "personalizar" }
                FilaMenu { icono: "settings"; texto: "Ajustes"; onPulsado: m.elegir("ajustes") }
            }
        }
    }
    Component {
        id: cRejilla
        Column {
            width: parent.width
            spacing: 6
            FilaFondos { width: parent.width; alto: 44 }
            FilaRapidos { width: parent.width; conSiguiente: true }
            Grid {
                id: rejilla
                width: parent.width; columns: 3; spacing: 6
                Repeater {
                    model: m.personalizar
                    delegate: Rectangle {
                        id: celda
                        required property var modelData
                        width: (rejilla.width - 12) / 3; height: 54; radius: 12
                        color: zonaCelda.containsMouse ? Estilo.realce : Estilo.tarjeta
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(100) } }
                        Column {
                            anchors.centerIn: parent; spacing: 5
                            Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: celda.modelData.icono; tam: 20 }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: celda.modelData.texto; color: Estilo.texto; font { family: Estilo.letra; pixelSize: 12; weight: Font.Medium } }
                        }
                        MouseArea { id: zonaCelda; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: m.elegir(celda.modelData.id) }
                    }
                }
            }
            Separador {}
            Column {
                width: parent.width; spacing: 2
                FilaMenu { icono: "edit"; texto: "Editar escritorio"; visible: !m.raiz.modoJuego; onPulsado: m.elegir("editar") }
                FilaMenu { icono: "settings"; texto: "Ajustes"; onPulsado: m.elegir("ajustes") }
            }
        }
    }
    Component {
        id: cLista
        Column {
            width: parent.width
            spacing: 6
            Column {
                width: parent.width; spacing: 2
                FilaMenu { icono: "shuffle"; texto: "Siguiente fondo"; onPulsado: m.elegir("fondo") }
                FilaMenu { icono: "grid_view"; texto: "Fondos"; submenu: "fondos" }
            }
            Separador {}
            FilaRapidos { width: parent.width; conSiguiente: false }
            Separador {}
            Column {
                width: parent.width; spacing: 2
                FilaMenu { icono: "edit"; texto: "Editar escritorio"; visible: !m.raiz.modoJuego; onPulsado: m.elegir("editar") }
                FilaMenu { icono: "tune"; texto: "Personalizar"; submenu: "personalizar" }
                FilaMenu { icono: "settings"; texto: "Ajustes"; onPulsado: m.elegir("ajustes") }
            }
        }
    }
    // Submenu "Personalizar": las seis secciones de Ajustes.
    Component {
        id: cSubPersonalizar
        Column {
            width: parent.width; spacing: 2
            Repeater {
                model: m.personalizar
                delegate: FilaMenu {
                    required property var modelData
                    alto: 36; deSub: true
                    icono: modelData.icono; texto: modelData.texto
                    onPulsado: m.elegir(modelData.id)
                }
            }
        }
    }
    // Submenu "Fondos": las tres miniaturas y "Todos" en dos por dos.
    Component {
        id: cSubFondos
        Grid {
            id: gFondos
            width: parent.width; columns: 2; spacing: 6
            Repeater {
                model: m.miniaturas
                delegate: Miniatura {
                    required property string modelData
                    ruta: modelData; deSub: true
                    width: (gFondos.width - 6) / 2; height: 50
                }
            }
            Rectangle {
                width: (gFondos.width - 6) / 2; height: 50; radius: 12
                color: zonaTodos.containsMouse ? Estilo.realce : Estilo.tarjeta
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(100) } }
                Column {
                    anchors.centerIn: parent; spacing: 3
                    Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: "grid_view"; tam: 19 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Todos"; color: Estilo.texto; font { family: Estilo.letra; pixelSize: 12; weight: Font.Medium } }
                }
                MouseArea { id: zonaTodos; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: m.elegir("inicio") }
            }
        }
    }

    // ================= Piezas =================
    // Tres miniaturas de fondo y "Todos". El fondo actual lleva borde de acento y una marca.
    component FilaFondos: Row {
        id: ff
        property real alto: 38
        spacing: 6
        Repeater {
            model: m.miniaturas
            delegate: Miniatura {
                required property string modelData
                ruta: modelData
                width: (ff.width - 18) / 4; height: ff.alto
            }
        }
        BotonIcono {
            width: (ff.width - 18) / 4; height: ff.alto
            icono: "grid_view"; nombre: "Todos los fondos"
            onPulsado: m.elegir("inicio")
        }
    }
    component Miniatura: Item {
        id: mi
        property string ruta
        property bool deSub: false          // dentro de un submenu: no lo cierra al pasar el cursor
        readonly property bool esActual: ruta === m.actual
        Rectangle {
            anchors.fill: parent; radius: 12
            color: "transparent"; border.width: mi.esActual ? 2 : zonaMini.containsMouse ? 1.5 : 0
            border.color: mi.esActual ? Estilo.acento : Estilo.texto3
        }
        ClippingRectangle {
            anchors { fill: parent; margins: 3 }
            radius: 9
            color: Estilo.tarjeta
            Image {
                anchors.fill: parent
                source: mi.ruta ? "file://" + mi.ruta : ""
                sourceSize.width: 220
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
        Rectangle {
            visible: mi.esActual
            anchors { top: parent.top; right: parent.right; margins: 5 }
            width: 15; height: 15; radius: 7.5
            color: Estilo.acento
            Simbolo { anchors.centerIn: parent; text: "check"; tam: 11; color: Estilo.sobreAcento }
        }
        MouseArea {
            id: zonaMini; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: if (containsMouse && !mi.deSub) m.soltarSub()
            onClicked: m.ponerFondo(mi.ruta)
        }
    }
    // Fila de botones de solo icono (el nombre sale en una etiqueta).
    component FilaRapidos: Row {
        id: fr
        property bool conSiguiente: true
        readonly property var lista: m.rapidos.filter(r => conSiguiente || r.id !== "fondo")
        spacing: 6
        Repeater {
            model: fr.lista
            delegate: BotonIcono {
                required property var modelData
                width: (fr.width - (fr.lista.length - 1) * 6) / fr.lista.length
                icono: modelData.icono; nombre: modelData.texto
                activo: m.encendido(modelData.id)
                onPulsado: m.elegir(modelData.id)
            }
        }
    }
    component BotonIcono: Rectangle {
        id: bi
        property string icono
        property string nombre
        property bool activo: false
        signal pulsado()
        height: 36; radius: 10
        color: zonaBi.containsMouse ? Estilo.realce : Estilo.tarjeta
        border.width: activo ? 1.5 : 0; border.color: Estilo.acento
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(100) } }
        Simbolo { anchors.centerIn: parent; text: bi.icono; tam: 19 }
        MouseArea {
            id: zonaBi; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: if (containsMouse) { m.soltarSub(); m.tipEn(bi, bi.nombre); } else m.tipFuera(bi)
            onClicked: { m.tipFuera(bi); bi.pulsado(); }
        }
    }
    // Fila del menu: icono y nombre; con "submenu" abre ese panel al pasar el cursor o con un clic.
    component FilaMenu: Rectangle {
        id: fm
        property string icono
        property string texto
        property string submenu: ""
        property real alto: 38
        property bool deSub: false          // dentro de un submenu: no lo cierra al pasar el cursor
        signal pulsado()
        width: parent ? parent.width : 0; height: alto; radius: 10
        color: zonaFm.containsMouse || (submenu !== "" && m.sub === submenu) ? Estilo.hover : "transparent"
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(100) } }
        Simbolo { id: icFm; x: 10; anchors.verticalCenter: parent.verticalCenter; text: fm.icono; tam: 19 }
        Text {
            anchors { left: icFm.right; leftMargin: 12; right: fm.submenu !== "" ? flechaFm.left : parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            text: fm.texto; elide: Text.ElideRight; color: Estilo.texto
            font { family: Estilo.letra; pixelSize: 14; weight: Font.Medium; letterSpacing: -0.08 }
        }
        Simbolo { id: flechaFm; visible: fm.submenu !== ""; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: "chevron_right"; tam: 18; color: Estilo.texto2 }
        MouseArea {
            id: zonaFm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: {
                if (fm.deSub) return;
                if (fm.submenu !== "") m.filasSobre += containsMouse ? 1 : -1;
                if (!containsMouse) { if (fm.submenu !== "") m.soltarSub(); return; }
                if (fm.submenu !== "") m.abrirSub(fm.submenu, fm); else m.soltarSub();
            }
            onClicked: if (fm.submenu !== "") m.abrirSub(fm.submenu, fm); else fm.pulsado()
        }
    }
    component Separador: Rectangle { width: parent ? parent.width : 0; height: 1; color: Estilo.linea }
    // Iconos de contorno (relleno 0), como en las maquetas.
    component Simbolo: Text {
        property int tam: 18
        color: Estilo.texto
        font { family: "Material Symbols Rounded"; pixelSize: tam }
        font.variableAxes: { "FILL": 0, "wght": 450, "opsz": 24 }
        renderType: Text.NativeRendering
    }
}
