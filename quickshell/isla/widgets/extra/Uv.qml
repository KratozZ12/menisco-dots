import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Indice UV (P, M), como Apple: la cifra, el nivel y la barra de colores con un punto donde cae.
// M suma el resto del dia en tramos de 3 horas y cuando conviene protegerse (UV >= 3).
Base {
    id: w
    rol: "tertiaryContainer"
    readonly property var cl: Datos.clima
    readonly property int uv: cl ? cl.uv : 0
    readonly property var horas: cl && cl.uvHoras ? cl.uvHoras : []
    readonly property var altas: horas.filter(x => x.uv >= 3)
    readonly property string consejo: !cl ? "" : altas.length ? "Protégete de " + altas[0].h + " a " + (altas[altas.length - 1].h + 3) + " h" : "Sin riesgo hoy"
    // Escala de Apple: verde, amarillo, naranja, rojo, morado. Material: tonos de su paleta.
    readonly property var colores: material ? [r.primary, r.secondary, r.tertiary, r.error] : ["#34c759", "#ffd60a", "#ff9f0a", "#ff453a", "#bf5af2"]

    component Barra: Item {
        height: 6
        Rectangle {
            anchors.fill: parent; radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: w.colores[0] }
                GradientStop { position: 0.3; color: w.colores[1] }
                GradientStop { position: 0.55; color: w.colores[2] }
                GradientStop { position: 0.8; color: w.colores[3] }
                GradientStop { position: 1; color: w.colores[w.colores.length - 1] }
            }
        }
        Rectangle {
            width: 12; height: 12; radius: 6
            y: -3; x: Math.min(parent.width - 12, Math.max(0, parent.width * w.uv / 11 - 6))
            color: w.texto; border.width: 2; border.color: w.material ? w.r.tertiaryContainer : "#000000"
        }
    }

    Cabecera { b: w; x: w.margen; y: w.margen - 2; icono: "light_mode"; texto: "Índice UV" }
    Column {
        x: w.margen; y: w.margen + 20
        Cifra { b: w; text: w.cl ? w.uv : "—"; font.pixelSize: 50 }
        Letra { b: w; font.pixelSize: 17; text: w.cl ? Datos.nivelUv(w.uv) : "" }
    }
    Barra { x: w.margen; width: (w.tamano === "P" ? parent.width : 208) - 2 * w.margen; anchors { bottom: parent.bottom; bottomMargin: w.margen + (w.tamano === "P" ? 24 : 4) } }
    Letra {
        visible: w.tamano === "P"
        x: w.margen; anchors { bottom: parent.bottom; bottomMargin: w.margen - 4 }
        width: parent.width - 2 * w.margen; elide: Text.ElideRight
        b: w; fuerte: false; color: w.texto2; font.pixelSize: 13; text: w.consejo
    }
    // ---- M: el dia en tramos ----
    Item {
        visible: w.tamano !== "P"
        x: 208; y: w.margen; width: parent.width - x - w.margen; height: parent.height - 2 * w.margen
        Letra { b: w; fuerte: false; color: w.texto2; font.pixelSize: 13; text: w.consejo; width: parent.width; elide: Text.ElideRight }
        Row {
            id: tramos
            anchors.bottom: parent.bottom
            width: parent.width; height: parent.height - 30
            spacing: 6
            Repeater {
                model: w.horas
                Item {
                    required property var modelData
                    width: (tramos.width - 7 * tramos.spacing) / 8; height: tramos.height
                    readonly property bool ahora: Datos.ahora.getHours() >= modelData.h && Datos.ahora.getHours() < modelData.h + 3
                    Rectangle {
                        anchors { bottom: hora.top; bottomMargin: 6; horizontalCenter: parent.horizontalCenter }
                        width: Math.min(parent.width, 14); radius: width / 2
                        height: Math.max(width, (parent.height - 26) * Math.min(1, modelData.uv / 11))
                        color: modelData.uv >= 3 ? w.colores[Math.min(w.colores.length - 1, modelData.uv < 6 ? 1 : modelData.uv < 8 ? 2 : modelData.uv < 11 ? 3 : 4)] : w.pista
                        opacity: parent.ahora ? 1 : 0.75
                    }
                    Text {
                        id: hora
                        anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
                        text: parent.modelData.h; color: parent.ahora ? w.texto : w.texto3
                        font { family: w.letra; pixelSize: 11; weight: parent.ahora ? Font.Bold : Font.Normal }
                    }
                }
            }
        }
    }
}
