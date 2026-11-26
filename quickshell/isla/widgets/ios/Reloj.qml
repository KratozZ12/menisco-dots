import QtQuick
import Quickshell
import qs
import qs.widgets
import qs.widgets.estilos

// Reloj iOS (maqueta aprobada). Esfera analogica con marcas de minutos, cifras 1-12, manecillas
// blancas y segundero naranja que avanza cada segundo. Vidrio: sobre el vidrio claro; Solido:
// esfera negra como el reloj de iOS en modo oscuro.
// P: la esfera. M: esfera a la izquierda y ciudad, hora y fecha a la derecha. G: esfera grande y
// la fecha debajo.
Item {
    id: r
    property string tamano: "P"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property string ciudad: Datos.clima ? Datos.clima.ciudad : ""
    SystemClock { id: seg; precision: SystemClock.Seconds; enabled: r.visible }
    readonly property date f: seg.date

    Tarjeta {
        anchors.fill: parent
        material: r.material; fondo: r.fondo; gx: r.gx; gy: r.gy
        relleno: "#000000"

        Esfera {
            readonly property real lado: r.tamano === "G" ? 360 : 176
            width: lado; height: lado
            x: r.tamano === "M" ? 16 : (parent.width - lado) / 2
            y: r.tamano === "G" ? 22 : (parent.height - lado) / 2
        }
        // M: a la derecha de la esfera
        Column {
            visible: r.tamano === "M"
            x: 216; anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            Text { text: r.ciudad || "Hora local"; color: Ios.texto; font { family: Ios.letra; pixelSize: 19; weight: Font.DemiBold } }
            Text { text: Datos.hora(r.f); color: Ios.texto; font { family: Ios.letra; pixelSize: 64; weight: Font.ExtraLight; letterSpacing: -1.5 } }
            Text { text: Datos.dias[r.f.getDay()] + " " + r.f.getDate(); color: Ios.texto2; font { family: Ios.letra; pixelSize: 16; weight: Font.DemiBold } }
        }
        // G: la fecha debajo
        Text {
            visible: r.tamano === "G"
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Ios.margen + 2 }
            text: Datos.dias[r.f.getDay()] + " " + r.f.getDate() + " · " + Datos.hora(r.f)
            color: Ios.texto; font { family: Ios.letra; pixelSize: 17; weight: Font.DemiBold }
        }
    }

    component Esfera: Item {
        id: es
        readonly property real rad: width / 2
        readonly property real u: width / 100           // unidades de la maqueta (esfera de 100)
        Repeater {
            model: 60
            Rectangle {
                required property int index
                readonly property bool hora: index % 5 === 0
                width: (hora ? 1.2 : 0.6) * es.u; height: (hora ? 6 : 3) * es.u
                x: es.rad - width / 2; y: 3 * es.u
                color: Qt.rgba(1, 1, 1, hora ? 0.9 : 0.45)
                transform: Rotation { origin.x: width / 2; origin.y: es.rad - 3 * es.u; angle: index * 6 }
            }
        }
        Repeater {
            model: 12
            Text {
                required property int index
                readonly property real a: (index + 1) * 30 * Math.PI / 180
                readonly property real d: 34 * es.u
                x: es.rad + d * Math.sin(a) - width / 2
                y: es.rad - d * Math.cos(a) - height / 2
                text: index + 1
                color: Ios.texto
                font { family: Ios.letra; pixelSize: Math.round(11 * es.u); weight: Font.Medium }
            }
        }
        Manecilla { largo: 24 * es.u; grosor: 4 * es.u; angulo: (r.f.getHours() % 12 + r.f.getMinutes() / 60) * 30 }
        Manecilla { largo: 36 * es.u; grosor: 2.6 * es.u; angulo: (r.f.getMinutes() + r.f.getSeconds() / 60) * 6 }
        Manecilla { largo: 38 * es.u; cola: 8 * es.u; grosor: 1 * es.u; color: Ios.naranja; angulo: r.f.getSeconds() * 6 }
        Rectangle { anchors.centerIn: parent; width: 5.2 * es.u; height: width; radius: width / 2; color: Ios.naranja }
    }
    component Manecilla: Rectangle {
        property real largo: 30
        property real grosor: 3
        property real angulo: 0
        property real cola: 0
        width: grosor; height: largo + cola; radius: grosor / 2
        color: Ios.texto
        x: parent.width / 2 - width / 2; y: parent.height / 2 - largo
        transform: Rotation { origin.x: width / 2; origin.y: largo; angle: angulo }
    }
}
