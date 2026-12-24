{ config, pkgs, ... }:

let
  inherit (config.boot.kernelPackages) kernel msi-ec;
in
{
  boot.extraModulePackages = [
    (msi-ec.overrideAttrs (old: {
      version = "0-unstable-2026-12-12";
      src = pkgs.fetchFromGitHub {
        owner = "BeardOverflow";
        repo = "msi-ec";
        rev = "92102fc149707bc918cd9935eb80aca65c8310d6";
        hash = "sha256-RpuO0pPLUc1cpP58PSEP1wOl8+b9QJG5mRIxOloUxzE=";
      };
      patches = [ ];
      makeFlags = old.makeFlags ++ [
        "-C"
        "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
        "M=$(PWD)"
      ];
    }))
  ];

  boot.kernelModules = [ "msi-ec" ];

  systemd.services.battery-charge-limit = {
    description = "Limit battery charge to 80 %";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-modules-load.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = "echo 80 > /sys/class/power_supply/BAT1/charge_control_end_threshold";
  };
}
