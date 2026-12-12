import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Clima Material You vivo (maqueta aprobada). La forma depende del tiempo: sol intenso con sol,
// sol con nubes y sol, nube si esta nublado, galleta de 6 con lluvia, flor con nieve, estallido
// con tormenta, galleta de 12 de noche despejada. Al cambiar el tiempo, la forma se transforma.
// P: la forma en tertiaryContainer con icono y grados. M: tarjeta en tertiaryContainer con la
// forma en tertiary, ciudad, grados enormes y las horas cada una en su forma. G: M + los dias.
Item {
    id: c
    property var mat: Material.base
    property string tamano: "M"
    readonly property var cl: Datos.clima
    readonly property var k: c.mat.r
    readonly property real m: Material.margen
    readonly property string grados: cl ? Math.round(cl.temp) + "°" : "—"
    readonly property string icono: cl ? Datos.iconoClima(cl.codigo, cl.noche) : "cloud"
    function formaDe(ic) {
        return ({ sunny: "solIntenso", partly_cloudy_day: "sol", clear_night: "galleta12", partly_cloudy_night: "galleta9",
                  cloud: "nube", foggy: "pildora", rainy: "galleta6", weather_snowy: "flor", thunderstorm: "estallido" })[ic] || "nube";
    }
    // Transformacion al cambiar el tiempo: de la forma anterior a la nueva
    property string formaVieja: formaDe(icono)
    property string formaNueva: formaDe(icono)
    property real t: 1
    onIconoChanged: { formaVieja = formaNueva; formaNueva = formaDe(icono); t = 0; llegar.restart(); }
    NumberAnimation { id: llegar; target: c; property: "t"; to: 1; duration: Estilo.t(900); easing.type: Easing.InOutCubic }

    // ---- P ----
    Forma {
        visible: c.tamano === "P"
        anchors.fill: parent
        forma: c.formaVieja; otra: c.formaNueva; t: c.t
        color: c.k.tertiaryContainer
        Column {
            anchors.centerIn: parent
            Simbolo { anchors.horizontalCenter: parent.horizontalCenter; text: c.icono; color: c.k.onTertiaryContainer; font.pixelSize: 28 }
            Cifra { anchors.horizontalCenter: parent.horizontalCenter; text: c.grados; color: c.k.onTertiaryContainer; font.pixelSize: 64 }
        }
    }
    // ---- M y G ----
    Tarjeta {
mat: c.mat

        visible: c.tamano !== "P"
        anchors.fill: parent
        fondo: c.k.tertiaryContainer
        Forma {
            x: c.m; y: (208 - height) / 2; width: 152; height: 152
            forma: c.formaVieja; otra: c.formaNueva; t: c.t
            color: c.k.tertiary
            Simbolo { anchors.centerIn: parent; text: c.icono; color: c.k.onTertiary; font.pixelSize: 56 }
        }
        Column {
            x: 190; y: 20
            Texto { text: c.cl ? c.cl.ciudad : "Clima"; color: c.k.onTertiaryContainer; font.pixelSize: 19; font.weight: Font.Bold }
            Cifra { text: c.grados; color: c.k.onTertiaryContainer; font.pixelSize: 80; topPadding: -6; bottomPadding: -4 }
            Row {
                spacing: 8
                Repeater {
                    model: c.cl ? c.cl.horas.slice(0, 3) : []
                    delegate: Forma {
                        required property var modelData
                        required property int index
                        width: 64; height: 64
                        forma: ["galleta4", "circulo", "galleta4"][index]
                        color: index === 0 ? c.k.tertiary : Qt.alpha(c.k.onTertiaryContainer, 0.16)
                        Column {
                            anchors.centerIn: parent
                            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? "Ahora" : modelData.h.split(":")[0]; color: index === 0 ? c.k.onTertiary : c.k.onTertiaryContainer; font.pixelSize: 12 }
                            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(modelData.t) + "°"; color: index === 0 ? c.k.onTertiary : c.k.onTertiaryContainer; font.pixelSize: 17; font.weight: Font.Bold }
                        }
                    }
                }
            }
        }
        // G: los dias, cada icono en su forma
        Rectangle {
            visible: c.tamano === "G"
            x: c.m; y: 214; width: parent.width - 2 * c.m; height: parent.height - y - c.m
            radius: Material.radioInterior; color: Qt.alpha(c.k.onTertiaryContainer, 0.08)
            Column {
                anchors { fill: parent; margins: 14 }
                Repeater {
                    model: c.cl ? c.cl.dias : []
                    delegate: Item {
                        required property var modelData
                        width: parent.width; height: 58
                        Texto { anchors.verticalCenter: parent.verticalCenter; text: modelData.nombre; color: c.k.onTertiaryContainer; font.pixelSize: 18; font.weight: Font.Bold }
                        Forma {
                            x: parent.width - 170; anchors.verticalCenter: parent.verticalCenter; width: 44; height: 44
                            forma: c.formaDe(Datos.iconoClima(modelData.codigo, false)); color: c.k.tertiary
                            Simbolo { anchors.centerIn: parent; text: Datos.iconoClima(modelData.codigo, false); color: c.k.onTertiary; font.pixelSize: 20 }
                        }
                        Cifra { x: parent.width - 108; anchors.verticalCenter: parent.verticalCenter; text: modelData.max + "°"; color: c.k.onTertiaryContainer; font.pixelSize: 24 }
                        Texto { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: modelData.min + "°"; color: Qt.alpha(c.k.onTertiaryContainer, 0.7); font.pixelSize: 18 }
                    }
                }
            }
        }
    }
    component Texto: Text {
        color: c.mat.r.onSurface
        font { family: Material.letra; pixelSize: 16 }
    }
    component Cifra: Text {
        font { family: Material.letra; pixelSize: 60 }
        font.variableAxes: { "wght": 800, "wdth": 125 }
    }
    component Simbolo: Text {
        font { family: "Material Symbols Rounded"; pixelSize: 24 }
        font.variableAxes: { "FILL": 1, "wght": 600, "opsz": 24 }
        renderType: Text.NativeRendering
    }
}
