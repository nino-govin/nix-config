{ hyprlandPlugins }:

hyprlandPlugins.mkHyprlandPlugin {
  pluginName = "hyprland-keycast";
  version = "1.0";
  src = ./.;

  dontUseCmakeConfigure = true;
  dontUseMesonConfigure = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 keycast.so $out/lib/libhyprland-keycast.so
    runHook postInstall
  '';

  meta.description = "Broadcasts shortcuts over Hyprland IPC for an on-screen key display";
}
