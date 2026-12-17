import QtQuick
import QtQuick.Shapes
import qs
import qs.widgets
import qs.widgets.estilos

// Enfoque (P, M): pomodoro de 25 minutos (Datos.enfoque*). Mientras corre, shell.qml enciende No
// molestar y el modo cafe; al terminar los apaga y avisa. Clic en el anillo: empezar / pausar.
Base {
    id: w
    rol: "primaryContainer"
    acentoIos: ios.rojo
    readonly property int estado: muestra ? 1 : Datos.enfoqueEstado
    readonly property real resta: muestra ? 1000 * (16 * 60 + 40) : Datos.enfoqueRestante
    readonly property real avance: 1 - resta / Datos.enfoqueTotal
    readonly property string reloj: Math.floor(resta / 60000) + ":" + String(Math.floor(resta % 60000 / 1000)).padStart(2, "0")
    readonly property color anillo: material ? r.primary : acento

    component Anillo: Item {
        id: an
        readonly property real rr: width / 2 - 5
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "transparent"; strokeColor: w.pista; strokeWidth: 9; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: an.width / 2; centerY: an.height / 2; radiusX: an.rr; radiusY: an.rr; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                fillColor: "transparent"; strokeColor: w.estado ? w.anillo : "transparent"; strokeWidth: 9; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: an.width / 2; centerY: an.height / 2; radiusX: an.rr; radiusY: an.rr; startAngle: -90; sweepAngle: 360 * Math.max(0.001, w.avance) }
            }
        }
        Column {
            anchors.centerIn: parent
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: w.estado ? w.reloj : "25:00"; color: w.texto
                font { family: w.letra; pixelSize: an.rr * 0.5; weight: Font.DemiBold; features: { "tnum": 1 } }
            }
            Simbolo { b: w; anchors.horizontalCenter: parent.horizontalCenter; text: w.estado === 1 ? "pause" : "play_arrow"; color: w.texto2; font.pixelSize: an.rr * 0.32 }
        }
        MouseArea { anchors.fill: parent; enabled: w.interactivo; cursorShape: Qt.PointingHandCursor; onClicked: Datos.enfoqueAlternar() }
    }

    Anillo {
        width: w.tamano === "P" ? parent.width - 2 * w.margen - 8 : parent.height - 2 * w.margen + 4; height: width
        x: w.tamano === "P" ? (parent.width - width) / 2 : w.margen - 2; y: (parent.height - height) / 2
    }
    Item {
        visible: w.tamano !== "P"
        x: 208; y: w.margen; width: parent.width - x - w.margen; height: parent.height - 2 * w.margen
        Cabecera { b: w; icono: "center_focus_strong"; texto: "Enfoque" }
        Letra { b: w; y: 26; font.pixelSize: 20; text: w.estado === 1 ? "Concentrado" : w.estado === 2 ? "En pausa" : "25 minutos" }
        Letra {
            y: 54; width: parent.width; wrapMode: Text.WordWrap
            b: w; fuerte: false; color: w.texto2; font.pixelSize: 13
            text: w.estado ? "No molestar y modo café encendidos" : "Silencia avisos y evita el bloqueo mientras dura"
        }
        Row {
            anchors.bottom: parent.bottom
            spacing: 8
            Repeater {
                model: w.estado ? [["stop", "Parar"]] : []
                Rectangle {
                    required property var modelData
                    width: 92; height: 34; radius: 17
                    color: zP.containsMouse ? Qt.alpha(w.texto, 0.25) : w.pista
                    Row { anchors.centerIn: parent; spacing: 4
                        Simbolo { b: w; text: modelData[0]; font.pixelSize: 18; anchors.verticalCenter: parent.verticalCenter }
                        Letra { b: w; text: modelData[1]; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter } }
                    MouseArea { id: zP; anchors.fill: parent; enabled: w.interactivo; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Datos.enfoqueParar() }
                }
            }
            Letra { anchors.verticalCenter: parent.verticalCenter; b: w; fuerte: false; color: w.texto3; font.pixelSize: 12
                    text: Datos.enfoqueHechos && Datos.enfoqueDia === Datos.hoyClave ? "Hoy: " + Datos.enfoqueHechos + (Datos.enfoqueHechos === 1 ? " sesión" : " sesiones") : "" }
        }
    }
}
