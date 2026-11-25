import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs
import "Catalogo.js" as Catalogo

// Capa de widgets de escritorio: una ventana por monitor en la capa Bottom (sobre el wallpaper,
// bajo las ventanas). Medidas a 1080p, escaladas con la pantalla. Solo Musica y Notas reciben el
// cursor (la mascara cubre solo esas); Notas pide teclado mientras se escribe. En modo juego, oculta.
Scope {
    id: capa
    required property var raiz
    readonly property var lista: Estilo.valor("widgets") || []

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: ventana
            required property var modelData
            screen: modelData
            readonly property real k: height / 1080
            readonly property var mios: capa.lista.filter(w => w.monitor === modelData.name)
            property bool escribiendo: false
            visible: mios.length > 0 && !capa.raiz.modoJuego
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "menisco-widgets"
            WlrLayershell.keyboardFocus: escribiendo ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            // Solo las piezas interactivas reciben clics; el resto deja pasar al escritorio.
            mask: Region { regions: zonas.instances }
            Variants {
                id: zonas
                model: ventana.mios.filter(w => (Catalogo.de(w.tipo) || {}).interactivo)
                Region {
                    required property var modelData
                    readonly property var med: Catalogo.medida(modelData.tamano)
                    x: modelData.x * ventana.k; y: modelData.y * ventana.k
                    width: med.ancho * ventana.k; height: med.alto * ventana.k
                }
            }

            Item {
                id: lienzo
                width: ventana.width / ventana.k; height: ventana.height / ventana.k
                transform: Scale { xScale: ventana.k; yScale: ventana.k }

                // El wallpaper desenfocado, del que cada tarjeta Velo toma su trozo (no se ve solo).
                Image {
                    id: fondoNitido
                    anchors.fill: parent
                    visible: false
                    source: Estilo.fondoPantalla ? "file://" + Estilo.fondoPantalla : ""
                    fillMode: Image.PreserveAspectCrop; sourceSize.width: 1280; asynchronous: true
                }
                MultiEffect {           // invisible: las tarjetas lo leen con ShaderEffectSource
                    id: fondoBlur
                    anchors.fill: parent
                    visible: false
                    source: fondoNitido
                    blurEnabled: true; blur: 1; blurMax: 32
                    saturation: 0.4
                }

                Repeater {
                    model: ventana.mios
                    delegate: Pieza {
                        required property var modelData
                        x: modelData.x; y: modelData.y
                        tipo: modelData.tipo; tamano: modelData.tamano
                        fondo: fondoBlur; gx: x; gy: y
                        interactivo: true
                        onQuiereTeclado: si => ventana.escribiendo = si
                    }
                }
            }
        }
    }
}
