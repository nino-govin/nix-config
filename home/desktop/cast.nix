{ pkgs, ... }:

let
  picker = pkgs.writeShellScript "cast-share-picker" ''
    target="/run/user/$(${pkgs.coreutils}/bin/id -u)/cast-target"
    if [ -n "$(${pkgs.findutils}/bin/find "$target" -newermt '-2 minutes' -size +0 2>/dev/null)" ]; then
      output=$(${pkgs.coreutils}/bin/cat "$target")
      echo "[SELECTION]/screen:$output"
      exit 0
    fi
    exec ${pkgs.xdg-desktop-portal-hyprland}/bin/hyprland-share-picker "$@"
  '';
in
{
  xdg.configFile."hypr/xdph.conf".text = ''
    screencopy {
        custom_picker_binary = ${picker}
    }
  '';

  systemd.user.services.gnome-network-displays-daemon = {
    Unit = {
      Description = "GNOME Network Displays daemon";
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.gnome-network-displays}/bin/gnome-network-displays-daemon";
      Restart = "on-failure";
    };
  };
}
