import QtQuick
import QtQuick.Effects
import qs.widgets
import qs.widgets.estilos

// Photos de jaxparrow07/liquidglass-kde-widgets: una foto de la carpeta de imagenes sobre la
// tarjeta, que cambia con un fundido cada 15 minutos. Un clic la abre en el visor. En vidrio la
// foto va en blanco y negro al 75 % para que se vea el vidrio; en solido, a todo color. Sin fotos:
// el estado vacio de macOS (un icono y el aviso).
Item {
    id: fo
    property var ios: Ios.base
    property string tamano: "M"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property string actual: Datos.foto
    property bool frenteA: true

    Tarjeta {
ios: fo.ios

        id: tj
        anchors.fill: parent
        fondo: fo.fondo; gx: fo.gx; gy: fo.gy
        solido: "#000000"
        Item {
            id: fuente
            anchors.fill: parent
            visible: false
            layer.enabled: true
            Image {
                id: imgA
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop; asynchronous: true; autoTransform: true; cache: false
                sourceSize: Qt.size(fo.width * 2, fo.height * 2)
                opacity: fo.frenteA ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }
                onStatusChanged: if (status === Image.Ready && !fo.frenteA) fo.frenteA = true
            }
            Image {
                id: imgB
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop; asynchronous: true; autoTransform: true; cache: false
                sourceSize: Qt.size(fo.width * 2, fo.height * 2)
                opacity: fo.frenteA ? 0 : 1
                Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }
                onStatusChanged: if (status === Image.Ready && fo.frenteA) fo.frenteA = false
            }
        }
        // La foto recortada con la silueta del vidrio, en gris y translucida si es vidrio.
        MultiEffect {
            anchors.fill: parent
            source: fuente
            saturation: fo.ios.vidrio ? -1 : 0
            opacity: fo.ios.vidrio ? 0.75 : 1
            visible: fo.actual !== "" && fuente.width > 0
            layer.enabled: true
            layer.effect: ShaderEffect {
                fragmentShader: Qt.resolvedUrl("recorte.frag.qsb")
                property variant source
                property size size: Qt.size(Math.max(1, fo.width), Math.max(1, fo.height))
                property real radius: fo.ios.radio
                property real roundness: fo.ios.redondez
            }
        }
        // Vacio
        Column {
            visible: fo.actual === ""
            anchors.centerIn: parent
            width: parent.width * 0.66
            spacing: Math.round(Math.min(fo.height, 350) * 0.066 * 0.6)
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: Math.round(Math.min(fo.width, fo.height) * 0.43); height: width
                radius: width * 0.22
                color: fo.ios.vidrio ? Qt.rgba(1, 1, 1, 0.15) : "#2a2a2a"
                border { width: 1; color: Qt.rgba(1, 1, 1, fo.ios.vidrio ? 0.25 : 0.12) }
                Text {
                    anchors.centerIn: parent
                    text: "photo_library"; color: fo.ios.vidrio ? "#ffffff" : "#ff9f0a"
                    font { family: "Material Symbols Rounded"; pixelSize: parent.width * 0.6 }
                    font.variableAxes: { "FILL": 1 }
                }
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
                color: "#ffffff"; opacity: fo.ios.vidrio ? 0.4 : 0.58
                text: "No hay fotos en Imágenes"
                font { family: fo.ios.letra; weight: Font.Bold; pixelSize: Math.max(10, Math.round(Math.min(fo.height, 350) * 0.066)) }
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: fo.actual !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: Datos.fotoAbrir()
        }
    }

    // Carga la foto nueva en la capa de atras; cuando esta lista, se funde.
    function mostrar(ruta) {
        const atras = frenteA ? imgB : imgA;
        if (ruta === "") { imgA.source = ""; imgB.source = ""; return; }
        atras.source = "file://" + ruta;
    }
    onActualChanged: mostrar(actual)
    Component.onCompleted: { imgA.source = actual ? "file://" + actual : ""; }
}
