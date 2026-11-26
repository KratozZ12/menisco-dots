import QtQuick
import Quickshell
import qs
import qs.widgets
import qs.widgets.estilos

// Reloj iOS. P y G analogicos (G con marcas de minutos, la ciudad y la fecha debajo), con
// segundero naranja que avanza cada segundo; M digital. Vidrio: todo blanco salvo el segundero.
// Solido: P y G esfera blanca con cifras negras; M sobre gris de sistema con la ciudad en naranja.
Item {
    id: r
    property string tamano: "P"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property bool claro: material === "solido" && tamano !== "M"     // esfera blanca
    readonly property color tinta: claro ? "#000000" : Ios.texto
    readonly property string ciudad: Datos.clima ? Datos.clima.ciudad : ""
    // Segundos solo con el reloj analogico a la vista (no gasta en reposo si no se ve).
    SystemClock { id: seg; precision: SystemClock.Seconds; enabled: r.visible && r.tamano !== "M" }
    readonly property date f: r.tamano !== "M" ? seg.date : Datos.ahora
    function ampm(d) { return Estilo.valor("reloj12") ? (d.getHours() < 12 ? "a. m." : "p. m.") : ""; }

    Tarjeta {
        anchors.fill: parent
        material: r.material; fondo: r.fondo; gx: r.gx; gy: r.gy
        relleno: r.claro ? "#ffffff" : Ios.fondoSolido

        // ---- M: digital ----
        Item {
            visible: r.tamano === "M"
            anchors { fill: parent; margins: Ios.margen }
            Text { text: r.ciudad || "Hora"; color: Ios.naranja; font { family: Ios.letra; pixelSize: 15; weight: Font.DemiBold } }
            Column {
                anchors.right: parent.right
                Text { anchors.right: parent.right; text: Datos.dias[r.f.getDay()]; color: Ios.texto; font { family: Ios.letra; pixelSize: 15; weight: Font.DemiBold } }
                Text { anchors.right: parent.right; text: r.f.getDate() + " de " + Datos.meses[r.f.getMonth()]; color: Ios.texto2; font { family: Ios.letra; pixelSize: 15 } }
            }
            Row {
                anchors.bottom: parent.bottom
                spacing: 6
                Text { id: hm; text: Datos.hora(r.f); color: Ios.texto; font { family: Ios.letra; pixelSize: 80; weight: Font.Bold; letterSpacing: -2 } bottomPadding: -10 }
                Text { anchors.baseline: hm.baseline; visible: text !== ""; text: r.ampm(r.f); color: Ios.texto; font { family: Ios.letra; pixelSize: 26; weight: Font.Bold } }
            }
        }

        // ---- P y G: analogico ----
        Esfera {
            visible: r.tamano !== "M"
            readonly property real lado: r.tamano === "G" ? 330 : 172
            width: lado; height: lado
            anchors.horizontalCenter: parent.horizontalCenter
            y: r.tamano === "G" ? 24 : (parent.height - lado) / 2
            marcas: r.tamano === "G"
        }
        Text {
            visible: r.tamano === "G"
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Ios.margen + 4 }
            textFormat: Text.StyledText
            text: "<b>" + Datos.dias[r.f.getDay()] + " " + r.f.getDate() + "</b> · " + Datos.hora(r.f) + (r.ampm(r.f) ? " " + r.ampm(r.f) : "")
            color: r.tinta; font { family: Ios.letra; pixelSize: 16 }
        }
    }

    component Esfera: Item {
        id: es
        property bool marcas: false
        readonly property real rad: width / 2
        // Marcas de minutos (solo G): cortas cada minuto, mas largas cada cinco.
        Repeater {
            model: es.marcas ? 60 : 0
            Rectangle {
                required property int index
                readonly property bool hora: index % 5 === 0
                width: hora ? 2 : 1; height: hora ? 9 : 6
                x: es.rad - width / 2; y: 2
                color: Qt.alpha(r.tinta, hora ? 0.6 : 0.35)
                transform: Rotation { origin.x: width / 2; origin.y: es.rad - 2; angle: index * 6 }
            }
        }
        // Cifras 1-12
        Repeater {
            model: 12
            Text {
                required property int index
                readonly property real a: (index + 1) * 30 * Math.PI / 180
                readonly property real d: es.rad * (es.marcas ? 0.76 : 0.80)
                x: es.rad + d * Math.sin(a) - width / 2
                y: es.rad - d * Math.cos(a) - height / 2
                text: index + 1
                color: r.tinta
                font { family: Ios.letra; pixelSize: es.marcas ? 28 : 17; weight: Font.Medium }
            }
        }
        Text {
            visible: es.marcas && r.ciudad !== ""
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: es.rad * 0.42 }
            text: r.ciudad.slice(0, 3).toUpperCase()
            color: Qt.alpha(r.tinta, 0.5); font { family: Ios.letra; pixelSize: 16; weight: Font.DemiBold }
        }
        // Manecillas
        Manecilla { largo: es.rad * 0.50; grosor: es.marcas ? 7 : 5; angulo: (r.f.getHours() % 12 + r.f.getMinutes() / 60) * 30 }
        Manecilla { largo: es.rad * 0.78; grosor: es.marcas ? 5 : 3.5; angulo: (r.f.getMinutes() + r.f.getSeconds() / 60) * 6 }
        Manecilla { largo: es.rad * 0.86; grosor: 1.5; color: Ios.naranja; angulo: r.f.getSeconds() * 6; cola: es.rad * 0.16 }
        Rectangle { anchors.centerIn: parent; width: 9; height: 9; radius: 4.5; color: Ios.naranja }
        Rectangle { anchors.centerIn: parent; width: 3; height: 3; radius: 1.5; color: r.claro ? "#ffffff" : "#000000" }
    }
    component Manecilla: Rectangle {
        property real largo: 50
        property real grosor: 3
        property real angulo: 0
        property real cola: 0
        width: grosor; height: largo + cola; radius: grosor / 2
        color: r.tinta
        x: parent.width / 2 - width / 2; y: parent.height / 2 - largo
        transform: Rotation { origin.x: width / 2; origin.y: largo; angle: angulo }
    }
}
