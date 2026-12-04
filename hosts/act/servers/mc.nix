{ pkgs, ... }:

let
  javaPkg = pkgs.jdk17;
  mcDir = "/var/lib/minecraft-forge";
  serverJar = "mohist-1.20.1-46ca7304-server.jar";
  jvmArgs = "-Xms4G -Xmx4G";

  runDir = "/run/minecraft-forge";
  tmuxSocket = "${runDir}/tmux.sock";
  tmuxSession = "minecraft";
  tmux = "${pkgs.tmux}/bin/tmux -S ${tmuxSocket}";

  tmuxConf = pkgs.writeText "minecraft-tmux.conf" ''
    # minecraft ユーザーのログインシェルは nologin なので明示する
    set -g default-shell ${pkgs.bash}/bin/bash
    set -g default-terminal "tmux-256color"
    set -g history-limit 50000
    set -g mouse on
    # 普段使いの tmux (C-b) の中から attach しても操作が被らないように
    set -g prefix C-a
    unbind C-b
    bind C-a send-prefix
    set -g status-style "bg=green,fg=black"
    set -g status-left "[minecraft] "
    set -g status-right "C-a d: detach"
  '';

  # tmux のペイン内で動かす本体。終了コードをラッパーに渡す
  paneScript = pkgs.writeShellScript "minecraft-forge-pane" ''
    cd ${mcDir}
    ${javaPkg}/bin/java ${jvmArgs} -jar ${serverJar} nogui
    echo $? > ${runDir}/exit-code
  '';

  # systemd のメインプロセス。セッション終了まで待ち、Java の終了コードで終わる
  startScript = pkgs.writeShellScript "minecraft-forge-start" ''
    rm -f ${runDir}/exit-code
    ${tmux} -f ${tmuxConf} new-session -d -s ${tmuxSession} ${paneScript}
    while ${tmux} has-session -t ${tmuxSession} 2>/dev/null; do sleep 1; done
    exit "$(cat ${runDir}/exit-code 2>/dev/null || echo 1)"
  '';

  stopScript = pkgs.writeShellScript "minecraft-forge-stop" ''
    ${tmux} send-keys -t ${tmuxSession} C-u stop Enter 2>/dev/null || exit 0
    while kill -0 "$MAINPID" 2>/dev/null; do sleep 1; done
  '';

  console = pkgs.writeShellScriptBin "mc-console" ''
    exec sudo -u minecraft ${tmux} attach -t ${tmuxSession}
  '';
in
{
  users.users.minecraft = {
    isSystemUser = true;
    group = "minecraft";
    home = mcDir;
  };
  users.groups.minecraft = { };

  networking.firewall.allowedTCPPorts = [ 25565 ];

  environment.systemPackages = [ console ];

  systemd.services.minecraft-forge = {
    description = "Minecraft Mohist server";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    unitConfig.ConditionPathExists = "${mcDir}/${serverJar}";

    serviceConfig = {
      User = "minecraft";
      Group = "minecraft";
      StateDirectory = "minecraft-forge";
      RuntimeDirectory = "minecraft-forge";
      WorkingDirectory = mcDir;
      ExecStart = startScript;
      ExecStop = stopScript;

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
