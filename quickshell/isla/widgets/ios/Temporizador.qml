import QtQuick
import QtQuick.Effects
import qs.widgets
import qs.widgets.estilos

// Temporizador de jaxparrow07/liquidglass-kde-widgets (macOS Timer): dos ruedas (min y seg) con
// los botones Cancelar y Empezar; al correr, la cuenta atras con cifras que ruedan. En ancho (M) a
// la izquierda salen los preajustes (1, 2, 3, 5, 10 y 15 min; solo los que caben). El estado vive
// en Datos (lo comparten la copia que se ve y la invisible que recibe los clics).
Item {
    id: te
    property var ios: Ios.base
    property string tamano: "M"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property bool ancho: width >= height * 2
    readonly property real lado: Math.min(width, height)
    readonly property real boton: lado * 0.22
    readonly property int estado: Datos.tempEstado
    readonly property color cuenta: te.ios.vidrio ? (te.ios.claro ? "#FF8B00" : "#ffffff") : "#FF8B00"
    readonly property color iconos: te.ios.vidrio ? te.ios.texto : (te.ios.solidoClaro ? "#1A1B1E" : "#ffffff")
    readonly property var preajustes: [["1 min", 1, "#4ECDC4"], ["2 min", 2, "#45B7D1"], ["3 min", 3, "#96CEB4"], ["5 min", 5, "#FF6B6B"], ["10 min", 10, "#DDA0DD"], ["15 min", 15, "#FFB347"]]

    function acotar(v, mx) { return Math.max(0, Math.min(mx, v)); }

    Tarjeta {
ios: te.ios

        anchors.fill: parent
        fondo: te.fondo; gx: te.gx; gy: te.gy

        // ---- Preajustes (solo en ancho) ----
        Item {
            id: izq
            visible: te.ancho
            clip: true
            anchors { top: parent.top; bottom: parent.bottom; left: parent.left; right: der.left }
            readonly property real margen: Math.round(te.height * 0.09)
            readonly property real letra: Math.max(10, Math.round(te.height * 0.052))
            readonly property real sep: Math.round(te.height * 0.025)
            Text {
                id: titulo
                x: izq.margen; y: izq.margen
                text: "Preajustes"; color: te.ios.texto; opacity: 0.55
                font { family: te.ios.letra; pixelSize: Math.max(10, Math.round(te.height * 0.058)); letterSpacing: 0.5 }
            }
            Column {
                id: lista
                x: izq.margen; y: titulo.y + titulo.height + izq.sep
                width: izq.width - 2 * izq.margen
                spacing: izq.sep
                Repeater {
                    model: te.preajustes
                    delegate: Item {
                        id: tarjetita
                        required property var modelData
                        width: lista.width; height: Math.round(izq.letra * 2.8)
                        visible: lista.y + y + height <= izq.height - izq.margen
                        opacity: te.estado === 0 ? 1 : 0.35
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                        Rectangle {
                            anchors.fill: parent; radius: Math.round(height * 0.25)
                            color: te.ios.tarjeta
                            opacity: zonaP.pressed ? te.ios.tarjetaAlfa * 2.2 : zonaP.containsMouse ? te.ios.tarjetaAlfa * 1.7 : te.ios.tarjetaAlfa
                            Behavior on opacity { NumberAnimation { duration: 100 } }
                        }
                        Text {
                            anchors { left: parent.left; leftMargin: Math.round(parent.height * 0.22) + 9; verticalCenter: parent.verticalCenter }
                            text: tarjetita.modelData[0]; color: te.ios.texto
                            font { family: te.ios.letra; pixelSize: izq.letra }
                        }
                        MouseArea {
                            id: zonaP
                            anchors.fill: parent; hoverEnabled: true; enabled: te.estado === 0
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { Datos.tempPosMin = tarjetita.modelData[1]; Datos.tempPosSeg = 0; Datos.tempIniciar(); }
                        }
                    }
                }
            }
        }

        // ---- Panel del temporizador: cuadrado a la derecha en ancho, todo en P y G ----
        Item {
            id: der
            width: te.ancho ? te.height : te.width
            anchors { top: parent.top; bottom: parent.bottom; right: parent.right }

            // Ruedas (en reposo)
            Item {
                id: ruedas
                anchors { top: parent.top; left: parent.left; right: parent.right; bottom: botones.top }
                opacity: te.estado === 0 ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 180 } }
                Row {
                    anchors.centerIn: parent
                    spacing: te.lado * 0.12
                    Ruleta {
                        id: rMin
                        count: 100; etiqueta: "min"; familia: te.ios.letra; tinta: te.ios.texto
                        pos: Datos.tempPosMin
                        height: ruedas.height * 0.86; width: te.lado * 0.22
                        onDesplazar: f => { snapMin.stop(); Datos.tempPosMin = te.acotar(Datos.tempPosMin + f, 99); }
                        onSoltado: i => { snapMin.to = Math.round(te.acotar(Datos.tempPosMin + i, 99)); snapMin.restart(); }
                        onRueda: p => { snapMin.stop(); Datos.tempPosMin = te.acotar(Datos.tempPosMin + p, 99); calmaMin.restart(); }
                    }
                    Ruleta {
                        id: rSeg
                        count: 60; etiqueta: "sec"; familia: te.ios.letra; tinta: te.ios.texto
                        pos: Datos.tempPosSeg
                        height: ruedas.height * 0.86; width: te.lado * 0.22
                        onDesplazar: f => { snapSeg.stop(); Datos.tempPosSeg = te.acotar(Datos.tempPosSeg + f, 59); }
                        onSoltado: i => { snapSeg.to = Math.round(te.acotar(Datos.tempPosSeg + i, 59)); snapSeg.restart(); }
                        onRueda: p => { snapSeg.stop(); Datos.tempPosSeg = te.acotar(Datos.tempPosSeg + p, 59); calmaSeg.restart(); }
                    }
                }
                NumberAnimation { id: snapMin; target: Datos; property: "tempPosMin"; duration: 260; easing.type: Easing.OutCubic }
                NumberAnimation { id: snapSeg; target: Datos; property: "tempPosSeg"; duration: 260; easing.type: Easing.OutCubic }
                Timer { id: calmaMin; interval: 120; onTriggered: { snapMin.to = Math.round(Datos.tempPosMin); snapMin.restart(); } }
                Timer { id: calmaSeg; interval: 120; onTriggered: { snapSeg.to = Math.round(Datos.tempPosSeg); snapSeg.restart(); } }
            }

            // Cuenta atras
            Item {
                id: cuentaArea
                anchors { top: parent.top; left: parent.left; right: parent.right; bottom: botones.top }
                opacity: te.estado !== 0 ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 180 } }
                Row {
                    id: cifras
                    anchors.centerIn: parent
                    readonly property real tam: Math.min(cuentaArea.width * 0.92, cuentaArea.height * 0.75) * 0.48
                    readonly property real ancho: tam * 0.72
                    readonly property real alto: tam * 1.7
                    spacing: tam * 0.02
                    SequentialAnimation on opacity {
                        running: te.estado === 3; loops: Animation.Infinite
                        NumberAnimation { to: 0.3; duration: 500; easing.type: Easing.InOutQuad }
                        NumberAnimation { to: 1.0; duration: 500; easing.type: Easing.InOutQuad }
                        onRunningChanged: if (!running) cifras.opacity = 1
                    }
                    Repeater {
                        model: [Math.floor(Datos.tempVeMin / 10), Datos.tempVeMin % 10, -1, Math.floor(Datos.tempVeSeg / 10), Datos.tempVeSeg % 10]
                        delegate: Item {
                            id: celda
                            required property var modelData
                            width: modelData < 0 ? cifras.tam * 0.28 : cifras.ancho; height: cifras.alto
                            clip: modelData >= 0
                            Rodillo {
                                visible: celda.modelData >= 0
                                anchors.fill: parent
                                value: String(Math.max(0, celda.modelData))
                                familia: te.ios.letra; tam: cifras.tam; tinta: te.cuenta
                            }
                            Column {
                                visible: celda.modelData < 0
                                anchors.centerIn: parent
                                spacing: cifras.tam * 0.08 * 1.6
                                Repeater { model: 2; Rectangle { width: cifras.tam * 0.08; height: width; radius: width / 2; color: te.cuenta; opacity: 0.8 } }
                            }
                        }
                    }
                }
            }

            // Botones: Cancelar a la izquierda (activo), Empezar/Pausa al centro o a la derecha
            Item {
                id: botones
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: te.lado * 0.08 }
                height: te.boton
                Boton2 {
                    id: cancelar
                    diametro: te.boton
                    icono: "cancel.svg"; tinteIcono: te.iconos
                    fondoBoton: te.ios.vidrio ? (te.ios.claro ? Qt.rgba(0, 0, 0, 0.12) : Qt.rgba(1, 1, 1, 0.25)) : Qt.alpha(te.iconos, 0.12)
                    opacity: te.estado !== 0 ? 1 : 0; visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                    anchors.verticalCenter: parent.verticalCenter
                    x: parent.width / 4 - diametro / 2
                    onPulsado: Datos.tempCancelar()
                }
                Boton2 {
                    id: accion
                    diametro: te.boton
                    icono: te.estado === 1 ? "pause.svg" : te.estado === 3 ? "reload.svg" : "play.svg"
                    tinteIcono: te.ios.vidrio ? "#ffffff" : (te.estado === 1 ? te.ios.naranja : te.ios.verde)
                    fondoBoton: te.estado === 1 ? (te.ios.vidrio ? "#FF8E00" : Qt.rgba(1, 0.557, 0, 0.18)) : (te.ios.vidrio ? "#00A832" : Qt.rgba(0, 0.659, 0.196, 0.18))
                    anchors.verticalCenter: parent.verticalCenter
                    x: te.estado === 0 ? (parent.width - diametro) / 2 : parent.width * 3 / 4 - diametro / 2
                    Behavior on x { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                    enabled: te.estado !== 0 || Datos.tempMin > 0 || Datos.tempSeg > 0
                    opacity: enabled ? 1 : 0.35
                    Behavior on opacity { NumberAnimation { duration: 150 } }
                    onPulsado: {
                        if (te.estado === 0) Datos.tempIniciar();
                        else if (te.estado === 1) Datos.tempPausar();
                        else if (te.estado === 2) Datos.tempReanudar();
                        else Datos.tempCancelar();
                    }
                }
            }
        }
    }

    // TimerButton: circulo con el icono teñido; se apaga un poco al pulsarlo.
    component Boton2: Item {
        id: bt
        property real diametro: 64
        property string icono: "play.svg"
        property color tinteIcono: "#ffffff"
        property color fondoBoton: Qt.rgba(1, 1, 1, 0.18)
        signal pulsado()
        width: diametro; height: diametro
        Rectangle { anchors.fill: parent; radius: width / 2; color: bt.fondoBoton; opacity: zb.pressed ? 0.5 : 1 }
        Image {
            id: img
            anchors.centerIn: parent
            width: bt.diametro * 0.42; height: width
            source: te.ios.recurso(bt.icono)
            sourceSize: Qt.size(96, 96); smooth: true
            layer.enabled: true
            layer.effect: MultiEffect { colorization: 1.0; colorizationColor: bt.tinteIcono; brightness: 1.0 }
        }
        MouseArea { id: zb; anchors.fill: parent; enabled: bt.enabled; cursorShape: Qt.PointingHandCursor; onClicked: bt.pulsado() }
    }
}
