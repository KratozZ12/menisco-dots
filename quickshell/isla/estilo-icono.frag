#version 440
// Estilos Transparente y Tintado de los iconos del dock. Lee la version "glifo" que escribe menisco-enmarcar:
// R = cuanto es dibujo (0 = fondo), G = su brillo, alfa = la forma.
// Compilar: /usr/lib64/qt6/bin/qsb --qt6 -o estilo-icono.frag.qsb estilo-icono.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float modo;     // 0 transparente, 1 tintado oscuro, 2 tintado claro
    vec4 acento;    // color de acento del tema (tintado)
};
layout(binding = 1) uniform sampler2D fuente;

void main() {
    vec4 c = texture(fuente, qt_TexCoord0);
    float a = c.a;
    vec2 rg = a > 0.001 ? c.rg / a : vec2(0.0);
    float m = rg.r;                       // dibujo
    float l = mix(0.55, 1.0, rg.g);       // su brillo, sin llegar a negro
    float y = qt_TexCoord0.y;
    vec4 res;
    if (modo < 0.5) {
        // vidrio: blanco del 22 % arriba al 7 % abajo; el dibujo, blanco casi opaco con su sombreado
        float fondo = mix(0.22, 0.07, y);
        float dib = m * mix(0.35, 0.95, pow(rg.g, 1.5));
        float al = dib + fondo * (1.0 - dib);
        res = vec4(vec3(al), al);
    } else if (modo > 1.5) {
        // tintado claro: fondo del color (mas claro arriba) y el dibujo blanco con su sombreado
        // con un color casi blanco (Manantial) el fondo es gris humo: blanco sobre blanco no se ve
        float palido = step(0.70, dot(acento.rgb, vec3(0.2126, 0.7152, 0.0722)));
        vec3 fondo = mix(mix(acento.rgb * 1.08 + 0.10, acento.rgb * 0.62, y),
                         mix(vec3(0.56, 0.56, 0.59), vec3(0.33, 0.33, 0.355), y), palido);
        res = vec4(mix(fondo, vec3(mix(0.78, 1.0, rg.g)), m), 1.0);
    } else {
        // grafito #2C2C2E -> #161618, el dibujo en gris multiplicado por el acento
        vec3 fondo = mix(vec3(0.173, 0.173, 0.180), vec3(0.086, 0.086, 0.094), y);
        res = vec4(mix(fondo, acento.rgb * l, m), 1.0);
    }
    fragColor = res * a * qt_Opacity;
}
