{ pkgs, ... }:

{
  home.packages = with pkgs; [
    bat
    btop
    bun
    curl
    direnv
    eza
    fd
    fzf
    git
    jq
    neovim
    nodejs_22
    ripgrep
    tmux
    uv
    yt-dlp
    zellij
    zoxide
  ];
}
