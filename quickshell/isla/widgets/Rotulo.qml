import QtQuick
import qs
import qs.widgets.estilos

// Etiqueta de los widgets: Geist Mono en mayusculas, con letterspacing.
Text {
    property bool tenue: true
    color: tenue ? Menisco.texto3 : Menisco.texto2
    font { family: Estilo.fuenteMono; pixelSize: 11; letterSpacing: 1.6; capitalization: Font.AllUppercase }
}
