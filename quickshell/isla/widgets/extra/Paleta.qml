import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Paleta del fondo (P, M): los colores del wallpaper, de oscuro a claro. Clic en uno: copia su hex.
Base {
    id: w
    rol: "surfaceContainer"
    readonly property var colores: muestra && !Datos.paleta.length ? ["#1d2733", "#3a4a5c", "#4a6587", "#8fa7c0", "#dfe6ee"].map(c => Qt.color(c)) : Datos.paleta

    Cabecera { b: w; x: w.margen; y: w.margen - 2; icono: "palette"; texto: "Paleta del fondo" }
    Row {
        id: fila
        x: w.margen; y: w.margen + 26; width: parent.width - 2 * w.margen
        height: parent.height - y - w.margen - 22
        spacing: w.tamano === "P" ? 6 : 10
        Repeater {
            model: w.colores
            Item {
                required property var modelData
                width: (fila.width - (w.colores.length - 1) * fila.spacing) / Math.max(1, w.colores.length); height: fila.height
                Rectangle {
                    width: parent.width; height: parent.height - (w.tamano === "P" ? 0 : 20)
                    radius: w.tamano === "P" ? width / 2 : w.radioInterior
                    color: parent.modelData
                    border.width: 1; border.color: Qt.alpha(w.texto, 0.12)
                    scale: zC.pressed ? 0.94 : zC.containsMouse ? 1.04 : 1
                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    MouseArea { id: zC; anchors.fill: parent; enabled: w.interactivo; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Datos.copiar(parent.parent.modelData) }
                }
                Text {
                    visible: w.tamano !== "P"
                    anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                    text: Datos.hex(parent.modelData); color: w.texto2
                    font { family: Estilo.fuenteMono; pixelSize: 11 }
                }
            }
        }
    }
    Letra {
        x: w.margen; anchors { bottom: parent.bottom; bottomMargin: w.margen - 6 }
        width: parent.width - 2 * w.margen; elide: Text.ElideRight
        b: w; fuerte: !!Datos.copiado; color: Datos.copiado ? w.texto : w.texto3; font.pixelSize: 12
        text: Datos.copiado ? "Copiado " + Datos.copiado : !w.colores.length ? "Leyendo el fondo…" : "Clic en uno para copiarlo"
    }
}
