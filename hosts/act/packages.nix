{ pkgs, lib, antigravity-cli, taskman, ... }:

{
  users.users."cet".packages = with pkgs; [
    kdePackages.kate
    discord
    antigravity-cli
    cloudflared

    gh
    gitui
    taskman
    cmake
    clang
    clang-tools
    rustup
    nodejs_26
    typescript
    typescript-language-server
    vscode-langservers-extracted

    tree-sitter
    fzf
    ripgrep
    taplo
    prettier
  ];

  environment.systemPackages = with pkgs; [
    kdePackages.fcitx5-configtool

    vim
    neovim
    wget
    git
    nushell
    tmux
    fastfetch
    wl-clipboard
    p7zip

    distrobox
  ];
}
