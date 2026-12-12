pragma Singleton
import QtQuick
import QtQml
import Quickshell
import Quickshell.Io
import qs

// Tokens del estilo Material You de los widgets (fuera de la identidad de Menisco a proposito).
// Color: roles M3 de Material Color Utilities (Google, Apache 2.0), via widgets/mcu/roles.mjs:
//   https://github.com/material-foundation/material-color-utilities
//   semilla "fondo": QuantizerCelebi + Score sobre el wallpaper; "azul"/"rosa": semillas fijas.
//   Esquema SchemeTonalSpot oscuro, contraste 0 (el de Android). Se recalcula al cambiar la
//   semilla o el wallpaper, y solo con el estilo Material elegido.
// Medidas de progreso: tokens de androidx (compose/material3/.../tokens): lineal grosor 4 dp,
// onda 3 dp de amplitud y 40 dp de longitud, punto final 4 dp, hueco 4 dp; circular onda 1.6/15 dp.
// Letra: Roboto Flex (OFL); iconos Material Symbols Rounded (Apache 2.0).
Singleton {
    id: m
    readonly property real dp: 1.3                                    // aproximado: widget pequeño Android ~160 dp = nuestro P de 208 px
    readonly property real radio: Math.round(28 * dp)                 // aproximado: el radio de sistema no esta publicado; 28 dp (referencia)
    readonly property real radioInterior: Math.round(16 * dp)
    readonly property real margen: Math.round(16 * dp)
    readonly property string letra: "Roboto Flex"
    readonly property real grosor: 4 * dp
    readonly property real amplitud: 3 * dp
    readonly property real longitudOnda: 40 * dp
    readonly property real hueco: 4 * dp
    readonly property real punto: 4 * dp

    readonly property var cfg: Estilo.valor("widgetsEstilo") || ({})
    // Semillas fijas (pasadas por el mismo SchemeTonalSpot): azul y rosa de Google.
    readonly property var semillas: ({ azul: "#0b57d0", rosa: "#d81b60" })

    // Roles por defecto (semilla azul) mientras se calcula el primero.
    readonly property var r0: ({
        primary: "#b2c5ff", onPrimary: "#172e60", primaryContainer: "#304578", onPrimaryContainer: "#dae2ff",
        secondary: "#c0c6dd", onSecondary: "#2a3042", secondaryContainer: "#404659", onSecondaryContainer: "#dce2f9",
        tertiary: "#e1bbdd", onTertiary: "#412741", tertiaryContainer: "#5a3d59", onTertiaryContainer: "#fed7f9",
        surface: "#121318", surfaceContainerLow: "#1a1b21", surfaceContainer: "#1e1f25", surfaceContainerHigh: "#282a2f",
        surfaceContainerHighest: "#33343a", onSurface: "#e2e2e9", onSurfaceVariant: "#c5c6d0", outline: "#8f909a",
        outlineVariant: "#45464f", error: "#ffb4ab", semilla: "#0b57d0"
    })
    // Paletas calculadas, por semilla ("fondo", "azul", "rosa"): cada widget Material usa la de su
    // semilla (TemaMaterial). Solo se calcula la que algun widget usa.
    property var paletas: ({})
    readonly property string fondo: Estilo.fondoPantalla
    readonly property string semillaGlobal: cfg.materialSemilla || "fondo"
    // El tema global: el de un widget Material que no trae el suyo (vistas previas del catalogo).
    readonly property TemaMaterial base: TemaMaterial { semilla: m.semillaGlobal; pide: m.cfg.estilo === "material" }
    // Las semillas que algun widget Material pide (TemaMaterial.pide): solo esas se calculan.
    property var pedidas: ({})
    function pedir(semilla) { if (!pedidas[semilla]) { const p = Object.assign({}, pedidas); p[semilla] = true; pedidas = p; } }
    Instantiator {
        model: ["fondo", "azul", "rosa"]
        delegate: Item {
            id: calc
            required property string modelData
            readonly property bool activo: m.pedidas[modelData] === true
            readonly property var orden: activo ? (modelData === "fondo" ? ["--imagen", m.fondo] : ["--semilla", m.semillas[modelData]]) : null
            onOrdenChanged: pedir.restart()
            Timer { id: pedir; interval: 150; onTriggered: if (calc.orden && (calc.modelData !== "fondo" || m.fondo)) { proceso.command = ["node", Estilo.carpeta + "/widgets/mcu/roles.mjs"].concat(calc.orden); proceso.running = true; } }
            Process {
                id: proceso
                stdout: StdioCollector { onStreamFinished: { try { const j = JSON.parse(text); if (j.primary) { const p = Object.assign({}, m.paletas); p[calc.modelData] = j; m.paletas = p; } } catch (e) {} } }
            }
        }
    }
}
