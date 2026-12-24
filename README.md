<div align="center">

# nino-nixos

**A NixOS laptop that feels alive.**<br>
Flakes + home-manager · Hyprland configured in Lua · a hand-tuned Quickshell desktop · and a pixel crab that reacts to Claude Code.

![NixOS 26.05](https://img.shields.io/badge/NixOS-26.05-5277C3?logo=nixos&logoColor=white)
![Hyprland](https://img.shields.io/badge/Hyprland-Lua%20config-58E1FF?logo=hyprland&logoColor=white)
![Quickshell](https://img.shields.io/badge/Quickshell-QML-41CD52?logo=qt&logoColor=white)
![NVIDIA PRIME](https://img.shields.io/badge/NVIDIA-PRIME%20offload-76B900?logo=nvidia&logoColor=white)

<img src="docs/media/desktop.png" alt="Desktop with floating widgets and Clawd" width="100%">

</div>

## Highlights

- **A shell built for this machine.** Status bar, launcher, control and utility centers, energy and memory panels, notifications, OSD, lock screen and greeter, all in QML. Panels melt out of the screen edges as one liquid surface.
- **Colors that follow the wallpaper.** Pick a wallpaper and the shell, GTK, Qt and kitty themes are regenerated from it.
- **A desktop worth looking at.** Movable floating cards for clock, weather, calendar, CPU/GPU, air quality, network and disk sit right on the wallpaper.
- **A magnifier for pixel peeping.** A live lens (<kbd>Super</kbd>+<kbd>Z</kbd>) drawn by a custom Hyprland plugin, with a color picker, coordinates and a ruler.
- **Clawd.** A pixel-art crab lives on the desktop, jumps between widgets and acts out what Claude Code is doing in real time.
- **Battery-aware.** Three power profiles drive CPU limits, Wi-Fi power save, the refresh rate (240 ↔ 60 Hz) and visual effects in one click, and the dGPU stays powered off until something asks for it.

## A tour of the shell

<img src="docs/media/wallpaper.webp" alt="Wallpaper picker and theme regeneration" width="100%">

<p align="center"><b>Wallpaper picker</b> (<kbd>Super</kbd>+<kbd>W</kbd>): a new wallpaper sweeps in and the whole desktop is recolored from it.</p>

<table>
  <tr>
    <td width="50%"><img src="docs/media/launcher.webp" alt="Launcher"></td>
    <td width="50%"><img src="docs/media/panels.webp" alt="Bar panels"></td>
  </tr>
  <tr>
    <td><b>Launcher</b>: apps, commands and clipboard history (<kbd>Super</kbd>+<kbd>D</kbd>, <kbd>Super</kbd>+<kbd>V</kbd>).</td>
    <td><b>Bar panels</b>: memory, power profiles, notifications and calendar, power menu, media and volume.</td>
  </tr>
  <tr>
    <td><img src="docs/media/tiling.webp" alt="Hyprland tiling"></td>
    <td><img src="docs/media/keybinds.webp" alt="Keybind cheatsheet"></td>
  </tr>
  <tr>
    <td><b>Hyprland</b>: dwindle tiling, configured in Lua.</td>
    <td><b>Keybind cheatsheet</b> (<kbd>Super</kbd>+<kbd>F1</kbd>), generated live from the bind descriptions in <code>hyprland.lua</code>.</td>
  </tr>
</table>

<details>
<summary><b>Settings app</b></summary>
<br>
<img src="docs/media/settings.png" alt="Settings" width="70%">

Appearance, colors, launcher, wallpaper, bar, session, floating widgets, Clawd, the magnifier, animations and app integrations are all editable from the shell itself. Runtime settings live outside the repo, so tweaking them never dirties the config.
</details>

The shell is a Hyprland port of [JAQC-shell](https://github.com/MystiaFin/JAQC-shell) by MystiaFin, extended with the energy and memory panels, the keybind cheatsheet, more desktop widgets and Clawd.

## Meet Clawd

<table>
  <tr>
    <td width="50%"><img src="docs/media/clawd-music.webp" alt="Clawd idling with headphones"></td>
    <td width="50%"><img src="docs/media/clawd-throw.webp" alt="Throwing Clawd onto a widget"></td>
  </tr>
  <tr>
    <td>He wanders, naps, reads the paper, sips coffee, blows bubbles, plays osu!mania, and listens to music when something is playing.</td>
    <td>Grab him and throw him: he has real platform physics, lands on the widgets, follows them when they move and pokes them for fun.</td>
  </tr>
</table>

Clawd is driven by [Claude Code hooks](https://docs.anthropic.com/en/docs/claude-code/hooks). Every session reports its state, and the crab acts it out: he thinks while Claude thinks, puts on a costume for each tool (detective for reads, glasses and laptop for edits, hard hat for shell commands, explorer for the web, conductor for subagents), and peeks out of the screen corner, waving, when a session waits for your permission. Clicking him focuses the right terminal.

He gets around: he chains jumps between widgets, climbs the screen edges, throws a grappling hook, or blows up a balloon and floats there, unless it bursts on the way. Widgets with no room on top become monkey bars he hangs from, and he opens an umbrella to glide down from high perches. Up there he sits with his legs dangling, scans the horizon with binoculars, or wobbles at the edge. His eyes follow the cursor and, if it lingers, he walks over. Shake him and stars start circling his head, more the harder you shake, fading if you stop; he lands as dizzy as you left him. Throw him hard against a screen edge and he splats, then slides down faster and faster.

He also reacts to the machine: a fan when the CPU is hot, a battery when charging or nearly empty, an umbrella, snow hat or sunglasses depending on the weather, a nightcap when he sleeps at night, flying packets under heavy traffic, and juggling RAM sticks when memory is nearly full.

Everything he does makes a little 8-bit noise: a chime when Claude needs you or hands the turn back, squeaks and thuds when you grab, shake or throw him, boings and pops for his stunts, and soft footsteps, snores and keyboard clicks the rest of the time. Each group has its own volume in the settings.

<img src="docs/media/clawd-moods.png" alt="Clawd moods" width="100%">

<details>
<summary><b>Every animation</b></summary>
<br>
<img src="home/quickshell/widgets/clawd/assets/showcase.gif" alt="All Clawd animations" width="100%">

The sprites are generated from code: `assets/src/clawd.py` describes every frame, Aseprite builds the sheet, and `assets/src/showcase.py` renders this grid. `assets/src/sounds.py` synthesizes every sound, and `ClawdSounds.js` ties them to animation frames.
</details>

## Hardware

| | |
| --- | --- |
| Laptop | MSI Pulse 16 AI C1VGKG |
| CPU | Intel Core Ultra 7 155H |
| GPU | Intel iGPU (primary) + NVIDIA GeForce RTX 4070 Laptop (PRIME offload) |
| RAM | 32 GB DDR5 |
| Display | internal `eDP-1`, 2560x1600 @ 240 Hz, scale 1.6 |

## Usage

```bash
rebuild                      # sudo nixos-rebuild switch --flake /etc/nixos#nixos
update                       # nix flake update + rebuild
cleanup                      # sudo nix-collect-garbage -d
nix fmt                      # format every .nix file (nixfmt-tree)
nixos-rebuild build --flake .#nixos   # build without switching, result in ./result
```

If the Quickshell greeter breaks, pick the `tuigreet` specialisation in the boot menu (hold <kbd>Space</kbd> during boot, the timeout is 0).

## Under the hood

<details>
<summary><b>Repository layout</b></summary>

```
.
├── flake.nix                     # inputs, nixosSystem, home-manager wiring, formatter
├── hosts/nixos/
│   ├── default.nix               # hostname, stateVersion, imports modules/
│   ├── vars.nix                  # shared values: user name, monitor spec, monitorLua helper
│   └── hardware-configuration.nix
├── modules/                      # NixOS (system) modules
│   ├── core/                     # boot, nix settings + overlays, locale, networking, users, security
│   ├── hardware/                 # nvidia, power (auto-cpufreq, power profiles), msi-ec, audio, bluetooth
│   ├── desktop/                  # Hyprland + portals, greetd/Quickshell greeter, fonts, Clawd hooks, desktop CLI tools
│   ├── services/                 # ollama + AI tools, gaming, docker, nix-ld
│   └── packages.nix              # base CLI tools available to every user (and root)
├── home/                         # home-manager modules
│   ├── default.nix               # user identity, session variables
│   ├── desktop/                  # Hyprland (+ hyprland.lua, magnifier plugin), Quickshell service, hypridle, power scripts, screenshot
│   ├── shell/                    # zsh, starship, kitty, direnv, git, ssh/keychain
│   ├── theming.nix               # GTK, Qt (qtct), cursor
│   ├── apps.nix                  # GUI apps, Firefox, Steam (NVIDIA) desktop entry, Aseprite
│   ├── dev.nix                   # toolchains, IDEs, CLI dev tools
│   └── quickshell/               # Quickshell QML sources (shell + greeter), not a Nix module
└── docs/media/                   # README screenshots and clips
```

| What | Where |
| --- | --- |
| Value shared by system and home (user, monitor) | `hosts/nixos/vars.nix`, received as the `host` module argument |
| Tool needed by root, system services or the greeter | `modules/packages.nix` or the relevant system module |
| Tool called by Hyprland binds, Quickshell or hypridle | `modules/desktop/default.nix` |
| Personal app or dev tool | `home/apps.nix` or `home/dev.nix` |
| Environment variables for NVIDIA offload | `nvidiaOffloadEnv` module argument, defined in `modules/hardware/nvidia.nix` |
</details>

<details>
<summary><b>NVIDIA and boot</b></summary>

- PRIME offload: the Intel iGPU drives the display, the dGPU is only used through `nvidia-offload <cmd>` (or the `nvidiaOffloadEnv` variables). Fine-grained power management lets the dGPU power off when idle.
- The NVIDIA kernel modules are removed from `modules-load.d` and loaded asynchronously by a udev rule (`modprobe nvidia_drm` when the PCI device appears), so loading them no longer blocks `sysinit.target`.
- `nvidia-drm fbdev=0` is set in `modprobe.d/zz-…` so it overrides the NixOS default.
- Steam has an extra "Steam (NVIDIA)" launcher; osu! stable is wrapped with the offload variables directly.
- The NVMe drive sits behind Intel VMD (locked on in the BIOS), which drops one interrupt at boot. With the default 30 s NVMe I/O timeout the initrd stalled; `nvme_core.io_timeout=2` (in `modules/hardware/power.nix`) brings this down to a couple of seconds.
</details>

<details>
<summary><b>Power profiles</b></summary>

| Profile | CPU | Wi-Fi power save | Refresh rate | Animations / blur |
| --- | --- | --- | --- | --- |
| performance | auto-cpufreq, turbo on | off | always 240 Hz | on |
| balanced | auto-cpufreq, turbo on | on | 240 Hz on AC, 60 Hz on battery | on |
| economy | auto-cpufreq stopped, turbo off, 800 MHz cap, dGPU autosuspend | on | always 60 Hz | off |

Quickshell (`PowerProfileService.qml`) runs `~/.local/bin/set-power-profile <mode>`, which

1. runs the root part, `power-profile-apply` (allowed without password through a sudo rule),
2. stores the mode in `~/.local/share/power-profile`,
3. applies the refresh rate and visual effects through `hyprctl eval`.

The `adaptive-refresh-rate` user timer runs every 10 s and switches between 240 Hz and 60 Hz depending on the charger in the `balanced` profile (never while osu!/wine is running), and enforces the fixed rate of the two other profiles. It only touches the monitor when the rate has to change. `power-profile-restore` reapplies the saved profile at login. On battery, Quickshell polls at most every 10 s unless a panel is open (`BatteryService.pollInterval`).

`modules/hardware/msi-ec.nix` loads the upstream `msi-ec` driver, because the in-kernel one does not know this laptop's firmware. It exposes the charge limit (`/sys/class/power_supply/BAT1/charge_control_end_threshold`) and the shift, fan and super battery modes (`/sys/devices/platform/msi-ec/`). The `battery-charge-limit` service sets the limit to 80 % at boot (charging resumes below 70 %), because the auto-cpufreq charge thresholds do not support MSI. For a full charge, write `100` to the threshold file; `sudo systemctl restart battery-charge-limit` or a reboot restores 80 %.

Ollama is not started at boot, since it wakes the dGPU: run `sudo systemctl start ollama` when needed.
</details>

<details>
<summary><b>Desktop, greeter and Clawd plumbing</b></summary>

- Hyprland reads `~/.config/hypr/hyprland.lua`, generated by home-manager: monitor and cursor lines from Nix, then `require("config")` loads `home/desktop/hyprland.lua`. `hyprctl dispatch` takes Lua (`hl.dsp.*`), not the legacy dispatcher syntax.
- Quickshell runs as a systemd user service. `~/.config/quickshell` is an out-of-store symlink to `home/quickshell/`, so QML edits apply without a rebuild. Runtime files written by Quickshell (`settings.json`, generated GTK/Qt/terminal colors, wallpaper selection) are gitignored.
- Quickshell IPC drives the launcher, clipboard, wallpaper picker, power menu, lock screen, media/brightness keys and Clawd: `qs ipc call <target> <function>`.
- hypridle: screen off after 2 min, lock after 3 min (Quickshell lock screen), suspend after 10 min.
- greetd starts a minimal Hyprland (`modules/desktop/greeter.nix`) that runs `home/quickshell/greeter.qml`. Its state (avatar, last session) lives in `/var/lib/jaqc-greeter`. The greeter reads the QML straight from `/etc/nixos`, so the repo must stay at that path.
- Clawd: `modules/desktop/clawd.nix` installs `clawd-hook` and registers it in the Claude Code managed settings. The hook keeps one file per session under `$XDG_RUNTIME_DIR/clawd` and merges them into `state.json` (most urgent session wins, dead sessions are dropped by PID), which `ClawdService.qml` watches. Try `qs ipc call crab perform umbrella` or `qs ipc call crab perch balloon` (also `jump`, `climb`, `grapple`, `dangle`).
</details>

<details>
<summary><b>Magnifier plugin</b></summary>

A screen-space layer can't magnify the screen without capturing itself, so the lens is a Hyprland plugin (`home/desktop/hyprland-magnifier/`, built with `hyprlandPlugins.mkHyprlandPlugin` and loaded by home-manager). It adds a render pass element at `RENDER_LAST_MOMENT` that copies the frame around the cursor and draws the lens with its own GLES shader: sharp center, fisheye and chromatic aberration toward the rim, pixel grid above 6×.

| Keys | Action |
| --- | --- |
| <kbd>Super</kbd>+<kbd>Z</kbd> | Open / close |
| <kbd>Super</kbd>+<kbd>Shift</kbd>+<kbd>Z</kbd> | Pin the lens in place / follow the cursor |
| <kbd>Super</kbd>+<kbd>Alt</kbd>+<kbd>Z</kbd> | Lens beside the cursor / on the cursor |
| <kbd>Super</kbd>+<kbd>Ctrl</kbd>+<kbd>Z</kbd> | Hide / show the pointer while the lens is on it |
| <kbd>Super</kbd>+scroll or pinch | Zoom (1.5–16×) |
| <kbd>Super</kbd>+<kbd>Shift</kbd>+scroll or pinch | Lens size |
| <kbd>Super</kbd>+<kbd>C</kbd> (lens open) | Copy the hex color under the lens center |
| <kbd>Super</kbd>+<kbd>R</kbd> (lens open) | Set / clear a ruler anchor, measured to the cursor |

- The plugin owns the open, pinned, placement and hide-cursor state. Binds call `hl.plugin.magnifier.toggle()`, `togglePin()`, `togglePlacement()` and `toggleCursor()` directly; `hyprctl magnifier toggle|togglePin|togglePlacement|toggleCursor|state` does the same from a shell. Hiding the pointer sets `cursor:invisible` while the lens is open, on the cursor and not pinned.
- `MagnifierService.qml` pushes the settings (zoom, size, optics, tools, theme rim color, lock state, power profile) with `hyprctl magnifier set key=value…` and mirrors the plugin state from `$XDG_RUNTIME_DIR/hypr-magnifier-state`. The economy profile turns optics and animation off.
- It only redraws while something moves: springs animating, pointer motion, or another surface repainting. The color is read back asynchronously (PBO + fence), so the GPU never stalls.
- The lens hides itself during screen sharing; the `screenshot` script suspends it around `grim`.
- Plugin changes need `rebuild` and a new Hyprland session. Hot-reloading it with `hyprctl plugin` can crash the compositor.
</details>

## Reusing this config

This configuration targets one specific laptop. Before reusing it, adapt `hosts/nixos/vars.nix` (user, monitor), `hosts/nixos/hardware-configuration.nix`, the PRIME bus IDs in `modules/hardware/nvidia.nix`, the dGPU PCI path in `modules/hardware/power.nix`, and the AZERTY bindings in `home/desktop/hyprland.lua`.
