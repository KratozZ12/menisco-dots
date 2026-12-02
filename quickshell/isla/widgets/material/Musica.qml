import QtQuick
import Quickshell.Widgets
import qs
import qs.widgets
import qs.widgets.estilos

// Musica Material You (maqueta aprobada). Boton de reproducir grande en primaryContainer y el
// avance con la onda de M3 Expressive (ondula mientras suena, recto en pausa).
// T: caratula, titulo y boton. M: caratula, titulo, boton y la onda. G: caratula grande, onda con
// tiempos y los controles con la pildora ancha de reproducir.
Item {
    id: mu
    property string tamano: "M"
    readonly property var k: Material.r
    readonly property real m: Material.margen
    readonly property var r: Datos.reproductor
    readonly property bool suena: !!r && r.isPlaying
    readonly property string titulo: r ? r.trackTitle || "Sin título" : "Nada sonando"
    readonly property string artista: r ? r.trackArtist || r.identity || "" : "Abre un reproductor"
    readonly property real largo: r && r.lengthSupported ? r.length : 0
    readonly property real avance: largo > 0 ? Math.min(1, r.position / largo) : 0

    Tarjeta {
        anchors.fill: parent
        // ---- T ----
        Item {
            visible: mu.tamano === "T"
            anchors { fill: parent; margins: 16 }
            Caratula { id: cT; width: 68; height: 68; radius: 18; anchors.verticalCenter: parent.verticalCenter }
            Column {
                anchors { left: cT.right; leftMargin: 14; right: bT.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                Texto { width: parent.width; elide: Text.ElideRight; text: mu.titulo; font.pixelSize: 18; font.weight: Font.DemiBold }
                Texto { width: parent.width; elide: Text.ElideRight; text: mu.artista; color: mu.k.onSurfaceVariant; font.pixelSize: 15 }
            }
            BotonGrande { id: bT; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: 68; height: 68 }
        }
        // ---- M ----
        Item {
            visible: mu.tamano === "M"
            anchors { fill: parent; margins: mu.m }
            Caratula { id: cM; width: 82; height: 82; radius: 20 }
            Column {
                anchors { left: cM.right; leftMargin: 16; right: bM.left; rightMargin: 12; verticalCenter: cM.verticalCenter }
                Texto { width: parent.width; elide: Text.ElideRight; text: mu.titulo; font.pixelSize: 19; font.weight: Font.DemiBold }
                Texto { width: parent.width; elide: Text.ElideRight; text: mu.artista; color: mu.k.onSurfaceVariant; font.pixelSize: 16 }
            }
            BotonGrande { id: bM; anchors.right: parent.right; anchors.verticalCenter: cM.verticalCenter; width: 82; height: 82 }
            Lineal { anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 10 } valor: mu.avance; onda: mu.suena }
        }
        // ---- G ----
        Item {
            visible: mu.tamano === "G"
            anchors { fill: parent; margins: mu.m }
            Caratula { id: cG; width: 196; height: 196; radius: 28 }
            Column {
                anchors { left: cG.right; leftMargin: 18; right: parent.right; bottom: cG.bottom }
                Texto { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; text: mu.titulo; font.pixelSize: 24; font.weight: Font.DemiBold }
                Texto { width: parent.width; elide: Text.ElideRight; text: mu.artista; color: mu.k.onSurfaceVariant; font.pixelSize: 17 }
            }
            Lineal { y: cG.height + 24; width: parent.width; valor: mu.avance; onda: mu.suena }
            Texto { y: cG.height + 48; text: Datos.minutos(mu.r ? mu.r.position : 0); color: mu.k.onSurfaceVariant; font.pixelSize: 14 }
            Texto { anchors.right: parent.right; y: cG.height + 48; text: Datos.minutos(mu.largo); color: mu.k.onSurfaceVariant; font.pixelSize: 14 }
            Row {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                spacing: 28
                Icono { icono: "skip_previous"; anchors.verticalCenter: parent.verticalCenter; onPulsado: if (mu.r) mu.r.previous() }
                BotonGrande { width: 200; height: 80 }
                Icono { icono: "skip_next"; anchors.verticalCenter: parent.verticalCenter; onPulsado: if (mu.r) mu.r.next() }
            }
        }
    }

    component Caratula: ClippingRectangle {
        color: Material.r.surfaceContainerHigh
        Image { anchors.fill: parent; source: mu.r ? mu.r.trackArtUrl || "" : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(400, 400) }
    }
    // Reproducir / pausar: grande, en primaryContainer, con esquinas de squircle M3.
    component BotonGrande: Rectangle {
        radius: Math.min(width, height) * 0.32
        color: zB.pressed ? Qt.lighter(Material.r.primaryContainer, 1.15) : Material.r.primaryContainer
        Simbolo { anchors.centerIn: parent; text: mu.suena ? "pause" : "play_arrow"; color: Material.r.onPrimaryContainer; font.pixelSize: 34 }
        MouseArea { id: zB; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (mu.r) mu.r.togglePlaying() }
    }
    component Icono: Item {
        id: ic
        property string icono
        signal pulsado()
        width: 48; height: 48
        Simbolo { anchors.centerIn: parent; text: ic.icono; color: Material.r.onSurface; font.pixelSize: 30 }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ic.pulsado() }
    }
    component Texto: Text {
        color: Material.r.onSurface
        font { family: Material.letra; pixelSize: 16 }
    }
    component Simbolo: Text {
        font { family: "Material Symbols Rounded"; pixelSize: 24 }
        font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 24 }
        renderType: Text.NativeRendering
    }
}
