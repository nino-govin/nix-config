#!/usr/bin/env python3
"""Garde l'éditeur d'osu!stable flottant sur tout l'écran, le jeu en plein écran.

osu!stable (via umu/Proton) est une seule fenêtre X11 (classe steam_app_0) dont
le titre change : "osu!" (menu/jeu) ou "osu!  - … .osu" (éditeur). Hyprland dessine
une fenêtre plein écran au-dessus des flottants et la sort du plein écran dès
qu'un dialogue WinForms s'ouvre. En mode éditeur on la rend donc flottante, sur
tout le moniteur (osu! rend en résolution fixe : toute fenêtre plus petite rogne
l'image), et on masque la barre Quickshell, qui la recouvrirait (couche top).
Hors éditeur, plein écran normal et barre réaffichée.
"""

import json
import os
import select
import signal
import socket
import subprocess
import sys
import time

WIN_CLASS = "steam_app_0"
EVENTS = ("windowtitlev2>>", "fullscreen>>", "openwindow>>", "closewindow>>", "changefloatingmode>>")
DEBOUNCE = 0.1
SETTLE = 0.3


def hyprctl_json(*args):
    out = subprocess.run(["hyprctl", "-j", *args], capture_output=True, text=True, check=True).stdout
    return json.loads(out)


def lua(code):
    subprocess.run(["hyprctl", "eval", code], capture_output=True, text=True, check=False)


def set_bar_hidden(hidden):
    fn = "hide" if hidden else "unhide"
    subprocess.run(["qs", "ipc", "call", "statusbar", fn], capture_output=True, text=True, check=False)


def find_osu():
    for c in hyprctl_json("clients"):
        if c["class"] == WIN_CLASS and c["title"].startswith("osu!"):
            return c
    return None


def target_geometry(client):
    """Moniteur entier en coordonnées logiques (la barre est masquée en mode éditeur)."""
    for m in hyprctl_json("monitors"):
        if m["id"] == client["monitor"]:
            return (m["x"], m["y"], round(m["width"] / m["scale"]), round(m["height"] / m["scale"]))
    return None


def to_editor(client):
    sel = f"'address:{client['address']}'"
    if client["fullscreen"] != 0:
        lua(f"hl.dispatch(hl.dsp.window.fullscreen_state({{ window = {sel}, action = 'set', internal = 0, client = -1 }}))")
    if not client["floating"]:
        lua(f"hl.dispatch(hl.dsp.window.float({{ window = {sel}, action = 'enable' }}))")
    geo = target_geometry(client)
    if geo is None:
        return
    x, y, w, h = geo
    if client["at"] != [x, y]:
        lua(f"hl.dispatch(hl.dsp.window.move({{ window = {sel}, x = {x}, y = {y}, relative = false }}))")
    if client["size"] != [w, h]:
        lua(f"hl.dispatch(hl.dsp.window.resize({{ window = {sel}, x = {w}, y = {h}, relative = false }}))")


def to_game(client):
    """Flottant -> tuilé + plein écran. Réévalue l'état après chaque action : dé-flotter
    une fenêtre déjà plein écran (osu! le redemande seul) peut la sortir du plein écran."""
    for _ in range(5):
        if client is None or client["title"].endswith(".osu"):
            return
        sel = f"'address:{client['address']}'"
        if client["floating"]:
            log("jeu: float disable")
            lua(f"hl.dispatch(hl.dsp.window.float({{ window = {sel}, action = 'disable' }}))")
        elif client["fullscreen"] != 2:
            log("jeu: fullscreen_state 2 2")
            lua(f"hl.dispatch(hl.dsp.window.fullscreen_state({{ window = {sel}, action = 'set', internal = 2, client = 2 }}))")
        else:
            return
        time.sleep(SETTLE)
        client = find_osu()


def log(msg):
    print(f"{time.strftime('%H:%M:%S')} {msg}", file=sys.stderr, flush=True)


def main():
    sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
    runtime = os.environ.get("XDG_RUNTIME_DIR")
    if not sig or not runtime:
        print("HYPRLAND_INSTANCE_SIGNATURE / XDG_RUNTIME_DIR manquant", file=sys.stderr)
        return 1

    sock = socket.socket(socket.AF_UNIX)
    sock.connect(f"{runtime}/hypr/{sig}/.socket2.sock")

    def restore_bar(*_):
        set_bar_hidden(False)
        sys.exit(0)

    signal.signal(signal.SIGTERM, restore_bar)
    signal.signal(signal.SIGINT, restore_bar)

    last_editor = None  # None = fenêtre osu! inconnue/fermée
    bar_hidden = False
    buf = b""
    dirty = True
    while True:
        ready, _, _ = select.select([sock], [], [], DEBOUNCE if dirty else None)
        if ready:
            data = sock.recv(65536)
            if not data:
                return 0  # Hyprland est parti (la barre disparaît avec lui)
            buf += data
            while b"\n" in buf:
                line, buf = buf.split(b"\n", 1)
                if line.decode(errors="replace").startswith(EVENTS):
                    dirty = True
            continue

        dirty = False
        client = find_osu()
        editor = client is not None and client["title"].endswith(".osu")
        if editor and not bar_hidden:
            log("entrée éditeur")
            set_bar_hidden(True)
            bar_hidden = True
        if client is None:
            last_editor = None
        elif editor:
            to_editor(client)  # idempotent : corrige aussi un plein écran redemandé par osu!
            # Hyprland décale les flottants quand la zone réservée de la barre change :
            # on revérifie la géométrie une fois que ça s'est stabilisé.
            time.sleep(SETTLE)
            client = find_osu()
            if client is not None and client["title"].endswith(".osu"):
                to_editor(client)
            last_editor = True
        else:
            if last_editor:
                log(f"sortie éditeur ({client['title'][:30]!r})")
                to_game(client)  # on ne force le plein écran qu'à la sortie de l'éditeur
            last_editor = False
        if not editor and bar_hidden:
            set_bar_hidden(False)  # après le plein écran : sinon la barre passe devant le jeu
            bar_hidden = False


if __name__ == "__main__":
    sys.exit(main())
