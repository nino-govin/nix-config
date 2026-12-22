{ pkgs, ... }:

{
  nixpkgs.overlays = [
    (final: prev: {
      gnome-network-displays = prev.gnome-network-displays.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace src/wfd/wfd-media-factory.c \
            --replace-fail "gst_pipeline_set_latency (GST_PIPELINE (pipeline), 500 * GST_MSECOND)" \
                           "gst_pipeline_set_latency (GST_PIPELINE (pipeline), 40 * GST_MSECOND)"
          substituteInPlace src/wfd/wfd-media-factory.c \
            --replace-fail '"height", G_TYPE_INT, 1080,' \
                           '"height", G_TYPE_INT, 1080, "pixel-aspect-ratio", GST_TYPE_FRACTION, 1, 1,' \
            --replace-fail '"height", G_TYPE_INT, resolution->height,' \
                           '"height", G_TYPE_INT, resolution->height, "pixel-aspect-ratio", GST_TYPE_FRACTION, 1, 1,'
          substituteInPlace src/nd-pulseaudio.c \
            --replace-fail 'device.description=\"%s\"' "device.description='%s'"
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
