import QtQuick
import QtQuick.Shapes

// El dibujo de un boton de la barra superior: el mismo para el boton de verdad (Esquina.qml) y para
// las vistas previas de Ajustes.
Item {
    id: ib
    property string clave
    property color tinta: Estilo.texto
    property real crece: 1
    property bool encendido: false
    property bool micMudo: false
    property bool volMudo: false
    property real k: 1                 // tamano respecto al boton real (34 px)

    // Menisco: los tres tubos del logo (assets/menisco-logo-white.svg, lienzo de 100x100)
    Shape {
        visible: ib.clave === "menisco"
        anchors.centerIn: parent
        width: 100; height: 100
        scale: ib.crece * 0.42 * ib.k
        Behavior on scale { NumberAnimation { duration: Estilo.t(300); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2) } }
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillColor: Qt.alpha(ib.tinta, 0.45)
            PathSvg { path: "M23.5 44Q31 49.25 38.5 44V67A5 5 0 0 1 33.5 72H28.5A5 5 0 0 1 23.5 67ZM61.5 44Q69 49.25 76.5 44V67A5 5 0 0 1 71.5 72H66.5A5 5 0 0 1 61.5 67Z" }
        }
        ShapePath {
            strokeWidth: -1
            fillColor: ib.tinta
            PathSvg { path: "M42.5 28Q50 33.25 57.5 28V67A5 5 0 0 1 52.5 72H47.5A5 5 0 0 1 42.5 67Z" }
        }
    }
    // Barra lateral: destello de cuatro puntas; gira un cuarto de vuelta al abrir.
    Shape {
        visible: ib.clave === "barra"
        anchors.centerIn: parent
        width: 18; height: 18
        preferredRendererType: Shape.CurveRenderer
        rotation: ib.encendido ? 90 : 0
        Behavior on rotation { NumberAnimation { duration: Estilo.t(560); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaRebote } }
        scale: ib.crece * ib.k
        Behavior on scale { NumberAnimation { duration: Estilo.t(300); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2) } }
        ShapePath {
            fillColor: ib.tinta
            strokeWidth: -1
            startX: 9; startY: 0
            PathQuad { x: 18; y: 9; controlX: 10.2; controlY: 7.8 }
            PathQuad { x: 9; y: 18; controlX: 10.2; controlY: 10.2 }
            PathQuad { x: 0; y: 9; controlX: 7.8; controlY: 10.2 }
            PathQuad { x: 9; y: 0; controlX: 7.8; controlY: 7.8 }
        }
    }
    // El resto: icono de Material Symbols
    Text {
        visible: ib.clave !== "menisco" && ib.clave !== "barra"
        anchors.centerIn: parent
        text: ib.clave === "micro" && ib.micMudo ? "mic_off" : ib.clave === "volumen" && ib.volMudo ? "volume_off"
            : (Estilo.botonesCatalogo.find(c => c[0] === ib.clave) || ["", "", "help"])[2]
        font { family: "Material Symbols Rounded"; pixelSize: 19 * ib.k }
        font.variableAxes: { "FILL": ib.encendido ? 1 : 0, "wght": 500, "opsz": 24 }
        renderType: Text.NativeRendering
        color: ib.tinta
        scale: ib.crece
        Behavior on scale { NumberAnimation { duration: Estilo.t(300); easing.type: Easing.OutBack; easing.overshoot: Estilo.o(2) } }
    }
}
