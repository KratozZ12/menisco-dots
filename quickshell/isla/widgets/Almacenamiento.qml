import QtQuick
import qs
import qs.widgets.estilos

// Almacenamiento (estilo Menisco, solo P): el disco de / como agua que llena la tarjeta.
// Ambar por encima del 80 %, como en Inicio de Ajustes.
Item {
    id: al
    property string tamano: "P"
    readonly property var dk: Datos.disco
    readonly property real uso: dk && dk.total ? dk.usado / dk.total : 0
    readonly property bool lleno: uso > 0.8
    readonly property real m: Menisco.margen
    Nivel { anchors.fill: parent; radius: Menisco.radio; nivel: al.uso; curva: 6; tono: al.lleno ? Menisco.ambar : Menisco.acento }
    Rotulo { x: al.m; y: al.m; text: "Disco" }
    Column {
        x: al.m; anchors { bottom: parent.bottom; bottomMargin: al.m }
        Row {
            TextoVivo { id: pct; text: al.dk ? String(Math.round(al.uso * 100)) : "–"; color: al.lleno ? Menisco.ambar : Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 52; weight: Font.Light; letterSpacing: -2 } }
            Text { anchors.baseline: pct.baseline; text: "%"; color: Menisco.texto2; font { family: Estilo.fuenteSans; pixelSize: 18 } }
        }
        TextoVivo { text: al.dk ? Math.round(al.dk.libre / 1e9) + " GB libres" : ""; color: Menisco.texto2; font { family: Estilo.fuenteMono; pixelSize: 11 } }
    }
}
