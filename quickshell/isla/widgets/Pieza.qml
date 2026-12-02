import QtQuick
import qs
import qs.widgets.estilos
import qs.widgets.ios as IOS
import qs.widgets.material as MAT
import "Catalogo.js" as Catalogo

// Un widget puesto, en el estilo elegido (clave widgetsEstilo de menisco.json):
//   menisco: tarjeta Velo (el reloj no lleva) + contenido de widgets/
//   ios:     widgets/ios/ (cada uno trae su tarjeta: vidrio o solido)
//   material: widgets/material/ (roles de color de Material Color Utilities, estilos/Material.qml)
// Al cambiar de estilo, fundido cruzado de 200 ms (las dos caras a la vez, solo durante el cambio).
// fondo/gx/gy: el wallpaper desenfocado y donde cae esta pieza sobre el.
// interactivo: fuera del modo edicion, Musica y Notas reciben clics; en el modo edicion, nada.
Item {
    id: p
    property string tipo: "reloj"
    property string tamano: "M"
    readonly property var cfg: Estilo.valor("widgetsEstilo") || ({})
    property string estilo: ["ios", "material"].includes(cfg.estilo) ? cfg.estilo : "menisco"
    readonly property string iosMaterial: cfg.iosMaterial || "vidrio"
    property Item fondo: null
    property real gx: 0
    property real gy: 0
    property bool interactivo: false
    signal quiereTeclado(bool si)
    readonly property var medida: Catalogo.medida(tamano)
    width: medida.ancho; height: medida.alto

    // Fundido: "visto" es la cara de ahora; "viejo", la que se va mientras t < 1.
    property string visto: estilo
    property string viejo: ""
    property real t: 1
    onEstiloChanged: { viejo = visto; visto = estilo; t = 0; fundido.restart(); }
    NumberAnimation { id: fundido; target: p; property: "t"; from: 0; to: 1; duration: Estilo.t(200); easing.type: Easing.InOutQuad; onFinished: p.viejo = "" }

    Cara { anchors.fill: parent; est: p.viejo; opacity: 1 - p.t; visible: p.viejo !== "" && p.t < 1; enabled: false }
    Cara { anchors.fill: parent; est: p.visto; opacity: p.t; enabled: p.interactivo }

    component Cara: Item {
        id: cara
        property string est: "menisco"
        Velo {
            anchors.fill: parent
            visible: cara.est === "menisco" && p.tipo !== "reloj"
            fondo: p.fondo; gx: p.gx; gy: p.gy
        }
        Loader {
            anchors.fill: parent
            active: cara.est !== ""
            sourceComponent: (cara.est === "ios" ? {
                reloj: iReloj, clima: iClima, calendario: iCalendario, musica: iMusica,
                rendimiento: iRendimiento, notas: iNotas, almacenamiento: iAlmacenamiento
            } : cara.est === "material" ? {
                reloj: mReloj, clima: mClima, calendario: mCalendario, musica: mMusica,
                rendimiento: mRendimiento, notas: mNotas, almacenamiento: mAlmacenamiento
            } : {
                reloj: cReloj, clima: cClima, calendario: cCalendario, musica: cMusica,
                rendimiento: cRendimiento, notas: cNotas, almacenamiento: cAlmacenamiento
            })[p.tipo] || null
        }
    }
    // ---- Menisco ----
    Component { id: cReloj; Reloj { tamano: p.tamano } }
    Component { id: cClima; Clima { tamano: p.tamano } }
    Component { id: cCalendario; Calendario { tamano: p.tamano } }
    Component { id: cMusica; Musica { tamano: p.tamano } }
    Component { id: cRendimiento; Rendimiento { tamano: p.tamano } }
    Component { id: cNotas; Notas { tamano: p.tamano; editable: p.interactivo; onQuiereTeclado: si => p.quiereTeclado(si) } }
    Component { id: cAlmacenamiento; Almacenamiento { tamano: p.tamano } }
    // ---- Material You ----
    Component { id: mReloj; MAT.Reloj { tamano: p.tamano } }
    Component { id: mClima; MAT.Clima { tamano: p.tamano } }
    Component { id: mCalendario; MAT.Calendario { tamano: p.tamano } }
    Component { id: mMusica; MAT.Musica { tamano: p.tamano } }
    Component { id: mRendimiento; MAT.Rendimiento { tamano: p.tamano } }
    Component { id: mNotas; MAT.Notas { tamano: p.tamano; editable: p.interactivo; onQuiereTeclado: si => p.quiereTeclado(si) } }
    Component { id: mAlmacenamiento; MAT.Almacenamiento { tamano: p.tamano } }
    // ---- iOS ----
    Component { id: iReloj; IOS.Reloj { tamano: p.tamano; material: p.iosMaterial; fondo: p.fondo; gx: p.gx; gy: p.gy } }
    Component { id: iClima; IOS.Clima { tamano: p.tamano; material: p.iosMaterial; fondo: p.fondo; gx: p.gx; gy: p.gy } }
    Component { id: iCalendario; IOS.Calendario { tamano: p.tamano; material: p.iosMaterial; fondo: p.fondo; gx: p.gx; gy: p.gy } }
    Component { id: iMusica; IOS.Musica { tamano: p.tamano; material: p.iosMaterial; fondo: p.fondo; gx: p.gx; gy: p.gy } }
    Component { id: iRendimiento; IOS.Rendimiento { tamano: p.tamano; material: p.iosMaterial; fondo: p.fondo; gx: p.gx; gy: p.gy } }
    Component { id: iNotas; IOS.Notas { tamano: p.tamano; material: p.iosMaterial; fondo: p.fondo; gx: p.gx; gy: p.gy; editable: p.interactivo; onQuiereTeclado: si => p.quiereTeclado(si) } }
    Component { id: iAlmacenamiento; IOS.Almacenamiento { tamano: p.tamano; material: p.iosMaterial; fondo: p.fondo; gx: p.gx; gy: p.gy } }
}
