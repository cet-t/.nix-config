{ config, pkgs, ... }:

let
  javaPkg = pkgs.jdk21;
  mcDir = "/var/lib/minecraft-forge";
in
{
  users.users.minecraft = {
    isSystemUser = true;
    group = "minecraft";
    home = mcDir;
    createHome = true;
    shell = pkgs.nu;
  };
  users.groups.minecraft = {};

  networking.firewall.allowedTCPPorts = [ 25565 ];

  systemd.services.minecraft-forge = {
    description = "test server";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];
    path = [ javaPkg pkgs.nu ];

    serviceConfig = {
      User = "minecraft";
      Group = "minecraft";
      WorkingDirectory = mcDir;
      ExecStart = "${pkgs.nu} ${mcDir}/run.sh nogui";
      Restart = "always";
      RestartSec = "10s";
    };
  };
}
