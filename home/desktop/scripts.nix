{ pkgs, ... }:

{
  home.packages = [
    pkgs.satty
    (pkgs.writeShellApplication {
      name = "screenshot";
      runtimeInputs = with pkgs; [
        grim
        slurp
        wl-clipboard
        libnotify
      ];
      text = ''
        dir="''${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
        file="$dir/$(date +%Y%m%d_%H%M%S).png"
        mkdir -p "$dir"
        capture() {
          hyprctl magnifier set suspended=1 >/dev/null 2>&1 || true
          grim "$@" "$file"
          hyprctl magnifier set suspended=0 >/dev/null 2>&1 || true
        }
        case "''${1:-screen}" in
          area) geometry=$(slurp) || exit 0; capture -g "$geometry" ;;
          *) capture ;;
        esac
        wl-copy --type image/png < "$file"
        qs ipc call screenshot open "$file" \
          || notify-send -a Screenshot -i "$file" "Screenshot" "Copied to clipboard · $(basename "$file")"
      '';
    })
  ];
}
