import QtQuick
import Quickshell
import qs
import qs.widgets
import qs.widgets.estilos

// Tiempo de uso (M, G): cuanto se uso cada app hoy, sin contar los ratos inactivos (Datos.uso).
// Una barra apilada con las tres que mas y el resto; G suma la lista con iconos y su barra.
Base {
    id: w
    rol: "surfaceContainer"
    readonly property var lista: muestra && !Datos.usoLista.length
        ? [{ nombre: "Helium", seg: 9000, icono: "helium" }, { nombre: "Steam", seg: 6300, icono: "steam" }, { nombre: "kitty", seg: 4200, icono: "kitty" }, { nombre: "Otras", seg: 4620, icono: "" }]
        : Datos.usoLista
    readonly property int total: lista.reduce((s, x) => s + x.seg, 0)
    // Las tres primeras y "Otras" con el resto
    readonly property var grupos: {
        const g = lista.slice(0, 3);
        const resto = lista.slice(3).reduce((s, x) => s + x.seg, 0);
        if (resto > 0) g.push({ nombre: "Otras", seg: resto, icono: "" });
        return g;
    }
    readonly property var tonos: esIos ? ["#0a84ff", "#30d158", "#ff9f0a", ios.gris]
                                : material ? [r.primary, r.tertiary, r.secondary, Qt.alpha(r.onSurface, 0.3)]
                                : [Menisco.acento, Qt.lighter(Menisco.acento, 1.5), Menisco.ambar, Qt.rgba(1, 1, 1, 0.3)]

    Cabecera { b: w; x: w.margen; y: w.margen - 2; icono: "hourglass_top"; texto: "Tiempo de uso" }
    Cifra { b: w; x: w.margen; y: w.margen + 18; text: w.total ? Datos.duracion(w.total) : "0 min"; font.pixelSize: w.tamano === "G" ? 44 : 38 }
    Letra { b: w; fuerte: false; color: w.texto3; font.pixelSize: 12; anchors { right: parent.right; rightMargin: w.margen } y: w.margen; text: "Hoy" }
    // Barra apilada
    Row {
        id: pila
        x: w.margen; y: w.margen + (w.tamano === "G" ? 80 : 72); width: parent.width - 2 * w.margen; height: 12
        spacing: 2
        Repeater {
            model: w.grupos
            Rectangle {
                required property var modelData
                required property int index
                width: Math.max(4, (pila.width - (w.grupos.length - 1) * 2) * modelData.seg / Math.max(1, w.total)); height: pila.height
                radius: index === 0 || index === w.grupos.length - 1 ? 6 : 2
                color: w.tonos[index]
            }
        }
        Rectangle { visible: !w.total; width: pila.width; height: pila.height; radius: 6; color: w.pista }
    }
    // M: leyenda en una fila
    Flow {
        visible: w.tamano === "M"
        x: w.margen; y: pila.y + 26; width: parent.width - 2 * w.margen
        spacing: 14
        Repeater {
            model: w.grupos
            Row {
                required property var modelData
                required property int index
                spacing: 6
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: w.tonos[index] }
                Letra { b: w; font.pixelSize: 13; text: modelData.nombre }
                Letra { b: w; fuerte: false; font.pixelSize: 13; color: w.texto2; text: Datos.duracionCorta(modelData.seg) }
            }
        }
    }
    Letra { visible: !w.total; x: w.margen; y: pila.y + 26; b: w; fuerte: false; color: w.texto2; font.pixelSize: 13; text: "Se empieza a contar desde ahora" }
    // G: lista con iconos
    Column {
        visible: w.tamano === "G"
        x: w.margen; y: pila.y + 30; width: parent.width - 2 * w.margen
        spacing: 12
        Repeater {
            model: w.lista.slice(0, 6)
            Item {
                required property var modelData
                required property int index
                width: parent.width; height: 36
                Image {
                    id: ic
                    width: 30; height: 30; anchors.verticalCenter: parent.verticalCenter
                    source: modelData.icono ? Quickshell.iconPath(modelData.icono, "application-x-executable") : ""
                    sourceSize: Qt.size(60, 60)
                }
                Letra { b: w; x: 42; y: 0; font.pixelSize: 14; text: modelData.nombre; width: parent.width - 140; elide: Text.ElideRight }
                Letra { b: w; fuerte: false; anchors.right: parent.right; y: 0; font.pixelSize: 13; color: w.texto2; text: Datos.duracionCorta(modelData.seg) }
                Rectangle { x: 42; y: 24; width: parent.width - 42; height: 5; radius: 2.5; color: w.pista }
                Rectangle { x: 42; y: 24; width: (parent.width - 42) * modelData.seg / Math.max(1, w.lista[0].seg); height: 5; radius: 2.5; color: w.tonos[Math.min(3, index)] }
            }
        }
    }
}
