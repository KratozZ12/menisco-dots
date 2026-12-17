import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos

// Cuenta regresiva (P, M): dias hasta una fecha. Se elige en la capsula del modo edicion
// (claves "cuentaFecha" dd/mm[/aaaa] y "cuentaNombre" del widget); sin ella, Navidad.
// Sin año, la proxima vez que llega esa fecha.
Base {
    id: w
    rol: "tertiaryContainer"
    acentoIos: ios.rojo
    readonly property string nombre: opciones.cuentaNombre || (opciones.cuentaFecha ? "Cuenta regresiva" : "Navidad")
    readonly property date meta: {
        const hoy = Datos.ahora;
        const m = /^(\d{1,2})\/(\d{1,2})(?:\/(\d{4}))?$/.exec(opciones.cuentaFecha || "25/12");
        if (!m) return new Date(hoy.getFullYear(), 11, 25);
        let f = new Date(m[3] ? +m[3] : hoy.getFullYear(), +m[2] - 1, +m[1]);
        if (!m[3] && f < new Date(hoy.getFullYear(), hoy.getMonth(), hoy.getDate())) f = new Date(hoy.getFullYear() + 1, +m[2] - 1, +m[1]);
        return f;
    }
    readonly property int dias: Math.round((meta - new Date(Datos.ahora.getFullYear(), Datos.ahora.getMonth(), Datos.ahora.getDate())) / 86400000)
    readonly property string fecha: Datos.dias[meta.getDay()].toLowerCase() + " " + meta.getDate() + " " + Datos.meses[meta.getMonth()].slice(0, 3)

    Cabecera { b: w; x: w.margen; y: w.margen - 2; icono: "event"; texto: w.nombre; color: w.esIos ? w.acento : w.texto2 }
    Column {
        x: w.margen; anchors.bottom: parent.bottom; anchors.bottomMargin: w.margen - 6
        Cifra { b: w; text: Math.abs(w.dias); font.pixelSize: w.tamano === "P" ? 72 : 84; lineHeight: 0.9 }
        Letra { b: w; font.pixelSize: 16; text: w.dias === 0 ? "¡Es hoy!" : w.dias > 0 ? (w.dias === 1 ? "día" : "días") : (w.dias === -1 ? "día desde" : "días desde") }
        Letra { b: w; fuerte: false; color: w.texto2; font.pixelSize: 13; text: w.fecha }
    }
    // M: el año como puntos, uno por semana, marcados los que ya pasaron
    Grid {
        visible: w.tamano !== "P"
        anchors { right: parent.right; rightMargin: w.margen; verticalCenter: parent.verticalCenter; verticalCenterOffset: 8 }
        columns: 9; spacing: 7
        readonly property int semanas: Math.max(1, Math.min(54, Math.ceil(w.dias / 7)))
        Repeater {
            model: 54
            Rectangle {
                required property int index
                width: 11; height: 11; radius: 5.5
                color: index < parent.semanas ? (index === 0 ? w.acento : w.pista) : "transparent"
                border.width: index < parent.semanas ? 0 : 1; border.color: Qt.alpha(w.texto, 0.15)
            }
        }
    }
}
