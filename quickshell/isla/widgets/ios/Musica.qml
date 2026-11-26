import QtQuick
import Quickshell.Widgets
import qs
import qs.widgets
import qs.widgets.estilos

// Musica iOS (maqueta aprobada, como el widget de Podcasts/Musica de Apple): caratula redondeada,
// icono de la app arriba a la derecha, artista en mayusculas pequeñas, titulo, y la pildora
// "pausa · lo que falta" (un clic pausa o reanuda). Solido: fondo con el color de la caratula.
// T: tira. M: caratula a la izquierda. G: caratula grande, avance y anterior/siguiente.
Item {
    id: mu
    property string tamano: "M"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property var r: Datos.reproductor
    readonly property real m: Ios.margen
    readonly property bool solido: material === "solido"
    readonly property bool suena: !!r && r.isPlaying
    readonly property string titulo: r ? r.trackTitle || "Sin título" : "Nada sonando"
    readonly property string artista: r ? r.trackArtist || r.identity || "" : "Abre un reproductor"
    readonly property real largo: r && r.lengthSupported ? r.length : 0
    readonly property real pos: r ? r.position : 0
    readonly property real avance: largo > 0 ? Math.min(1, pos / largo) : 0

    Tarjeta {
        anchors.fill: parent
        material: mu.material; fondo: mu.fondo; gx: mu.gx; gy: mu.gy
        degradado: [Qt.lighter(Datos.colorCaratula, 1.25), Datos.colorCaratula]

        // ---- T ----
        Item {
            visible: mu.tamano === "T"
            anchors.fill: parent
            Caratula { id: cT; x: 18; anchors.verticalCenter: parent.verticalCenter; width: 64; height: 64; radius: 12 }
            Column {
                anchors { left: cT.right; leftMargin: 14; right: pT.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                Etiqueta { text: mu.artista.toUpperCase(); width: parent.width }
                Text { width: parent.width; elide: Text.ElideRight; text: mu.titulo; color: Ios.texto; font { family: Ios.letra; pixelSize: 17; weight: Font.Medium } }
            }
            Pildora { id: pT; anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter } }
        }

        // ---- M ----
        Item {
            visible: mu.tamano === "M"
            anchors { fill: parent; margins: mu.m }
            Caratula { id: cM; width: 166; height: 166; radius: 16 }
            Glifo { anchors.right: parent.right }
            Column {
                anchors { left: cM.right; leftMargin: 16; right: parent.right; bottom: parent.bottom }
                spacing: 2
                Etiqueta { text: mu.artista.toUpperCase(); width: parent.width }
                Text { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; text: mu.titulo; color: Ios.texto; font { family: Ios.letra; pixelSize: 17; weight: Font.Medium } }
                Item { width: 1; height: 8 }
                Pildora {}
            }
        }

        // ---- G ----
        Item {
            visible: mu.tamano === "G"
            anchors { fill: parent; margins: mu.m }
            Caratula { id: cG; width: 210; height: 210; radius: 20 }
            Glifo { anchors.right: parent.right }
            Column {
                y: cG.height + 16; width: parent.width
                spacing: 2
                Etiqueta { text: mu.artista.toUpperCase(); width: parent.width }
                Text { width: parent.width; elide: Text.ElideRight; text: mu.titulo; color: Ios.texto; font { family: Ios.letra; pixelSize: 24; weight: Font.Medium } }
                Item { width: 1; height: 12 }
                Item {
                    width: parent.width; height: 5
                    Rectangle { width: parent.width; height: 5; radius: 2.5; color: Qt.rgba(1, 1, 1, 0.25) }
                    Rectangle { width: parent.width * mu.avance; height: 5; radius: 2.5; color: Ios.texto }
                }
            }
            Row {
                anchors { left: parent.left; bottom: parent.bottom }
                spacing: 12
                Pildora {}
                Boton { icono: "skip_previous"; onPulsado: if (mu.r) mu.r.previous() }
                Boton { icono: "skip_next"; onPulsado: if (mu.r) mu.r.next() }
            }
        }
    }

    component Caratula: ClippingRectangle {
        color: Qt.rgba(1, 1, 1, 0.15)
        Image { anchors.fill: parent; source: mu.r ? mu.r.trackArtUrl || "" : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(420, 420) }
    }
    component Glifo: Simbolo { text: "music_note"; color: mu.solido ? Ios.rosa : Ios.texto; font.pixelSize: 21 }
    component Etiqueta: Text { elide: Text.ElideRight; color: Ios.texto2; font { family: Ios.letra; pixelSize: 14; weight: Font.DemiBold } }
    // "❚❚ 2:21": pausar o reanudar y lo que falta.
    component Pildora: Rectangle {
        width: filaP.width + 26; height: 34; radius: 17
        color: zP.pressed ? Qt.rgba(1, 1, 1, 0.32) : Qt.rgba(1, 1, 1, 0.2)
        Row {
            id: filaP
            anchors.centerIn: parent; spacing: 6
            Simbolo { text: mu.suena ? "pause" : "play_arrow"; font.pixelSize: 18; anchors.verticalCenter: parent.verticalCenter }
            Text { anchors.verticalCenter: parent.verticalCenter; text: mu.largo > 0 ? Datos.minutos(mu.largo - mu.pos) : (mu.suena ? "Sonando" : "En pausa"); color: Ios.texto; font { family: Ios.letra; pixelSize: 15; weight: Font.DemiBold } }
        }
        MouseArea { id: zP; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (mu.r) mu.r.togglePlaying() }
    }
    component Boton: Rectangle {
        id: b
        property string icono
        signal pulsado()
        width: 34; height: 34; radius: 17
        color: zB.pressed ? Qt.rgba(1, 1, 1, 0.32) : Qt.rgba(1, 1, 1, 0.2)
        Simbolo { anchors.centerIn: parent; text: b.icono; font.pixelSize: 20 }
        MouseArea { id: zB; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: b.pulsado() }
    }
    component Simbolo: Text {
        color: Ios.texto
        font { family: "Material Symbols Rounded"; pixelSize: 20 }
        font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 24 }
        renderType: Text.NativeRendering
    }
}
