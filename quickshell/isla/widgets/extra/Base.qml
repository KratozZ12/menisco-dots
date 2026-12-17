import QtQuick
import qs
import qs.widgets
import qs.widgets.estilos
import qs.widgets.ios as IOS
import qs.widgets.material as MAT

// Base de los widgets nuevos (clima detallado y los propios de Menisco): uno solo por widget para
// los tres estilos. Pone la tarjeta de cada estilo (Velo · vidrio iOS · Material) y da los tokens
// con los que se dibuja el contenido, para que la misma maqueta se vea bien en los tres.
// La fórmula es la de jaxparrow07/liquidglass-kde-widgets: el vidrio es el fondo, nada opaco
// encima, una sola cosa a la vista, medidas proporcionales al lado.
Item {
    id: b
    // Lo pone Pieza.qml
    property string est: "menisco"           // menisco | ios | material
    property var ios: Ios.base
    property var mat: Material.base
    property string tamano: "P"
    property Item vidrio: null                // wallpaper para el vidrio iOS
    property real gx: 0
    property real gy: 0
    property bool interactivo: false
    property bool muestra: false              // galeria del modo edicion
    property var opciones: ({})
    signal quiereTeclado(bool si)

    // Rol de Material para la tarjeta (surfaceContainer, primaryContainer, secondaryContainer,
    // tertiaryContainer); el texto va en su "on".
    property string rol: "surfaceContainer"

    readonly property bool menisco: est === "menisco"
    readonly property bool esIos: est === "ios"
    readonly property bool material: est === "material"
    readonly property var r: mat.r
    readonly property string rolTexto: rol === "surfaceContainer" ? "onSurface" : "on" + rol[0].toUpperCase() + rol.slice(1)

    // ---- Tokens ----
    readonly property color texto: esIos ? ios.texto : material ? r[rolTexto] : Menisco.texto
    readonly property color texto2: esIos ? ios.texto2 : material ? Qt.alpha(r[rolTexto], 0.75) : Menisco.texto2
    readonly property color texto3: esIos ? ios.texto3 : material ? Qt.alpha(r[rolTexto], 0.55) : Menisco.texto3
    readonly property color pista: esIos ? (ios.vidrio ? ios.pistaVidrio : ios.pistaSolido) : material ? Qt.alpha(r[rolTexto], 0.18) : Qt.rgba(1, 1, 1, 0.14)
    // Acento: el del tema (Menisco), primary (Material) o el que pida el widget en iOS (Apple usa colores de sistema).
    property color acentoIos: ios.texto
    readonly property color acento: esIos ? acentoIos : material ? r.primary : Menisco.acento
    readonly property color sobreAcento: material ? r.onPrimary : esIos ? (ios.claro ? "#ffffff" : "#000000") : "#000000"
    readonly property real margen: esIos ? ios.margen : material ? Material.margen : Menisco.margen
    readonly property string letra: esIos ? ios.letra : material ? Material.letra : Estilo.fuenteSans
    readonly property real radioInterior: esIos ? 12 : material ? Material.radioInterior : 14
    // Recorte junto al reproductor alto (Pieza.alto): todo un poco mas chico.
    readonly property real k: Math.min(1, height / (tamano === "G" || tamano === "A" ? 436 : 208))

    // Menisco: el Velo lo pone Pieza.qml, como a los demas.
    IOS.Tarjeta { visible: b.esIos; anchors.fill: parent; ios: b.ios; fondo: b.vidrio; gx: b.gx; gy: b.gy }
    MAT.Tarjeta { visible: b.material; anchors.fill: parent; mat: b.mat; fondo: b.material ? b.r[b.rol] : "transparent" }
}
