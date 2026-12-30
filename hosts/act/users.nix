{ pkgs, ... }:

{
  users.users."cet" = {
    isNormalUser = true;
    description = "cet";
    extraGroups = [ "networkmanager" "wheel" "input" "minecraft" ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIG7zL5un1d+MGt74a81H4lZbfKueZ5yeR303r/gViMlG" # 9800x3d
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAKMmWUK1wJ7vnBgp3HmtMOv896CENXFxq+XMsy3sRaL" # pixel9a
    ];

    shell = pkgs.nushell;
  };
}
