{ config, pkgs, ... }:

let
  dotfilesDir = "${config.home.homeDirectory}/nix-config/dotfiles";
  whatpulseAppImage = "${config.home.homeDirectory}/Applications/WhatPulse.AppImage";
in

{
  home.username = "cet";
  home.homeDirectory = "/home/cet";
  home.stateVersion = "26.05";

  xdg.configFile."nvim".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/nvim";
  xdg.configFile."nushell/config.nu".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/nu/config.nu";
  xdg.configFile."nushell/env.nu".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/nu/env.nu";
  xdg.configFile."nushell/user".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/nu/user";
  xdg.configFile."nushell/autoload/nixos.nu".source = config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/nu-nixos/nixos.nu";
  xdg.configFile."fontconfig/conf.d/10-hm-fonts.conf".force = true;

  home.activation.whatpulse = config.lib.dag.entryBetween [ "reloadSystemd" ] [ "writeBoundary" ] ''
    mkdir -p "${config.home.homeDirectory}/Applications"
    if [ ! -f "${whatpulseAppImage}" ]; then
      ${pkgs.curl}/bin/curl -fsSL -o "${whatpulseAppImage}" \
        "https://releases.whatpulse.org/latest/linux/whatpulse-linux-latest_amd64.AppImage" \
        && chmod +x "${whatpulseAppImage}"
    fi
  '';

  xdg.configFile."autostart/whatpulse.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=WhatPulse
    Exec=${whatpulseAppImage}
    X-GNOME-Autostart-enabled=true
  '';
}
