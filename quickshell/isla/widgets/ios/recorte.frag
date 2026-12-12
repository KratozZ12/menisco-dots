#version 440

// Recorta una textura con la silueta squircle del vidrio (la misma SDF que vidrio.frag, de
// jaxparrow07/liquidglass-kde-widgets): para la caratula de fondo de Musica cuadrada.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    vec2  size;
    float radius;
    float roundness;
};

layout(binding = 1) uniform sampler2D source;

float sdf(vec2 p) {
    vec2 b = size * 0.5;
    float n = max(roundness, 2.0);
    float r = clamp(radius, 0.0, min(b.x, b.y));
    vec2 q = abs(p) - b + vec2(r);
    float qx = max(q.x, 0.0), qy = max(q.y, 0.0);
    if (qx <= 0.0 && qy <= 0.0) return max(q.x, q.y) - r;
    if (qx == 0.0) return qy - r;
    if (qy == 0.0) return qx - r;
    float arc = pow(pow(qx, n) + pow(qy, n), 1.0 / n);
    float gx = pow(qx / arc, n - 1.0), gy = pow(qy / arc, n - 1.0);
    return (arc - r) / max(sqrt(gx * gx + gy * gy), 1e-3);
}

void main() {
    float mask = 1.0 - smoothstep(-0.5, 0.5, sdf((qt_TexCoord0 - vec2(0.5)) * size));
    fragColor = texture(source, qt_TexCoord0) * mask * qt_Opacity;
}
