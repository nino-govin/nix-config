{
  lib,
  pkgs,
  osConfig,
  ...
}:

let
  osuEditorFloat = pkgs.writeShellApplication {
    name = "osu-editor-float";
    runtimeInputs = [
      osConfig.programs.hyprland.package
      pkgs.quickshell
    ];
    text = ''
      exec ${lib.getExe pkgs.python3} ${./osu-editor-float.py}
    '';
  };
in
{
  systemd.user.services.osu-editor-float = {
    Unit = {
      Description = "osu!stable editor: floating over the whole screen (bar hidden) so dialogs stay visible";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = lib.getExe osuEditorFloat;
      Restart = "on-failure";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
