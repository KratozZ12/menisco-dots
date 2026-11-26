import QtQuick
import Quickshell
import qs
import qs.widgets
import qs.widgets.estilos

// Reloj iOS, como el widget Reloj de Apple: la esfera es un CIRCULO dentro de la tarjeta, con
// margen alrededor. Solido: tarjeta gris oscura y esfera blanca, cifras gruesas negras, manecillas
// negras y segundero naranja. Vidrio: esfera translucida y todo en blanco salvo el segundero.
// P: la esfera. M: esfera a la izquierda y ciudad, hora y fecha a la derecha. G: esfera grande
// y la fecha debajo. El segundero avanza cada segundo, solo con el widget a la vista.
Item {
    id: r
    property string tamano: "P"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property bool solido: material === "solido"
    readonly property color tinta: solido ? "#000000" : Ios.texto
    readonly property string ciudad: Datos.clima ? Datos.clima.ciudad : ""
    SystemClock { id: seg; precision: SystemClock.Seconds; enabled: r.visible }
    readonly property date f: seg.date

    Tarjeta {
        anchors.fill: parent
        material: r.material; fondo: r.fondo; gx: r.gx; gy: r.gy

        Esfera {
            readonly property real lado: r.tamano === "G" ? 350 : 176
            width: lado; height: lado
            x: r.tamano === "M" ? 16 : (parent.width - lado) / 2
            y: r.tamano === "G" ? 22 : (parent.height - lado) / 2
        }
        Column {
            visible: r.tamano === "M"
            x: 216; anchors.verticalCenter: parent.verticalCenter
            Text { text: r.ciudad || "Hora local"; color: Ios.texto; font { family: Ios.letra; pixelSize: 18; weight: Font.DemiBold } }
            Text { text: Datos.hora(r.f); color: Ios.texto; font { family: Ios.letraCifras; pixelSize: 60; weight: Font.Light; letterSpacing: -1 } }
            Text { text: Datos.dias[r.f.getDay()] + " " + r.f.getDate(); color: Ios.texto2; font { family: Ios.letra; pixelSize: 15; weight: Font.DemiBold } }
        }
        Text {
            visible: r.tamano === "G"
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Ios.margen + 2 }
            text: Datos.dias[r.f.getDay()] + " " + r.f.getDate() + " · " + Datos.hora(r.f)
            color: Ios.texto; font { family: Ios.letra; pixelSize: 17; weight: Font.DemiBold }
        }
    }

    component Esfera: Rectangle {
        id: es
        readonly property real rad: width / 2
        radius: rad
        color: r.solido ? "#ffffff" : Qt.rgba(1, 1, 1, 0.18)
        // Marcas de minutos en el borde, finas
        Repeater {
            model: 60
            Rectangle {
                required property int index
                readonly property bool hora: index % 5 === 0
                width: es.width * (hora ? 0.009 : 0.006); height: es.width * (hora ? 0.04 : 0.025)
                x: es.rad - width / 2; y: es.width * 0.025
                color: Qt.alpha(r.tinta, hora ? 0.55 : 0.3)
                transform: Rotation { origin.x: width / 2; origin.y: es.rad - es.width * 0.025; angle: index * 6 }
            }
        }
        // Cifras gruesas
        Repeater {
            model: 12
            Text {
                required property int index
                readonly property real a: (index + 1) * 30 * Math.PI / 180
                readonly property real d: es.rad * 0.72
                x: es.rad + d * Math.sin(a) - width / 2
                y: es.rad - d * Math.cos(a) - height / 2
                text: index + 1
                color: r.tinta
                font { family: Ios.letraCifras; pixelSize: Math.round(es.width * 0.13); weight: Font.DemiBold }
            }
        }
        Manecilla { largo: es.rad * 0.50; grosor: es.width * 0.04; angulo: (r.f.getHours() % 12 + r.f.getMinutes() / 60) * 30 }
        Manecilla { largo: es.rad * 0.80; grosor: es.width * 0.032; angulo: (r.f.getMinutes() + r.f.getSeconds() / 60) * 6 }
        Rectangle { anchors.centerIn: parent; width: es.width * 0.07; height: width; radius: width / 2; color: r.tinta }
        Manecilla { largo: es.rad * 0.86; cola: es.rad * 0.18; grosor: Math.max(1.5, es.width * 0.011); color: Ios.naranja; angulo: r.f.getSeconds() * 6 }
        Rectangle { anchors.centerIn: parent; width: es.width * 0.045; height: width; radius: width / 2; color: Ios.naranja }
        Rectangle { anchors.centerIn: parent; width: es.width * 0.018; height: width; radius: width / 2; color: r.solido ? "#ffffff" : "#000000" }
    }
    component Manecilla: Rectangle {
        property real largo: 30
        property real grosor: 3
        property real angulo: 0
        property real cola: 0
        width: grosor; height: largo + cola; radius: grosor / 2
        color: r.tinta
        antialiasing: true
        x: parent.width / 2 - width / 2; y: parent.height / 2 - largo
        transform: Rotation { origin.x: width / 2; origin.y: largo; angle: angulo }
    }
}
