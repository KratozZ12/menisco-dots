import QtQuick
import Quickshell
import qs
import qs.widgets
import qs.widgets.estilos

// Gota (P, M): preguntar a Gota desde el escritorio. M: un campo; Enter manda la pregunta y la
// respuesta sale en la isla (ipc gota_<monitor> preguntar). P: un boton que abre Gota en la isla.
Base {
    id: w
    rol: "primaryContainer"
    // La isla del monitor con el foco
    function llamar(args) {
        Quickshell.execDetached(["sh", "-c", 'qs -p "$1" ipc call "gota_$(niri msg -j focused-output | jq -r .name)" "$2" ${3:+"$3"}', "sh", Estilo.carpeta].concat(args));
    }
    function enviar() {
        const t = campo.text.trim();
        if (!t) return;
        llamar(["preguntar", t]);
        campo.text = "";
        campo.focus = false;
    }

    Cabecera { b: w; x: w.margen; y: w.margen - 2; icono: "water_drop"; texto: "Gota" }
    // ---- P ----
    Column {
        visible: w.tamano === "P"
        anchors.centerIn: parent; anchors.verticalCenterOffset: 12
        spacing: 10
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 76; height: 76; radius: 38
            color: zA.containsMouse ? Qt.lighter(w.acentoBoton, 1.15) : w.acentoBoton
            Simbolo { b: w; anchors.centerIn: parent; text: "water_drop"; font.pixelSize: 36; color: w.sobreBoton }
            MouseArea { id: zA; anchors.fill: parent; enabled: w.interactivo; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: w.llamar(["abrir"]) }
        }
        Letra { b: w; anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 14; text: "Pregúntame" }
    }
    readonly property color acentoBoton: material ? r.primary : esIos ? ios.texto : Menisco.texto
    readonly property color sobreBoton: material ? r.onPrimary : esIos ? (ios.claro ? "#ffffff" : "#000000") : "#000000"
    // ---- M ----
    Letra {
        visible: w.tamano !== "P"
        x: w.margen; y: w.margen + 26; width: parent.width - 2 * w.margen; wrapMode: Text.WordWrap
        b: w; fuerte: false; color: w.texto2; font.pixelSize: 14
        text: "Escribe y pulsa Enter: la respuesta sale en la isla."
    }
    Rectangle {
        visible: w.tamano !== "P"
        x: w.margen; width: parent.width - 2 * w.margen; height: 48; radius: 24
        anchors { bottom: parent.bottom; bottomMargin: w.margen - 4 }
        color: w.material ? w.r.surfaceContainerHighest : Qt.alpha(w.texto, campo.activeFocus ? 0.16 : 0.10)
        TextInput {
            id: campo
            x: 18; width: parent.width - 18 - 52; anchors.verticalCenter: parent.verticalCenter
            color: w.material ? w.r.onSurface : w.texto; selectionColor: Qt.alpha(w.acento, 0.4)
            font { family: w.letra; pixelSize: 15 }
            clip: true
            enabled: w.interactivo
            onActiveFocusChanged: w.quiereTeclado(activeFocus)
            Keys.onReturnPressed: w.enviar()
            Keys.onEnterPressed: w.enviar()
            Keys.onEscapePressed: { text = ""; focus = false; }
            Text {
                visible: !campo.text
                text: "Pregúntame…"; color: w.material ? Qt.alpha(w.r.onSurface, 0.55) : w.texto3
                font: campo.font
            }
        }
        MouseArea { anchors.fill: campo; enabled: w.interactivo && !campo.activeFocus; cursorShape: Qt.IBeamCursor; onClicked: campo.forceActiveFocus() }
        Rectangle {
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
            width: 36; height: 36; radius: 18
            color: w.acentoBoton
            Simbolo { b: w; anchors.centerIn: parent; text: "arrow_upward"; font.pixelSize: 22; color: w.sobreBoton }
            MouseArea { anchors.fill: parent; enabled: w.interactivo; cursorShape: Qt.PointingHandCursor; onClicked: w.enviar() }
        }
    }
}
