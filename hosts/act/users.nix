{ pkgs, ... }:

{
  users.users."cet" = {
    isNormalUser = true;
    description = "cet";
    extraGroups = [ "networkmanager" "wheel" "input" "minecraft" ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIG7zL5un1d+MGt74a81H4lZbfKueZ5yeR303r/gViMlG" # 9800x3d windows
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICzxHzwW9HBCEOPmwZFXcj5aD3S00NzDyyuS4qi1g0jR" # pixel9a termius
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFAb4D7LUMe11acqg443dvk9LwED/DiZjguyVO6JgECr" # pixel9a termux
    ];

    shell = pkgs.nushell;
  };
}
