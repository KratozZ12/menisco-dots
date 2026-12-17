import QtQuick
import qs
import qs.widgets.estilos

// Cabecera de un widget nuevo. Menisco: Geist Mono en mayusculas (como Rotulo); iOS: icono y nombre,
// como Apple; Material: icono y nombre en negrita. b = la Base del widget.
Row {
    id: c
    property Item b
    property string icono: ""
    property string texto: ""
    property color color: b.menisco ? Menisco.texto3 : b.texto2
    spacing: b.menisco ? 6 : 5
    Simbolo { b: c.b; visible: !!c.icono && !c.b.menisco; anchors.verticalCenter: parent.verticalCenter; text: c.icono; color: c.color; font.pixelSize: c.b.esIos ? 15 : 17 }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: c.texto; color: c.color
        font.family: c.b.menisco ? Estilo.fuenteMono : c.b.letra
        font.pixelSize: c.b.menisco ? 11 : c.b.esIos ? 14 : 15
        font.weight: c.b.menisco ? Font.Normal : c.b.esIos ? Font.DemiBold : Font.Bold
        font.letterSpacing: c.b.menisco ? 1.6 : 0
        font.capitalization: c.b.menisco ? Font.AllUppercase : Font.MixedCase
    }
}
