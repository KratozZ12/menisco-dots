import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import qs
import qs.widgets
import "../widgets/Catalogo.js" as Catalogo

// Selector del modo edicion: pestañas Widgets y Dock y un buscador. En Dock, las apps instaladas
// como fichas: se arrastran al dock de la pantalla pequeña para fijarlas en ese sitio, o se tocan
// para fijarlas al final. Widgets llega en la segunda parte.
Rectangle {
    id: sel
    required property var ed
    property string pestana: "widgets"     // widgets | dock

    radius: 20
    color: Estilo.hundido
    border.width: 1; border.color: Estilo.borde
    MouseArea { anchors.fill: parent }    // un clic aqui no quita la seleccion

    // ---- Pestañas ----
    Row {
        x: 18; y: 16
        spacing: 6
        Repeater {
            model: [["widgets", "Widgets"], ["dock", "Dock"]]
            delegate: Rectangle {
                id: pe
                required property var modelData
                readonly property bool activa: sel.pestana === modelData[0]
                width: tPe.implicitWidth + 30; height: 32; radius: 16
                color: zPe.containsMouse && !activa ? Estilo.realce : "transparent"
                border.width: activa ? 1.5 : 0; border.color: Estilo.acento
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                Texto { id: tPe; anchors.centerIn: parent; text: pe.modelData[1]; color: pe.activa ? Estilo.texto : Estilo.texto2 }
                MouseArea { id: zPe; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sel.pestana = pe.modelData[0] }
            }
        }
    }

    readonly property var est: ed.estiloCatalogo
    readonly property string estiloActual: est.estilo

    // ---- Buscador ----
    Rectangle {
        id: cajaBusca
        anchors { right: parent.right; rightMargin: 18 }
        y: 16; width: Math.min(286, parent.width * 0.3); height: 32; radius: 16
        color: Estilo.fondo
        border.width: busca.activeFocus ? 1.5 : 1; border.color: busca.activeFocus ? Estilo.acento : Estilo.borde
        Simbolo { id: lupa; x: 12; anchors.verticalCenter: parent.verticalCenter; text: "search"; font.pixelSize: 16; color: Estilo.texto3 }
        TextInput {
            id: busca
            anchors { left: lupa.right; leftMargin: 8; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            color: Estilo.texto; clip: true
            selectionColor: Qt.alpha(Estilo.acento, 0.4)
            font { family: Estilo.letra; pixelSize: 13 }
            
            Keys.onEscapePressed: { if (text) text = ""; else sel.ed.cerrar(); }
            Texto { visible: !busca.text; text: "Buscar"; color: Estilo.texto3; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: busca.forceActiveFocus() }
    }
    Connections { target: sel.ed; function onAbiertaChanged() { busca.text = ""; } }

    // ---- Widgets: grupos a la izquierda y, a la derecha, cada widget UNA vez, siempre en el mismo
    // sitio (orden puesto a mano). Las figuras bajo el nombre cambian el tamaño de esa muestra.
    // Tocar = al primer hueco libre; arrastrar a la pantalla pequeña = ahi.
    readonly property var nombresTam: ({ P: "Pequeño", M: "Mediano", G: "Grande", A: "Alto", T: "Tira" })
    // Grupo: clave, nombre, icono y sus widgets con el tamaño en que se enseñan.
    readonly property var grupos: [
        ["tiempo", "Hora y fecha", "schedule", [["reloj", "M"], ["calendario", "P"], ["temporizador", "P"], ["enfoque", "P"], ["cuenta", "P"]]],
        ["clima", "Clima", "partly_cloudy_day", [["clima", "P"], ["sensacion", "P"], ["lluvia", "P"], ["viento", "P"], ["uv", "P"], ["sol", "P"], ["luna", "P"]]],
        ["musica", "Música", "music_note", [["musica", "M"], ["visualizador", "M"]]],
        ["equipo", "Equipo", "memory", [["rendimiento", "M"], ["uso", "M"], ["almacenamiento", "P"], ["unidades", "P"]]],
        ["personal", "Personal", "person", [["gota", "P"], ["notas", "M"], ["fotos", "P"], ["paleta", "P"]]]
    ]
    property string grupo: "tiempo"
    readonly property string consulta: busca.text.trim().toLowerCase()
    property var tamElegido: ({})          // tipo -> tamaño escogido con las figuras
    function sinTildes(t) { return t.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, ""); }
    readonly property var muestras: {
        const q = sinTildes(consulta), r = [];
        for (const g of grupos) if (q || g[0] === grupo) for (const [tipo, tam] of g[3]) {
            const c = Catalogo.de(tipo);
            if (!q || sinTildes(c.nombre + " " + c.claves + " " + g[1]).includes(q)) r.push({ tipo: tipo, tam: tam, nombre: c.nombre });
        }
        return r;
    }
    onMuestrasChanged: fila.contentX = 0

    Column {
        id: columnaGrupos
        visible: sel.pestana === "widgets"
        x: 18; y: 62; width: 148; spacing: 2
        Repeater {
            model: sel.grupos
            delegate: Rectangle {
                id: gr
                required property var modelData
                readonly property bool activo: !sel.consulta && sel.grupo === modelData[0]
                width: parent.width; height: 34; radius: 10
                color: activo ? Estilo.realce : zGr.containsMouse ? Estilo.hover : "transparent"
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                Simbolo { x: 10; anchors.verticalCenter: parent.verticalCenter; text: gr.modelData[2]; color: gr.activo ? Estilo.texto : Estilo.texto2 }
                Texto { x: 38; anchors.verticalCenter: parent.verticalCenter; text: gr.modelData[1]; color: gr.activo ? Estilo.texto : Estilo.texto2 }
                MouseArea { id: zGr; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { busca.text = ""; sel.grupo = gr.modelData[0]; } }
            }
        }
    }
    Rectangle { visible: sel.pestana === "widgets"; x: 178; y: 62; width: 1; height: parent.height - 62 - 18; color: Estilo.linea }

    Flickable {
        id: fila
        visible: sel.pestana === "widgets"
        x: 186; y: 54; width: sel.width - x - 10; height: sel.height - y - 8
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: Math.max(width, filaW.width + 20)
        clip: true
        readonly property real altoPieza: height - 8 - 52      // debajo: nombre y figuras
        Row {
            id: filaW
            x: 10; y: 8; spacing: 16
            Repeater {
                model: sel.ed.abierta && sel.pestana === "widgets" ? sel.muestras : []
                delegate: Item {
                    id: tw
                    required property var modelData
                    required property int index
                    readonly property var tamanos: Catalogo.tamanosDe(modelData.tipo, sel.estiloActual).filter(t => t !== "T")
                    readonly property string tam: tamanos.includes(sel.tamElegido[modelData.tipo]) ? sel.tamElegido[modelData.tipo] : modelData.tam
                    readonly property var med: Catalogo.medida(tam)
                    // P y M a la misma escala; G y A se encogen hasta la misma altura.
                    readonly property real esc: fila.altoPieza / med.alto
                    width: Math.max(caja.width, tNom.implicitWidth); height: fila.height - 8
                    Behavior on width { NumberAnimation { duration: Estilo.t(260); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
                    opacity: 0
                    Component.onCompleted: entra.start()
                    SequentialAnimation {
                        id: entra
                        PauseAnimation { duration: Estilo.t(tw.index * 25) }
                        NumberAnimation { target: tw; property: "opacity"; to: 1; duration: Estilo.t(180); easing.type: Easing.OutCubic }
                    }
                    Item {
                        id: caja
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: tw.med.ancho * tw.esc; height: fila.altoPieza
                        scale: zW.pressed ? 0.97 : zW.containsMouse ? 1.03 : 1
                        Behavior on scale { NumberAnimation { duration: Estilo.t(200); easing.type: Easing.OutCubic } }
                        Pieza {
                            visible: tw.modelData.tipo !== "fotos"
                            anchors.centerIn: parent
                            tipo: tw.modelData.tipo; tamano: tw.tam
                            opciones: sel.est; muestra: true
                            scale: tw.esc
                        }
                        // Fotos: sin fotos de verdad, solo su icono en gris.
                        Rectangle {
                            visible: tw.modelData.tipo === "fotos"
                            anchors.fill: parent; radius: height * 0.16
                            color: Qt.alpha(Estilo.texto, 0.07)
                            Simbolo { anchors.centerIn: parent; text: "photo"; color: Estilo.texto3; font.pixelSize: 40 }
                        }
                        Arrastre {
                            id: zW
                            deslizable: fila
                            grupo: "widget"
                            entrada: ({ tipo: tw.modelData.tipo, tamano: tw.tam })
                            icono: ""
                            onTocar: sel.ed.anadirWidget(tw.modelData.tipo, tw.tam)
                        }
                    }
                    Texto {
                        id: tNom
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: fila.altoPieza + 8
                        text: tw.modelData.nombre; font.pixelSize: 12
                    }
                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: fila.altoPieza + 26
                        visible: tw.tamanos.length > 1
                        Repeater {
                            model: tw.tamanos
                            delegate: Item {
                                id: fg
                                required property string modelData
                                readonly property bool activa: tw.tam === modelData
                                readonly property var forma: ({ P: [8, 8], M: [16, 8], G: [16, 16], A: [8, 16] })[modelData]
                                width: 26; height: 22
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: fg.forma[0]; height: fg.forma[1]; radius: 2.5
                                    color: fg.activa ? Estilo.texto : "transparent"
                                    border.width: 1.5; border.color: fg.activa || zFg.containsMouse ? Estilo.texto : Estilo.texto3
                                }
                                MouseArea {
                                    id: zFg
                                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: sel.tamElegido = Object.assign({}, sel.tamElegido, { [tw.modelData.tipo]: fg.modelData })
                                    onContainsMouseChanged: {
                                        if (containsMouse) { nombreApp.texto = sel.nombresTam[fg.modelData]; nombreApp.sobre = fg; }
                                        else if (nombreApp.sobre === fg) nombreApp.sobre = null;
                                    }
                                    onWheel: w => sel.deslizar(fila, w.angleDelta.y)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    Texto {
        visible: sel.pestana === "widgets" && sel.muestras.length === 0
        anchors.centerIn: fila; text: "Ningún widget se llama así"; color: Estilo.texto3
    }

    // ---- Estilo: un solo boton que dice el estilo de ahora; al tocarlo, sus opciones con nombre.
    // Solo decide como llegan los widgets nuevos; los puestos no cambian.
    property bool estiloAbierto: false
    onPestanaChanged: estiloAbierto = false
    Connections { target: sel.ed; function onAbiertaChanged() { sel.estiloAbierto = false; } }
    readonly property var ejes: [
        ["Diseño", "estilo", [["menisco", "Menisco"], ["ios", "iOS"], ["material", "Material"]], true],
        ["Fondo", "iosMaterial", [["vidrio", "Vidrio"], ["solido", "Sólido"]], estiloActual === "ios"],
        ["Tono", "iosAspecto", [["oscuro", "Oscuro"], ["claro", "Claro"]], estiloActual === "ios"],
        ["Color", "materialSemilla", [["fondo", "Del fondo"], ["azul", "Azul"], ["rosa", "Rosa"]], estiloActual === "material"]
    ].filter(e => e[3])
    MouseArea { anchors.fill: parent; visible: sel.estiloAbierto; onClicked: sel.estiloAbierto = false }
    Rectangle {
        id: botonEstilo
        visible: sel.pestana === "widgets"
        anchors { right: cajaBusca.left; rightMargin: 10 }
        y: 16; width: filaBe.width + 26; height: 32; radius: 16
        color: sel.estiloAbierto || zBe.containsMouse ? Estilo.realce : Estilo.fondo
        border.width: 1; border.color: Estilo.borde
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        Row {
            id: filaBe
            anchors.centerIn: parent; spacing: 6
            Texto { anchors.verticalCenter: parent.verticalCenter; text: "Estilo"; color: Estilo.texto2 }
            Texto { anchors.verticalCenter: parent.verticalCenter; text: sel.ejes.map(e => (e[2].find(o => o[0] === sel.est[e[1]]) || ["", ""])[1]).join(", ") }
            Simbolo { anchors.verticalCenter: parent.verticalCenter; text: "expand_more"; color: Estilo.texto2; rotation: sel.estiloAbierto ? 180 : 0
                      Behavior on rotation { NumberAnimation { duration: Estilo.t(200); easing.type: Easing.OutCubic } } }
        }
        MouseArea { id: zBe; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sel.estiloAbierto = !sel.estiloAbierto }
    }
    Rectangle {
        visible: opacity > 0
        opacity: sel.estiloAbierto ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Estilo.t(140) } }
        anchors.right: botonEstilo.right
        y: 54; z: 5
        width: colEj.width + 28; height: colEj.height + 28; radius: 16
        color: Estilo.tarjeta; border.width: 1; border.color: Estilo.borde
        MouseArea { anchors.fill: parent }
        Column {
            id: colEj
            x: 14; y: 14; spacing: 8
            Repeater {
                model: sel.ejes.length
                delegate: Row {
                    id: ej
                    required property int index
                    readonly property var eje: sel.ejes[index] || ["", "", []]
                    Texto { width: 64; anchors.verticalCenter: parent.verticalCenter; text: ej.eje[0]; color: Estilo.texto2 }
                    Segmentos { opciones: ej.eje[2]; elegida: sel.est[ej.eje[1]] || ""; onElegir: c => sel.ed.elegirEstiloCatalogo({ [ej.eje[1]]: c }) }
                }
            }
        }
    }

    // ---- Dock: a la izquierda las apps (solo iconos; el nombre al pasar el cursor), a la derecha
    // las carpetas. Se arrastran al dock; tocar una la pone al final de su grupo.
    Texto {
        visible: sel.pestana === "dock"
        x: 18; y: 62
        text: "Arrastra apps y carpetas al dock. Para ordenarlas, arrástralas dentro del dock; fuera del dock, se quitan."
        color: Estilo.texto2; font.pixelSize: 12
    }
    readonly property real anchoApps: Math.round((width - 36 - 14) * 0.64)
    // Rueda: la mueven tanto el hueco entre iconos (el propio Flickable) como los iconos (Arrastre).
    function deslizar(f, d) {
        if (f.flickableDirection === Flickable.HorizontalFlick) f.contentX = Math.max(0, Math.min(Math.max(0, f.contentWidth - f.width), f.contentX - d));
        else f.contentY = Math.max(0, Math.min(Math.max(0, f.contentHeight - f.height), f.contentY - d));
    }
    Rectangle {
        id: cajaApps
        visible: sel.pestana === "dock"
        x: 18; y: 86; width: sel.anchoApps; height: parent.height - y - 16
        radius: 14; color: Estilo.fondo; border.width: 1; border.color: Estilo.borde
        Flickable {
            id: deslizaApps
            anchors { fill: parent; margins: 10; rightMargin: 14 }
            contentHeight: rejilla.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Grid {
                id: rejilla
                readonly property int celda: 52
                columns: Math.max(1, Math.floor((deslizaApps.width + 4) / (celda + 4)))
                spacing: 4
                Repeater {
                    model: {
                        if (!sel.ed.abierta) return [];     // sin cargar iconos mientras el modo esta cerrado
                        const q = busca.text.trim().toLowerCase(), vistos = {};
                        return DesktopEntries.applications.values
                            .filter(e => !e.noDisplay && !vistos[e.id] && (vistos[e.id] = true) && (!q || e.name.toLowerCase().includes(q)))
                            .sort((a, b) => a.name.localeCompare(b.name));
                    }
                    delegate: Rectangle {
                        id: celdaApp
                        required property var modelData
                        readonly property bool fijada: sel.ed.fijada(modelData)
                        readonly property string icono: Quickshell.iconPath(modelData.icon, "application-x-executable")
                        width: rejilla.celda; height: rejilla.celda; radius: 12
                        color: zApp.containsMouse ? Estilo.realce : "transparent"
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                        Image {
                            anchors.centerIn: parent; width: 40; height: 40
                            source: celdaApp.icono; sourceSize: Qt.size(80, 80)
                            opacity: celdaApp.fijada ? 0.35 : 1
                        }
                        Arrastre {
                            id: zApp
                            deslizable: deslizaApps
                            grupo: "apps"
                            entrada: ({ escritorio: celdaApp.modelData.id, ventana: celdaApp.modelData.startupClass || celdaApp.modelData.id })
                            icono: celdaApp.icono
                            nombre: celdaApp.modelData.name + (celdaApp.fijada ? " · en el dock" : "")
                            onTocar: sel.ed.fijarAlFinal(celdaApp.modelData)
                        }
                    }
                }
            }
        }
        Barrita { f: deslizaApps }
        Texto {
            visible: rejilla.children.length <= 1 && sel.ed.abierta
            anchors.centerIn: parent; text: "Ninguna app se llama así"; color: Estilo.texto3
        }
    }

    // ---- Carpetas: las de usuario, las ya puestas y "Otra carpeta…" (navegador) ----
    property bool navegando: false
    property string rutaNav: Quickshell.env("HOME")
    readonly property string casa: Quickshell.env("HOME")
    function corta(r) { return r === casa ? "~" : r.startsWith(casa + "/") ? "~" + r.slice(casa.length) : r; }
    function carpetaDe(r) { return { carpeta: r, nombre: r === casa ? "Carpeta personal" : r.split("/").pop(), icono: r === casa ? "user-home" : "folder" }; }
    Connections { target: sel.ed; function onAbiertaChanged() { sel.navegando = false; } }
    readonly property var carpetasLista: {
        const l = sel.ed.carpetasDisponibles.slice();
        for (const c of sel.ed.carpetas) if (!l.some(x => x.carpeta === c.carpeta)) l.push(c);   // las personalizadas ya puestas
        const q = busca.text.trim().toLowerCase();
        return q ? l.filter(c => c.nombre.toLowerCase().includes(q)) : l;
    }
    Rectangle {
        visible: sel.pestana === "dock"
        x: 18 + sel.anchoApps + 14; y: 86; width: parent.width - x - 18; height: parent.height - y - 16
        radius: 14; color: Estilo.fondo; border.width: 1; border.color: Estilo.borde

        // Lista
        Flickable {
            id: deslizaCarp
            visible: !sel.navegando
            anchors { fill: parent; margins: 10; rightMargin: 14 }
            contentHeight: listaCarp.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: listaCarp
                width: parent.width
                spacing: 2
                Texto { text: "CARPETAS"; color: Estilo.texto3; leftPadding: 6; bottomPadding: 6; font { pixelSize: 11; weight: Font.DemiBold; letterSpacing: 0.8 } }
                Repeater {
                    model: sel.carpetasLista
                    delegate: Rectangle {
                        id: filaCarp
                        required property var modelData
                        readonly property bool puesta: sel.ed.carpetaPuesta(modelData)
                        width: parent.width; height: 36; radius: 10
                        color: zCarp.containsMouse ? Estilo.realce : "transparent"
                        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                        opacity: puesta ? 0.45 : 1
                        Image { id: icoCarp; x: 8; anchors.verticalCenter: parent.verticalCenter; width: 24; height: 24; source: sel.ed.iconoCarpeta(filaCarp.modelData); sourceSize: Qt.size(48, 48) }
                        Texto { anchors { left: icoCarp.right; leftMargin: 10; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: filaCarp.modelData.nombre }
                        Arrastre {
                            id: zCarp
                            deslizable: deslizaCarp
                            grupo: "carpetas"
                            entrada: filaCarp.modelData
                            icono: sel.ed.iconoCarpeta(filaCarp.modelData)
                            onTocar: sel.ed.ponerCarpeta(filaCarp.modelData)
                        }
                    }
                }
                Rectangle {   // abre el navegador
                    width: parent.width; height: 36; radius: 10
                    color: zOtra.containsMouse ? Estilo.realce : "transparent"
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                    Simbolo { id: icoOtra; x: 10; anchors.verticalCenter: parent.verticalCenter; text: "create_new_folder"; font.pixelSize: 20; color: Estilo.texto2 }
                    Texto { anchors { left: icoOtra.right; leftMargin: 12; verticalCenter: parent.verticalCenter } text: "Otra carpeta…"; color: Estilo.texto2 }
                    MouseArea { id: zOtra; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { sel.rutaNav = sel.casa; sel.navegando = true; } }
                }
            }
        }
        Barrita { f: deslizaCarp; visible: !sel.navegando && f.contentHeight > f.height }

        // Navegador: entra en las carpetas con un clic; "Añadir" pone la que se ve.
        Item {
            visible: sel.navegando
            anchors { fill: parent; margins: 10 }
            Item {
                id: cabNav
                width: parent.width; height: 30
                Rectangle {
                    id: atras
                    width: 30; height: 30; radius: 9
                    readonly property bool puede: sel.rutaNav !== "/"
                    opacity: puede ? 1 : 0.35
                    color: zAtras.containsMouse && puede ? Estilo.realce : "transparent"
                    Simbolo { anchors.centerIn: parent; text: "arrow_back"; color: Estilo.texto }
                    MouseArea { id: zAtras; anchors.fill: parent; hoverEnabled: true; enabled: atras.puede; cursorShape: Qt.PointingHandCursor
                        onClicked: sel.rutaNav = sel.rutaNav.slice(0, sel.rutaNav.lastIndexOf("/")) || "/" }
                }
                Text {
                    anchors { left: atras.right; leftMargin: 6; right: cerrarNav.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    text: sel.corta(sel.rutaNav); elide: Text.ElideLeft
                    color: Estilo.texto2; font { family: Estilo.fuenteMono; pixelSize: 12 }
                }
                Rectangle {
                    id: cerrarNav
                    anchors.right: parent.right
                    width: 30; height: 30; radius: 9
                    color: zCerrarNav.containsMouse ? Estilo.realce : "transparent"
                    Simbolo { anchors.centerIn: parent; text: "close"; color: Estilo.texto2 }
                    MouseArea { id: zCerrarNav; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sel.navegando = false }
                }
            }
            ListView {
                id: listaNav
                anchors { top: cabNav.bottom; topMargin: 6; bottom: botonAnadir.top; bottomMargin: 8; left: parent.left; right: parent.right }
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: FolderListModel {
                    folder: "file://" + sel.rutaNav
                    showFiles: false; showDirs: true; showHidden: false; showDotAndDotDot: false
                    sortCaseSensitive: false
                }
                delegate: Rectangle {
                    id: filaNav
                    required property string fileName
                    required property string filePath
                    width: listaNav.width; height: 32; radius: 9
                    color: zNav.containsMouse ? Estilo.realce : "transparent"
                    Image { id: icoNav; x: 8; anchors.verticalCenter: parent.verticalCenter; width: 20; height: 20; source: Quickshell.iconPath("folder", "folder"); sourceSize: Qt.size(40, 40) }
                    Texto { anchors { left: icoNav.right; leftMargin: 10; right: flechaNav.left; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: filaNav.fileName }
                    Simbolo { id: flechaNav; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } text: "chevron_right"; color: Estilo.texto3 }
                    MouseArea { id: zNav; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sel.rutaNav = filaNav.filePath }
                }
                Texto { visible: listaNav.count === 0; anchors.centerIn: parent; text: "Sin subcarpetas"; color: Estilo.texto3 }
            }
            Rectangle {
                id: botonAnadir
                readonly property bool puesta: sel.ed.carpetaPuesta({ carpeta: sel.rutaNav })
                anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
                height: 34; radius: 17
                color: zAnadir.containsMouse && !puesta ? Estilo.realce : "transparent"
                border.width: 1.5; border.color: puesta ? Estilo.borde : Estilo.acento
                Texto { anchors.centerIn: parent; text: botonAnadir.puesta ? "Ya está en el dock" : "Añadir «" + (sel.carpetaDe(sel.rutaNav).nombre || "/") + "» al dock"; color: botonAnadir.puesta ? Estilo.texto3 : Estilo.texto; elide: Text.ElideMiddle; width: Math.min(implicitWidth, parent.width - 24) }
                MouseArea { id: zAnadir; anchors.fill: parent; hoverEnabled: true; enabled: !botonAnadir.puesta; cursorShape: Qt.PointingHandCursor
                    onClicked: { sel.ed.ponerCarpeta(sel.carpetaDe(sel.rutaNav)); sel.navegando = false; } }
            }
        }
    }
    // Nombre de la app bajo el cursor, encima de su icono.
    Rectangle {
        id: nombreApp
        property Item sobre: null
        property string texto: ""
        visible: !!sobre && !sel.ed.arrastre
        readonly property point p: sobre ? sobre.mapToItem(sel, sobre.width / 2, 0) : Qt.point(0, 0)
        x: Math.max(8, Math.min(sel.width - width - 8, p.x - width / 2)); y: p.y - height - 4
        width: tNombre.implicitWidth + 18; height: 26; radius: 8
        color: Estilo.tarjeta; border.width: 1; border.color: Estilo.borde
        z: 10
        Texto { id: tNombre; anchors.centerIn: parent; text: nombreApp.texto; font.pixelSize: 12 }
    }

    // Zona que distingue un toque de un arrastre (6 px). Arrastrando, el icono sigue al cursor.
    component Arrastre: MouseArea {
        id: ar
        property string grupo
        property var entrada
        property string icono
        property string nombre: ""
        property Flickable deslizable: null
        signal tocar()
        onWheel: w => { if (deslizable) sel.deslizar(deslizable, w.angleDelta.y); }
        property point inicio
        property bool arrastrando: false
        anchors.fill: parent; hoverEnabled: true
        cursorShape: arrastrando ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        preventStealing: true
        onContainsMouseChanged: {
            if (!nombre) return;
            if (containsMouse) { nombreApp.texto = nombre; nombreApp.sobre = parent; }
            else if (nombreApp.sobre === parent) nombreApp.sobre = null;
        }
        onPressed: m => { inicio = Qt.point(m.x, m.y); arrastrando = false; }
        onPositionChanged: m => {
            if (!pressed) return;
            const p = mapToItem(sel.parent, m.x, m.y);
            if (!arrastrando && Math.hypot(m.x - inicio.x, m.y - inicio.y) > 6) {
                arrastrando = true;
                sel.ed.empezar(grupo, -1, entrada, icono, p);
            } else if (arrastrando) sel.ed.mover(p);
        }
        onReleased: { if (arrastrando) sel.ed.soltar(); else ar.tocar(); arrastrando = false; }
        onCanceled: { if (arrastrando) { sel.ed.arrastre = null; sel.ed.destino = -1; } arrastrando = false; }
    }

    // Barrita a la derecha que dice que hay mas abajo y por donde va.
    component Barrita: Rectangle {
        property Flickable f
        visible: f && f.contentHeight > f.height
        x: parent.width - 8; width: 3; radius: 1.5
        y: f ? 10 + (parent.height - 20 - height) * (f.contentY / Math.max(1, f.contentHeight - f.height)) : 0
        height: f ? Math.max(24, (parent.height - 20) * f.height / Math.max(1, f.contentHeight)) : 0
        color: Estilo.texto3; opacity: 0.6
    }
    component Segmentos: Rectangle {
        id: sg
        property var opciones: []
        property string elegida: ""
        signal elegir(string clave)
        width: filaSg.width + 6; height: 32; radius: 16
        color: Estilo.fondo; border.width: 1; border.color: Estilo.borde
        Row {
            id: filaSg
            anchors.centerIn: parent
            Repeater {
                model: sg.opciones
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool activa: sg.elegida === modelData[0]
                    width: tSg.implicitWidth + 24; height: 26; radius: 13
                    color: activa ? Estilo.texto : zSg.containsMouse ? Estilo.realce : "transparent"
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(180) } }
                    Texto { id: tSg; anchors.centerIn: parent; text: parent.modelData[1]; font.pixelSize: 12; color: parent.activa ? Estilo.fondo : Estilo.texto2 }
                    MouseArea { id: zSg; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sg.elegir(parent.modelData[0]) }
                }
            }
        }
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
