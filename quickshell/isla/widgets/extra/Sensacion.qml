import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Sensacion termica (P, M), como Apple: la que se siente en grande y por que difiere de la real.
// M suma la humedad con su barra y el punto de rocio.
Base {
    id: w
    rol: "surfaceContainer"
    readonly property var cl: Datos.clima
    readonly property int dif: cl ? cl.sensacion - cl.temp : 0
    readonly property string motivo: !cl ? "" : dif <= -2 ? (cl.viento >= 15 ? "Más fresco por el viento" : "Se siente más fresco")
                                              : dif >= 2 ? (cl.humedad >= 60 ? "Más cálido por la humedad" : "Se siente más cálido")
                                              : "Parecida a la real"

    Cabecera { b: w; x: w.margen; y: w.margen - 2; icono: "thermostat"; texto: "Sensación" }
    Column {
        x: w.margen; y: w.margen + 20
        Cifra { b: w; text: w.cl ? w.cl.sensacion + "°" : "—"; font.pixelSize: 50 }
        Letra { b: w; font.pixelSize: 15; text: w.cl ? "Real " + w.cl.temp + "°" : "" }
    }
    Letra {
        x: w.margen; anchors { bottom: parent.bottom; bottomMargin: w.margen - 4 }
        width: (w.tamano === "P" ? parent.width : 208) - 2 * w.margen; wrapMode: Text.WordWrap; maximumLineCount: 2
        b: w; fuerte: false; color: w.texto2; font.pixelSize: 13
        text: w.tamano === "P" && w.cl ? "Humedad " + w.cl.humedad + " %" : w.motivo
    }
    // ---- M: humedad ----
    Item {
        visible: w.tamano !== "P"
        x: 208; y: w.margen; width: parent.width - x - w.margen; height: parent.height - 2 * w.margen
        Cabecera { b: w; icono: "humidity_percentage"; texto: "Humedad" }
        Cifra { b: w; y: 22; text: w.cl ? w.cl.humedad + " %" : "—"; font.pixelSize: 40 }
        Item {
            y: 80; width: parent.width; height: 8
            Rectangle { anchors.fill: parent; radius: 4; color: w.pista }
            Rectangle { width: parent.width * (w.cl ? w.cl.humedad / 100 : 0); height: parent.height; radius: 4; color: w.esIos ? "#64d2ff" : w.acento }
        }
        Letra {
            anchors.bottom: parent.bottom; anchors.bottomMargin: -4
            width: parent.width; wrapMode: Text.WordWrap; maximumLineCount: 2
            b: w; fuerte: false; color: w.texto2; font.pixelSize: 13
            text: w.cl ? "Punto de rocío " + w.cl.rocio + "°" : ""
        }
    }
}
