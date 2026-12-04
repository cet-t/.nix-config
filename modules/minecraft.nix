# Minecraft サーバーを複数台動かすためのモジュール。
# サーバーごとに minecraft-<name>.service / /var/lib/minecraft-<name> / tmux セッションを作る。
# jar とワールドデータは /var/lib/minecraft-<name>/ に手動で配置する（jar が無ければ起動しない）。
# コンソール: mcon ls / mcon a [-t name]   (C-a d で detach)
{ config, lib, pkgs, ... }:

let
  inherit (lib) mkOption types;

  cfg = config.services.mcServers;
  servers = lib.filterAttrs (_: s: s.enable) cfg;
  names = lib.attrNames servers;

  dataDir = name: "/var/lib/minecraft-${name}";
  runDir = name: "/run/minecraft-${name}";
  tmuxFor = name: "${pkgs.tmux}/bin/tmux -S ${runDir name}/tmux.sock";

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
    set -g status-left "[minecraft:#S] "
    set -g status-left-length 30
    set -g status-right "C-a d: detach"
  '';

  serverOpts = { name, ... }: {
    options = {
      enable = mkOption {
        type = types.bool;
        default = true;
        description = "このサーバーを有効にする";
      };
      jar = mkOption {
        type = types.str;
        example = "mohist-1.20.1-46ca7304-server.jar";
        description = "${dataDir name} からの相対パスで指定するサーバー jar";
      };
      java = mkOption {
        type = types.package;
        default = pkgs.jdk21;
        defaultText = lib.literalExpression "pkgs.jdk21";
        description = "使用する JDK（1.20.5+: jdk21, 1.18〜1.20.4: jdk17）";
      };
      memory = mkOption {
        type = types.str;
        default = "4G";
        description = "ヒープサイズ（-Xms / -Xmx）";
      };
      memoryMax = mkOption {
        type = types.nullOr types.str;
        default = null;
        example = "6G";
        description = "systemd の MemoryMax。memory より 2G 程度多めにする";
      };
      jvmArgs = mkOption {
        type = types.listOf types.str;
        default = [ ];
        description = "追加の JVM 引数";
      };
      port = mkOption {
        type = types.port;
        description = "待ち受けポート。起動時に server.properties の server-port をこの値で上書きする";
      };
      bedrockPort = mkOption {
        type = types.nullOr types.port;
        default = null;
        example = 19132;
        description = "Geyser（統合版）の待ち受けポート。TCP/UDP 両方を開ける。Geyser の config.yml の bedrock.port と合わせる";
      };
      openFirewall = mkOption {
        type = types.bool;
        default = true;
        description = "port / bedrockPort をファイアウォールで開ける";
      };
    };
  };

  mkService = name: s:
    let
      tmux = tmuxFor name;
      run = runDir name;
      dir = dataDir name;
      javaCmd = lib.escapeShellArgs ([
        "${s.java}/bin/java"
        "-Xms${s.memory}"
        "-Xmx${s.memory}"
        "-Duser.home=${dir}"
      ] ++ s.jvmArgs ++ [ "-jar" s.jar "nogui" ]);

      # server-port を Nix 側の設定に合わせる（無ければ追記）
      syncPort = pkgs.writeShellScript "minecraft-${name}-sync-port" ''
        props=${dir}/server.properties
        [ -f "$props" ] || exit 0
        if ${pkgs.gnugrep}/bin/grep -q '^server-port=' "$props"; then
          ${pkgs.gnused}/bin/sed -i 's/^server-port=.*/server-port=${toString s.port}/' "$props"
        else
          echo 'server-port=${toString s.port}' >> "$props"
        fi
      '';

      # tmux のペイン内で動かす本体。終了コードをラッパーに渡す
      paneScript = pkgs.writeShellScript "minecraft-${name}-pane" ''
        cd ${dir}
        ${javaCmd}
        echo $? > ${run}/exit-code
      '';

      # systemd のメインプロセス。セッション終了まで待ち、Java の終了コードで終わる
      startScript = pkgs.writeShellScript "minecraft-${name}-start" ''
        rm -f ${run}/exit-code
        ${tmux} -f ${tmuxConf} new-session -d -s ${name} ${paneScript}
        while ${tmux} has-session -t ${name} 2>/dev/null; do sleep 1; done
        exit "$(cat ${run}/exit-code 2>/dev/null || echo 1)"
      '';

      stopScript = pkgs.writeShellScript "minecraft-${name}-stop" ''
        ${tmux} send-keys -t ${name} C-u stop Enter 2>/dev/null || exit 0
        while kill -0 "$MAINPID" 2>/dev/null; do sleep 1; done
      '';
    in
    {
      description = "Minecraft server (${name})";
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      unitConfig.ConditionPathExists = "${dir}/${s.jar}";

      serviceConfig = {
        User = "minecraft";
        Group = "minecraft";
        StateDirectory = "minecraft-${name}";
        RuntimeDirectory = "minecraft-${name}";
        WorkingDirectory = dir;
        Environment = [ "HOME=${dir}" ];
        ExecStartPre = syncPort;
        ExecStart = startScript;
        ExecStop = stopScript;

        Restart = "on-failure";
        RestartSec = "10s";
        TimeoutStopSec = "180s";
        SuccessExitStatus = [ 0 143 ];
        MemoryMax = lib.mkIf (s.memoryMax != null) s.memoryMax;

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

  # tmux 風のコンソール操作: mcon ls / mcon a [-t name]
  console = pkgs.writeShellScriptBin "mcon" ''
    servers=(${lib.escapeShellArgs names})
    declare -A ports=(${lib.concatStringsSep " " (lib.mapAttrsToList (n: s: "[${n}]=${lib.escapeShellArg (toString s.port + lib.optionalString (s.bedrockPort != null) ", bedrock ${toString s.bedrockPort}")}") servers)})

    usage() {
      cat >&2 <<USAGE
    usage: mcon ls                 サーバー一覧と状態を表示
           mcon a [-t <name>]      コンソールに入る（1 台だけなら -t 省略可、C-a d で抜ける）
    servers: ''${servers[*]}
    USAGE
    }

    status() { ${config.systemd.package}/bin/systemctl is-active "minecraft-$1" 2>/dev/null; }

    cmd="''${1:-}"
    [ $# -gt 0 ] && shift

    case "$cmd" in
      ls|list|list-sessions)
        for n in "''${servers[@]}"; do
          echo "$n: port ''${ports[$n]} ($(status "$n"))"
        done
        ;;
      a|at|attach|attach-session)
        name=""
        while getopts "t:" opt; do
          case "$opt" in
            t) name="$OPTARG" ;;
            *) usage; exit 1 ;;
          esac
        done
        if [ -z "$name" ]; then
          if [ ''${#servers[@]} -eq 1 ]; then
            name="''${servers[0]}"
          else
            echo "mcon: -t <name> を指定してください" >&2; usage; exit 1
          fi
        fi
        if [ -z "''${ports[$name]+x}" ]; then
          echo "mcon: unknown server: $name" >&2; usage; exit 1
        fi
        st="$(status "$name")"
        if [ "$st" != active ]; then
          echo "mcon: $name is not running ($st)" >&2; exit 1
        fi
        exec sudo -u minecraft ${pkgs.tmux}/bin/tmux -S "/run/minecraft-$name/tmux.sock" attach -t "$name"
        ;;
      ""|-h|--help|help)
        usage
        ;;
      *)
        echo "mcon: unknown command: $cmd" >&2; usage; exit 1
        ;;
    esac
  '';
