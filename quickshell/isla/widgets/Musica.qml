import QtQuick
import Quickshell.Widgets
import qs
import qs.widgets.estilos

// Musica (estilo Menisco), con el reproductor MPRIS que suena. T: caratula de 64, titulo y
// artista, controles pequeños y el avance en una linea de 2 px (lo sonado en acento, con un punto).
// M: caratula, titulo, artista, boton redondo y el avance con tiempos. G: caratula grande,
// "SONANDO", titulo, artista y disco, controles y el avance. Los controles responden fuera del
// modo edicion.
Item {
    id: mu
    property string tamano: "T"
    readonly property var r: Datos.reproductor
    readonly property real m: Menisco.margen
    readonly property bool suena: !!r && r.isPlaying
    readonly property string titulo: r ? r.trackTitle || "Sin título" : "Nada sonando"
    readonly property string artista: r ? r.trackArtist || r.identity || "" : "Abre un reproductor"
    readonly property real largo: r && r.lengthSupported ? r.length : 0
    readonly property real avance: largo > 0 ? Math.min(1, r.position / largo) : 0
    property bool muestra: false        // galeria del modo edicion: caratula de muestra (la nota gris)
    readonly property string arte: !muestra && r ? r.trackArtUrl || "" : ""

    // ---- T ----
    Item {
        visible: mu.tamano === "T"
        anchors.fill: parent
        Caratula { id: carT; x: 18; anchors.verticalCenter: parent.verticalCenter; width: 64; height: 64; radius: 14 }
        Column {
            anchors { left: carT.right; leftMargin: 16; right: controlesT.left; rightMargin: 10; top: carT.top; topMargin: 4 }
            spacing: 2
            Text { width: parent.width; elide: Text.ElideRight; text: mu.titulo; color: Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 15; weight: Font.Medium } }
            Text { width: parent.width; elide: Text.ElideRight; text: mu.artista; color: Menisco.texto2; font { family: Estilo.fuenteSans; pixelSize: 12 } }
        }
        Controles { id: controlesT; anchors { right: parent.right; rightMargin: 20; top: carT.top; topMargin: 6 } tam: 16; redondo: false }
        Avance { anchors { left: carT.right; leftMargin: 16; right: parent.right; rightMargin: 20; bottom: carT.bottom; bottomMargin: 6 } }
    }

    // ---- M ----
    Item {
        visible: mu.tamano === "M"
        anchors.fill: parent
        Caratula { id: carM; x: mu.m; y: mu.m; width: 60; height: 60; radius: 12 }
        Column {
            anchors { left: carM.right; leftMargin: 14; right: controlesM.left; rightMargin: 10; verticalCenter: carM.verticalCenter }
            spacing: 2
            Text { width: parent.width; elide: Text.ElideRight; text: mu.titulo; color: Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 16; weight: Font.Medium } }
            Text { width: parent.width; elide: Text.ElideRight; text: mu.artista; color: Menisco.texto2; font { family: Estilo.fuenteSans; pixelSize: 13 } }
        }
        Controles { id: controlesM; anchors { right: parent.right; rightMargin: mu.m; verticalCenter: carM.verticalCenter } tam: 18; soloPausa: true }
        Tiempos { anchors { left: parent.left; leftMargin: mu.m; right: parent.right; rightMargin: mu.m; bottom: parent.bottom; bottomMargin: mu.m + 2 } }
    }

    // ---- G ----
    Item {
        visible: mu.tamano === "G"
        anchors.fill: parent
        Caratula { id: carG; x: mu.m; y: mu.m; width: 132; height: 132; radius: 18 }
        Column {
            anchors { left: carG.right; leftMargin: 18; right: parent.right; rightMargin: mu.m; top: carG.top; topMargin: 2 }
            spacing: 3
            Rotulo { text: mu.suena ? "Sonando" : "En pausa" }
            Text { width: parent.width; elide: Text.ElideRight; topPadding: 6; text: mu.titulo; color: Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 21; weight: Font.Medium } }
            Text {
                width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                text: mu.artista + (mu.r && mu.r.trackAlbum ? " · " + mu.r.trackAlbum : "")
                color: Menisco.texto2; font { family: Estilo.fuenteSans; pixelSize: 14 }
            }
        }
        Controles { anchors { horizontalCenter: carG.right; horizontalCenterOffset: 18 + (parent.width - carG.width - 18 - 2 * mu.m) / 2; bottom: carG.bottom } tam: 20 }
        Tiempos { y: carG.y + carG.height + 26; x: mu.m; width: parent.width - 2 * mu.m }
        Column {
            x: mu.m; y: carG.y + carG.height + 70; width: parent.width - 2 * mu.m
            spacing: 8
            Rectangle { width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.08) }
            Rotulo { text: "Reproductor"; topPadding: 6 }
            Text { text: mu.r ? mu.r.identity : "—"; color: Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 14 } }
        }
    }

    component Caratula: ClippingRectangle {
        color: Qt.rgba(1, 1, 1, 0.06)
        Image { anchors.fill: parent; source: mu.arte; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(260, 260) }
        Text {
            anchors.centerIn: parent; visible: !mu.arte
            text: "music_note"; color: Menisco.texto3
            font { family: "Material Symbols Rounded"; pixelSize: parent.width * 0.4 }
            renderType: Text.NativeRendering
        }
    }
    // Anterior, reproducir/pausar y siguiente. redondo: el del centro va en un circulo con borde.
    component Controles: Row {
        id: ctl
        property int tam: 18
        property bool redondo: true
        property bool soloPausa: false
        spacing: 14
        Boton { visible: !ctl.soloPausa; icono: "skip_previous"; tam: ctl.tam; onPulsado: if (mu.r) mu.r.previous() }
        Boton { icono: mu.suena ? "pause" : "play_arrow"; tam: ctl.tam; circulo: ctl.redondo; onPulsado: if (mu.r) mu.r.togglePlaying() }
        Boton { visible: !ctl.soloPausa; icono: "skip_next"; tam: ctl.tam; onPulsado: if (mu.r) mu.r.next() }
    }
    component Boton: Item {
        id: b
        property string icono
        property int tam: 18
        property bool circulo: false
        signal pulsado()
        width: circulo ? tam * 2.2 : tam + 4; height: width
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
        Rectangle { anchors.fill: parent; radius: width / 2; color: zB.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"; border.width: b.circulo ? 1.5 : 0; border.color: Qt.rgba(1, 1, 1, 0.7) }
        Text {
            anchors.centerIn: parent; text: b.icono; color: Menisco.texto
            font { family: "Material Symbols Rounded"; pixelSize: b.tam }
            font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 20 }
            renderType: Text.NativeRendering
        }
        MouseArea { id: zB; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
    }
    // Linea de 2 px: lo sonado en acento y un punto.
    component Avance: Item {
        height: 8
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 2; radius: 1; color: Qt.rgba(1, 1, 1, 0.14) }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * mu.avance; height: 2; radius: 1; color: Menisco.acento }
        Rectangle { visible: mu.largo > 0; x: parent.width * mu.avance - 3.5; anchors.verticalCenter: parent.verticalCenter; width: 7; height: 7; radius: 3.5; color: Menisco.acento }
    }
    component Tiempos: Item {
        height: 14
        Text { id: t0; anchors.verticalCenter: parent.verticalCenter; text: Datos.minutos(mu.r ? mu.r.position : 0); color: Menisco.texto3; font { family: Estilo.fuenteMono; pixelSize: 11 } }
        Avance { anchors { left: t0.right; leftMargin: 12; right: t1.left; rightMargin: 12; verticalCenter: parent.verticalCenter } }
        Text { id: t1; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Datos.minutos(mu.largo); color: Menisco.texto3; font { family: Estilo.fuenteMono; pixelSize: 11 } }
    }
}
