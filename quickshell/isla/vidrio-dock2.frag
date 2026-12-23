#version 440
// Vidrio del dock v2 (estilo iOS 26): canto que dobla lo de detras, brillo especular direccional
// (arriba-izquierda y rebote abajo-derecha), saturacion del fondo y sombra interior. Todo en un paso.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 tam;       // tamano del cuerpo, en pixeles
    vec2 origen;    // esquina del cuerpo dentro de la textura
    vec2 lienzo;    // tamano de la textura
    float radio;
    float banda;    // ancho del canto que refracta
    float fuerza;   // desplazamiento maximo
    float croma;    // separacion de colores (0..1)
    float luz;      // brillo especular (0..1.5)
    float tinte;    // velo blanco del cuerpo (0..0.2)
    float satur;    // saturacion del fondo (1 = igual)
    float grosor;   // grosor del filo brillante, en pixeles
};
layout(binding = 1) uniform sampler2D fondo;

float dist(vec2 p) {
    vec2 q = abs(p - tam * 0.5) - tam * 0.5 + radio;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - radio;
}
vec4 leer(vec2 p) { return texture(fondo, clamp((origen + p) / lienzo, vec2(0.0), vec2(1.0))); }
float azar(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void main() {
    vec2 p = qt_TexCoord0 * tam;
    float d = dist(p);
    float prof = max(-d, 0.0);                       // pixeles hacia dentro desde el borde
    float e = 1.0 - clamp(prof / banda, 0.0, 1.0);
    float lente = 1.0 - sqrt(max(0.0, 1.0 - pow(smoothstep(0.0, 1.0, e), 1.6)));
    vec2 n = vec2(dist(p + vec2(2.0, 0.0)) - dist(p - vec2(2.0, 0.0)),
                  dist(p + vec2(0.0, 2.0)) - dist(p - vec2(0.0, 2.0)));
    n = length(n) > 0.001 ? normalize(n) : vec2(0.0);   // hacia fuera
    vec2 m = n * lente * fuerza;

    vec4 c = leer(p - m);
    c.r = leer(p - m * (1.0 + croma * 0.3)).r;
    c.b = leer(p - m * (1.0 - croma * 0.3)).b;
    vec3 rgb = c.rgb;

    // Fondo: mas vivo y con un velo de luz que no lo vuelve gris.
    float lum = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
    rgb = mix(vec3(lum), rgb, satur);
    rgb = rgb + (1.0 - rgb) * tinte;

    // Luz: arriba-izquierda; el canto de enfrente recibe el rebote, mas debil.
    vec2 L = normalize(vec2(-0.55, -0.83));
    float ndl = dot(n, L);
    float luzA = pow(max(ndl, 0.0), 2.6);
    float luzB = pow(max(-ndl, 0.0), 2.6);
    float filo = smoothstep(grosor + 0.8, 0.2, prof);               // linea fina pegada al borde
    float velo = smoothstep(banda * 0.7, 0.0, prof);                // resplandor ancho y suave
    float spec = filo * (0.20 + 0.80 * luzA + 0.42 * luzB) + velo * (0.07 * luzA + 0.035 * luzB + 0.012);
    // Sombra interior en el lado opuesto a la luz: da volumen.
    float hondo = smoothstep(banda * 1.2, 0.0, prof) * (0.5 + 0.5 * max(-ndl, 0.0));
    rgb *= 1.0 - 0.16 * hondo * luz;
    // Brillo suave de la tapa.
    rgb += luz * 0.05 * pow(1.0 - p.y / tam.y, 2.0);
    rgb += luz * spec * mix(vec3(1.0), rgb / max(lum, 0.05), 0.0);
    rgb += (azar(gl_FragCoord.xy) - 0.5) / 255.0;                    // sin bandas en degradados

    float cobertura = clamp(0.5 - d, 0.0, 1.0);
    fragColor = vec4(clamp(rgb, 0.0, 1.0), 1.0) * cobertura * qt_Opacity;
}
