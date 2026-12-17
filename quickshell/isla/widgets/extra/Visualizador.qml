import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Visualizador (P, M): barras del audio real (cava, Datos.audio) en el color de la caratula.
// Sin nada sonando, las barras quedan quietas y bajas. M lleva arriba la cancion.
Base {
    id: w
    rol: "surfaceContainer"
    readonly property var rep: Datos.reproductor
    readonly property bool suena: !muestra && !!rep && rep.isPlaying
    readonly property var niveles: Datos.audio
    // El color mas vivo de la caratula, claro para que se vea sobre el fondo; sin caratula, el acento.
    readonly property color color: {
        const l = muestra ? [] : Datos.coloresCaratula;
        if (!l.length) return material ? r.primary : esIos ? ios.texto : Menisco.acento;
        let m = l[0];
        for (const c of l) if (c.hslSaturation > m.hslSaturation) m = c;
        return Qt.hsla(m.hslHue, Math.max(0.45, m.hslSaturation), esIos && ios.claro ? 0.45 : 0.62, 1);
    }

    Row {
        visible: w.tamano !== "P"
        x: w.margen; y: w.margen - 4; width: parent.width - 2 * w.margen
        spacing: 10
        Rectangle {
            width: 34; height: 34; radius: 8; clip: true
            color: w.pista
            Simbolo { b: w; anchors.centerIn: parent; text: "music_note"; color: w.texto3; font.pixelSize: 18; visible: tapa.status !== Image.Ready }
            Image { id: tapa; anchors.fill: parent; fillMode: Image.PreserveAspectCrop; source: !w.muestra && w.rep ? w.rep.trackArtUrl || "" : ""; asynchronous: true }
        }
        Column {
            width: parent.width - 44; anchors.verticalCenter: parent.verticalCenter
            Letra { b: w; width: parent.width; elide: Text.ElideRight; font.pixelSize: 14; text: !w.muestra && w.rep ? w.rep.trackTitle || "Sin título" : "Nada sonando" }
            Letra { b: w; fuerte: false; width: parent.width; elide: Text.ElideRight; font.pixelSize: 12; color: w.texto2; text: !w.muestra && w.rep ? w.rep.trackArtist || "" : "" }
        }
    }
    Row {
        id: barras
        readonly property int n: w.tamano === "P" ? 12 : 24
        x: w.margen; width: parent.width - 2 * w.margen
        y: w.tamano === "P" ? w.margen : w.margen + 42
        height: parent.height - y - (w.tamano === "P" ? 40 : w.margen)
        spacing: w.tamano === "P" ? 5 : 4
        Repeater {
            model: barras.n
            Item {
                required property int index
                width: (barras.width - (barras.n - 1) * barras.spacing) / barras.n; height: barras.height
                // P toma una de cada dos de las 24 de cava.
                readonly property real v: w.suena && w.niveles.length === 24 ? w.niveles[barras.n === 24 ? index : index * 2] : 0
                Rectangle {
                    anchors { verticalCenter: parent.verticalCenter; horizontalCenter: parent.horizontalCenter }
                    width: parent.width; radius: width / 2
                    height: Math.max(width, parent.height * parent.v)
                    color: w.color; opacity: w.suena ? 1 : 0.4
                    Behavior on height { NumberAnimation { duration: 70 } }
                }
            }
        }
    }
    Letra {
        visible: w.tamano === "P"
        x: w.margen; width: parent.width - 2 * w.margen; elide: Text.ElideRight
        anchors { bottom: parent.bottom; bottomMargin: w.margen - 4 }
        b: w; font.pixelSize: 13; text: !w.muestra && w.rep ? w.rep.trackTitle || "Sin título" : "Nada sonando"
    }
}
