import QtQuick

// Miniatura del lanzador para Ajustes > Lanzador: la vista previa del escenario y las tarjetas
// de cada estilo. Es un dibujo con los colores del tema (el lanzador real es una ventana aparte).
// estilo: barra | inicio (al abrir) · lista | vista | panel (al escribir).
Rectangle {
    id: m
    property string estilo: "barra"
    property bool filtros: false
    readonly property bool ancha: estilo === "vista"
    readonly property real altoFiltros: filtros && estilo !== "barra" && estilo !== "inicio" ? 18 : 0

    width: ancha ? 400 : 300
    height: 30 + (estilo === "barra" ? 0 : altoFiltros + cuerpo.height + 12)
    radius: 14
    color: Estilo.fondo
    border.width: 1; border.color: Estilo.borde
    clip: true
    Behavior on height { NumberAnimation { duration: Estilo.t(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }
    Behavior on width { NumberAnimation { duration: Estilo.t(320); easing.type: Easing.BezierSpline; easing.bezierCurve: Estilo.curvaIos } }

    // Barra de busqueda: la Gota, el texto y Esc
    Rectangle { x: 8; y: 7; width: 16; height: 16; radius: 8; color: Estilo.tarjeta; border.width: 1; border.color: Estilo.borde
        Rectangle { anchors.centerIn: parent; width: 9; height: 9; radius: 4.5; color: Estilo.texto2 } }
    Barra { x: 32; y: 12; width: m.estilo === "barra" || m.estilo === "inicio" ? 110 : 34; height: 6; color: m.estilo === "barra" || m.estilo === "inicio" ? Estilo.texto3 : Estilo.texto }
    Rectangle { anchors { right: parent.right; rightMargin: 8 } y: 9; width: 18; height: 12; radius: 3; color: "transparent"; border.width: 1; border.color: Estilo.borde }

    // Filtros
    Row {
        visible: m.altoFiltros > 0
        x: 10; y: 32; spacing: 4
        Repeater {
            model: [26, 30, 22, 30]
            Rectangle { required property var modelData; required property int index; width: modelData; height: 11; radius: 5.5; color: index === 0 ? Estilo.texto : Estilo.tarjeta }
        }
    }
    Rectangle { visible: m.estilo !== "barra"; x: 8; y: 29 + m.altoFiltros; width: parent.width - 16; height: 1; color: Estilo.linea }

    Item {
        id: cuerpo
        x: 8; y: 36 + m.altoFiltros; width: parent.width - 16
        height: ({ barra: 0, inicio: 138, lista: 104, vista: 118, panel: 128 })[m.estilo] || 0

        // ---- Inicio ----
        Column {
            visible: m.estilo === "inicio"
            width: parent.width; spacing: 6
            Barra { width: 36; height: 4; color: Estilo.texto3 }
            Row {
                spacing: 6
                Repeater {
                    model: 6
                    Column {
                        required property int index
                        spacing: 3
                        Rectangle { width: (cuerpo.width - 30) / 6; height: width * 0.62; radius: 7; color: "transparent"; border.width: index === 0 ? 1 : 0; border.color: Estilo.texto
                            Rectangle { anchors.centerIn: parent; width: 16; height: 16; radius: 5; color: Estilo.tarjeta } }
                    }
                }
            }
            Barra { width: 50; height: 4; color: Estilo.texto3 }
            Row {
                spacing: 5
                Repeater {
                    model: [["bt", true], ["wifi", true], ["dnd", false], ["cafe", false]]
                    Rectangle {
                        required property var modelData
                        width: (cuerpo.width - 15) / 4; height: 22; radius: 6
                        color: modelData[1] ? Estilo.tono(modelData[0]) : Estilo.tarjeta
                        Rectangle { x: 5; anchors.verticalCenter: parent.verticalCenter; width: 11; height: 11; radius: 5.5; color: parent.modelData[1] ? Qt.rgba(1, 1, 1, 0.3) : Qt.alpha(Estilo.tono(parent.modelData[0]), 0.5) }
                        Barra { x: 20; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 28; height: 4; color: parent.modelData[1] ? "#ffffff" : Estilo.texto2 }
                    }
                }
            }
            Barra { width: 44; height: 4; color: Estilo.texto3 }
            Rectangle { width: parent.width; height: 16; radius: 5; color: Estilo.tarjeta
                Barra { x: 8; anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.55; height: 4; color: Estilo.texto2 } }
        }

        // ---- Lista (la de siempre): la primera grande ----
        Column {
            visible: m.estilo === "lista"
            width: parent.width; spacing: 3
            Fila { width: parent.width; grande: true; marcada: true }
            Repeater { model: 4; Fila { width: cuerpo.width } }
        }

        // ---- Con vista previa ----
        Row {
            visible: m.estilo === "vista"
            width: parent.width; spacing: 8
            Column {
                width: 150; spacing: 3
                Fila { width: parent.width; marcada: true }
                Repeater { model: 4; Fila { width: 150 } }
            }
            Rectangle { width: 1; height: 112; color: Estilo.linea }
            Column {
                width: parent.width - 167; spacing: 8
                Row {
                    spacing: 8
                    Rectangle { width: 30; height: 30; radius: 9; color: Estilo.tarjeta }
                    Column { spacing: 5; anchors.verticalCenter: parent.verticalCenter
                        Barra { width: 80; height: 6; color: Estilo.texto }
                        Barra { width: 110; height: 4; color: Estilo.texto3 } }
                }
                Row {
                    spacing: 5
                    Repeater { model: 3; Rectangle { width: (cuerpo.width - 167 - 10) / 3; height: 24; radius: 6; color: Estilo.tarjeta; border.width: 1; border.color: Estilo.borde } }
                }
                Repeater { model: 2; Rectangle { required property int index; width: cuerpo.width - 167; height: 14; radius: 5; color: index === 0 ? Estilo.tarjeta : "transparent"
                    Barra { x: 8; anchors.verticalCenter: parent.verticalCenter; width: 60; height: 4; color: Estilo.texto2 } } }
            }
        }

        // ---- Panel: el mejor resultado con su color ----
        Column {
            visible: m.estilo === "panel"
            width: parent.width; spacing: 4
            Rectangle {
                width: parent.width; height: 62; radius: 9
                readonly property color tono: Estilo.tono("bt")
                color: Qt.alpha(tono, 0.12); border.width: 1; border.color: Qt.alpha(tono, 0.5)
                Rectangle { x: 7; y: 6; width: 18; height: 18; radius: 5; color: parent.tono }
                Barra { x: 31; y: 9; width: 60; height: 5; color: Estilo.texto }
                Barra { x: 31; y: 17; width: 80; height: 3; color: Qt.lighter(parent.tono, 1.3) }
                Rectangle { anchors { right: parent.right; rightMargin: 7 } y: 9; width: 20; height: 11; radius: 5.5; color: parent.tono }
                Repeater { model: 2; Rectangle { required property int index; x: 6; y: 30 + index * 15; width: parent.width - 12; height: 13; radius: 4; color: Qt.alpha(Estilo.fondo, 0.4)
                    Barra { x: 6; anchors.verticalCenter: parent.verticalCenter; width: 70; height: 3; color: Estilo.texto2 } } }
            }
            Barra { width: 30; height: 3; color: Estilo.texto3 }
            Repeater { model: 3; Fila { width: cuerpo.width } }
        }
    }

    component Barra: Rectangle { radius: height / 2 }
    component Fila: Rectangle {
        property bool grande: false
        property bool marcada: false
        height: grande ? 24 : 14; radius: grande ? 7 : 5
        color: marcada ? Estilo.activo : "transparent"
        Rectangle { x: 5; anchors.verticalCenter: parent.verticalCenter; width: parent.grande ? 16 : 9; height: width; radius: 3; color: parent.marcada ? Qt.alpha(Estilo.iconoActivo, 0.2) : Estilo.tarjeta }
        Rectangle { x: parent.grande ? 27 : 19; anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.4; height: parent.grande ? 5 : 4; radius: 2; color: parent.marcada ? Estilo.enActivo : Estilo.texto2 }
    }
}
