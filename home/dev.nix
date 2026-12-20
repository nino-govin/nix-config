{ lib, pkgs, ... }:

{
  home.packages = with pkgs; [
    claude-code
    nixfmt
    bubblewrap
    gh
    glab
    python3
    black
    pylint
    mypy
    libpq
    uv
    (lib.hiPrio gcc)
    clang
    clang-tools
    cmake
    ninja
    bear
    gnumake
    jdk
    maven
    gradle
    nodejs_24
    pnpm
    vscode
    jetbrains.idea
    postman
    awscli2
    aws-sam-cli
    kubectl
    kubernetes-helm
    go
  ];
}
