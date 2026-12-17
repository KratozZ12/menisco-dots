import QtQuick
import QtQuick.Shapes
import qs
import qs.widgets
import qs.widgets.estilos

// Viento (P, M), como Apple: brujula con marcas, flecha hacia donde sopla y la velocidad al centro.
// M suma rafagas y de donde viene.
Base {
    id: w
    rol: "secondaryContainer"
    readonly property var cl: Datos.clima
    readonly property real grados: cl ? cl.vientoGrados : 0
    readonly property var rumbos: ({ N: "norte", NNE: "nornoreste", NE: "noreste", ENE: "estenoreste", E: "este", ESE: "estesureste", SE: "sureste", SSE: "sursureste",
                                     S: "sur", SSO: "sursuroeste", SO: "suroeste", OSO: "oestesuroeste", O: "oeste", ONO: "oestenoroeste", NO: "noroeste", NNO: "nornoroeste" })

    component Brujula: Item {
        id: br
        readonly property real rr: width / 2
        Repeater {      // 60 marcas; las de los puntos cardinales, mas largas
            model: 60
            Rectangle {
                required property int index
                readonly property bool larga: index % 15 === 0
                x: br.rr - 1; y: 0; width: larga ? 2 : 1.5; height: larga ? 7 : 4; radius: 1
                color: larga ? w.texto2 : w.texto3; opacity: larga ? 1 : 0.6
                transform: Rotation { origin.x: 1; origin.y: br.rr; angle: index * 6 }
            }
        }
        Repeater {
            model: [["N", 0], ["E", 90], ["S", 180], ["O", 270]]
            Text {
                required property var modelData
                readonly property real a: modelData[1] * Math.PI / 180
                x: br.rr + Math.sin(a) * (br.rr - 17) - width / 2; y: br.rr - Math.cos(a) * (br.rr - 17) - height / 2
                text: modelData[0]; color: modelData[0] === "N" ? w.texto : w.texto3
                font { family: w.letra; pixelSize: 11; weight: Font.Bold }
            }
        }
        // Flecha: entra por el lado de donde viene y apunta hacia donde va.
        Item {
            anchors.fill: parent
            visible: !!w.cl
            rotation: w.grados + 180
            // El asta en dos trozos: no pasa por debajo de la cifra del centro.
            Rectangle { x: br.rr - 1.25; y: 12; width: 2.5; height: br.rr * 0.47 - 12; radius: 1.25; color: w.acento }
            Rectangle { x: br.rr - 1.25; y: br.rr * 1.53; width: 2.5; height: br.rr * 0.47 - 12; radius: 1.25; color: w.acento }
            Shape {
                x: br.rr - 7; y: 8
                preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeWidth: -1; fillColor: w.acento; startX: 7; startY: 0; PathLine { x: 14; y: 12 } PathLine { x: 0; y: 12 } PathLine { x: 7; y: 0 } }
            }
        }
        Rectangle {
            anchors.centerIn: parent
            width: br.rr * 1.05; height: width; radius: width / 2
            color: w.material ? w.r.secondaryContainer : w.esIos && !w.ios.vidrio ? w.ios.fondoSolido : Qt.rgba(0, 0, 0, w.esIos && w.ios.claro ? 0 : 0.35)
            Column {
                anchors.centerIn: parent
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: w.cl ? w.cl.viento : "—"; color: w.texto; font { family: w.letra; pixelSize: br.rr * 0.42; weight: Font.DemiBold } }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "km/h"; color: w.texto2; font { family: w.letra; pixelSize: 11 } }
            }
        }
    }

    Cabecera { visible: w.tamano !== "P"; b: w; x: w.margen; y: w.margen - 2; icono: "air"; texto: "Viento" }
    Brujula {
        width: w.tamano === "P" ? parent.width - 2 * w.margen + 6 : parent.height - 2 * w.margen - 4; height: width
        x: w.tamano === "P" ? (parent.width - width) / 2 : parent.width - width - w.margen
        y: (parent.height - height) / 2
    }
    Column {
        visible: w.tamano !== "P"
        x: w.margen; anchors.bottom: parent.bottom; anchors.bottomMargin: w.margen - 4
        spacing: 2
        Row {
            spacing: 4
            Cifra { b: w; text: w.cl ? w.cl.viento : "—"; font.pixelSize: 46 }
            Letra { b: w; anchors.baseline: parent.children[0].baseline; text: "km/h"; color: w.texto2; font.pixelSize: 16 }
        }
        Letra { b: w; fuerte: false; color: w.texto2; font.pixelSize: 14; text: w.cl ? "Ráfagas de " + w.cl.rafagas + " km/h" : "" }
        Letra { b: w; fuerte: false; color: w.texto3; font.pixelSize: 14; text: w.cl ? "Del " + (w.rumbos[w.cl.vientoDir] || w.cl.vientoDir) : "" }
    }
}
