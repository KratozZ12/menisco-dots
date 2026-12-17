import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Lluvia (P, M): probabilidad por tramos de 3 horas en barras, como el grafico de Apple.
// P: la mas alta de las proximas horas en grande; M: las ocho barras con sus horas.
Base {
    id: w
    rol: "primaryContainer"
    readonly property var cl: Datos.clima
    readonly property var horas: cl && cl.lluviaHoras ? cl.lluviaHoras : []
    readonly property var pico: horas.reduce((m, x) => x.p > m.p ? x : m, { p: -1, h: "" })
    acentoIos: "#64d2ff"
    readonly property color agua: esIos ? acentoIos : material ? r.primary : Menisco.acento

    Cabecera { b: w; x: w.margen; y: w.margen - 2; icono: "umbrella"; texto: "Lluvia" }
    // ---- P ----
    Column {
        visible: w.tamano === "P"
        x: w.margen; y: w.margen + 20
        Cifra { b: w; text: w.cl ? Math.max(0, w.pico.p) + " %" : "—"; font.pixelSize: 44 }
        Letra { b: w; fuerte: false; color: w.texto2; font.pixelSize: 13; width: w.width - 2 * w.margen; elide: Text.ElideRight
                text: !w.cl ? "" : w.pico.p < 20 ? "Sin lluvia a la vista" : "Máx. a las " + w.pico.h.replace(" h", "") + " h" }
    }
    // ---- Barras (P abajo, chicas; M ocupa el ancho) ----
    Item {
        id: zona
        readonly property bool chica: w.tamano === "P"
        x: w.margen; width: parent.width - 2 * w.margen
        y: chica ? parent.height - height - w.margen + 2 : w.margen + 46
        height: chica ? 46 : parent.height - y - w.margen + 2
        Letra {
            visible: !zona.chica
            y: -26; width: parent.width; elide: Text.ElideRight
            b: w; fuerte: false; color: w.texto2; font.pixelSize: 14; text: w.cl ? w.cl.lluvia : ""
        }
        Row {
            id: fila
            anchors.fill: parent
            spacing: zona.chica ? 4 : 8
            Repeater {
                model: w.horas
                Item {
                    required property var modelData
                    required property int index
                    width: (fila.width - 7 * fila.spacing) / 8; height: fila.height
                    readonly property real alto: parent.height - (zona.chica ? 0 : 38)
                    Rectangle {     // pista
                        y: 0; width: parent.width; height: parent.alto; radius: zona.chica ? 3 : 6
                        color: w.pista; opacity: 0.6
                    }
                    Rectangle {
                        anchors.bottom: parent.top; anchors.bottomMargin: -parent.alto
                        width: parent.width; radius: zona.chica ? 3 : 6
                        height: Math.max(radius * 2, parent.alto * parent.modelData.p / 100)
                        color: w.agua; opacity: parent.modelData.p > 0 ? 1 : 0.35
                        Behavior on height { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                    }
                    Text {
                        visible: !zona.chica
                        y: parent.alto + 4; anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.modelData.p + "%"; color: w.texto2
                        font { family: w.letra; pixelSize: 11; weight: Font.DemiBold }
                    }
                    Text {
                        visible: !zona.chica
                        y: parent.alto + 20; anchors.horizontalCenter: parent.horizontalCenter
                        text: parent.modelData.h; color: parent.index === 0 ? w.texto : w.texto3
                        font { family: w.letra; pixelSize: 11 }
                    }
                }
            }
        }
    }
}
