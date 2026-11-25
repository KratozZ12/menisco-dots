import QtQuick
import qs.widgets.estilos
import "Catalogo.js" as Catalogo

// Un widget puesto: la tarjeta (Velo; el reloj no lleva) con su contenido segun el tipo.
// fondo/gx/gy: el wallpaper desenfocado y donde cae esta pieza sobre el (para el Velo).
// interactivo: fuera del modo edicion, Musica y Notas reciben clics; en el modo edicion, nada.
Item {
    id: p
    property string tipo: "reloj"
    property string tamano: "M"
    property string estilo: "menisco"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    property bool interactivo: false
    signal quiereTeclado(bool si)
    readonly property var medida: Catalogo.medida(tamano)
    width: medida.ancho; height: medida.alto

    Velo {
        anchors.fill: parent
        visible: p.tipo !== "reloj"
        fondo: p.fondo; gx: p.gx; gy: p.gy
    }
    Loader {
        anchors.fill: parent
        enabled: p.interactivo
        sourceComponent: ({ reloj: cReloj, clima: cClima, calendario: cCalendario, musica: cMusica,
                            rendimiento: cRendimiento, notas: cNotas, almacenamiento: cAlmacenamiento })[p.tipo] || null
    }
    Component { id: cReloj; Reloj { tamano: p.tamano } }
    Component { id: cClima; Clima { tamano: p.tamano } }
    Component { id: cCalendario; Calendario { tamano: p.tamano } }
    Component { id: cMusica; Musica { tamano: p.tamano } }
    Component { id: cRendimiento; Rendimiento { tamano: p.tamano } }
    Component { id: cNotas; Notas { tamano: p.tamano; editable: p.interactivo; onQuiereTeclado: si => p.quiereTeclado(si) } }
    Component { id: cAlmacenamiento; Almacenamiento { tamano: p.tamano } }
}
