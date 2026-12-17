{ pkgs, lib, antigravity-cli, taskman, ... }:

{
  # nixpkgs の claude-code は release ブランチだと数ヶ月遅れるので、
  # 公式リリースの manifest.json を自前で pin して最新版を使う。
  # 更新: ./pkgs/claude-code/update.sh
  nixpkgs.overlays = [
    (final: prev: {
      claude-code = prev.claude-code.override {
        manifest = lib.importJSON ../../pkgs/claude-code/manifest.json;
      };
    })
  ];

  users.users."cet".packages = with pkgs; [
    kdePackages.kate
    discord
    claude-code
    antigravity-cli
    cloudflared

    gh
    gitui
    floorp-bin
    taskman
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
  ];
}
