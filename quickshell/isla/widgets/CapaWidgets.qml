import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs
import qs.widgets.ios as IOS
import "Catalogo.js" as Catalogo

// Capa de widgets de escritorio. Por monitor, DOS ventanas (medidas a 1080p, escaladas con la pantalla):
//
//  - "menisco-widgets" (lo que se ve): capa Background con la regla place-within-backdrop de niri
//    (config.kdl), igual que el fondo de awww. niri dibuja las capas Bottom y Background normales UNA
//    VEZ POR ESCRITORIO, asi que se deslizaban con ellos y se repetian en la vista general; en el
//    backdrop estan quietas, como el dock. Se desvanecen mientras la vista general esta abierta.
//    Las capas del backdrop no reciben clics (niri las salta).
//  - "menisco-widgets-entrada" (lo que se pulsa): capa Bottom, transparente. Solo cubre Musica y Notas
//    (la mascara) y lleva una copia INVISIBLE de ellas: opacity 0 no quita los clics en Qt y la copia
//    mide igual, asi cada boton cae justo bajo el de la ventana visible. Las dos leen lo mismo (Mpris,
//    Datos.notas). Notas pide teclado mientras se escribe: ahi la copia se ve, porque el texto que
//    se teclea vive en ella. Si un escritorio se desliza en ese instante, esta ventana se mueve y la otra no.
// En modo juego, todo oculto.
Scope {
    id: capa
    required property var raiz
    readonly property var lista: Estilo.valor("widgets") || []

    Variants {
        model: Quickshell.screens
        Scope {
            id: m
            required property var modelData
            readonly property var mios: capa.lista.filter(w => w.monitor === modelData.name)
            readonly property var recortes: Catalogo.recortes(mios)
            readonly property var interactivas: mios.filter(w => (Catalogo.de(w.tipo) || {}).interactivo)
            readonly property bool hay: mios.length > 0 && !capa.raiz.modoJuego

            // La ventana visible se crea unos segundos despues de arrancar: dentro del backdrop las
            // capas se apilan por orden de creacion y awww-daemon (que arranca al mismo tiempo) pinta
            // un fondo opaco; si los widgets se crearan antes, quedarian debajo.
            property bool listo: false
            Timer { running: true; interval: 4000; onTriggered: m.listo = true }

            PanelWindow {
                id: ventana
                screen: m.modelData
                // Mientras la ventana aparece mide 0: sin esta guarda k = 0 y el lienzo mide 0/0 (NaN), y Qt
                // se cuelga en el hilo de dibujo (ShaderEffectSource duplica una textura de 0 px para siempre).
                readonly property real k: height > 0 ? height / 1080 : 1
                visible: m.hay && m.listo
                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                WlrLayershell.layer: WlrLayer.Background
                WlrLayershell.namespace: "menisco-widgets"
                mask: Region {}

                Item {
                    id: lienzo
                    width: Math.max(1, ventana.width / ventana.k); height: Math.max(1, ventana.height / ventana.k)
                    transform: Scale { xScale: ventana.k; yScale: ventana.k }
                    // Fuera durante la vista general: desvanecido rapido, y de vuelta un poco mas despacio.
                    opacity: Estilo.vistaGeneral ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: Estilo.t(Estilo.vistaGeneral ? 160 : 260); easing.type: Easing.OutCubic } }

                    // El wallpaper desenfocado, del que cada tarjeta Velo toma su trozo (no se ve solo).
                    Image {
                        id: fondoNitido
                        anchors.fill: parent
                        visible: false
                        source: Estilo.fondoPantalla ? "file://" + Estilo.fondoPantalla : ""
                        fillMode: Image.PreserveAspectCrop; sourceSize.width: 1280; asynchronous: true
                    }
                    // El desenfocado es VISIBLE y lo oculta "ocultador" (hideSource, la forma que documenta Qt).
                    // Con visible: false, ShaderEffectSource::updatePaintNode se quedaba en bucle en el hilo
                    // de dibujo al aparecer la ventana (atasco al 100 % de CPU; visto con eu-stack).
                    MultiEffect {
                        id: fondoBlur
                        anchors.fill: parent
                        visible: ventana.width > 0 && ventana.height > 0
                        source: fondoNitido
                        blurEnabled: true; blur: 1; blurMax: 32
                        saturation: 0.4
                    }

                    ShaderEffectSource { id: ocultador; sourceItem: fondoBlur; hideSource: true; width: 1; height: 1; opacity: 0.01; live: false }
                    // Vidrio iOS: el wallpaper a todo color con poco y con mucho desenfoque, solo con ese estilo.
                    Loader {
                        id: fondosIos
                        anchors.fill: parent
                        active: capa.lista.some(w => Catalogo.estiloDe(w, (Estilo.valor("widgetsEstilo") || {}).estilo) === "ios")
                        sourceComponent: IOS.Fondos { fuente: fondoNitido }
                    }

                    Repeater {
                        model: m.mios
                        delegate: Pieza {
                            required property var modelData
                            x: modelData.x; y: (m.recortes[modelData.id] || modelData).y
                            alto: (m.recortes[modelData.id] || { alto: 0 }).alto
                            tipo: modelData.tipo; tamano: modelData.tamano; opciones: modelData
                            fondo: fondoBlur; gx: x; gy: y
                            vidrio: fondosIos.item ? fondosIos.item.suave : null
                            vidrioFuerte: fondosIos.item ? fondosIos.item.fuerte : null
                            interactivo: false
                        }
                    }
                }
            }

            PanelWindow {
                id: entrada
                screen: m.modelData
                readonly property real k: height > 0 ? height / 1080 : 1
                property bool escribiendo: false
                visible: m.hay && m.interactivas.length > 0
                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                WlrLayershell.layer: WlrLayer.Bottom
                WlrLayershell.namespace: "menisco-widgets-entrada"
                WlrLayershell.keyboardFocus: escribiendo ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
                // Solo las piezas interactivas reciben clics; el resto deja pasar al escritorio.
                mask: Region { regions: zonas.instances }
                Variants {
                    id: zonas
                    model: m.interactivas
                    Region {
                        required property var modelData
                        readonly property var med: Catalogo.medida(modelData.tamano)
                        readonly property var rc: m.recortes[modelData.id] || null
                        x: modelData.x * entrada.k; y: (rc ? rc.y : modelData.y) * entrada.k
                        width: med.ancho * entrada.k; height: (rc ? rc.alto : med.alto) * entrada.k
                    }
                }

                Item {
                    width: Math.max(1, entrada.width / entrada.k); height: Math.max(1, entrada.height / entrada.k)
                    transform: Scale { xScale: entrada.k; yScale: entrada.k }
                    // Sin wallpaper desenfocado: la copia no se ve (opacity 0) y no lo necesita.
                    Item { id: sinFondo; width: 1; height: 1 }
                    Repeater {
                        model: m.interactivas
                        delegate: Pieza {
                            required property var modelData
                            x: modelData.x; y: (m.recortes[modelData.id] || modelData).y
                            alto: (m.recortes[modelData.id] || { alto: 0 }).alto
                            tipo: modelData.tipo; tamano: modelData.tamano; opciones: modelData
                            fondo: sinFondo; gx: x; gy: y
                            interactivo: true
                            opacity: (modelData.tipo === "notas" || modelData.tipo === "gota") && entrada.escribiendo ? 1 : 0
                            onQuiereTeclado: si => entrada.escribiendo = si
                        }
                    }
                }
            }
        }
    }
}
