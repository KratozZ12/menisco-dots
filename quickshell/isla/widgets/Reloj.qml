import QtQuick
import QtQuick.Effects
import qs
import qs.widgets.estilos

// Reloj (estilo Menisco): sin tarjeta, texto sobre el fondo con sombra suave (0 2 28, negro 45 %).
// G: rotulo "MIÉRCOLES · CIUDAD", hora enorme, "25 de noviembre" (el 25 en Serif con el acento) y la
// tira de la semana con hoy marcado por un aro de acento. M: hora + fecha. P: "MIÉ 25" + hora.
Item {
    id: r
    property string tamano: "M"
    readonly property date f: Datos.ahora
    readonly property string ciudad: Datos.clima ? Datos.clima.ciudad : ""

    Item {
        id: contenido
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true; shadowColor: Qt.rgba(0, 0, 0, 0.45)
            shadowBlur: 1; blurMax: 28; shadowVerticalOffset: 2
        }

        // ---- G ----
        Column {
            visible: r.tamano === "G"
            x: 4; y: 8
            spacing: 0
            Rotulo { text: Datos.dias[r.f.getDay()] + (r.ciudad ? "  ·  " + r.ciudad : ""); tenue: false }
            Text {
                text: Datos.hora(r.f)
                color: Menisco.texto
                font { family: Estilo.fuenteSans; pixelSize: 176; letterSpacing: -9; weight: Font.Light }
                topPadding: -6; bottomPadding: -18
            }
            Fecha { tam: 26; numero: 46 }
            Item { width: 1; height: 26 }
            Semana {}
        }

        // ---- M ----
        Column {
            visible: r.tamano === "M"
            x: 4; anchors.verticalCenter: parent.verticalCenter
            Text {
                text: Datos.hora(r.f)
                color: Menisco.texto
                font { family: Estilo.fuenteSans; pixelSize: 112; letterSpacing: -5; weight: Font.Light }
                bottomPadding: -10
            }
            Fecha { tam: 19; numero: 32 }
        }

        // ---- P ----
        Column {
            visible: r.tamano === "P"
            x: 4; anchors.verticalCenter: parent.verticalCenter
            Row {
                spacing: 8
                Rotulo { text: Datos.diasCortos[r.f.getDay()]; tenue: false; anchors.baseline: numP.baseline }
                Text { id: numP; text: r.f.getDate(); color: Menisco.acento; font { family: Estilo.fuenteSerif; pixelSize: 22 } }
            }
            Text {
                text: Datos.hora(r.f)
                color: Menisco.texto
                font { family: Estilo.fuenteSans; pixelSize: 64; letterSpacing: -2.5; weight: Font.Light }
            }
        }
    }

    // "25 de noviembre": el numero en Serif con el acento.
    component Fecha: Row {
        property int tam: 20
        property int numero: 32
        spacing: 8
        Text { id: n; text: r.f.getDate(); color: Menisco.acento; font { family: Estilo.fuenteSerif; pixelSize: parent.numero } }
        Text {
            anchors.baseline: n.baseline
            text: "de " + Datos.meses[r.f.getMonth()]
            color: Menisco.texto
            font { family: Estilo.fuenteSans; pixelSize: parent.tam; weight: Font.Light }
        }
    }
    // Tira de la semana: letra arriba, numero abajo; hoy con aro de acento de 1.5 px.
    component Semana: Row {
        spacing: 6
        readonly property var dias: {
            const hoy = new Date(r.f.getFullYear(), r.f.getMonth(), r.f.getDate());
            const ini = (hoy.getDay() - (Datos.semanaLunes ? 1 : 0) + 7) % 7;
            return [0, 1, 2, 3, 4, 5, 6].map(i => new Date(hoy.getFullYear(), hoy.getMonth(), hoy.getDate() - ini + i));
        }
        Repeater {
            model: parent.dias
            delegate: Rectangle {
                required property var modelData
                readonly property bool hoy: modelData.getDate() === r.f.getDate() && modelData.getMonth() === r.f.getMonth()
                readonly property bool pasado: modelData < new Date(r.f.getFullYear(), r.f.getMonth(), r.f.getDate())
                width: 40; height: 52; radius: 20
                color: "transparent"
                border.width: hoy ? 1.5 : 0; border.color: Menisco.acento
                Column {
                    anchors.centerIn: parent; spacing: 4
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Datos.letrasDia[modelData.getDay()]; color: Menisco.texto3; font { family: Estilo.fuenteMono; pixelSize: 10 } }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.getDate(); color: parent.parent.pasado ? Menisco.texto2 : Menisco.texto; font { family: Estilo.fuenteSans; pixelSize: 15 } }
                }
            }
        }
    }
}
