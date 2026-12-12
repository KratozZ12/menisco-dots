import QtQuick

// Esfera analogica redonda de jaxparrow07/liquidglass-kde-widgets, con las variantes de sus relojes:
//   marcas "perimetro"  60 marcas (las de las horas mas marcadas)   clock-analog, city-1 a solas
//   marcas "barras"     12 barras gruesas                           clock-analog-2, city-2
//   marcas "ninguna"    solo numeros, mas afuera                    city-1 en rejilla
// Agujas de pastilla con tallo fino, segundero naranja con contrapeso y su eje.
Item {
    id: c
    property string marcas: "perimetro"
    property bool numeros: true
    property color disco: Qt.rgba(1, 1, 1, 0.20)
    property bool conDisco: true
    property color tinta: "#ffffff"
    property real numerosAlfa: 0.85
    property real manoAlfa: 0.92
    property real barrasAlfa: 0.75
    property real segGrosor: 1.3               // multiplica r * 0.014
    property string letra: ""
    property real hora: 0                      // angulos en grados
    property real minuto: 0
    property real segundo: 0
    readonly property real r: Math.min(width, height) / 2
    readonly property real trazo: r * 0.020
    readonly property real exterior: r - trazo * 2
    readonly property real interior: exterior - r * 0.09
    readonly property real largoMin: (exterior + interior) / 2
    readonly property color mano: Qt.alpha(tinta, manoAlfa)

    Rectangle { visible: c.conDisco; anchors.centerIn: parent; width: c.r * 2; height: width; radius: c.r; color: c.disco }
    Repeater {
        model: c.marcas === "perimetro" ? 60 : 0
        Rectangle {
            required property int index
            width: c.trazo; height: c.r * 0.09; radius: width / 2
            x: c.width / 2 - width / 2; y: c.height / 2 - c.exterior
            color: Qt.alpha(c.tinta, index % 5 === 0 ? 0.75 : 0.30)
            antialiasing: true
            transform: Rotation { origin.x: c.trazo / 2; origin.y: c.exterior; angle: index * 6 }
        }
    }
    Repeater {
        model: c.marcas === "barras" ? 12 : 0
        Rectangle {
            required property int index
            readonly property real ancho: c.r * 0.0336 * 0.9 * 1.15 * 1.35
            width: ancho; height: c.largoMin * 0.65 * 0.40 * 0.90 * 1.10; radius: ancho / 2
            x: c.width / 2 - ancho / 2; y: c.height / 2 - c.exterior
            color: Qt.alpha(c.tinta, c.barrasAlfa)
            antialiasing: true
            transform: Rotation { origin.x: c.r * 0.0336 * 0.9 * 1.15 * 1.35 / 2; origin.y: c.exterior; angle: index * 30 }
        }
    }
    Repeater {
        model: c.numeros ? 12 : 0
        Text {
            required property int index
            readonly property int n: index === 0 ? 12 : index
            readonly property real a: n / 12 * 2 * Math.PI
            readonly property real d: c.r * (c.marcas === "perimetro" ? 0.72 : 0.80)
            x: c.width / 2 + Math.sin(a) * d - width / 2
            y: c.height / 2 - Math.cos(a) * d - height / 2
            text: n
            color: c.tinta; opacity: c.numerosAlfa
            font { family: c.letra; pixelSize: Math.max(8, c.r * 0.17); weight: Font.Medium }
        }
    }
    Aguja { rad: c.r; color: c.mano; largo: c.largoMin * 0.65; angulo: c.hora }
    Aguja { rad: c.r; color: c.mano; largo: c.largoMin; angulo: c.minuto }
    Rectangle { anchors.centerIn: parent; width: c.r * 0.10; height: width; radius: width / 2; color: c.mano }
    Rectangle {
        width: Math.max(1, c.r * 0.014 * c.segGrosor); height: c.exterior + c.r * 0.15
        x: c.width / 2 - width / 2; y: c.height / 2 - c.exterior
        color: "#F6A029"; antialiasing: true
        transform: Rotation { origin.x: Math.max(1, c.r * 0.014 * c.segGrosor) / 2; origin.y: c.exterior; angle: c.segundo }
    }
    Rectangle { anchors.centerIn: parent; width: c.r * 0.07; height: width; radius: width / 2; color: "#F6A029" }
}
