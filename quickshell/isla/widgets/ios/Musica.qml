import QtQuick
import Quickshell.Widgets
import qs
import qs.widgets
import qs.widgets.estilos

// Musica iOS. T: caratula, titulo, artista y controles. M: caratula, titulo y artista arriba,
// avance y controles abajo. G: caratula grande, "REPRODUCIENDO", avance con tiempos, controles
// grandes y el reproductor (MPRIS no da la cola). Solido: el color de la caratula (Datos.colorCaratula).
Item {
    id: mu
    property string tamano: "M"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property var r: Datos.reproductor
    readonly property real m: Ios.margen
    readonly property bool suena: !!r && r.isPlaying
    readonly property string titulo: r ? r.trackTitle || "Sin título" : "Nada sonando"
    readonly property string artista: r ? r.trackArtist || r.identity || "" : "Abre un reproductor"
    readonly property real largo: r && r.lengthSupported ? r.length : 0
    readonly property real pos: r ? r.position : 0
    readonly property real avance: largo > 0 ? Math.min(1, pos / largo) : 0

    Tarjeta {
        anchors.fill: parent
        material: mu.material; fondo: mu.fondo; gx: mu.gx; gy: mu.gy
        degradado: [Qt.lighter(Datos.colorCaratula, 1.15), Datos.colorCaratula]

        // ---- T ----
        Item {
            visible: mu.tamano === "T"
            anchors.fill: parent
            Caratula { id: cT; x: 16; anchors.verticalCenter: parent.verticalCenter; width: 66; height: 66; radius: 12 }
            Column {
                anchors { left: cT.right; leftMargin: 14; right: ctlT.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                Text { width: parent.width; elide: Text.ElideRight; text: mu.titulo; color: Ios.texto; font { family: Ios.letra; pixelSize: 16; weight: Font.DemiBold } }
                Text { width: parent.width; elide: Text.ElideRight; text: mu.artista; color: Ios.texto2; font { family: Ios.letra; pixelSize: 14 } }
            }
            Controles { id: ctlT; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } tam: 22 }
        }

        // ---- M ----
        Item {
            visible: mu.tamano === "M"
            anchors { fill: parent; margins: mu.m }
            Caratula { id: cM; width: 64; height: 64; radius: 12 }
            Column {
                anchors { left: cM.right; leftMargin: 14; right: parent.right; rightMargin: 24; top: cM.top; topMargin: 8 }
                Text { width: parent.width; elide: Text.ElideRight; text: mu.titulo; color: Ios.texto; font { family: Ios.letra; pixelSize: 16; weight: Font.DemiBold } }
                Text { width: parent.width; elide: Text.ElideRight; text: mu.artista; color: Ios.texto2; font { family: Ios.letra; pixelSize: 14 } }
            }
            Simbolo { anchors.right: parent.right; text: "volume_up"; font.pixelSize: 14; color: Ios.texto2 }
            Barra { y: 96; width: parent.width }
            Controles { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } tam: 24 }
        }

        // ---- G ----
        Item {
            visible: mu.tamano === "G"
            anchors { fill: parent; margins: mu.m }
            Caratula { id: cG; width: 186; height: 186; radius: 16 }
            Column {
                anchors { left: cG.right; leftMargin: 18; right: parent.right; bottom: cG.bottom }
                spacing: 1
                Text { text: "REPRODUCIENDO"; color: Ios.texto2; font { family: Ios.letra; pixelSize: 12; weight: Font.Bold; letterSpacing: 0.3 } bottomPadding: 4 }
                Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; text: mu.titulo; color: Ios.texto; font { family: Ios.letra; pixelSize: 22; weight: Font.Bold } }
                Text { width: parent.width; elide: Text.ElideRight; text: mu.artista; color: Ios.texto2; font { family: Ios.letra; pixelSize: 16 } }
            }
            Barra { y: cG.height + 22; width: parent.width }
            Text { y: cG.height + 34; text: Datos.minutos(mu.pos); color: Ios.texto2; font { family: Ios.letra; pixelSize: 12; weight: Font.DemiBold } }
            Text { anchors.right: parent.right; y: cG.height + 34; text: mu.largo > 0 ? "-" + Datos.minutos(mu.largo - mu.pos) : ""; color: Ios.texto2; font { family: Ios.letra; pixelSize: 12; weight: Font.DemiBold } }
            Controles { anchors.horizontalCenter: parent.horizontalCenter; y: cG.height + 62; tam: 34; espacio: 40 }
            Item {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 20
                Text { text: "Reproductor"; color: Ios.texto2; font { family: Ios.letra; pixelSize: 14; weight: Font.DemiBold } }
                Text { anchors.right: parent.right; text: mu.r ? mu.r.identity : "—"; color: Ios.texto; font { family: Ios.letra; pixelSize: 14; weight: Font.DemiBold } }
            }
        }
    }

    component Caratula: ClippingRectangle {
        color: Qt.rgba(1, 1, 1, 0.12)
        Image { anchors.fill: parent; source: mu.r ? mu.r.trackArtUrl || "" : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(372, 372) }
    }
    component Barra: Item {
        height: 4
        Rectangle { width: parent.width; height: 4; radius: 2; color: Qt.rgba(1, 1, 1, 0.25) }
        Rectangle { width: parent.width * mu.avance; height: 4; radius: 2; color: Ios.texto }
    }
    component Controles: Row {
        id: ctl
        property int tam: 24
        property int espacio: 30
        spacing: espacio
        Boton { icono: "fast_rewind"; tam: ctl.tam * 0.8; onPulsado: if (mu.r) mu.r.previous() }
        Boton { icono: mu.suena ? "pause" : "play_arrow"; tam: ctl.tam; onPulsado: if (mu.r) mu.r.togglePlaying() }
        Boton { icono: "fast_forward"; tam: ctl.tam * 0.8; onPulsado: if (mu.r) mu.r.next() }
    }
    component Boton: Item {
        id: b
        property string icono
        property real tam: 24
        signal pulsado()
        width: tam + 8; height: tam + 8
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Simbolo { anchors.centerIn: parent; text: b.icono; font.pixelSize: Math.round(b.tam); opacity: zB.pressed ? 0.5 : 1 }
        MouseArea { id: zB; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
    }
    component Simbolo: Text {
        color: Ios.texto
        font { family: "Material Symbols Rounded"; pixelSize: 16 }
        font.variableAxes: { "FILL": 1, "wght": 600, "opsz": 24 }
        renderType: Text.NativeRendering
    }
}
