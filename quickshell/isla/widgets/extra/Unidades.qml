import QtQuick
import Quickshell
import qs
import qs.widgets
import qs.widgets.estilos

// Unidades conectadas (P, M): memorias USB y discos externos (Datos.unidades), espacio libre y
// boton para expulsar. Clic en el nombre: la abre (y la monta si hace falta).
Base {
    id: w
    rol: "surfaceContainer"
    readonly property var lista: muestra && !Datos.unidades.length
        ? [{ nombre: "KINGSTON", ruta: "", disco: "", montaje: "/run/media/kingston", total: 32e9, libre: 11.5e9 }]
        : Datos.unidades
    function gb(b) { return b < 0 ? "—" : (b / 1e9).toLocaleString(Qt.locale("es_ES"), "f", b < 1e10 ? 1 : 0) + " GB"; }

    Cabecera { b: w; x: w.margen; y: w.margen - 2; icono: "usb"; texto: "Unidades" }
    Column {
        visible: !w.lista.length
        anchors.centerIn: parent; anchors.verticalCenterOffset: 10
        spacing: 6
        Simbolo { b: w; anchors.horizontalCenter: parent.horizontalCenter; text: "usb_off"; color: w.texto3; font.pixelSize: 34 }
        Letra { b: w; fuerte: false; anchors.horizontalCenter: parent.horizontalCenter; color: w.texto2; font.pixelSize: 13; text: "Nada conectado" }
    }
    Column {
        x: w.margen; y: w.margen + 26; width: parent.width - 2 * w.margen
        spacing: 14
        Repeater {
            model: w.lista.slice(0, w.tamano === "P" ? 1 : 2)
            Item {
                id: u
                required property var modelData
                readonly property bool montada: !!modelData.montaje
                readonly property real uso: modelData.total > 0 && modelData.libre >= 0 ? 1 - modelData.libre / modelData.total : 0
                width: parent.width; height: w.tamano === "P" ? 120 : 56
                // Nombre y datos
                Item {
                    width: parent.width - 52; height: parent.height
                    Simbolo { b: w; visible: w.tamano !== "P"; y: 2; text: "hard_drive_2"; color: w.texto2; font.pixelSize: 22 }
                    Column {
                        x: w.tamano === "P" ? 0 : 32; width: parent.width - x
                        spacing: 6
                        Letra { b: w; width: parent.width; elide: Text.ElideRight; font.pixelSize: w.tamano === "P" ? 16 : 14; text: u.modelData.nombre }
                        Item {
                            width: parent.width; height: 6
                            Rectangle { anchors.fill: parent; radius: 3; color: w.pista }
                            Rectangle { width: parent.width * u.uso; height: 6; radius: 3; color: u.uso > 0.9 ? (w.esIos ? w.ios.rojo : w.material ? w.r.error : Menisco.ambar) : w.acento }
                        }
                        Letra { b: w; fuerte: false; color: w.texto2; font.pixelSize: 12
                                text: u.montada ? w.gb(u.modelData.libre) + " libres de " + w.gb(u.modelData.total) : "Sin montar · " + w.gb(u.modelData.total) }
                    }
                    MouseArea {
                        anchors.fill: parent; enabled: w.interactivo; cursorShape: Qt.PointingHandCursor
                        onClicked: u.montada ? Quickshell.execDetached(["xdg-open", u.modelData.montaje]) : Datos.montar(u.modelData)
                    }
                }
                // Expulsar
                Rectangle {
                    anchors { right: parent.right; top: w.tamano === "P" ? undefined : parent.top; bottom: w.tamano === "P" ? parent.bottom : undefined }
                    width: 40; height: 40; radius: 20
                    color: zE.containsMouse ? Qt.alpha(w.texto, 0.25) : w.material ? w.r.secondaryContainer : w.pista
                    Simbolo { b: w; anchors.centerIn: parent; text: "eject"; font.pixelSize: 22; color: w.material ? w.r.onSecondaryContainer : w.texto }
                    MouseArea { id: zE; anchors.fill: parent; enabled: w.interactivo; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Datos.expulsar(u.modelData) }
                }
            }
        }
    }
    Letra {
        visible: w.lista.length > (w.tamano === "P" ? 1 : 2)
        anchors { right: parent.right; rightMargin: w.margen } y: w.margen - 2
        b: w; fuerte: false; color: w.texto3; font.pixelSize: 12; text: "+" + (w.lista.length - (w.tamano === "P" ? 1 : 2))
    }
}
