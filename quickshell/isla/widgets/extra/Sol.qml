import QtQuick
import QtQuick.Shapes
import qs
import qs.widgets
import qs.widgets.estilos

// Amanecer y atardecer (P, M), como el widget de Apple: la proxima hora en grande y el arco del sol
// con el tramo ya recorrido. De noche el sol queda bajo el horizonte.
Base {
    id: w
    rol: "surfaceContainer"
    readonly property var cl: Datos.clima
    readonly property int ahora: Datos.ahora.getHours() * 60 + Datos.ahora.getMinutes()
    readonly property bool hay: !!cl && cl.amaneceMin >= 0
    readonly property bool deDia: hay && ahora >= cl.amaneceMin && ahora < cl.anocheceMin
    // Lo que viene: el atardecer de dia; el amanecer de noche.
    readonly property bool tocaAtardecer: deDia
    readonly property string grande: !hay ? "—" : tocaAtardecer ? cl.atardecer : cl.amanecer24
    readonly property real t: hay ? Math.max(0, Math.min(1, (ahora - cl.amaneceMin) / Math.max(1, cl.anocheceMin - cl.amaneceMin))) : 0
    readonly property color colorSol: esIos ? ios.amarillo : material ? r.tertiary : Menisco.ambar

    Cabecera { b: w; x: w.margen; y: w.margen - 2; icono: w.tocaAtardecer ? "wb_twilight" : "wb_sunny"; texto: w.tocaAtardecer ? "Atardecer" : "Amanecer" }
    Column {
        x: w.margen; y: w.margen + 22
        Cifra { b: w; text: w.grande; font.pixelSize: w.tamano === "P" ? 46 : 52 }
        Letra { b: w; fuerte: false; color: w.texto2; font.pixelSize: 14
                text: !w.hay ? "" : w.tocaAtardecer ? "Amanecer " + w.cl.amanecer24 : "Atardecer " + w.cl.atardecer }
    }
    // El arco: medio ovalo sobre el horizonte.
    Item {
        id: arco
        readonly property bool ancho: w.tamano !== "P"
        x: ancho ? 236 : w.margen; width: ancho ? parent.width - x - w.margen : parent.width - 2 * w.margen
        y: ancho ? w.margen + 34 : parent.height - 58 - w.margen + 4
        height: ancho ? parent.height - w.margen - 34 - w.margen - 18 : 58
        readonly property real rx: width / 2 - 6
        readonly property real ry: height - 10
        readonly property real base: height - 2
        readonly property real sx: width / 2 - rx * Math.cos(Math.PI * w.t)
        readonly property real sy: base - ry * Math.sin(Math.PI * w.t)
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {     // todo el recorrido
                fillColor: "transparent"; strokeColor: w.pista; strokeWidth: 2; capStyle: ShapePath.RoundCap
                startX: arco.width / 2 - arco.rx; startY: arco.base
                PathArc { x: arco.width / 2 + arco.rx; y: arco.base; radiusX: arco.rx; radiusY: arco.ry }
            }
            ShapePath {     // lo recorrido hoy
                fillColor: "transparent"; strokeColor: w.deDia ? w.colorSol : "transparent"; strokeWidth: 3; capStyle: ShapePath.RoundCap
                startX: arco.width / 2 - arco.rx; startY: arco.base
                PathArc { x: arco.sx; y: arco.sy; radiusX: arco.rx; radiusY: arco.ry }
            }
        }
        Rectangle { width: parent.width; height: 1; y: arco.base; color: Qt.alpha(w.texto, 0.3) }
        Rectangle {
            visible: w.deDia
            width: 14; height: 14; radius: 7; color: w.colorSol
            x: arco.sx - 7; y: arco.sy - 7
        }
    }
    // M: las dos horas bajo los extremos del arco
    Letra {
        visible: w.tamano !== "P" && w.hay
        x: arco.x; y: arco.y + arco.height + 4
        b: w; fuerte: false; color: w.texto3; font.pixelSize: 12; text: w.hay ? w.cl.amanecer24 : ""
    }
    Letra {
        visible: w.tamano !== "P" && w.hay
        anchors.right: arco.right; y: arco.y + arco.height + 4
        b: w; fuerte: false; color: w.texto3; font.pixelSize: 12; text: w.hay ? w.cl.atardecer : ""
    }
}
