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
            // Mientras la ventana aparece mide 0: sin esta guarda k = 0 y el lienzo mide 0/0 (NaN), y Qt
            // se cuelga en el hilo de dibujo (ShaderEffectSource duplica una textura de 0 px para siempre).
            readonly property real k: height > 0 ? height / 1080 : 1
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
                width: Math.max(1, ventana.width / ventana.k); height: Math.max(1, ventana.height / ventana.k)
                transform: Scale { xScale: ventana.k; yScale: ventana.k }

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
