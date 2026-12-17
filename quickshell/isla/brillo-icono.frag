#version 440
// Brillo especular de la squircle, estilo iOS: canto de vidrio gris tenue en todo el contorno, que se
// aclara en el arco de la esquina superior izquierda y, casi igual, en la inferior derecha. En iconos
// claros, sombra interior en vez de luz. Compilar: /usr/lib64/qt6/bin/qsb --qt6 -o brillo-icono.frag.qsb brillo-icono.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float tam;      // lado del icono en pixeles
    float cuerpo;   // lado de la squircle / lado del lienzo (940/1024)
    vec2 luz;       // direccion HACIA la luz, y hacia abajo (arriba = 0,-1)
    float fuerza;   // 0..1
    float forma;    // 0 squircle (n=5), 1 circulo, 2 redondeado (radio 0.32): las de menisco-enmarcar
};
layout(binding = 1) uniform sampler2D fuente;   // el propio icono, para saber si el borde es claro

void main() {
    vec2 p = qt_TexCoord0 - 0.5;
    float a = cuerpo * 0.5;
    vec2 q = abs(p);
    float d;   // distancia al borde en px (negativa dentro)
    vec2 n;    // normal hacia fuera
    if (forma > 1.5) {
        float r = 0.32 * a;
        vec2 dq = q - vec2(a - r);
        d = (length(max(dq, 0.0)) + min(max(dq.x, dq.y), 0.0) - r) * tam;
        n = sign(p) * (dq.x > 0.0 && dq.y > 0.0 ? normalize(dq) : (dq.x > dq.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0)));
    } else {
        float e = forma > 0.5 ? 2.0 : 5.0;
        float f = pow(pow(q.x, e) + pow(q.y, e), 1.0 / e);
        vec2 g = sign(p) * pow(q, vec2(e - 1.0)) / max(pow(f, e - 1.0), 1e-6);   // gradiente de f
        d = (f - a) / max(length(g), 1e-6) * tam;
        n = normalize(g + 1e-6);
    }
    float t = max(-d, 0.0);

    // canto de vidrio: linea solida de ~1.2 % del lado (1 px en el dock), con un borde interior suave
    float w = max(1.0, tam * 0.012);
    float banda = clamp(0.5 - d, 0.0, 1.0) * (1.0 - smoothstep(w * 0.7, w * 1.7, t));

    // luminancia del icono 3 px hacia dentro del borde
    vec4 c = texture(fuente, qt_TexCoord0 - n * (3.0 / tam));
    float lum = c.a > 0.01 ? dot(c.rgb / c.a, vec3(0.299, 0.587, 0.114)) : 0.0;
    float claro = smoothstep(0.55, 0.85, lum);

    float l = dot(n, normalize(luz));
    float esquinaLuz = pow(max(l, 0.0), 4.0);          // arco de la esquina de la luz
    float esquinaOpuesta = pow(max(-l, 0.0), 4.0);     // arco de la esquina contraria, casi igual
    float lado = max(esquinaLuz, 0.85 * esquinaOpuesta);
    // contorno uniforme solo en iconos oscuros; en los de color (Steam, Helium...) de lejos parece un
    // borde sucio, asi que ahi queda casi solo el brillo de las dos esquinas
    float oscuro = 1.0 - smoothstep(0.12, 0.40, lum);
    float luzA = banda * (0.03 + 0.14 * oscuro + 0.42 * lado) * mix(1.0, 0.3, claro);
    // iconos claros: sombra interior tenue (12 %) en vez de luz
    float oscA = claro * 0.12 * clamp(0.5 - d, 0.0, 1.0) * exp(-t / 1.5);

    luzA *= fuerza; oscA *= fuerza;
    // blanco (luz) sobre negro (sombra), alfa premultiplicado
    // la luz toma un poco del color del borde del icono (blanco puro sobre azul o naranja se ve como contorno)
    vec3 tinte = mix(vec3(1.0), c.a > 0.01 ? c.rgb / c.a : vec3(1.0), 0.45);
    fragColor = vec4(tinte * luzA, luzA + oscA * (1.0 - luzA)) * qt_Opacity;
}
