{ pkgs, ... }:

{
  nixpkgs.overlays = [
    (final: prev: {
      gnome-network-displays = prev.gnome-network-displays.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace src/wfd/wfd-media-factory.c \
            --replace-fail "gst_pipeline_set_latency (GST_PIPELINE (pipeline), 500 * GST_MSECOND)" \
                           "gst_pipeline_set_latency (GST_PIPELINE (pipeline), 100 * GST_MSECOND)"
          substituteInPlace src/nd-systemd-helpers.c \
            --replace-fail "/usr/libexec/gnome-network-displays-stream" \
                           "$out/libexec/gnome-network-displays-stream"
        '';
      });
    })
  ];

  networking = {
    wireless.enableHardening = false;
    firewall.trustedInterfaces = [ "p2p-+" ];
  };

  services.udev.packages = [
    (pkgs.writeTextDir "etc/udev/rules.d/98-p2p-no-wpa-restart.rules" ''
      ACTION=="add|remove", SUBSYSTEM=="net", KERNEL=="p2p-*", RUN:="${pkgs.coreutils}/bin/true"
    '')
  ];

  environment.systemPackages = [ pkgs.gnome-network-displays ];
}
