{ pkgs, ... }:

let
  javaPkg = pkgs.jdk17;
  mcDir = "/var/lib/minecraft-forge";
  serverJar = "mohist-1.20.1-46ca7304-server.jar";
  jvmArgs = "-Xms4G -Xmx4G";
  stdinFifo = "/run/minecraft-forge.stdin";
in
{
  users.users.minecraft = {
    isSystemUser = true;
    group = "minecraft";
    home = mcDir;
  };
  users.groups.minecraft = { };

  networking.firewall.allowedTCPPorts = [ 25565 ];

  systemd.sockets.minecraft-forge = {
    bindsTo = [ "minecraft-forge.service" ];
    socketConfig = {
      ListenFIFO = stdinFifo;
      SocketMode = "0660";
      SocketUser = "minecraft";
      SocketGroup = "minecraft";
      RemoveOnStop = true;
      FlushPending = true;
    };
  };

  systemd.services.minecraft-forge = {
    description = "Minecraft Mohist server";
    wantedBy = [ "multi-user.target" ];
    requires = [ "minecraft-forge.socket" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" "minecraft-forge.socket" ];
    unitConfig.ConditionPathExists = "${mcDir}/${serverJar}";

    serviceConfig = {
      User = "minecraft";
      Group = "minecraft";
      StateDirectory = "minecraft-forge";
      WorkingDirectory = mcDir;
      ExecStart = "${javaPkg}/bin/java ${jvmArgs} -jar ${serverJar} nogui";
      ExecStop = pkgs.writeShellScript "minecraft-forge-stop" ''
        echo stop > ${stdinFifo}
        while kill -0 "$MAINPID" 2>/dev/null; do sleep 1; done
      '';
      StandardInput = "socket";
      StandardOutput = "journal";
      StandardError = "journal";

      Restart = "on-failure";
      RestartSec = "10s";
      TimeoutStopSec = "180s";
      SuccessExitStatus = [ 0 143 ];
      MemoryMax = "6G";

      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      RestrictSUIDSGID = true;
    };
  };
}
