{ pkgs, ... }:

{
  home.packages = with pkgs; [
    btop
    bun
    curl
    eza
    fd
    filebrowser-quantum
    fzf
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
