{ hyprlandPlugins }:

hyprlandPlugins.mkHyprlandPlugin {
  pluginName = "hyprland-magnifier";
  version = "1.0";
  src = ./.;

  dontUseCmakeConfigure = true;
  dontUseMesonConfigure = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 magnifier.so $out/lib/libhyprland-magnifier.so
    runHook postInstall
  '';

  meta.description = "Live circular magnifier with lens optics";
}
