// Roles de color Material 3 para los widgets de Menisco, con Material Color Utilities (Google,
// Apache 2.0): https://github.com/material-foundation/material-color-utilities
//   node roles.mjs --imagen /ruta/fondo.jpg   semilla sacada del wallpaper (QuantizerCelebi + Score)
//   node roles.mjs --semilla "#0b57d0"        semilla fija
// Esquema: SchemeTonalSpot, oscuro, contraste 0 (el de Android). Escribe un JSON con los roles en hex.
import { execFileSync } from "node:child_process";
import {
    QuantizerCelebi, Score, Hct, SchemeTonalSpot, MaterialDynamicColors, hexFromArgb, argbFromHex,
} from "@material/material-color-utilities";

const args = process.argv.slice(2);
const valor = k => { const i = args.indexOf(k); return i >= 0 ? args[i + 1] : null; };

let semilla;
if (valor("--imagen")) {
    // Pixeles de la imagen reducida a 128x128 (ImageMagick), como hace Android con el wallpaper.
    const crudo = execFileSync("magick", [valor("--imagen") + "[0]", "-resize", "128x128", "-depth", "8", "rgb:-"], { maxBuffer: 1 << 24 });
    const pixeles = [];
    for (let i = 0; i + 2 < crudo.length; i += 3)
        pixeles.push((0xff << 24 | crudo[i] << 16 | crudo[i + 1] << 8 | crudo[i + 2]) >>> 0);
    const cuantizado = QuantizerCelebi.quantize(pixeles, 128);
    semilla = Score.score(cuantizado)[0];
} else {
    semilla = argbFromHex(valor("--semilla") || "#0b57d0");
}

const esquema = new SchemeTonalSpot(Hct.fromInt(semilla), true, 0);
const roles = {};
for (const nombre of ["primary", "onPrimary", "primaryContainer", "onPrimaryContainer",
                      "secondary", "onSecondary", "secondaryContainer", "onSecondaryContainer",
                      "tertiary", "onTertiary", "tertiaryContainer", "onTertiaryContainer",
                      "surface", "surfaceContainerLow", "surfaceContainer", "surfaceContainerHigh", "surfaceContainerHighest",
                      "onSurface", "onSurfaceVariant", "outline", "outlineVariant", "error"]) {
    roles[nombre] = hexFromArgb(MaterialDynamicColors[nombre].getArgb(esquema));
}
roles.semilla = hexFromArgb(semilla);
process.stdout.write(JSON.stringify(roles));
