{
  lib,
  pkgs,
  host,
  osConfig,
  ...
}:

let
  hyprctl = osConfig.programs.hyprland.package;
  profileFile = ''"''${XDG_DATA_HOME:-$HOME/.local/share}/power-profile"'';

  adaptiveRefreshRate = pkgs.writeShellApplication {
    name = "adaptive-refresh-rate";
    runtimeInputs = [
      hyprctl
      pkgs.gnugrep
      pkgs.procps
    ];
    text = ''
      profile=$(cat ${profileFile} 2>/dev/null || echo balanced)

      rate=${toString host.monitor.refresh.min}
      rule='${host.monitorLua host.monitor.refresh.min}'
      use_max() {
        rate=${toString host.monitor.refresh.max}
        rule='${host.monitorLua host.monitor.refresh.max}'
      }

      case "$profile" in
        performance) use_max ;;
        economy) ;;
        *)
          if pgrep -x "osu!.exe" >/dev/null || pgrep -x wine >/dev/null; then
            exit 0
          fi
          for ac in /sys/class/power_supply/AC*/online /sys/class/power_supply/ADP*/online; do
            if [ -f "$ac" ] && [ "$(cat "$ac")" = 1 ]; then
              use_max
            fi
          done
          ;;
      esac

      hyprctl monitors | grep -q "${host.monitor.resolution}@$rate\.[0-9]* at " || hyprctl eval "$rule"
    '';
  };

  setPowerProfile = pkgs.writeShellApplication {
    name = "set-power-profile";
    runtimeInputs = [ hyprctl ];
    text = ''
      mode="''${1:-}"
      case "$mode" in
        performance | balanced | economy) ;;
        *) exit 1 ;;
      esac

      /run/wrappers/bin/sudo /run/current-system/sw/bin/power-profile-apply "$mode"
      echo "$mode" >${profileFile}

      ${lib.getExe adaptiveRefreshRate}

      visuals=true
      [ "$mode" = economy ] && visuals=false
      hyprctl eval "hl.config({ animations = { enabled = $visuals }, decoration = { blur = { enabled = $visuals }, shadow = { enabled = $visuals } } })"
    '';
  };

  restorePowerProfile = pkgs.writeShellApplication {
    name = "restore-power-profile";
    text = ''
      exec ${lib.getExe setPowerProfile} "$(cat ${profileFile} 2>/dev/null || echo balanced)"
    '';
  };
in
{
  home.file.".local/bin/set-power-profile".source = lib.getExe setPowerProfile;

  systemd.user.services.power-profile-restore = {
    Unit = {
      Description = "Reapply the saved power profile";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = lib.getExe restorePowerProfile;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  systemd.user.services.adaptive-refresh-rate = {
    Unit = {
      Description = "Adaptive refresh rate based on power state";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe adaptiveRefreshRate;
    };
  };

  systemd.user.timers.adaptive-refresh-rate = {
    Unit = {
      Description = "Timer for adaptive refresh rate";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Timer = {
      OnBootSec = "30s";
      OnUnitActiveSec = "10s";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
