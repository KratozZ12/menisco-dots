// SPDX-License-Identifier: LGPL-3.0-or-later  (ver LEEME-LICENCIA.md en esta carpeta)
// Roles de color Material 3 para los widgets de Menisco, con Material Color Utilities (Google,
// Apache 2.0): https://github.com/material-foundation/material-color-utilities
//   node roles.mjs --imagen /ruta/fondo.jpg   semilla sacada del wallpaper (QuantizerCelebi + Score)
//   node roles.mjs --semilla "#0b57d0"        semilla fija
// --modo auto|tonal|vibrant|expressive|neutral|mono: los modos de color de iNiR (snowarch/inir-accel,
// material/pixels.rs y scheme.rs, LGPL-3.0; las recetas 2025 son las de la libreria de Google).
// Sin --modo es "tonal": SchemeTonalSpot oscuro, contraste 0 (el de Android). Escribe un JSON con los roles en hex.
// --modo todos: un JSON {auto: roles, tonal: roles, ...}, para cambiar de modo sin volver a calcular.
import { execFileSync } from "node:child_process";
import {
    QuantizerCelebi, Score, Hct, SchemeTonalSpot, SchemeMonochrome, SchemeContent, SchemeFidelity,
    SchemeRainbow, TonalPalette, MaterialDynamicColors, hexFromArgb, argbFromHex,
} from "@material/material-color-utilities";

// El cuantizador de la libreria arranca con Math.random: sin semilla fija, el mismo fondo daba
// colores algo distintos cada vez (y al cambiar de modo).
let azar = 1;
Math.random = () => (azar = azar * 48271 % 2147483647) / 2147483647;

const args = process.argv.slice(2);
const valor = k => { const i = args.indexOf(k); return i >= 0 ? args[i + 1] : null; };

let semilla, pixeles = null;
if (valor("--imagen")) {
    // Pixeles de la imagen reducida a 128x128 (ImageMagick), como hace Android con el wallpaper.
    const crudo = execFileSync("magick", [valor("--imagen") + "[0]", "-resize", "128x128", "-depth", "8", "rgb:-"], { maxBuffer: 1 << 24 });
    pixeles = [];
    for (let i = 0; i + 2 < crudo.length; i += 3)
        pixeles.push((0xff << 24 | crudo[i] << 16 | crudo[i + 1] << 8 | crudo[i + 2]) >>> 0);
    const cuantizado = QuantizerCelebi.quantize(pixeles, 128);
    semilla = Score.score(cuantizado)[0];
} else {
    semilla = argbFromHex(valor("--semilla") || "#0b57d0");
}

// ---- "Auto": mira que tan colorido es el fondo y elige el esquema (arbol de decision de iNiR) ----
function elegirAuto(px) {
    const rg = [], yb = [], s = [], h = [];
    for (const p of px) {
        const r = p >> 16 & 255, g = p >> 8 & 255, b = p & 255;
        rg.push(Math.abs(r - g)); yb.push(Math.abs(0.5 * (r + g) - b));
        const max = Math.max(r, g, b), d = max - Math.min(r, g, b);
        s.push(max ? d / max * 255 : 0);
        h.push(!d ? 0 : max === b ? 30 * ((r - g) / d + 4) : max === g ? 30 * ((b - r) / d + 2) : 30 * ((((g - b) / d) % 6 + 6) % 6));
    }
    const media = a => a.reduce((x, y) => x + y, 0) / a.length;
    const desv = a => { const m = media(a); return Math.sqrt(media(a.map(v => (v - m) ** 2))); };
    const color = Math.hypot(desv(rg), desv(yb)) + 0.3 * Math.hypot(media(rg), media(yb));
    const sat = media(s), tonos = desv(h);
    if (sat < 20) return "mono";
    if (color < 30) return sat < 55 ? "neutral" : tonos < 22 ? "content" : "tonal";
    if (color < 55) return tonos < 22 && sat < 100 ? "content" : "tonal";
    if (color < 90) return sat > 140 && tonos < 35 ? "fidelity" : tonos < 30 ? "content" : "tonal";
    if (tonos > 55 && sat > 150) return "rainbow";
    return sat > 160 ? "fidelity" : tonos > 45 ? "expressive" : "tonal";
}

