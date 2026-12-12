import QtQuick
import qs.widgets.estilos

// Fondo de un widget Material (widget-background = surfaceContainer, teñido por la semilla).
// forma: "tarjeta" (radio de sistema), "pildora" (extremos redondos) o "circulo".
Rectangle {
    id: tj
    property var mat: Material.base
    property string forma: "tarjeta"
    property color fondo: tj.mat.r.surfaceContainer
    radius: forma === "tarjeta" ? Material.radio : Math.min(width, height) / 2
    color: fondo
    Behavior on color { ColorAnimation { duration: 300 } }
}
