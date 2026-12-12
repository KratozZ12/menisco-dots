#version 440
// El liquid glass que Lniri pone a las ventanas, para la vista previa de Ajustes > Liquid glass:
// las mismas cuentas del modo "kwin-glass" y los mismos numeros que menisco-niri.py escribe en
// vidrio.kdl. Compilar: qsb --qt6 -o lniri-vidrio.frag.qsb lniri-vidrio.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 tam;          // la pieza, en pixeles
    vec2 origen;       // su esquina dentro del fondo
    vec2 lienzo;       // tamano del fondo
    float radio;
    float refraccion;  // 0..1, los deslizadores
    float aberracion;
    float brillo;
};
layout(binding = 1) uniform sampler2D fondo;   // ya desenfocado

float dist(vec2 p, float r) {
    vec2 q = abs(p) - tam * 0.5 + r;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}
vec3 leer(vec2 p) { return texture(fondo, clamp((origen + p) / lienzo, vec2(0.0), vec2(1.0))).rgb; }
float paso(float a, float b, float x) { float t = clamp((x - a) / (b - a), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }
vec3 lineal(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }
vec3 gamma(vec3 c) { return mix(c * 12.92, 1.055 * pow(max(c, 0.0), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c)); }
// Saturacion en Oklab.
vec3 saturar(vec3 c, float s) {
    vec3 l = lineal(c);
    vec3 m = pow(max(vec3(dot(l, vec3(0.4122214708, 0.5363325363, 0.0514459929)),
                          dot(l, vec3(0.2119034982, 0.6806995451, 0.1073969566)),
                          dot(l, vec3(0.0883024619, 0.2817188376, 0.6299787005))), 0.0), vec3(1.0 / 3.0));
    float L = dot(m, vec3(0.2104542553, 0.7936177850, -0.0040720468));
    float a = dot(m, vec3(1.9779984951, -2.4285922050, 0.4505937099)) * s;
    float b = dot(m, vec3(0.0259040371, 0.7827717662, -0.8086757660)) * s;
    vec3 n = vec3(L + 0.3963377774 * a + 0.2158037573 * b, L - 0.1055613458 * a - 0.0638541728 * b, L - 0.0894841775 * a - 1.2914855480 * b);
    n = n * n * n;
    return gamma(clamp(vec3(dot(n, vec3(4.0767416621, -3.3077115913, 0.2309699292)),
                            dot(n, vec3(-1.2684380046, 2.6097574011, -0.3413193965)),
                            dot(n, vec3(-0.0041960863, -0.7034186147, 1.7076147010))), 0.0, 1.0));
}

void main() {
    vec2 uv = qt_TexCoord0 * tam;
    vec2 p = vec2(uv.x - tam.x * 0.5, tam.y * 0.5 - uv.y);          // arriba es positivo
    float d = dist(p, radio);
    float borde = clamp(0.5 - d / 1.5, 0.0, 1.0);

    // vidrio.kdl: refraction-strength, bevel-intensity y offset-strength, con las escalas del sombreador
    float st = refraccion * 6.0;
    float fuerza = clamp(st > 1.0 ? st * 0.05 : st, 0.0, 1.0);
    float bisel = clamp((4.0 + refraccion * 18.0) * 0.1, 0.1, 3.0);
    float desvio = clamp((2.0 + refraccion * 14.0) * 0.5, 0.0, 10.0);
    float brilloFilo = brillo * 0.8, luz = brillo * 1.5;

    float mitad = min(tam.x, tam.y) * 0.5;
    float banda = clamp(mitad * 0.3, 0.1, mitad * 0.9);              // edge-thickness 0.3
    float e = 1.0 - clamp(abs(d) / banda, 0.0, 1.0);
    float lente = 1.0 - sqrt(max(0.0, 1.0 - pow(paso(0.0, 1.0, e), 2.4)));   // power-factor 2.4

    vec3 c = leer(uv);
    if (st > 0.0) {
        float r = radio > 1.0 ? clamp(radio * 1.5, radio, max(radio, mitad * 0.75)) : radio;
        float h = clamp(r > 1.0 ? r * 0.25 : 2.0, 1.5, 5.0);
        vec2 g = vec2(dist(p + vec2(h, 0.0), r) - dist(p - vec2(h, 0.0), r),
                      dist(p + vec2(0.0, h), r) - dist(p - vec2(0.0, h), r));
        float lg = length(g);
        vec2 dg = lg > 0.001 ? g / lg : vec2(0.0);
        vec3 normal = normalize(vec3(dg * lente * bisel, 1.0));
        float tope = max(mitad * 0.4, 24.0);
        float iman = min(lente * banda * bisel, tope);
        vec2 sn = lg > 0.001 ? dg : vec2(1.0, 0.0);
        vec2 np = p / tam;
        sn += np * lente * dot(np, np) * desvio;
        vec2 base = vec2(-sn.x, sn.y) * iman * 0.5;
        vec3 ray = refract(vec3(0.0, 0.0, -1.0), normal, 1.0 / (1.0 + fuerza));
        vec2 dir = length(ray.xy) > 0.001 ? normalize(ray.xy) : vec2(0.0);
        vec2 mov = vec2(dir.x, -dir.y) * min(iman * fuerza, tope);
        float f = clamp(aberracion, 0.0, 1.0) * 0.3;                  // fringing
        c = vec3(leer(uv + mov * (1.0 + f) + base).r, leer(uv + mov + base).g, leer(uv + mov * (1.0 - f) + base).b);
    }
    // Brillo del canto y filo claro en dos esquinas opuestas.
    c = clamp(mix(c, vec3(1.0), clamp(0.25 * lente, 0.0, brilloFilo)) + c * lente * luz * 0.5, 0.0, 1.0);
    float perfil = pow(max(paso(0.0, -2.0, d) - paso(-1.0, -3.0, d), 0.0), 0.9) * brilloFilo;
    float abajo = paso(tam.y * 0.7, -tam.y * 0.7, p.y) * paso(tam.x * 0.7, -tam.x * 0.7, p.x);
    float arriba = paso(-tam.y * 0.7, tam.y * 0.7, p.y) * paso(-tam.x * 0.7, tam.x * 0.7, p.x);
    c = mix(c, vec3(1.0), perfil * abajo);
    c = mix(c, vec3(1.0), perfil * arriba);
    c = saturar(c, 1.3);                                             // saturation del vidrio
    c = clamp(mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, 1.5), 0.0, 1.0);   // la del blur de niri
    fragColor = vec4(c, 1.0) * borde * qt_Opacity;
}
