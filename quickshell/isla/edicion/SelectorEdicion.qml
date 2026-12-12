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
                Behavior on color { ColorAnimation { duration: Estilo.t(140) } }
                Texto { id: tPe; anchors.centerIn: parent; text: pe.modelData[1]; color: pe.activa ? Estilo.texto : Estilo.texto2 }
                MouseArea { id: zPe; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sel.pestana = pe.modelData[0] }
            }
        }
    }

    // ---- Estilo de los widgets (solo en la pestaña Widgets): Menisco · iOS · Material y, segun el
    // elegido, su sub-opcion. Segmentos: el elegido relleno (es un segmento, no lleva borde de acento).
    // Estilo del widget elegido; sin ninguno, el de todos.
    readonly property string estiloActual: ed.widgetElegido ? ed.estiloDe(ed.widgetElegido) : (ed.widgetsEstilo.estilo || "menisco")
    Row {
        visible: sel.pestana === "widgets"
        anchors { right: cajaBusca.left; rightMargin: 12 }
        y: 16; spacing: 8
        Segmentos {
            opciones: [["menisco", "Menisco"], ["ios", "iOS"], ["material", "Material"]]
            elegida: sel.estiloActual
            onElegir: c => sel.ed.elegirEstilo({ estilo: c })
        }
        Segmentos {
            visible: sel.estiloActual === "ios"
            opciones: [["vidrio", "Vidrio"], ["solido", "Sólido"]]
            elegida: (sel.ed.widgetElegido && sel.ed.widgetElegido.iosMaterial) || sel.ed.widgetsEstilo.iosMaterial || "vidrio"
            onElegir: c => sel.ed.elegirEstilo({ iosMaterial: c })
        }
        Segmentos {
            visible: sel.estiloActual === "ios"
            opciones: [["oscuro", "Oscuro"], ["claro", "Claro"]]
            elegida: (sel.ed.widgetElegido && sel.ed.widgetElegido.iosAspecto) || sel.ed.widgetsEstilo.iosAspecto || "oscuro"
            onElegir: c => sel.ed.elegirEstilo({ iosAspecto: c })
        }
        Segmentos {
            visible: sel.estiloActual === "material"
            opciones: [["fondo", "Del fondo"], ["azul", "Azul"], ["rosa", "Rosa"]]
            elegida: (sel.ed.widgetElegido && sel.ed.widgetElegido.materialSemilla) || sel.ed.widgetsEstilo.materialSemilla || "fondo"
            onElegir: c => sel.ed.elegirEstilo({ materialSemilla: c })
        }
    }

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

    // ---- Widgets: llega en la segunda parte ----
    // ---- Widgets: el catalogo, con vista previa real de cada uno. Tocar = al primer hueco libre;
    // arrastrar a la pantalla pequeña = ahi.
    Row {
        id: catalogo
        visible: sel.pestana === "widgets"
        x: 18; y: 62
        spacing: 12
        readonly property var tipos: Catalogo.tipos.filter(t => {
            const q = busca.text.trim().toLowerCase();
            return !q || t.nombre.toLowerCase().includes(q) || t.claves.includes(q);
        })
        readonly property real ancho: (sel.width - 36 - 8 * 12) / 9
        Repeater {
            model: sel.ed.abierta ? catalogo.tipos : []
            delegate: Rectangle {
                id: tarjetaW
                required property var modelData
                width: catalogo.ancho; height: sel.height - catalogo.y - 16
                radius: 16
                color: zW.containsMouse ? Estilo.realce : Estilo.tarjeta
                border.width: 1; border.color: Estilo.borde
                Behavior on color { ColorAnimation { duration: Estilo.t(140) } }
                Rectangle {
                    id: caja
                    x: 10; y: 10; width: parent.width - 20; height: parent.height - 62
                    radius: 12; color: Estilo.hundido; clip: true
                    Pieza {
                        id: previa
                        anchors.centerIn: parent
                        tipo: tarjetaW.modelData.tipo
                        tamano: Catalogo.tamanoInicial(tarjetaW.modelData.tipo)
                        scale: Math.min((caja.width - 12) / width, (caja.height - 12) / height)
                    }
                }
                Column {
                    x: 12; anchors { bottom: parent.bottom; bottomMargin: 12 }
                    spacing: 2
                    Texto { text: tarjetaW.modelData.nombre; font.pixelSize: 13; font.weight: Font.Medium }
                    Text { text: Catalogo.tamanosDe(tarjetaW.modelData.tipo, sel.estiloActual).join(" · "); color: Estilo.texto3; font { family: Estilo.fuenteMono; pixelSize: 11 } }
                }
                Arrastre {
                    id: zW
                    grupo: "widget"
                    entrada: ({ tipo: tarjetaW.modelData.tipo })
                    icono: ""
                    onTocar: sel.ed.anadirWidget(tarjetaW.modelData.tipo)
                }
            }
        }
    }
    Texto {
        visible: sel.pestana === "widgets" && catalogo.tipos.length === 0
        anchors.centerIn: parent; text: "Ningún widget se llama así"; color: Estilo.texto3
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
    function deslizar(f, d) { f.contentY = Math.max(0, Math.min(Math.max(0, f.contentHeight - f.height), f.contentY - d)); }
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
                        Behavior on color { ColorAnimation { duration: Estilo.t(140) } }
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
                        Behavior on color { ColorAnimation { duration: Estilo.t(140) } }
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
                    Behavior on color { ColorAnimation { duration: Estilo.t(140) } }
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
                    Behavior on color { ColorAnimation { duration: Estilo.t(180) } }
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
