import QtQuick
import QtQuick.Effects
import qs
import qs.widgets
import qs.widgets.estilos

// Musica Material You viva (maqueta aprobada). La caratula recortada en galleta de 12; el boton de
// reproducir es un circulo en pausa y se transforma en galleta de 4 al sonar (como los botones de
// M3 Expressive); la barra ondula solo mientras suena (Lineal.qml, tokens de androidx).
Item {
    id: mu
    property var mat: Material.base
    property string tamano: "M"
    readonly property var k: mu.mat.r
    readonly property real m: Material.margen
    readonly property var r: Datos.reproductor
    readonly property bool suena: !!r && r.isPlaying
    property bool muestra: false        // galeria del modo edicion: caratula de muestra (la nota gris)
    readonly property string arte: !muestra && r ? r.trackArtUrl || "" : ""
    readonly property string titulo: r ? r.trackTitle || "Sin título" : "Nada sonando"
    readonly property string artista: r ? r.trackArtist || r.identity || "" : "Abre un reproductor"
    readonly property real largo: r && r.lengthSupported ? r.length : 0
    readonly property real avance: largo > 0 ? Math.min(1, r.position / largo) : 0
    property real tBoton: suena ? 1 : 0
    Behavior on tBoton { NumberAnimation { duration: Estilo.t(450); easing.type: Easing.OutBack; easing.overshoot: 1.4 } }

    Tarjeta {
mat: mu.mat

        anchors.fill: parent
        fondo: mu.k.surfaceContainer
        // ---- T ----
        Item {
            visible: mu.tamano === "T"
            anchors { fill: parent; margins: 14 }
            Caratula { id: cT; lado: 72; anchors.verticalCenter: parent.verticalCenter }
            Column {
                anchors { left: cT.right; leftMargin: 14; right: bT.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                Texto { width: parent.width; elide: Text.ElideRight; text: mu.titulo; font.pixelSize: 18; font.weight: Font.Bold }
                Texto { width: parent.width; elide: Text.ElideRight; text: mu.artista; color: mu.k.onSurfaceVariant; font.pixelSize: 15 }
            }
            Boton { id: bT; lado: 72; anchors { right: parent.right; verticalCenter: parent.verticalCenter } }
        }
        // ---- M ----
        Item {
            visible: mu.tamano === "M"
            anchors { fill: parent; margins: mu.m - 2 }
            Caratula { id: cM; lado: 108 }
            Column {
                anchors { left: cM.right; leftMargin: 16; right: bM.left; rightMargin: 12; verticalCenter: cM.verticalCenter }
                Texto { width: parent.width; elide: Text.ElideRight; text: mu.titulo; font.pixelSize: 20; font.weight: Font.Bold }
                Texto { width: parent.width; elide: Text.ElideRight; text: mu.artista; color: mu.k.onSurfaceVariant; font.pixelSize: 16 }
            }
            Boton { id: bM; lado: 92; anchors { right: parent.right; verticalCenter: cM.verticalCenter } }
            Lineal {
mat: mu.mat
 anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 6 } valor: mu.avance; onda: mu.suena }
        }
        // ---- G ----
        Item {
            visible: mu.tamano === "G"
            anchors { fill: parent; margins: mu.m }
            Caratula { id: cG; lado: 210 }
            Column {
                anchors { left: cG.right; leftMargin: 16; right: parent.right; verticalCenter: cG.verticalCenter }
                Texto { width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight; text: mu.titulo; font.pixelSize: 24; font.weight: Font.Bold }
                Texto { width: parent.width; elide: Text.ElideRight; text: mu.artista; color: mu.k.onSurfaceVariant; font.pixelSize: 17 }
            }
            Lineal {
mat: mu.mat
 y: cG.height + 22; width: parent.width; valor: mu.avance; onda: mu.suena }
            Texto { y: cG.height + 46; text: Datos.minutos(mu.r ? mu.r.position : 0); color: mu.k.onSurfaceVariant; font.pixelSize: 14 }
            Texto { anchors.right: parent.right; y: cG.height + 46; text: Datos.minutos(mu.largo); color: mu.k.onSurfaceVariant; font.pixelSize: 14 }
            Row {
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                spacing: 26
                Icono { icono: "skip_previous"; forma: "galleta6"; anchors.verticalCenter: parent.verticalCenter; onPulsado: if (mu.r) mu.r.previous() }
                Boton { lado: 92 }
                Icono { icono: "skip_next"; forma: "galleta6"; anchors.verticalCenter: parent.verticalCenter; onPulsado: if (mu.r) mu.r.next() }
            }
        }
    }

    // Caratula recortada en galleta de 12 (mascara con la forma; tamaño fijo, nunca 0).
    component Caratula: Item {
        id: ca
        property real lado: 100
        width: lado; height: lado
        Rectangle {
            anchors.fill: parent; radius: width / 2; color: mu.mat.r.surfaceContainerHigh; visible: !mu.arte
            Text {
                anchors.centerIn: parent
                text: "music_note"; color: mu.mat.r.onSurfaceVariant
                font { family: "Material Symbols Rounded"; pixelSize: parent.width * 0.4 }
                renderType: Text.NativeRendering
            }
        }
        Image {
            id: img
            anchors.fill: parent; visible: false
            source: mu.arte; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(420, 420)
        }
        Forma { id: mascara; anchors.fill: parent; forma: "galleta12"; color: "white"; visible: false; layer.enabled: true }
        MultiEffect {
            anchors.fill: parent
            visible: img.status === Image.Ready
            source: img
            maskEnabled: true; maskSource: mascara
            maskThresholdMin: 0.5; maskSpreadAtMin: 1
        }
    }
    // Reproducir / pausar: circulo en pausa, galleta de 4 sonando.
    component Boton: Forma {
        id: b
        property real lado: 80
        width: lado; height: lado
        forma: "circulo"; otra: "galleta4"; t: mu.tBoton; giro: mu.tBoton * 45
        color: zB.pressed ? Qt.lighter(mu.mat.r.primaryContainer, 1.2) : mu.mat.r.primaryContainer
        Simbolo { anchors.centerIn: parent; text: mu.suena ? "pause" : "play_arrow"; color: mu.mat.r.onPrimaryContainer; font.pixelSize: Math.round(b.lado * 0.42) }
        MouseArea { id: zB; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (mu.r) mu.r.togglePlaying() }
    }
    component Icono: Forma {
        id: ic
        property string icono
        signal pulsado()
        width: 58; height: 58
        color: mu.mat.r.secondaryContainer
        Simbolo { anchors.centerIn: parent; text: ic.icono; color: mu.mat.r.onSecondaryContainer; font.pixelSize: 28 }
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ic.pulsado() }
    }
    component Texto: Text {
        color: mu.mat.r.onSurface
        font { family: Material.letra; pixelSize: 16 }
    }
    component Simbolo: Text {
        font { family: "Material Symbols Rounded"; pixelSize: 24 }
        font.variableAxes: { "FILL": 1, "wght": 600, "opsz": 24 }
        renderType: Text.NativeRendering
    }
}
