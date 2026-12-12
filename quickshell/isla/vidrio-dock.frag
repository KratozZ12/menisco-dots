#version 440
// Vidrio del dock: el canto dobla lo de detras como una lente (mismo perfil que Lniri) y separa un
// poco los colores. Compilar: qsb --qt6 -o vidrio-dock.frag.qsb vidrio-dock.frag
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
    float brillo;   // luz del canto (0..1)
};
layout(binding = 1) uniform sampler2D fondo;

// Distancia al contorno redondeado (negativa dentro).
float dist(vec2 p) {
    vec2 q = abs(p - tam * 0.5) - tam * 0.5 + radio;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - radio;
}
vec4 leer(vec2 p) { return texture(fondo, clamp((origen + p) / lienzo, vec2(0.0), vec2(1.0))); }

void main() {
    vec2 p = qt_TexCoord0 * tam;
    float d = dist(p);
    float e = 1.0 - clamp(-d / banda, 0.0, 1.0);
    float lente = 1.0 - sqrt(max(0.0, 1.0 - pow(smoothstep(0.0, 1.0, e), 1.6)));
    vec2 n = vec2(dist(p + vec2(3.0, 0.0)) - dist(p - vec2(3.0, 0.0)),
                  dist(p + vec2(0.0, 3.0)) - dist(p - vec2(0.0, 3.0)));
    n = length(n) > 0.001 ? normalize(n) : vec2(0.0);
    vec2 m = n * lente * fuerza;
    vec4 c = leer(p - m);
    c.r = leer(p - m * (1.0 + croma * 0.3)).r;
    c.b = leer(p - m * (1.0 - croma * 0.3)).b;
    c.rgb = min(c.rgb * (1.0 + lente * brillo) + lente * brillo * 0.12 * c.a, vec3(c.a));
    fragColor = c * clamp(0.5 - d, 0.0, 1.0) * qt_Opacity;
}
