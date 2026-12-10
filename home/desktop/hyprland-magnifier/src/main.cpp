#include <hyprland/src/Compositor.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/helpers/Monitor.hpp>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/render/Renderer.hpp>
#include <hyprland/src/render/pass/PassElement.hpp>

#include <GLES3/gl32.h>

#include <algorithm>
#include <array>
#include <chrono>
#include <cmath>
#include <cstdlib>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>

static HANDLE PHANDLE = nullptr;

namespace {

    constexpr double SHADOW_MARGIN = 28.0;
    constexpr double EDGE_MARGIN   = 8.0;
    constexpr bool   TOP_AT_ZERO   = true;

    struct SSpring {
        double value = 0, velocity = 0, target = 0, stiffness = 260, damping = 32;

        void   step(double dt, bool enabled) {
            if (!enabled) {
                value    = target;
                velocity = 0;
                return;
            }
            const int    steps = std::max(1, (int)std::ceil(dt / (1.0 / 240.0)));
            const double h     = dt / steps;
            for (int i = 0; i < steps; i++) {
                velocity += (stiffness * (target - value) - damping * velocity) * h;
                value += velocity * h;
            }
            if (settled())
                snap();
        }

        bool settled() const {
            return std::abs(target - value) < 0.001 && std::abs(velocity) < 0.001;
        }

        void snap() {
            value    = target;
            velocity = 0;
        }
    };

    struct SConfig {
        bool                 active      = false;
        bool                 centered    = false;
        bool                 pinned      = false;
        bool                 optics      = true;
        bool                 animate     = true;
        bool                 smooth      = true;
        bool                 grid        = true;
        bool                 hideOnShare = true;
        bool                 suspended   = false;
        bool                 locked      = false;
        double               zoom        = 2.5;
        double               radius      = 150;
        double               fisheye     = 0.5;
        double               aberration  = 0.5;
        std::array<float, 4> rim         = {0.54F, 0.71F, 0.98F, 0.9F};
    };

    struct SFrame {
        Vector2D             source;
        Vector2D             lens;
        Vector2D             monitorPos;
        Vector2D             pixelSize;
        double               scale       = 1;
        double               radius      = 0;
        double               zoom        = 1;
        double               extent      = 0;
        double               fisheye     = 0;
        double               aberration  = 0;
        double               gridAlpha   = 0;
        double               reveal      = 0;
        bool                 reticle     = false;
        std::array<float, 4> rim         = {};
    };

    struct SState {
        SConfig                                 config;
        SSpring                                 reveal, zoom, radius, lensX, lensY;
        Vector2D                                side = {1, -1};
        Vector2D                                pin;
        bool                                    wasPinned = false;
        bool                                    wasShown  = false;
        int                                     shares    = 0;
        enum { NONE, ZOOM, RADIUS }             gesture   = NONE;
        double                                  gestureBase = 1;
        CBox                                    lastDamage;
        PHLMONITORREF                           monitor;
        std::chrono::steady_clock::time_point   lastStep = std::chrono::steady_clock::now();
        std::chrono::steady_clock::time_point   lastLocalChange;
        SFrame                                  frame;
        std::vector<CHyprSignalListener>        listeners;
        SP<SHyprCtlCommand>                     command;
    };

    SState g_state;

    struct SGl {
        GLuint program = 0, vao = 0, fbo = 0, texture = 0;
        int    textureSize = 0;
        GLint  uRect = -1, uKind = -1, uItemSize = -1, uCenter = -1, uTexSize = -1, uRadius = -1, uZoom = -1, uFisheye = -1, uAberration = -1, uGrid = -1,
              uRim = -1, uOpacity = -1, uFlip = -1, uSampler = -1, uRing = -1;
    } g_gl;

    const char* VERTEX_SOURCE = R"(#version 300 es
uniform vec4 uRect;
out vec2 vUv;
void main() {
    vec2 corner = vec2(float(gl_VertexID & 1), float(gl_VertexID >> 1));
    vUv = corner;
    gl_Position = vec4(mix(uRect.x, uRect.z, corner.x), mix(uRect.y, uRect.w, corner.y), 0.0, 1.0);
}
)";

    const char* FRAGMENT_SOURCE = R"(#version 300 es