function rolesDe(pedido) {
    const modo = pedido === "auto" ? (pixeles ? elegirAuto(pixeles) : "tonal") : pedido;
    const fuente = Hct.fromInt(semilla);

    // Tono girado segun en que tramo del circulo cae la semilla (recetas vibrant y expressive).
    const girado = (cortes, giros) => {
        for (let i = 0; i + 1 < cortes.length; i++)
            if (fuente.hue >= cortes[i] && fuente.hue < cortes[i + 1]) return (fuente.hue + giros[i] + 360) % 360;
        return fuente.hue;
    };
    function crearEsquema() {
        const propios = { mono: SchemeMonochrome, content: SchemeContent, fidelity: SchemeFidelity, rainbow: SchemeRainbow };
        const e = new (propios[modo] || SchemeTonalSpot)(fuente, true, 0);
        const p = (h, c) => TonalPalette.fromHueAndChroma(h, c), h = fuente.hue;
        let paletas = null;
        if (modo === "neutral") {
            const azul = h >= 250 && h < 270;
            paletas = [p(h, azul ? 12 : 8), p(h, azul ? 6 : 4),
                       p(girado([0, 38, 105, 161, 204, 278, 333, 360], [-32, 26, 10, -39, 24, -15, -32]), 20),
                       p(h, 1.4), p(h, 1.4 * 2.2)];
        } else if (modo === "vibrant") {
            const n = girado([0, 38, 105, 140, 333, 360], [-14, 10, -14, 10, -14]);
            paletas = [p(h, 74), p(n, 56), p(girado([0, 38, 71, 105, 140, 161, 253, 333, 360], [-72, 35, 24, -24, 62, 50, 62, -72]), 56),
                       p(n, 28), p(n, 28 * 1.29)];
        } else if (modo === "expressive") {
            const cortes = [0, 105, 140, 204, 253, 278, 300, 333, 360];
            const n = girado([0, 71, 124, 253, 278, 300, 360], [10, 0, 10, 0, 10, 0]);
            const amarillo = n >= 105 && n < 125, croma = amarillo ? 6 : 14;
            paletas = [p(h, 36), p(girado(cortes, [-160, 155, -100, 96, -96, -156, -165, -160]), 16),
                       p(girado(cortes, [-165, 160, -105, 101, -101, -160, -170, -165]), 48),
                       p(n, croma), p(n, croma * (amarillo ? 1.6 : 2.3))];
        }
        if (paletas) [e.primaryPalette, e.secondaryPalette, e.tertiaryPalette, e.neutralPalette, e.neutralVariantPalette] = paletas;
        return e;
    }
    const esquema = crearEsquema();

    const roles = {};
    for (const nombre of ["primary", "onPrimary", "primaryContainer", "onPrimaryContainer",
                          "secondary", "onSecondary", "secondaryContainer", "onSecondaryContainer",
                          "tertiary", "onTertiary", "tertiaryContainer", "onTertiaryContainer",
                          "surface", "surfaceContainerLow", "surfaceContainer", "surfaceContainerHigh", "surfaceContainerHighest",
                          "onSurface", "onSurfaceVariant", "outline", "outlineVariant", "error"]) {
        roles[nombre] = hexFromArgb(MaterialDynamicColors[nombre].getArgb(esquema));
    }

    // Los retoques que iNiR hace despues (no en tonal, para que quede como siempre, ni en mono): acentos
    // dentro de su franja de brillo. Sin su suavizado al 60 %: Omar quiere los modos a plena fuerza.
    if (modo !== "tonal" && modo !== "mono") {
        const hct = hex => Hct.fromInt(argbFromHex(hex));
        const de = (h, c, t) => hexFromArgb(Hct.from(h, c, t).toInt());
        for (const [k, paleta] of [["primary", esquema.primaryPalette], ["secondary", esquema.secondaryPalette], ["tertiary", esquema.tertiaryPalette]]) {
            const tono = t => hexFromArgb(paleta.tone(t));
            const cont = k + "Container", sobre = "on" + k[0].toUpperCase() + k.slice(1) + "Container";
            let c = hct(roles[k]);
            if (c.tone < 70 || c.tone > 85) roles[k] = tono(80);
            const t = hct(roles[cont]).tone;
            if (t < 20 || t > 40) { roles[cont] = tono(30); roles[sobre] = tono(90); }
            c = hct(roles[k]);
            if (c.chroma > 60) roles[k] = de(c.hue, 60, c.tone);
        }
    }
    roles.semilla = hexFromArgb(semilla);
    roles.modo = modo;
    return roles;
}

const pedido = valor("--modo") || "tonal";
process.stdout.write(JSON.stringify(pedido !== "todos" ? rolesDe(pedido)
    : Object.fromEntries(["auto", "tonal", "vibrant", "expressive", "neutral", "mono"].map(m => [m, rolesDe(m)]))));
