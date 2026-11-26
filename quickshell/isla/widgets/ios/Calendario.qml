import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Calendario iOS (maqueta aprobada, como el widget de Calendario de Apple).
// P: dia de la semana en mayusculas pequeñas (rojo en solido), el numero grande y fino y
// "Sin más eventos hoy". M: P a la izquierda y el mes a la derecha. G: el mes en grande.
// El mes: letras de la semana, numeros en seminegrita, los dias pasados atenuados y hoy en un
// circulo relleno (blanco con numero oscuro en vidrio, rojo con numero blanco en solido).
Item {
    id: ca
    property string tamano: "P"
    property string material: "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    readonly property date f: Datos.ahora
    readonly property real m: Ios.margen
    readonly property bool solido: material === "solido"
    readonly property int inicio: Datos.semanaLunes ? 1 : 0
    readonly property var letras: [0, 1, 2, 3, 4, 5, 6].map(i => Datos.letrasDia[(i + inicio) % 7])
    readonly property var mes: {
        const primero = new Date(f.getFullYear(), f.getMonth(), 1);
        const ini = (primero.getDay() - inicio + 7) % 7;
        const dias = new Date(f.getFullYear(), f.getMonth() + 1, 0).getDate();
        const l = [];
        for (let i = 0; i < ini; i++) l.push(0);
        for (let d = 1; d <= dias; d++) l.push(d);
        return l;
    }

    Tarjeta {
        anchors.fill: parent
        material: ca.material; fondo: ca.fondo; gx: ca.gx; gy: ca.gy

        // ---- P y la mitad izquierda de M ----
        Item {
            visible: ca.tamano !== "G"
            x: ca.m + 1; y: ca.m; width: 170; height: parent.height - 2 * ca.m
            Text { text: Datos.dias[ca.f.getDay()].toUpperCase(); color: ca.solido ? Ios.rojo : Ios.texto2; font { family: Ios.letra; pixelSize: 14; weight: Font.DemiBold; letterSpacing: 0.3 } }
            Text { y: 14; text: ca.f.getDate(); color: Ios.texto; font { family: Ios.letra; pixelSize: 58; weight: Font.Light } }
            Text { anchors.bottom: parent.bottom; text: "Sin más eventos hoy"; color: ca.solido ? Ios.gris : Ios.texto2; font { family: Ios.letra; pixelSize: 16; weight: Font.DemiBold } }
        }
        // ---- El mes: en M a la derecha, en G en grande ----
        Column {
            visible: ca.tamano !== "P"
            x: ca.tamano === "G" ? ca.m + 4 : 214
            y: ca.m
            width: ca.tamano === "G" ? parent.width - 2 * ca.m - 8 : parent.width - x - ca.m
            readonly property real k: ca.tamano === "G" ? 1.55 : 1
            spacing: 6 * k
            Text { text: Datos.meses[ca.f.getMonth()].toUpperCase(); color: ca.solido ? Ios.rojo : Ios.texto2; font { family: Ios.letra; pixelSize: Math.round(14 * parent.k); weight: Font.DemiBold; letterSpacing: 0.3 } }
            Grid {
                id: rej
                columns: 7; rowSpacing: 4 * parent.k
                width: parent.width
                readonly property real celda: width / 7
                Repeater {
                    model: ca.letras
                    Text { required property string modelData; width: rej.celda; horizontalAlignment: Text.AlignHCenter; text: modelData; color: ca.solido ? Ios.gris : Ios.texto2; font { family: Ios.letra; pixelSize: Math.round(13 * rej.parent.k); weight: Font.DemiBold } }
                }
                Repeater {
                    model: ca.mes
                    delegate: Item {
                        required property int modelData
                        readonly property bool hoy: modelData === ca.f.getDate()
                        width: rej.celda; height: Math.round(19 * rej.parent.k)
                        Rectangle {
                            visible: parent.hoy
                            anchors.centerIn: parent
                            width: parent.height + 2; height: width; radius: width / 2
                            color: ca.solido ? Ios.rojo : "#ffffff"
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: parent.modelData > 0
                            text: parent.modelData
                            color: parent.hoy ? (ca.solido ? "#ffffff" : Ios.hoyVidrioTexto) : Ios.texto
                            opacity: !parent.hoy && parent.modelData < ca.f.getDate() ? 0.55 : 1
                            font { family: Ios.letra; pixelSize: Math.round(13 * rej.parent.k); weight: Font.DemiBold }
                        }
                    }
                }
            }
            Text { visible: ca.tamano === "G"; topPadding: 8; text: "Sin más eventos este mes"; color: ca.solido ? Ios.gris : Ios.texto2; font { family: Ios.letra; pixelSize: 16; weight: Font.DemiBold } }
        }
    }
}