precision highp float;
in vec2 vUv;
out vec4 fragColor;
uniform sampler2D uSampler;
uniform int uKind;
uniform vec2 uItemSize;
uniform vec2 uCenter;
uniform float uTexSize;
uniform float uRadius;
uniform float uZoom;
uniform float uFisheye;
uniform float uAberration;
uniform float uGrid;
uniform vec4 uRim;
uniform float uOpacity;
uniform float uFlip;
uniform float uRing;

vec2 texUv(vec2 offset, float scale) {
    vec2 texel = (uCenter + offset * scale) / uTexSize;
    return vec2(texel.x, mix(texel.y, 1.0 - texel.y, uFlip));
}

float gridLine(vec2 offset) {
    vec2 texel = uCenter + offset;
    vec2 width = fwidth(texel);
    vec2 cell = abs(fract(texel - 0.5) - 0.5) / max(width, vec2(1e-4));
    return 1.0 - clamp(min(cell.x, cell.y), 0.0, 1.0);
}

void main() {
    vec2 point = (vUv - 0.5) * uItemSize;

    if (uKind == 1) {
        float ring = abs(length(point) - uRing);
        float alpha = 1.0 - smoothstep(0.6, 1.6, ring);
        fragColor = vec4(uRim.rgb, 1.0) * alpha * 0.85 * uOpacity;
        return;
    }

    float distance = length(point) / uRadius;
    float aa = max(fwidth(distance), 1e-4);

    float shadowDistance = length(point - vec2(0.0, 5.0)) / uRadius;
    float shadowSpread = (uItemSize.x * 0.5 - uRadius) / uRadius;
    float shadow = 0.45 * (1.0 - smoothstep(0.92, 1.0 + shadowSpread, shadowDistance));
    vec4 outside = vec4(0.0, 0.0, 0.0, 1.0) * shadow;

    vec2 direction = distance > 0.0 ? point / length(point) : vec2(0.0);
    float edge = smoothstep(0.55, 1.0, distance);
    float lensRadius = distance * (1.0 + uFisheye * edge * edge);
    vec2 offset = direction * lensRadius * uRadius / uZoom;
    float split = uAberration * edge * edge;

    vec3 color = vec3(
        texture(uSampler, texUv(offset, 1.0 + split)).r,
        texture(uSampler, texUv(offset, 1.0)).g,
        texture(uSampler, texUv(offset, 1.0 - split)).b
    );

    color = mix(color, vec3(0.5), uGrid * gridLine(offset) * (1.0 - edge));
    color *= 1.0 - 0.28 * smoothstep(0.72, 1.0, distance);

    float gloss = smoothstep(0.62, 0.97, distance) * max(dot(direction, normalize(vec2(-0.6, -0.8))), 0.0);
    color += vec3(0.16) * gloss * gloss;

    float rimWidth = 3.0 / uRadius;
    float rim = smoothstep(1.0 - rimWidth - aa, 1.0 - rimWidth, distance);
    color = mix(color, uRim.rgb, rim * uRim.a);

    float inside = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, distance);
    fragColor = mix(outside, vec4(color, 1.0), inside) * uOpacity;
}
)";

    GLuint compile(GLenum type, const char* source) {
        const GLuint shader = glCreateShader(type);
        glShaderSource(shader, 1, &source, nullptr);
        glCompileShader(shader);
        GLint ok = 0;
        glGetShaderiv(shader, GL_COMPILE_STATUS, &ok);
        if (!ok) {
            std::array<char, 2048> log{};
            glGetShaderInfoLog(shader, log.size(), nullptr, log.data());
            HyprlandAPI::addNotification(PHANDLE, std::string{"[magnifier] shader: "} + log.data(), CHyprColor{1.0, 0.2, 0.2, 1.0}, 10000);
            glDeleteShader(shader);
            return 0;
        }
        return shader;
    }

    bool ensureGl() {
        if (g_gl.program)
            return true;

        const GLuint vertex   = compile(GL_VERTEX_SHADER, VERTEX_SOURCE);
        const GLuint fragment = compile(GL_FRAGMENT_SHADER, FRAGMENT_SOURCE);
        if (!vertex || !fragment)
            return false;

        g_gl.program = glCreateProgram();
        glAttachShader(g_gl.program, vertex);
        glAttachShader(g_gl.program, fragment);
        glLinkProgram(g_gl.program);
        glDeleteShader(vertex);
        glDeleteShader(fragment);

        const auto loc = [](const char* name) { return glGetUniformLocation(g_gl.program, name); };
        g_gl.uRect       = loc("uRect");
        g_gl.uKind       = loc("uKind");
        g_gl.uItemSize   = loc("uItemSize");
        g_gl.uCenter     = loc("uCenter");
        g_gl.uTexSize    = loc("uTexSize");
        g_gl.uRadius     = loc("uRadius");
        g_gl.uZoom       = loc("uZoom");
        g_gl.uFisheye    = loc("uFisheye");
        g_gl.uAberration = loc("uAberration");
        g_gl.uGrid       = loc("uGrid");
        g_gl.uRim        = loc("uRim");
        g_gl.uOpacity    = loc("uOpacity");
        g_gl.uFlip       = loc("uFlip");
        g_gl.uSampler    = loc("uSampler");
        g_gl.uRing       = loc("uRing");

        glGenVertexArrays(1, &g_gl.vao);
        glGenFramebuffers(1, &g_gl.fbo);
        glGenTextures(1, &g_gl.texture);
        return true;
    }

    void ensureTexture(int size) {
        if (g_gl.textureSize >= size)
            return;
        g_gl.textureSize = std::max(size, 256);
        glBindTexture(GL_TEXTURE_2D, g_gl.texture);
        glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, g_gl.textureSize, g_gl.textureSize, 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
        glBindFramebuffer(GL_DRAW_FRAMEBUFFER, g_gl.fbo);
        glFramebufferTexture2D(GL_DRAW_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, g_gl.texture, 0);
    }

    std::array<float, 4> ndcRect(const CBox& box, const Vector2D& fbSize) {
        const float x0 = box.x / fbSize.x * 2.0 - 1.0;
        const float x1 = (box.x + box.w) / fbSize.x * 2.0 - 1.0;
        const float y0 = box.y / fbSize.y * 2.0 - 1.0;
        const float y1 = (box.y + box.h) / fbSize.y * 2.0 - 1.0;
        return TOP_AT_ZERO ? std::array<float, 4>{x0, y0, x1, y1} : std::array<float, 4>{x0, -y0, x1, -y1};
    }

    class CMagnifierPassElement : public IPassElement {
      public:
        explicit CMagnifierPassElement(const SFrame& frame) : m_frame(frame) {}

        std::vector<UP<IPassElement>> draw() override {
            if (!ensureGl())
                return {};

            const auto& f      = m_frame;
            const auto  fbSize = f.pixelSize;
            const auto  local  = [&](const Vector2D& p) { return (p - f.monitorPos) * f.scale; };

            const Vector2D sourcePx = local(f.source);
            const double   extentPx = f.extent * f.scale;
            const int      originX  = (int)std::floor(sourcePx.x - extentPx);
            const int      originY  = (int)std::floor(sourcePx.y - extentPx);
            const int      size     = (int)std::ceil(2 * extentPx) + 2;

            GLint prevDraw = 0, prevRead = 0, prevProgram = 0, prevVao = 0, prevTexture = 0, prevActive = 0;
            GLint prevViewport[4];
            GLint prevSrc = 0, prevDst = 0;
            glGetIntegerv(GL_DRAW_FRAMEBUFFER_BINDING, &prevDraw);
            glGetIntegerv(GL_READ_FRAMEBUFFER_BINDING, &prevRead);
            glGetIntegerv(GL_CURRENT_PROGRAM, &prevProgram);
            glGetIntegerv(GL_VERTEX_ARRAY_BINDING, &prevVao);
            glGetIntegerv(GL_ACTIVE_TEXTURE, &prevActive);
            glActiveTexture(GL_TEXTURE0);
            glGetIntegerv(GL_TEXTURE_BINDING_2D, &prevTexture);
            glGetIntegerv(GL_VIEWPORT, prevViewport);
            glGetIntegerv(GL_BLEND_SRC_RGB, &prevSrc);
            glGetIntegerv(GL_BLEND_DST_RGB, &prevDst);
            const GLboolean prevBlend   = glIsEnabled(GL_BLEND);
            const GLboolean prevScissor = glIsEnabled(GL_SCISSOR_TEST);

            glDisable(GL_SCISSOR_TEST);
            ensureTexture(size);

            glBindFramebuffer(GL_DRAW_FRAMEBUFFER, g_gl.fbo);
            glViewport(0, 0, g_gl.textureSize, g_gl.textureSize);
            glClearColor(0, 0, 0, 1);
            glClear(GL_COLOR_BUFFER_BIT);
            glBindFramebuffer(GL_READ_FRAMEBUFFER, prevDraw);
            const int glY    = TOP_AT_ZERO ? originY : (int)fbSize.y - (originY + size);
            const int dstY   = TOP_AT_ZERO ? 0 : g_gl.textureSize - size;
            glBlitFramebuffer(originX, glY, originX + size, glY + size, 0, dstY, size, dstY + size, GL_COLOR_BUFFER_BIT, GL_NEAREST);

            glBindFramebuffer(GL_DRAW_FRAMEBUFFER, prevDraw);
            glBindFramebuffer(GL_READ_FRAMEBUFFER, prevRead);
            glViewport(0, 0, (int)fbSize.x, (int)fbSize.y);
            glEnable(GL_BLEND);
            glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA);

            glUseProgram(g_gl.program);
            glBindVertexArray(g_gl.vao);
            glBindTexture(GL_TEXTURE_2D, g_gl.texture);
            const GLint filter = f.zoom < 4 ? GL_LINEAR : GL_NEAREST;
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, filter);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, filter);

            glUniform1i(g_gl.uSampler, 0);
            glUniform2f(g_gl.uCenter, sourcePx.x - originX, sourcePx.y - originY);
            glUniform1f(g_gl.uTexSize, g_gl.textureSize);
            glUniform1f(g_gl.uFlip, TOP_AT_ZERO ? 0.0F : 1.0F);
            glUniform4fv(g_gl.uRim, 1, f.rim.data());
            glUniform1f(g_gl.uOpacity, std::clamp(f.reveal, 0.0, 1.0));

            if (f.reticle) {
                const double ring = (f.extent + 3) * f.scale;
                const CBox   box{sourcePx.x - ring - 3, sourcePx.y - ring - 3, 2 * ring + 6, 2 * ring + 6};
                const auto   rect = ndcRect(box, fbSize);
                glUniform4fv(g_gl.uRect, 1, rect.data());
                glUniform1i(g_gl.uKind, 1);
                glUniform2f(g_gl.uItemSize, box.w, box.h);
                glUniform1f(g_gl.uRing, ring);
                glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
            }

            const double radiusPx = f.radius * std::max(f.reveal, 0.0) * f.scale;
            if (radiusPx > 1) {
                const Vector2D lensPx = local(f.lens);
                const double   half   = radiusPx + SHADOW_MARGIN * f.scale;
                const CBox     box{lensPx.x - half, lensPx.y - half, 2 * half, 2 * half};
                const auto     rect = ndcRect(box, fbSize);
                glUniform4fv(g_gl.uRect, 1, rect.data());
                glUniform1i(g_gl.uKind, 0);
                glUniform2f(g_gl.uItemSize, box.w, box.h);
                glUniform1f(g_gl.uRadius, radiusPx);
                glUniform1f(g_gl.uZoom, f.zoom);
                glUniform1f(g_gl.uFisheye, f.fisheye);
                glUniform1f(g_gl.uAberration, f.aberration);
                glUniform1f(g_gl.uGrid, f.gridAlpha);
                glUniform1f(g_gl.uOpacity, 1.0F);
                glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
            }

            glBindTexture(GL_TEXTURE_2D, prevTexture);
            glActiveTexture(prevActive);
            glBindVertexArray(prevVao);
            glUseProgram(prevProgram);
            glViewport(prevViewport[0], prevViewport[1], prevViewport[2], prevViewport[3]);
            glBlendFunc(prevSrc, prevDst);
            if (!prevBlend)
                glDisable(GL_BLEND);
            if (prevScissor)
                glEnable(GL_SCISSOR_TEST);
            return {};
        }

        bool needsLiveBlur() override {
            return false;
        }

        bool needsPrecomputeBlur() override {
            return false;
        }

        bool undiscardable() override {
            return true;
        }

        bool disableSimplification() override {
            return true;
        }

        const char* passName() override {
            return "CMagnifierPassElement";
        }

        ePassElementType type() override {
            return EK_CUSTOM;
        }

      private:
        SFrame m_frame;
    };

    bool hiddenForShare() {
        return g_state.config.hideOnShare && (g_state.shares > 0 || g_state.config.suspended);
    }

    bool shown() {
        return g_state.config.active && !g_state.config.locked && !hiddenForShare();
    }

    double opticsFisheye() {
        return g_state.config.optics ? g_state.config.fisheye * 0.6 : 0.0;
    }

    double opticsAberration() {
        return g_state.config.optics ? g_state.config.aberration * 0.04 : 0.0;
    }

    double sourceExtent(double radius, double zoom) {
        return radius / zoom * (1 + opticsFisheye()) * (1 + opticsAberration()) + 2;
    }

    double clampAxis(double value, double low, double high, double margin) {
        if (high - low < 2 * margin)
            return (low + high) / 2;
        return std::clamp(value, low + margin, high - margin);
    }

    Vector2D besideCenter(const Vector2D& source, const Vector2D& side, double distance, const CBox& bounds, double margin) {
        return {clampAxis(source.x + side.x * distance, bounds.x, bounds.x + bounds.w, margin), clampAxis(source.y + side.y * distance, bounds.y, bounds.y + bounds.h, margin)};
    }

    double overflow(const Vector2D& source, const Vector2D& side, double distance, const CBox& bounds, double margin) {
        const Vector2D raw     = source + side * distance;
        const Vector2D clamped = besideCenter(source, side, distance, bounds, margin);
        return std::abs(raw.x - clamped.x) + std::abs(raw.y - clamped.y);
    }

    void writeState() {
        const char* runtime = std::getenv("XDG_RUNTIME_DIR");
        if (!runtime)
            return;
        std::ofstream file(std::string{runtime} + "/hypr-magnifier-state", std::ios::trunc);
        const auto& c = g_state.config;
        file << c.zoom << " " << c.radius << " " << c.active << " " << c.pinned << " " << c.centered << "\n";
    }

    void kick() {
        if (const auto monitor = g_state.monitor.lock())
            g_pCompositor->scheduleFrameForMonitor(monitor);
        if (const auto cursorMonitor = g_pCompositor->getMonitorFromCursor(); cursorMonitor && cursorMonitor != g_state.monitor.lock())
            g_pCompositor->scheduleFrameForMonitor(cursorMonitor);
        if (!g_state.lastDamage.empty())
            g_pHyprRenderer->damageBox(g_state.lastDamage);
    }

    void applyTargets() {
        auto& s           = g_state;
        s.zoom.target     = s.config.zoom;
        s.radius.target   = s.config.radius;
        s.reveal.target   = shown() ? 1.0 : 0.0;
        s.reveal.damping  = shown() ? 30 : 41;
    }

    void step(PHLMONITOR monitor) {
        auto&      s   = g_state;
        const auto now = std::chrono::steady_clock::now();
        const auto gap = std::chrono::duration<double>(now - s.lastStep).count();
        const auto dt  = gap > 0.1 ? 1.0 / std::max(monitor->m_refreshRate, 1.0F) : std::clamp(gap, 0.0, 1.0 / 30.0);
        s.lastStep     = now;

        const Vector2D cursor = g_pInputManager->getMouseCoordsInternal();
        if (s.config.pinned && !s.wasPinned)
            s.pin = cursor;
        s.wasPinned = s.config.pinned;

        const Vector2D source = s.config.pinned ? s.pin : cursor;
        applyTargets();

        s.zoom.step(dt, s.config.animate);
        s.radius.step(dt, s.config.animate);
        s.reveal.step(dt, s.config.animate);

        const double   radius   = s.radius.value;
        const double   zoom     = std::max(s.zoom.value, 1.0);
        const double   extent   = sourceExtent(radius, zoom);
        const CBox     bounds{monitor->m_position, monitor->m_size};
        const double   margin   = radius + EDGE_MARGIN;
        const double   distance = (radius + extent + SHADOW_MARGIN + EDGE_MARGIN) / std::sqrt(2.0);
        const bool     follow   = !s.config.centered && !s.config.pinned;

        if (follow) {
            double best = overflow(source, s.side, distance, bounds, margin);
            for (const Vector2D candidate : {Vector2D{1, -1}, Vector2D{-1, -1}, Vector2D{1, 1}, Vector2D{-1, 1}}) {
                const double candidateOverflow = overflow(source, candidate, distance, bounds, margin);
                if (candidateOverflow + 0.5 < best) {
                    best   = candidateOverflow;
                    s.side = candidate;
                }
            }
        }

        const Vector2D target = !shown() || !follow ? source : besideCenter(source, s.side, distance, bounds, margin);
        if (shown() && !s.wasShown) {
            s.lensX.value    = source.x;
            s.lensY.value    = source.y;
            s.lensX.velocity = s.lensY.velocity = 0;
        }
        s.wasShown       = shown();
        s.lensX.target   = target.x;
        s.lensY.target   = target.y;
        s.lensX.stiffness = s.lensY.stiffness = 520;
        s.lensX.damping   = s.lensY.damping   = 46;
        const bool smoothLens = s.config.smooth && follow;
        s.lensX.step(dt, smoothLens || (!shown() && s.config.animate));
        s.lensY.step(dt, smoothLens || (!shown() && s.config.animate));

        auto& f      = s.frame;
        f.source     = source;
        f.lens       = {s.lensX.value, s.lensY.value};
        f.monitorPos = monitor->m_position;
        f.pixelSize  = monitor->m_pixelSize;
        f.scale      = monitor->m_scale;
        f.radius     = radius;
        f.zoom       = zoom;
        f.extent     = extent;
        f.fisheye    = opticsFisheye();
        f.aberration = opticsAberration();
        f.gridAlpha  = s.config.grid ? std::clamp((zoom - 6) / 2, 0.0, 1.0) * 0.35 : 0.0;
        f.reveal     = s.reveal.value;
        f.reticle    = follow && shown() && !hiddenForShare();
        f.rim        = s.config.rim;

        const double half = radius * std::max(1.0, s.reveal.value) + SHADOW_MARGIN + 4;
        const double ring = extent + 8;
        const double x0   = std::min(f.lens.x - half, source.x - ring);
        const double y0   = std::min(f.lens.y - half, source.y - ring);
        const double x1   = std::max(f.lens.x + half, source.x + ring);
        const double y1   = std::max(f.lens.y + half, source.y + ring);
        const CBox   damage{x0, y0, x1 - x0, y1 - y0};
        g_pHyprRenderer->damageBox(damage);
        if (!s.lastDamage.empty())
            g_pHyprRenderer->damageBox(s.lastDamage);
        s.lastDamage = damage;
    }

    bool animating() {
        const auto& s = g_state;
        return !s.reveal.settled() || !s.zoom.settled() || !s.radius.settled() || !s.lensX.settled() || !s.lensY.settled();
    }

    bool visible() {
        return shown() || g_state.reveal.value > 0.01 || !g_state.reveal.settled();
    }

    void onRenderPre(PHLMONITOR monitor) {
        if (!visible()) {
            if (!g_state.lastDamage.empty()) {
                g_pHyprRenderer->damageBox(g_state.lastDamage);
                g_state.lastDamage = {};
            }
            return;
        }

        const auto source  = g_state.config.pinned ? g_state.pin : g_pInputManager->getMouseCoordsInternal();
        const auto target  = g_pCompositor->getMonitorFromVector(source);
        if (target != monitor)
            return;

        g_state.monitor = monitor;
        step(monitor);
    }

    void onRenderStage(eRenderStage stage) {
        if (stage != RENDER_LAST_MOMENT)
            return;
        const auto monitor = g_pHyprRenderer->m_renderData.pMonitor.lock();
        if (!monitor || !visible() || monitor != g_state.monitor.lock())
            return;
        if (animating())
            g_pCompositor->scheduleFrameForMonitor(monitor);
        if (!hiddenForShare())
            g_pHyprRenderer->m_renderPass.add(makeUnique<CMagnifierPassElement>(g_state.frame));
    }

    bool modifierHeld(uint32_t modifier) {
        return g_pInputManager->getModsFromAllKBs() & modifier;
    }

    bool recentlyChangedLocally() {
        return std::chrono::steady_clock::now() - g_state.lastLocalChange < std::chrono::milliseconds(600);
    }

    void markLocalChange() {
        g_state.lastLocalChange = std::chrono::steady_clock::now();
    }

    void setZoom(double value) {
        g_state.config.zoom = std::clamp(value, 1.5, 16.0);
    }

    void setRadius(double value) {
        g_state.config.radius = std::clamp(value, 80.0, 400.0);
    }

    bool parseBool(const std::string& value) {
        return value == "1" || value == "true";
    }

    void commit() {
        markLocalChange();
        applyTargets();
        kick();
        writeState();
    }

    void toggle() {
        g_state.config.active = !g_state.config.active;
        if (!g_state.config.active)
            g_state.config.pinned = false;
        commit();
    }

    void togglePin() {
        if (!g_state.config.active)
            return;
        g_state.config.pinned = !g_state.config.pinned;
        commit();
    }

    void togglePlacement() {
        g_state.config.centered = !g_state.config.centered;
        commit();
    }

    int luaToggle(lua_State*) {
        toggle();
        return 0;
    }

    int luaTogglePin(lua_State*) {
        togglePin();
        return 0;
    }

    int luaTogglePlacement(lua_State*) {
        togglePlacement();
        return 0;
    }

    std::string handleCommand(eHyprCtlOutputFormat, std::string request) {
        std::istringstream stream(request);
        std::string        token;
        stream >> token;
        stream >> token;

        if (token == "state") {
            std::ostringstream out;
            const auto& c = g_state.config;
            out << c.zoom << " " << c.radius << " " << c.active << " " << c.pinned << " " << c.centered;
            return out.str();
        }
        if (token == "toggle" || token == "togglePin" || token == "togglePlacement") {
            token == "toggle" ? toggle() : token == "togglePin" ? togglePin() : togglePlacement();
            return "ok";
        }
        if (token != "set")
            return "usage: magnifier set key=value... | magnifier state | magnifier toggle | togglePin | togglePlacement";

        auto& c = g_state.config;
        while (stream >> token) {
            const auto eq = token.find('=');
            if (eq == std::string::npos)
                continue;
            const auto key   = token.substr(0, eq);
            const auto value = token.substr(eq + 1);
            try {
                if (key == "locked")
                    c.locked = parseBool(value);
                else if (key == "centered" && !recentlyChangedLocally())
                    c.centered = parseBool(value);
                else if (key == "optics")
                    c.optics = parseBool(value);
                else if (key == "animate")
                    c.animate = parseBool(value);
                else if (key == "smooth")
                    c.smooth = parseBool(value);
                else if (key == "grid")
                    c.grid = parseBool(value);
                else if (key == "hideOnShare")
                    c.hideOnShare = parseBool(value);
                else if (key == "suspended") {
                    const bool resumed = c.suspended && !parseBool(value);
                    c.suspended        = parseBool(value);
                    if (resumed) {
                        applyTargets();
                        g_state.reveal.snap();
                    }
                }
                else if (key == "zoom" && !recentlyChangedLocally())
                    setZoom(std::stod(value));
                else if (key == "radius" && !recentlyChangedLocally())
                    setRadius(std::stod(value));
                else if (key == "fisheye")
                    c.fisheye = std::clamp(std::stod(value), 0.0, 1.0);
                else if (key == "aberration")
                    c.aberration = std::clamp(std::stod(value), 0.0, 1.0);
                else if (key == "rim") {
                    std::istringstream rgba(value);
                    std::string        part;
                    for (size_t i = 0; i < 4 && std::getline(rgba, part, ','); i++)
                        c.rim[i] = std::stof(part);
                }
            } catch (...) { return "invalid value for " + key; }
        }

        applyTargets();
        kick();
        return "ok";
    }

    void onAxis(IPointer::SAxisEvent event, Event::SCallbackInfo& info) {
        if (!g_state.config.active || event.axis != WL_POINTER_AXIS_VERTICAL_SCROLL || !modifierHeld(HL_MODIFIER_META))
            return;
        info.cancelled = true;
        if (modifierHeld(HL_MODIFIER_SHIFT))
            setRadius(g_state.config.radius * std::exp(-event.delta * 0.009));
        else
            setZoom(g_state.config.zoom * std::exp(-event.delta * 0.015));
        markLocalChange();
        applyTargets();
        kick();
        writeState();
    }

    void onPinchBegin(IPointer::SPinchBeginEvent, Event::SCallbackInfo& info) {
        if (!g_state.config.active || !modifierHeld(HL_MODIFIER_META))
            return;
        info.cancelled      = true;
        g_state.gesture     = modifierHeld(HL_MODIFIER_SHIFT) ? SState::RADIUS : SState::ZOOM;
        g_state.gestureBase = g_state.gesture == SState::ZOOM ? g_state.config.zoom : g_state.config.radius;
    }

    void onPinchUpdate(IPointer::SPinchUpdateEvent event, Event::SCallbackInfo& info) {
        if (g_state.gesture == SState::NONE)
            return;
        info.cancelled = true;
        if (g_state.gesture == SState::ZOOM)
            setZoom(g_state.gestureBase * std::pow(event.scale, 1.5));
        else
            setRadius(g_state.gestureBase * event.scale);
        markLocalChange();
        applyTargets();
        kick();
    }

    void onPinchEnd(IPointer::SPinchEndEvent, Event::SCallbackInfo& info) {
        if (g_state.gesture == SState::NONE)
            return;
        info.cancelled  = true;
        g_state.gesture = SState::NONE;
        markLocalChange();
        writeState();
    }

    void onShare(bool started, uint8_t, const std::string&) {
        g_state.shares = std::max(0, g_state.shares + (started ? 1 : -1));
        applyTargets();
        kick();
    }
}

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    PHANDLE = handle;

    const std::string COMPOSITOR_HASH = __hyprland_api_get_hash();
    const std::string CLIENT_HASH     = __hyprland_api_get_client_hash();
    if (COMPOSITOR_HASH != CLIENT_HASH) {
        HyprlandAPI::addNotification(PHANDLE, "[magnifier] Mismatched Hyprland headers", CHyprColor{1.0, 0.2, 0.2, 1.0}, 10000);
        throw std::runtime_error("[magnifier] version mismatch");
    }

    auto& events = Event::bus()->m_events;
    auto& l      = g_state.listeners;
    l.push_back(events.render.pre.listen([](PHLMONITOR monitor) { onRenderPre(monitor); }));
    l.push_back(events.render.stage.listen([](eRenderStage stage) { onRenderStage(stage); }));
    l.push_back(events.input.mouse.move.listen([](Vector2D, Event::SCallbackInfo&) {
        if (visible() && !g_state.config.pinned)
            kick();
    }));
    l.push_back(events.input.mouse.axis.listen([](IPointer::SAxisEvent event, Event::SCallbackInfo& info) { onAxis(event, info); }));
    l.push_back(events.gesture.pinch.begin.listen([](IPointer::SPinchBeginEvent event, Event::SCallbackInfo& info) { onPinchBegin(event, info); }));
    l.push_back(events.gesture.pinch.update.listen([](IPointer::SPinchUpdateEvent event, Event::SCallbackInfo& info) { onPinchUpdate(event, info); }));
    l.push_back(events.gesture.pinch.end.listen([](IPointer::SPinchEndEvent event, Event::SCallbackInfo& info) { onPinchEnd(event, info); }));
    l.push_back(events.screenshare.state.listen([](bool started, uint8_t type, const std::string& name) { onShare(started, type, name); }));

    g_state.reveal.stiffness = 420;
    g_state.zoom.stiffness = g_state.radius.stiffness = 420;
    g_state.zoom.damping = g_state.radius.damping = 41;
    g_state.zoom.value = g_state.zoom.target = g_state.config.zoom;
    g_state.radius.value = g_state.radius.target = g_state.config.radius;

    HyprlandAPI::addLuaFunction(PHANDLE, "magnifier", "toggle", luaToggle);
    HyprlandAPI::addLuaFunction(PHANDLE, "magnifier", "togglePin", luaTogglePin);
    HyprlandAPI::addLuaFunction(PHANDLE, "magnifier", "togglePlacement", luaTogglePlacement);

    g_state.command = HyprlandAPI::registerHyprCtlCommand(PHANDLE, SHyprCtlCommand{.name = "magnifier", .exact = false, .fn = handleCommand});

    return {"magnifier", "Live circular magnifier with lens optics", "nixos", "1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    g_state.listeners.clear();
    g_pHyprRenderer->m_renderPass.removeAllOfType("CMagnifierPassElement");
    if (!g_state.lastDamage.empty())
        g_pHyprRenderer->damageBox(g_state.lastDamage);
}
