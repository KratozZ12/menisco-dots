#version 440
// Estilo Transparente como liquid glass: el icono es una pieza de vidrio con la forma del marco que dobla
// lo que tiene detras (el vidrio del dock) como una lente, mas fuerte en el canto, con un poco de
// aberracion de color; encima el dibujo en blanco esmerilado (version "glifo" de menisco-enmarcar).
// Compilar: /usr/lib64/qt6/bin/qsb --qt6 -o vidrio-icono.frag.qsb vidrio-icono.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 zona;      // donde cae el icono dentro de la textura de detras (x, y, ancho, alto, de 0 a 1)
    float tam;      // lado del icono en px
    float cuerpo;   // lado de la forma / lado del lienzo (940/1024)
    float forma;    // 0 squircle, 1 circulo, 2 redondeado
};
layout(binding = 1) uniform sampler2D fondo;
layout(binding = 2) uniform sampler2D glifo;

vec3 detras(vec2 q) { return texture(fondo, clamp(zona.xy + q * zona.zw, 0.001, 0.999)).rgb; }

void main() {
    vec2 p = qt_TexCoord0 - 0.5;
    float a = cuerpo * 0.5;
    vec2 q = abs(p);
    float d; vec2 n;
    if (forma > 1.5) {
        float r = 0.32 * a;
        vec2 dq = q - vec2(a - r);
        d = (length(max(dq, 0.0)) + min(max(dq.x, dq.y), 0.0) - r) * tam;
        n = sign(p) * (dq.x > 0.0 && dq.y > 0.0 ? normalize(dq) : (dq.x > dq.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0)));
    } else {
        float e = forma > 0.5 ? 2.0 : 5.0;
        float f = pow(pow(q.x, e) + pow(q.y, e), 1.0 / e);
        vec2 g = sign(p) * pow(q, vec2(e - 1.0)) / max(pow(f, e - 1.0), 1e-6);
        d = (f - a) / max(length(g), 1e-6) * tam;
        n = normalize(g + 1e-6);
    }
    float cubre = clamp(0.5 - d, 0.0, 1.0);
    if (cubre <= 0.0) { fragColor = vec4(0.0); return; }
    float t = max(-d, 0.0) / tam;                        // hacia dentro, en lados del icono
    float k = 1.0 - smoothstep(0.0, 0.20, t);            // 1 en el canto, 0 hacia el centro
    // lente: el centro aumenta un poco; el canto trae lo de mas afuera, comprimido
    vec2 base = p * 0.80 + 0.5;
    vec2 desvio = n * (k * k) * 0.45;
    vec3 col;
    col.r = detras(base + desvio * 1.08).r;
    col.g = detras(base + desvio).g;
    col.b = detras(base + desvio * 0.92).b;
    // el vidrio: algo mas claro, mas arriba que abajo, y el canto apenas oscuro por dentro
    col = mix(col, vec3(1.0), 0.10 + 0.08 * (1.0 - qt_TexCoord0.y));
    col *= 1.0 - 0.10 * k;
    // dibujo blanco esmerilado
    vec4 gl = texture(glifo, qt_TexCoord0);
    float m = gl.a > 0.001 ? gl.r / gl.a : 0.0;
    float gl2 = gl.a > 0.001 ? gl.g / gl.a : 0.0;
    col = mix(col, vec3(1.0), m * mix(0.35, 0.95, pow(gl2, 1.5)));
    fragColor = vec4(col, 1.0) * cubre * qt_Opacity;
}
