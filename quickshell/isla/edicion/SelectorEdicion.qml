import QtQuick
import Quickshell
import qs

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

    // ---- Buscador ----
    Rectangle {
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
            onTextChanged: if (text) sel.pestana = "dock"
            Keys.onEscapePressed: { if (text) text = ""; else sel.ed.cerrar(); }
            Texto { visible: !busca.text; text: "Buscar"; color: Estilo.texto3; anchors.verticalCenter: parent.verticalCenter }
        }
        MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onClicked: busca.forceActiveFocus() }
    }
    Connections { target: sel.ed; function onAbiertaChanged() { busca.text = ""; } }

    // ---- Widgets: llega en la segunda parte ----
    Texto {
        visible: sel.pestana === "widgets"
        anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: 24 }
        text: "Pronto"; color: Estilo.texto3; font.pixelSize: 15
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
    Rectangle {
        id: cajaApps
        visible: sel.pestana === "dock"
        x: 18; y: 86; width: sel.anchoApps; height: parent.height - y - 16
        radius: 14; color: Estilo.fondo; border.width: 1; border.color: Estilo.borde
        Flickable {
            id: deslizaApps
            anchors { fill: parent; margins: 10 }
            contentHeight: rejilla.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: false            // se mueve con la rueda; arrastrar es para los iconos
            WheelHandler { onWheel: e => { const f = deslizaApps; f.contentY = Math.max(0, Math.min(f.contentHeight - f.height, f.contentY - e.angleDelta.y)); } }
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
        Texto {
            visible: rejilla.children.length <= 1 && sel.ed.abierta
            anchors.centerIn: parent; text: "Ninguna app se llama así"; color: Estilo.texto3
        }
    }
    Rectangle {
        visible: sel.pestana === "dock"
        x: 18 + sel.anchoApps + 14; y: 86; width: parent.width - x - 18; height: parent.height - y - 16
        radius: 14; color: Estilo.fondo; border.width: 1; border.color: Estilo.borde
        Flickable {
            id: deslizaCarp
            anchors { fill: parent; margins: 10 }
            contentHeight: listaCarp.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: false
            WheelHandler { onWheel: e => { const f = deslizaCarp; f.contentY = Math.max(0, Math.min(f.contentHeight - f.height, f.contentY - e.angleDelta.y)); } }
        Column {
            id: listaCarp
            width: parent.width
            spacing: 2
            Texto { text: "CARPETAS"; color: Estilo.texto3; leftPadding: 6; bottomPadding: 6; font { pixelSize: 11; weight: Font.DemiBold; letterSpacing: 0.8 } }
            Repeater {
                model: sel.ed.carpetasDisponibles.filter(c => !busca.text.trim() || c.nombre.toLowerCase().includes(busca.text.trim().toLowerCase()))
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
                        grupo: "carpetas"
                        entrada: filaCarp.modelData
                        icono: sel.ed.iconoCarpeta(filaCarp.modelData)
                        onTocar: sel.ed.ponerCarpeta(filaCarp.modelData)
                    }
                }
            }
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
        signal tocar()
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
