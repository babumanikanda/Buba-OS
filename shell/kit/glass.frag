#version 440
// Shadow, tint and rim in one pass, so all three always share one shape.
// The shadow is cut out under the glass, or it would dirty the tint.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float radius;
    float pad;
    float shadow;
    vec2 size;      // whole quad, glass plus pad on every side
    vec4 tintA;
    vec4 tintB;
    vec4 rimA;
    vec4 rimB;
};

float box(vec2 p, vec2 half_, float r) {
    vec2 q = abs(p) - half_ + r;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}
float falloff(float d, float sigma) { return 1.0 / (1.0 + exp(1.7 * d / sigma)); }

void main() {
    vec2 p = qt_TexCoord0 * size - size * 0.5;
    vec2 h = size * 0.5 - pad;
    float r = min(radius, min(h.x, h.y));
    float d = box(p, h, r);
    float aa = max(fwidth(d), 0.0001);
    float cover = clamp(0.5 - d / aa, 0.0, 1.0);
    float inner = clamp(0.5 - (d + 1.0) / aa, 0.0, 1.0);
    float t = clamp((p.y + h.y) / (2.0 * h.y), 0.0, 1.0);

    vec4 tint = mix(tintA, tintB, t);   // Qt hands colours over premultiplied
    vec4 rim = mix(rimA, rimB, t) * (cover - inner);
    vec4 body = tint * cover;
    body = rim + body * (1.0 - rim.a);

    float s = shadow * falloff(box(p - vec2(0, 6), h, r), 11.0)
            + shadow * 0.65 * falloff(box(p - vec2(0, 2), h, r), 2.5);
    s *= 1.0 - smoothstep(pad * 0.7, pad, d);
    body += vec4(0, 0, 0, s) * (1.0 - cover);
    fragColor = body * qt_Opacity;
}