in
{
  options.services.mcServers = mkOption {
    type = types.attrsOf (types.submodule serverOpts);
    default = { };
    description = "Minecraft サーバーの一覧。名前ごとに minecraft-<name>.service を作る";
  };

  config = lib.mkIf (servers != { }) {
    assertions =
      let
        ports = lib.concatLists (lib.mapAttrsToList (_: s: [ s.port ] ++ lib.optional (s.bedrockPort != null) s.bedrockPort) servers);
      in
      [
        {
          assertion = lib.length ports == lib.length (lib.unique ports);
          message = "services.mcServers: port / bedrockPort が重複しています";
        }
      ];

    users.users.minecraft = {
      isSystemUser = true;
      group = "minecraft";
    };
    users.groups.minecraft = { };

    # jar を置く前でもデータディレクトリが存在するように
    # （StateDirectory は起動時にしか作られず、jar が無いと起動しないため）
    systemd.tmpfiles.rules = map (name: "d ${dataDir name} 0700 minecraft minecraft -") names;

    networking.firewall =
      let
        open = lib.attrValues (lib.filterAttrs (_: s: s.openFirewall) servers);
        bedrock = lib.concatMap (s: lib.optional (s.bedrockPort != null) s.bedrockPort) open;
      in
      {
        allowedTCPPorts = map (s: s.port) open ++ bedrock;
        allowedUDPPorts = bedrock;
      };

    environment.systemPackages = [ console ];

    systemd.services = lib.mapAttrs' (name: s: lib.nameValuePair "minecraft-${name}" (mkService name s)) servers;
  };
}
