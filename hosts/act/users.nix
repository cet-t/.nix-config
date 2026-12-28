{ pkgs, ... }:

{
  users.users."cet" = {
    isNormalUser = true;
    description = "cet";
    extraGroups = [ "networkmanager" "wheel" "input" "minecraft" ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIG7zL5un1d+MGt74a81H4lZbfKueZ5yeR303r/gViMlG"
    ];

    shell = pkgs.nushell;
  };
}
