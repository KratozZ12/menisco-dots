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

    // ---- Dock: apps instaladas ----
    Texto {
        id: pista
        visible: sel.pestana === "dock"
        x: 18; y: 62
        text: "Arrastra apps al dock. Para ordenarlas, arrástralas dentro del dock. Arrastra un icono fuera del dock para quitarlo."
        color: Estilo.texto2; font.pixelSize: 12
    }
    Flickable {
        visible: sel.pestana === "dock"
        x: 18; y: 86; width: parent.width - 36; height: parent.height - y - 14
        contentHeight: fichas.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: false            // se mueve con la rueda; arrastrar es para las fichas
        WheelHandler { onWheel: e => { const f = parent; f.contentY = Math.max(0, Math.min(f.contentHeight - f.height, f.contentY - e.angleDelta.y)); } }
        Flow {
            id: fichas
            width: parent.width
            spacing: 8
            Repeater {
                model: {
                    if (!sel.ed.abierta) return [];     // sin cargar iconos mientras el modo esta cerrado
                    const q = busca.text.trim().toLowerCase(), vistos = {};
                    return DesktopEntries.applications.values
                        .filter(e => !e.noDisplay && !vistos[e.id] && (vistos[e.id] = true) && (!q || e.name.toLowerCase().includes(q)))
                        .sort((a, b) => a.name.localeCompare(b.name));
                }
                delegate: Rectangle {
                    id: ficha
                    required property var modelData
                    readonly property bool fijada: sel.ed.fijada(modelData)
                    readonly property string icono: Quickshell.iconPath(modelData.icon, "application-x-executable")
                    width: filaF.width + 24; height: 32; radius: 16
                    color: zF.containsMouse ? Estilo.realce : Estilo.tarjeta
                    border.width: 1; border.color: Estilo.borde
                    opacity: fijada ? 0.45 : 1
                    Behavior on color { ColorAnimation { duration: Estilo.t(140) } }
                    Row {
                        id: filaF
                        anchors.centerIn: parent; spacing: 8
                        Image { width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter; source: ficha.icono; sourceSize: Qt.size(36, 36) }
                        Texto { text: ficha.modelData.name; anchors.verticalCenter: parent.verticalCenter }
                    }
                    MouseArea {
                        id: zF
                        anchors.fill: parent; hoverEnabled: true
                        cursorShape: arrastrando ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        preventStealing: true
                        property point inicio
                        property bool arrastrando: false
                        onPressed: m => { inicio = Qt.point(m.x, m.y); arrastrando = false; }
                        onPositionChanged: m => {
                            if (!pressed) return;
                            const p = mapToItem(sel.parent, m.x, m.y);
                            if (!arrastrando && Math.hypot(m.x - inicio.x, m.y - inicio.y) > 6) {
                                arrastrando = true;
                                sel.ed.empezar(-1, { escritorio: ficha.modelData.id, ventana: ficha.modelData.startupClass || ficha.modelData.id }, ficha.icono, p);
                            } else if (arrastrando) sel.ed.mover(p);
                        }
                        onReleased: { if (arrastrando) sel.ed.soltar(); else sel.ed.fijarAlFinal(ficha.modelData); arrastrando = false; }
                        onCanceled: { if (arrastrando) { sel.ed.arrastre = null; sel.ed.destino = -1; } arrastrando = false; }
                    }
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
