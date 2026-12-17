import QtQuick
import QtQuick.Shapes
import qs
import qs.widgets
import qs.widgets.estilos

// Fase lunar (P, M), calculada (Datos.luna): la luna dibujada con su parte iluminada, el nombre de la
// fase y cuanto falta para la llena. Creciente = iluminada a la derecha (hemisferio norte).
Base {
    id: w
    rol: "secondaryContainer"
    readonly property var lu: Datos.lunaHoy
    readonly property string pct: Math.round(lu.iluminacion * 100) + " %"

    component Disco: Item {
        id: dc
        readonly property real rr: width / 2
        readonly property bool creciendo: w.lu.fase < 0.5
        readonly property real c2: Math.cos(2 * Math.PI * w.lu.fase)
        readonly property bool cuernos: c2 > 0                          // creciente o menguante fina
        readonly property real rx: Math.max(0.01, dc.rr * Math.abs(c2))
        Rectangle { anchors.fill: parent; radius: width / 2; color: w.material ? Qt.alpha(w.texto, 0.16) : w.esIos && w.ios.claro ? "#c8c8cc" : "#3a3d44" }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: w.material ? w.texto : w.esIos && w.ios.claro ? "#8e8e93" : "#ecebe6"
                startX: dc.rr; startY: 0
                PathArc { x: dc.rr; y: 2 * dc.rr; radiusX: dc.rr; radiusY: dc.rr; direction: dc.creciendo ? PathArc.Clockwise : PathArc.Counterclockwise }
                PathArc {
                    x: dc.rr; y: 0; radiusX: dc.rx; radiusY: dc.rr
                    direction: dc.cuernos === dc.creciendo ? PathArc.Counterclockwise : PathArc.Clockwise
                }
            }
        }
    }

    Cabecera { b: w; x: w.margen; y: w.margen - 2; icono: "dark_mode"; texto: "Luna" }
    // ---- P ----
    Disco {
        visible: w.tamano === "P"
        width: Math.round(96 * w.k); height: width
        anchors.horizontalCenter: parent.horizontalCenter; y: w.margen + 28
    }
    Letra {
        visible: w.tamano === "P"
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: w.margen - 4 }
        b: w; font.pixelSize: 14; text: w.lu.nombre + " · " + w.pct
    }
    // ---- M ----
    Disco {
        visible: w.tamano !== "P"
        x: w.margen + 6; width: Math.round(136 * w.k); height: width
        y: w.margen + 22 + (parent.height - w.margen - 22 - height) / 2 - 8
    }
    Column {
        visible: w.tamano !== "P"
        x: 196; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 10
        spacing: 4
        Letra { b: w; font.pixelSize: 22; text: w.lu.nombre }
        Letra { b: w; fuerte: false; color: w.texto2; font.pixelSize: 14; text: "Iluminada " + w.pct }
        Item { width: 1; height: 6 }
        Letra { b: w; fuerte: false; color: w.texto3; font.pixelSize: 13; text: w.lu.diasLlena === 0 ? "Luna llena hoy" : "Luna llena en " + w.lu.diasLlena + (w.lu.diasLlena === 1 ? " día" : " días") }
        Letra { b: w; fuerte: false; color: w.texto3; font.pixelSize: 13; text: w.lu.diasNueva === 0 ? "Luna nueva hoy" : "Luna nueva en " + w.lu.diasNueva + (w.lu.diasNueva === 1 ? " día" : " días") }
    }
}
