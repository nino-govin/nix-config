#include <hyprland/src/Compositor.hpp>
#include <hyprland/src/devices/IKeyboard.hpp>
#include <hyprland/src/devices/IPointer.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/managers/EventManager.hpp>
#include <hyprland/src/managers/SeatManager.hpp>
#include <hyprland/src/managers/SessionLockManager.hpp>
#include <hyprland/src/managers/input/InputManager.hpp>
#include <hyprland/src/plugins/PluginAPI.hpp>

#include <xkbcommon/xkbcommon.h>

#include <array>
#include <format>
#include <sstream>
#include <string>
#include <vector>

static HANDLE PHANDLE = nullptr;

namespace {
    struct SState {
        bool                             enabled = false;
        bool                             allKeys = false;
        std::vector<CHyprSignalListener> listeners;
        SP<SHyprCtlCommand>              command;
    } g_state;

    constexpr std::array MODIFIER_SYMS = {XKB_KEY_Shift_L,   XKB_KEY_Shift_R,   XKB_KEY_Control_L,        XKB_KEY_Control_R,
                                          XKB_KEY_Alt_L,     XKB_KEY_Alt_R,     XKB_KEY_Super_L,          XKB_KEY_Super_R,
                                          XKB_KEY_Meta_L,    XKB_KEY_Meta_R,    XKB_KEY_ISO_Level3_Shift, XKB_KEY_ISO_Level5_Shift,
                                          XKB_KEY_Caps_Lock, XKB_KEY_Num_Lock,  XKB_KEY_Hyper_L,          XKB_KEY_Hyper_R};

    void broadcastState() {
        g_pEventManager->postEvent(SHyprIPCEvent{"keycaststate", std::format("{},{}", (int)g_state.enabled, (int)g_state.allKeys)});
    }

    std::string modifierNames(uint32_t mods) {
        std::string out;
        const auto  add = [&](const char* name) {
            if (!out.empty())
                out += "+";
            out += name;
        };
        if (mods & HL_MODIFIER_META)
            add("SUPER");
        if (mods & HL_MODIFIER_CTRL)
            add("CTRL");
        if (mods & HL_MODIFIER_ALT)
            add("ALT");
        if (mods & HL_MODIFIER_SHIFT)
            add("SHIFT");
        return out;
    }

    void onKey(IKeyboard::SKeyEvent event, Event::SCallbackInfo&) {
        if (!g_state.enabled || event.state != WL_KEYBOARD_KEY_STATE_PRESSED)
            return;
        if (g_pSessionLockManager && g_pSessionLockManager->isSessionLocked())
            return;

        const auto keyboard = g_pSeatManager->m_keyboard.lock();
        if (!keyboard || !keyboard->m_xkbState)
            return;

        const auto sym = xkb_state_key_get_one_sym(keyboard->m_xkbState, event.keycode + 8);
        if (sym == XKB_KEY_NoSymbol || std::ranges::find(MODIFIER_SYMS, sym) != MODIFIER_SYMS.end())
            return;

        const auto mods     = g_pInputManager->getModsFromAllKBs();
        const auto codepoint = xkb_keysym_to_utf32(sym);
        const bool special  = codepoint == 0 || codepoint < 0x20 || codepoint == 0x7f;
        const bool shortcut = mods & (HL_MODIFIER_META | HL_MODIFIER_CTRL | HL_MODIFIER_ALT);
        if (!g_state.allKeys && !shortcut && !special)
            return;

        std::array<char, 64> name{};
        xkb_keysym_get_name(xkb_keysym_to_upper(sym), name.data(), name.size());
        std::array<char, 16> text{};
        if (!special)
            xkb_keysym_to_utf8(sym, text.data(), text.size());

        g_pEventManager->postEvent(SHyprIPCEvent{"keycast", std::format("{}|{}|{}", modifierNames(mods), name.data(), text.data())});
    }

    void onButton(IPointer::SButtonEvent event, Event::SCallbackInfo&) {
        if (!g_state.enabled || event.state != WL_POINTER_BUTTON_STATE_PRESSED)
            return;
        if (g_pSessionLockManager && g_pSessionLockManager->isSessionLocked())
            return;

        const auto pos = g_pInputManager->getMouseCoordsInternal();
        g_pEventManager->postEvent(SHyprIPCEvent{"keycastclick", std::format("{:.0f},{:.0f},{}", pos.x, pos.y, event.button)});
    }

    void setEnabled(bool enabled) {
        g_state.enabled = enabled;
        broadcastState();
    }

    int luaToggle(lua_State*) {
        setEnabled(!g_state.enabled);
        return 0;
    }

    std::string handleCommand(eHyprCtlOutputFormat, std::string request) {
        std::istringstream stream(request);
        std::string        token;
        stream >> token;
        stream >> token;

        if (token == "state")
            return std::format("{} {}", (int)g_state.enabled, (int)g_state.allKeys);
        if (token == "toggle") {
            setEnabled(!g_state.enabled);
            return "ok";
        }
        if (token != "set")
            return "usage: keycast state | keycast toggle | keycast set enabled=0|1 all=0|1";

        while (stream >> token) {
            const auto eq = token.find('=');
            if (eq == std::string::npos)
                continue;
            const auto key   = token.substr(0, eq);
            const bool value = token.substr(eq + 1) == "1";
            if (key == "enabled")
                g_state.enabled = value;
            else if (key == "all")
                g_state.allKeys = value;
        }
        broadcastState();
        return "ok";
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
        HyprlandAPI::addNotification(PHANDLE, "[keycast] Mismatched Hyprland headers", CHyprColor{1.0, 0.2, 0.2, 1.0}, 10000);
        throw std::runtime_error("[keycast] version mismatch");
    }

    g_state.listeners.push_back(
        Event::bus()->m_events.input.keyboard.key.listen([](IKeyboard::SKeyEvent event, Event::SCallbackInfo& info) { onKey(event, info); }));
    g_state.listeners.push_back(
        Event::bus()->m_events.input.mouse.button.listen([](IPointer::SButtonEvent event, Event::SCallbackInfo& info) { onButton(event, info); }));

    HyprlandAPI::addLuaFunction(PHANDLE, "keycast", "toggle", luaToggle);
    g_state.command = HyprlandAPI::registerHyprCtlCommand(PHANDLE, SHyprCtlCommand{.name = "keycast", .exact = false, .fn = handleCommand});

    return {"keycast", "Broadcasts shortcuts over Hyprland IPC for an on-screen key display", "nixos", "1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    g_state.listeners.clear();
}
