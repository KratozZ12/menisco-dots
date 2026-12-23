import QtQuick

// Fondo de un boton de la barra superior, segun Estilo.botonesDiseno (Ajustes > Barra superior):
// cuadros | sesgado | sesgadoUnido | capsula | pestana | circulo | solo | arco.
// Lo usan todos los botones de arriba (Esquina.qml, Bandeja.qml) y las muestras de Ajustes. Solo el
// fondo: el icono va encima, sin inclinar. Lo que se cuelgue de `forma` (parent: fb.forma, como el
// tinte del reproductor) queda inclinado con ella.
// Al cambiar de diseno todo se transforma con animacion: esquinas, inclinacion, pestana y fondo.
Item {
    id: f
    property string diseno: Estilo.botonesDiseno
    property bool encendido: false
    property bool volteado: false   // sesgado al espejo (Estilo.sesgoVolteado): la inclinacion se invierte
    property bool encima: false            // cursor encima
    property bool primero: true            // unidos: sin vecino pegado a la izquierda / derecha
    property bool ultimo: true
    property real k: 1                     // escala (muestras)
    property real subir: 0                 // pestana: lo que falta hasta el borde de arriba
    property real extra: 0                 // radio de mas (el reproductor junto a la isla es mas alto)
    property color colorFondo: Estilo.fondo
    readonly property alias forma: forma

    readonly property bool unido: diseno === "sesgadoUnido" || diseno === "capsula"
    readonly property real r: extra + k * (({ cuadros: 12, sesgado: 7, sesgadoUnido: 8, capsula: 17, circulo: 17, pestana: 12 })[diseno] ?? 12)
    readonly property bool tab: diseno === "pestana"
    readonly property bool arco: diseno === "arco"   // arriba semicircular, abajo recto

    // Valores animados (lo que se dibuja).
    readonly property int dur: Estilo.t(460)
    property real aTL: arco ? height / 2 : tab || (unido && !primero) ? 0 : r
    property real aBL: arco ? 0 : unido && !primero ? 0 : r
    property real aTR: arco ? height / 2 : tab || (unido && !ultimo) ? 0 : r
    property real aBR: arco ? 0 : unido && !ultimo ? 0 : r
    property real aSesgo: diseno === "sesgado" || diseno === "sesgadoUnido" ? (volteado ? -0.287 : 0.287) : 0   // tan 16°
    property real aSubir: tab ? subir : 0
    property real aFondo: diseno === "solo" ? 0 : 1
    Behavior on aTL { NumberAnimation { duration: f.dur; easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
    Behavior on aBL { NumberAnimation { duration: f.dur; easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
    Behavior on aTR { NumberAnimation { duration: f.dur; easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
    Behavior on aBR { NumberAnimation { duration: f.dur; easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
    Behavior on aSesgo { NumberAnimation { duration: f.dur; easing.type: Easing.OutBack; easing.overshoot: Estilo.o(1.6) } }
    Behavior on aSubir { NumberAnimation { duration: f.dur; easing.type: Easing.OutBack; easing.overshoot: Estilo.o(1.6) } }
    Behavior on aFondo { NumberAnimation { duration: f.dur; easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }

    Rectangle {
        id: forma
        opacity: f.aFondo
        visible: opacity > 0
        y: -f.aSubir
        width: f.width; height: f.height + f.aSubir
        // Las esquinas no pasan de la mitad del alto (la forma no se deforma al crecer).
        readonly property real tope: Math.min(width, height) / 2
        topLeftRadius: Math.min(f.aTL, tope); bottomLeftRadius: Math.min(f.aBL, tope)
        topRightRadius: Math.min(f.aTR, tope); bottomRightRadius: Math.min(f.aBR, tope)
        color: f.encendido && f.diseno !== "capsula" ? Estilo.activo : f.encima ? Estilo.realce : f.colorFondo
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(220) } }
        // Inclinado como "/": arriba corre a la derecha, abajo a la izquierda; el centro no se mueve.
        transform: Matrix4x4 {
            matrix: Qt.matrix4x4(1, -f.aSesgo, 0, f.aSesgo * forma.height / 2,
                                 0, 1, 0, 0,
                                 0, 0, 1, 0,
                                 0, 0, 0, 1)
        }
        // Capsula: el encendido es una pildora dentro del grupo.
        Rectangle {
            z: 1
            anchors { fill: parent; margins: 3 * f.k }
            radius: height / 2
            color: Estilo.activo
            opacity: f.diseno === "capsula" && f.encendido ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Estilo.t(220) } }
        }
    }
    // Solo icono: un punto debajo cuando esta encendido.
    Rectangle {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 * f.k }
        width: 4 * f.k; height: width; radius: width / 2
        color: Estilo.texto
        opacity: f.diseno === "solo" && f.encendido ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Estilo.t(220) } }
    }
}
