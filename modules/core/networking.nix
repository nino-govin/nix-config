{ pkgs, ... }:

{
  networking = {
    nameservers = [
      "1.1.1.1"
      "1.0.0.1"
    ];
    networkmanager.enable = true;
    wireless.enableHardening = false;
    firewall.trustedInterfaces = [
      "docker0"
      "p2p-+"
    ];
  };

  services.udev.packages = [
    (pkgs.writeTextDir "etc/udev/rules.d/98-p2p-no-wpa-restart.rules" ''
      ACTION=="add|remove", SUBSYSTEM=="net", KERNEL=="p2p-*", RUN:="${pkgs.coreutils}/bin/true"
    '')
  ];

  systemd.services.NetworkManager-wait-online.enable = false;

  services.tailscale = {
    enable = true;
    openFirewall = true;
    extraUpFlags = [ "--accept-dns=false" ];
  };

  environment.systemPackages = [
    pkgs.networkmanagerapplet
    (pkgs.gnome-network-displays.overrideAttrs (old: {
      postPatch = (old.postPatch or "") + ''
        substituteInPlace src/wfd/wfd-media-factory.c \
          --replace-fail "gst_pipeline_set_latency (GST_PIPELINE (pipeline), 500 * GST_MSECOND)" \
                         "gst_pipeline_set_latency (GST_PIPELINE (pipeline), 100 * GST_MSECOND)"
      '';
    }))
  ];
}
