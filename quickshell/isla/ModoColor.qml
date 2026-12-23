import QtQuick
import qs

// Modo de color de "Mi fondo" (los de iNiR): los mismos colores del fondo de pantalla, repartidos con
// mas o menos fuerza. La tira enseña los colores que salieron.
Rectangle {
    id: mc
    height: cuerpo.height + 32; radius: 16
    color: Estilo.tarjeta; border.width: 1; border.color: Estilo.borde

    readonly property var modos: [["auto", "Auto"], ["tonal", "Tonal"], ["vibrant", "Vibrante"],
                                  ["expressive", "Expresivo"], ["neutral", "Neutro"], ["mono", "Mono"]]
    readonly property var nombres: ({ tonal: "Tonal", vibrant: "Vibrante", expressive: "Expresivo", neutral: "Neutro",
                                      mono: "Mono", content: "Fiel", fidelity: "Fiel", rainbow: "Arcoíris" })
    readonly property string elegido: Estilo.valor("modoColor")
    readonly property var roles: Estilo.rolesFondo

    Column {
        id: cuerpo
        x: 18; y: 16; width: parent.width - 36; spacing: 12
        Item {
            width: parent.width; height: textos.height
            Column {
                id: textos
                spacing: 2
                Text { text: "Modo de color"; color: Estilo.texto; font { family: Estilo.letra; pixelSize: 15; weight: Font.DemiBold } }
                Text {
                    text: mc.elegido === "auto" && mc.roles && mc.roles.modo ? "Auto eligió " + mc.nombres[mc.roles.modo] + " para este fondo" : "Sale de tu fondo de pantalla"
                    color: Estilo.texto2; font { family: Estilo.letra; pixelSize: 12 }
                }
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                Repeater {
                    model: ["primary", "secondary", "tertiary", "primaryContainer", "secondaryContainer"]
                    delegate: Rectangle {
                        required property string modelData
                        required property int index
                        width: 40; height: 20
                        topLeftRadius: index === 0 ? 10 : 0; bottomLeftRadius: topLeftRadius
                        topRightRadius: index === 4 ? 10 : 0; bottomRightRadius: topRightRadius
                        color: mc.roles ? mc.roles[modelData] : Estilo.apagado
                        Behavior on color { ColorAnimation { duration: Estilo.t(450); easing.type: Easing.InOutQuad } }
                    }
                }
            }
        }
        Flow {
            width: parent.width; spacing: 6
            Repeater {
                model: mc.modos
                delegate: Rectangle {
                    id: ficha
                    required property var modelData
                    readonly property bool activa: mc.elegido === modelData[0]
                    width: nombre.implicitWidth + 26; height: 32; radius: 10
                    color: activa ? Estilo.acento : zona.containsMouse ? Estilo.realce : Estilo.hover
                    Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(200) } }
                    Text { id: nombre; anchors.centerIn: parent; text: ficha.modelData[1]; color: ficha.activa ? Estilo.sobreAcento : Estilo.texto2
                           font { family: Estilo.letra; pixelSize: 13; weight: ficha.activa ? Font.DemiBold : Font.Normal } }
                    MouseArea {
                        id: zona
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { Estilo.poner("seguirFondo", true); Estilo.poner("modoColor", ficha.modelData[0]); }
                    }
                }
            }
        }
    }
}
