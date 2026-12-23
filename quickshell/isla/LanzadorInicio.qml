import QtQuick
import Quickshell

// Inicio del lanzador (Ajustes > Lanzador > "Al abrir": Inicio): lo que se ve al abrirlo sin
// escribir. Recientes, ajustes rapidos, ultimo copiado y una linea de atajos. Lo elegido con
// las flechas vive en el lanzador (filaIni / colIni); el cursor lo cambia al pasar.
Column {
    id: ini
    required property var lz

    spacing: 0
    bottomPadding: 2

    // ---- Recientes ----
    Etiqueta { visible: ini.lz.recientes.length > 0; text: "RECIENTES" }
    Row {
        visible: ini.lz.recientes.length > 0
        x: 6; spacing: 8
        readonly property real ancho: (ini.width - 12 - 5 * spacing) / 6
        Repeater {
            model: ini.lz.recientes
            delegate: Rectangle {
                id: app
                required property var modelData
                required property int index
                readonly property bool elegida: ini.lz.filaIni === ini.lz.filaRecientes && ini.lz.colIni === index
                width: parent.ancho; height: 92; radius: 14
                color: zApp.containsMouse && !elegida ? Estilo.realce : Estilo.nada
                border.width: 1.5; border.color: elegida ? Estilo.texto : "transparent"
                Behavior on border.color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
                scale: zApp.pressed ? 0.95 : 1
                Behavior on scale { NumberAnimation { duration: Estilo.t(zApp.pressed ? 80 : 320); easing.type: zApp.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2) } }
                Image {
                    anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 12 }
                    width: 48; height: 48
                    sourceSize: Qt.size(96, 96)
                    source: Quickshell.iconPath(app.modelData.icon, "application-x-executable")
                }
                Texto {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 9 }
                    width: parent.width - 10; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight
                    text: app.modelData.name; font.pixelSize: 12; color: app.elegida ? Estilo.texto : Estilo.texto2
                }
                MouseArea {
                    id: zApp; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: { ini.lz.filaIni = ini.lz.filaRecientes; ini.lz.colIni = app.index; }
                    onClicked: ini.lz.abrirApp(app.modelData)
                }
            }
        }
    }

    // ---- Ajustes rapidos: los mismos de las acciones, con su color de Apple ----
    Etiqueta { visible: ini.lz.rapidos.length > 0; text: "AJUSTES RÁPIDOS" }
    Row {
        visible: ini.lz.rapidos.length > 0
        x: 6; spacing: 8
        readonly property real ancho: (ini.width - 12 - 3 * spacing) / 4
        Repeater {
            model: ini.lz.rapidos
            delegate: Rectangle {
                id: rap
                required property var modelData
                required property int index
                readonly property bool encendido: modelData.encendido()
                readonly property color tono: Estilo.tono(modelData.id)
                readonly property bool elegida: ini.lz.filaIni === ini.lz.filaRapidos && ini.lz.colIni === index
                width: parent.ancho; height: 58; radius: 15
                color: encendido ? (zRap.containsMouse ? Qt.lighter(tono, 1.1) : tono) : zRap.containsMouse ? Estilo.realce : Estilo.tarjeta
                Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(200) } }
                border.width: 1.5; border.color: elegida ? Estilo.texto : "transparent"
                scale: zRap.pressed ? 0.95 : 1
                Behavior on scale { NumberAnimation { duration: Estilo.t(zRap.pressed ? 80 : 320); easing.type: zRap.pressed ? Easing.OutQuad : Easing.OutBack; easing.overshoot: Estilo.o(2) } }
                Rectangle {
                    id: burbuja
                    x: 10; anchors.verticalCenter: parent.verticalCenter
                    width: 34; height: 34; radius: 17
                    color: rap.encendido ? Qt.rgba(1, 1, 1, 0.22) : Qt.alpha(rap.tono, 0.18)
                    Simbolo { anchors.centerIn: parent; text: rap.modelData.icono; font.pixelSize: 18; color: rap.encendido ? "#ffffff" : rap.tono }
                }
                Column {
                    anchors { left: burbuja.right; leftMargin: 9; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    spacing: 1
                    Texto { width: parent.width; elide: Text.ElideRight; text: rap.modelData.titulo; font { pixelSize: 13; weight: Font.DemiBold } color: rap.encendido ? "#ffffff" : Estilo.texto }
                    Texto { width: parent.width; elide: Text.ElideRight; text: rap.modelData.sub(); font.pixelSize: 11; color: rap.encendido ? Qt.rgba(1, 1, 1, 0.8) : Estilo.texto2 }
                }
                MouseArea {
                    id: zRap; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: { ini.lz.filaIni = ini.lz.filaRapidos; ini.lz.colIni = rap.index; }
                    onClicked: rap.modelData.fn()
                }
            }
        }
    }

    // ---- Ultimo copiado ----
    Etiqueta { visible: ini.lz.filaCopiado >= 0; text: "ÚLTIMO COPIADO" }
    Rectangle {
        id: cop
        visible: ini.lz.filaCopiado >= 0
        readonly property bool elegida: ini.lz.filaIni === ini.lz.filaCopiado
        x: 6; width: ini.width - 12; height: 50; radius: 14
        color: zCop.containsMouse ? Estilo.realce : Estilo.tarjeta
        Behavior on color { enabled: !Estilo.cambiandoTema; ColorAnimation { duration: Estilo.t(140) } }
        border.width: 1.5; border.color: elegida ? Estilo.texto : "transparent"
        Rectangle {
            id: icoCop
            x: 10; anchors.verticalCenter: parent.verticalCenter
            width: 30; height: 30; radius: 9
            color: Qt.alpha(Estilo.tono("portapapeles"), 0.2)
            Simbolo { anchors.centerIn: parent; text: ini.lz.copiado && ini.lz.copiado.imagen ? "image" : "content_paste"; font.pixelSize: 17; color: Estilo.tono("portapapeles") }
        }
        Text {
            anchors { left: icoCop.right; leftMargin: 12; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
            elide: Text.ElideRight; maximumLineCount: 1
            text: ini.lz.copiado ? ini.lz.copiado.texto.replace(/\s+/g, " ") : ""
            color: Estilo.texto
            font { family: Estilo.fuenteMono; pixelSize: 13 }
        }
        MouseArea {
            id: zCop; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onEntered: { ini.lz.filaIni = ini.lz.filaCopiado; ini.lz.colIni = 0; }
            onClicked: ini.lz.activarIni({ tipo: "copiado" })
        }
    }

    // ---- Atajos ----
    Item { visible: ini.lz.secc.atajos; width: 1; height: 10 }
    Rectangle { visible: ini.lz.secc.atajos && ini.lz.filasInicio.length > 0; x: 10; width: ini.width - 20; height: 1; color: Estilo.linea }
    Item {
        visible: ini.lz.secc.atajos
        width: ini.width; height: 36
        Row {
            x: 12; anchors.verticalCenter: parent.verticalCenter
            spacing: 16
            Repeater {
                model: [[":", "emojis"], ["2+2", "calcular"], ["timer 5", "temporizador"]]
                Row {
                    required property var modelData
                    spacing: 5
                    Text { text: modelData[0]; color: Estilo.texto; font { family: Estilo.fuenteMono; pixelSize: 12 } }
                    Texto { text: modelData[1]; color: Estilo.texto3; font.pixelSize: 12 }
                }
            }
        }
        Row {
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            spacing: 5
            Text { text: "↑↓"; color: Estilo.texto; font { family: Estilo.fuenteMono; pixelSize: 12 } }
            Texto { text: "moverse"; color: Estilo.texto3; font.pixelSize: 12 }
        }
    }

    component Etiqueta: Texto {
        leftPadding: 12; topPadding: 12; bottomPadding: 8
        color: Estilo.texto3
        font { pixelSize: 11; weight: Font.DemiBold; letterSpacing: 0.8 }
    }
    component Texto: Text {
        color: Estilo.texto
        font { family: Estilo.letra; pixelSize: 13; letterSpacing: -0.08 }
    }
    component Simbolo: Text {
        font { family: "Material Symbols Rounded"; pixelSize: 18 }
        font.variableAxes: { "FILL": 1, "wght": 500, "opsz": 20 }
        renderType: Text.NativeRendering
    }
}
