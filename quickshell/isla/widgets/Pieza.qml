import QtQuick
import qs
import qs.widgets.estilos
import qs.widgets.ios as IOS
import qs.widgets.material as MAT
import qs.widgets.extra as EXTRA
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
    property string estilo: Catalogo.estiloDe(opciones, cfg.estilo)      // el del widget, o el de todos
    // Variantes propias del widget (claves de su entrada); sin ellas, las de todos.
    readonly property string iosMaterial: opciones.iosMaterial || cfg.iosMaterial || "vidrio"
    readonly property string iosAspecto: opciones.iosAspecto || cfg.iosAspecto || "oscuro"
    readonly property string semilla: opciones.materialSemilla || cfg.materialSemilla || "fondo"
    TemaIos { id: temaIos; material: p.iosMaterial; aspecto: p.iosAspecto }
    TemaMaterial { id: temaMat; semilla: p.semilla; pide: p.visto === "material" || p.estilo === "material" }
    property Item fondo: null
    // Vidrio iOS: el wallpaper con poco y con mucho desenfoque (ios/Fondos.qml), compartido.
    property Item vidrio: null
    property Item vidrioFuerte: null
    property real gx: 0
    property real gy: 0
    property bool interactivo: false
    property bool muestra: false         // galeria del modo edicion: Musica sin su caratula de verdad
    property var opciones: ({})          // la entrada del widget en menisco.json (esfera, ciudades...)
    signal quiereTeclado(bool si)
    readonly property var medida: Catalogo.medida(tamano)
    property real alto: 0                // >0: recortado junto al reproductor alto (Catalogo.recortes)
    width: medida.ancho; height: alto > 0 ? alto : medida.alto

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
        // Tamaños que solo existen en iOS (Musica P y A): esa cara en cualquier estilo.
        readonly property bool soloIos: !!(Catalogo.de(p.tipo) || {}).soloIos || !(Catalogo.de(p.tipo) || { tamanos: [] }).tamanos.includes(p.tamano)
        Velo {
            anchors.fill: parent
            visible: cara.est === "menisco" && p.tipo !== "reloj" && !cara.soloIos
            fondo: p.fondo; gx: p.gx; gy: p.gy
        }
        Loader {
            anchors.fill: parent
            active: cara.est !== ""
            sourceComponent: (cara.est === "ios" || cara.soloIos ? {
                reloj: iReloj, clima: iClima, calendario: iCalendario, musica: iMusica,
                rendimiento: iRendimiento, notas: iNotas, almacenamiento: iAlmacenamiento,
                temporizador: iTemporizador, fotos: iFotos
            } : cara.est === "material" ? {
                reloj: mReloj, clima: mClima, calendario: mCalendario, musica: mMusica,
                rendimiento: mRendimiento, notas: mNotas, almacenamiento: mAlmacenamiento
            } : {
                reloj: cReloj, clima: cClima, calendario: cCalendario, musica: cMusica,
                rendimiento: cRendimiento, notas: cNotas, almacenamiento: cAlmacenamiento
            })[p.tipo] || null
        }
        // Los nuevos (widgets/extra/): el mismo archivo en los tres estilos, se le dice cual.
        Loader {
            anchors.fill: parent
            readonly property string archivo: (Catalogo.de(p.tipo) || {}).archivo || ""
            active: !!archivo && cara.est !== ""
            source: active ? "extra/" + archivo + ".qml" : ""
            onLoaded: {
                item.est = Qt.binding(() => cara.est);
                item.tamano = Qt.binding(() => p.tamano);
                item.ios = temaIos;
                item.mat = temaMat;
                item.vidrio = Qt.binding(() => p.vidrio);
                item.gx = Qt.binding(() => p.gx);
                item.gy = Qt.binding(() => p.gy);
                item.interactivo = Qt.binding(() => p.interactivo);
                item.muestra = Qt.binding(() => p.muestra);
                item.opciones = Qt.binding(() => p.opciones);
                item.quiereTeclado.connect(si => p.quiereTeclado(si));
            }
        }
    }
    // ---- Menisco ----
    Component { id: cReloj; Reloj { tamano: p.tamano } }
    Component { id: cClima; Clima { tamano: p.tamano } }
    Component { id: cCalendario; Calendario { tamano: p.tamano } }
    Component { id: cMusica; Musica { tamano: p.tamano; muestra: p.muestra } }
    Component { id: cRendimiento; Rendimiento { tamano: p.tamano } }
    Component { id: cNotas; Notas { tamano: p.tamano; editable: p.interactivo; onQuiereTeclado: si => p.quiereTeclado(si) } }
    Component { id: cAlmacenamiento; Almacenamiento { tamano: p.tamano } }
    // ---- Material You ----
    Component { id: mReloj; MAT.Reloj { mat: temaMat; tamano: p.tamano } }
    Component { id: mClima; MAT.Clima { mat: temaMat; tamano: p.tamano } }
    Component { id: mCalendario; MAT.Calendario { mat: temaMat; tamano: p.tamano } }
    Component { id: mMusica; MAT.Musica { mat: temaMat; tamano: p.tamano; muestra: p.muestra } }
    Component { id: mRendimiento; MAT.Rendimiento { mat: temaMat; tamano: p.tamano } }
    Component { id: mNotas; MAT.Notas { mat: temaMat; tamano: p.tamano; editable: p.interactivo; onQuiereTeclado: si => p.quiereTeclado(si) } }
    Component { id: mAlmacenamiento; MAT.Almacenamiento { mat: temaMat; tamano: p.tamano } }
    // ---- iOS ----
    Component { id: iReloj; IOS.Reloj { ios: temaIos; esfera: p.opciones.esfera || ""; ciudades: p.opciones.ciudades || []; tamano: p.tamano; material: p.iosMaterial; fondo: p.vidrio; gx: p.gx; gy: p.gy } }
    Component { id: iClima; IOS.Clima { ios: temaIos; tamano: p.tamano; material: p.iosMaterial; fondo: p.vidrio; gx: p.gx; gy: p.gy } }
    Component { id: iCalendario; IOS.Calendario { ios: temaIos; tamano: p.tamano; material: p.iosMaterial; fondo: p.vidrio; gx: p.gx; gy: p.gy } }
    Component { id: iMusica; IOS.Musica { ios: temaIos; tamano: p.tamano; muestra: p.muestra; material: p.iosMaterial; fondo: p.vidrioFuerte; gx: p.gx; gy: p.gy } }
    Component { id: iRendimiento; IOS.Rendimiento { ios: temaIos; tamano: p.tamano; material: p.iosMaterial; fondo: p.vidrio; gx: p.gx; gy: p.gy } }
    Component { id: iNotas; IOS.Notas { ios: temaIos; tamano: p.tamano; material: p.iosMaterial; fondo: p.vidrio; gx: p.gx; gy: p.gy; editable: p.interactivo; onQuiereTeclado: si => p.quiereTeclado(si) } }
    Component { id: iTemporizador; IOS.Temporizador { ios: temaIos; tamano: p.tamano; material: p.iosMaterial; fondo: p.vidrio; gx: p.gx; gy: p.gy } }
    Component { id: iFotos; IOS.Fotos { ios: temaIos; tamano: p.tamano; material: p.iosMaterial; fondo: p.vidrio; gx: p.gx; gy: p.gy } }
    Component { id: iAlmacenamiento; IOS.Almacenamiento { ios: temaIos; tamano: p.tamano; material: p.iosMaterial; fondo: p.vidrio; gx: p.gx; gy: p.gy } }
}
