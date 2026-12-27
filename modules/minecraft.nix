# Minecraft サーバーを複数台動かすためのモジュール。
# サーバーごとに minecraft-<name>.service / /var/lib/servers/minecraft/<name> / tmux セッションを作る。
# jar とワールドデータは /var/lib/servers/minecraft/<name>/ に手動で配置する（jar が無ければ起動しない）。
# 操作: mcon ls / mcon run|stop|restart [-t name] / mcon a [-t name] (C-a d で detach) / mcon log [-t name]
{ config, lib, pkgs, ... }:

let
  inherit (lib) mkOption types;

  cfg = config.services.mcServers;
  servers = lib.filterAttrs (_: s: s.enable) cfg;
  names = lib.attrNames servers;

  dataDir = name: "/var/lib/servers/minecraft/${name}";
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

  serverOpts = { name, config, ... }: {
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
      eula = mkOption {
        type = types.bool;
        default = true;
        description = ''
          Minecraft EULA (https://aka.ms/MinecraftEULA) に同意し、起動時に eula.txt を eula=true にする。
          false にすると eula.txt には触らない
        '';
      };
      whitelist = mkOption {
        type = types.bool;
        default = false;
        description = ''
          ホワイトリストを有効にする。起動時に server.properties の white-list / enforce-whitelist をこの値で上書きする
          （ゲーム内の /whitelist on|off は次回起動時にこの値へ戻る）
        '';
      };
      nativeLibs = mkOption {
        type = types.listOf types.package;
        default = lib.optionals (config.bedrockPort != null) [
          pkgs.openssl
          pkgs.stdenv.cc.cc.lib
        ];
        defaultText = lib.literalExpression ''
          lib.optionals (bedrockPort != null) [ pkgs.openssl pkgs.stdenv.cc.cc.lib ]
        '';
        description = ''
          プラグイン／MOD が同梱するネイティブライブラリ用に LD_LIBRARY_PATH へ渡すパッケージ。
          NixOS には /usr/lib が無いため必要。Geyser の NetherNet (libdatachannel) は
          libcrypto.so.3 / libssl.so.3 / libgcc_s.so.1 を要求するので、bedrockPort があれば既定で入る
        '';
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

      # 起動前にデータディレクトリの所有者・権限・ACL を自動補正する（+ 付きで root 実行）
      # - プラグインやワールドを mv / 展開しても手動 chmod/chown を不要にする
      # - SUID/SGID ビットが残っていると RestrictSUIDSGID=true と衝突するため自動で落とす
      # - すでに整っているファイルには触れないため起動時のオーバーヘッドは最小限
      fixPerms = pkgs.writeShellScript "minecraft-${name}-fix-perms" ''
        ${pkgs.findutils}/bin/find ${dir} \( ! -user minecraft -o ! -group minecraft \) \
          -exec ${pkgs.coreutils}/bin/chown -h minecraft:minecraft {} +
        ${pkgs.findutils}/bin/find ${dir} -type d ! -perm 0770 \
          -exec ${pkgs.coreutils}/bin/chmod u=rwx,g=rwx,o=,ug-s {} +
        ${pkgs.findutils}/bin/find ${dir} -type f \( ! -perm -0660 -o -perm /6007 \) \
          -exec ${pkgs.coreutils}/bin/chmod u+rw,g+rw,o-rwx,ug-s {} +
        ${pkgs.findutils}/bin/find ${dir} -type d \
          -exec ${pkgs.acl}/bin/setfacl -m d:g:minecraft:rwX,g:minecraft:rwX {} +
      '';

      # 起動前の準備
      # - server.properties の Nix 管理項目を上書きする（初回でファイルが無ければ作る。
      #   残りの項目はサーバーが既定値で補う）
      # - eula = true なら eula.txt を同意済みにする
      managedProps = {
        server-port = toString s.port;
        white-list = lib.boolToString s.whitelist;
        enforce-whitelist = lib.boolToString s.whitelist;
      };
      prepare = pkgs.writeShellScript "minecraft-${name}-prepare" ''
        props=${dir}/server.properties
        setprop() {
          if [ -f "$props" ] && ${pkgs.gnugrep}/bin/grep -q "^$1=" "$props"; then
            ${pkgs.gnused}/bin/sed -i "s/^$1=.*/$1=$2/" "$props"
          else
            echo "$1=$2" >> "$props"
          fi
        }
        ${lib.concatStringsSep "\n" (lib.mapAttrsToList (k: v: "setprop ${k} ${v}") managedProps)}
        ${lib.optionalString s.eula ''
          echo 'eula=true' > ${dir}/eula.txt
        ''}
      '';

      # tmux のペイン内で動かす本体。終了コードをラッパーに渡す
      paneScript = pkgs.writeShellScript "minecraft-${name}-pane" ''
        cd ${dir}
        ${lib.optionalString (s.nativeLibs != [ ]) ''
          export LD_LIBRARY_PATH=${lib.makeLibraryPath s.nativeLibs}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
        ''}
        ${javaCmd}
        echo $? > ${run}/exit-code
      '';

      # systemd のメインプロセス。セッション終了まで待ち、Java の終了コードで終わる
      # ゲームの出力は tmux 側に出るので、logs/latest.log を追ってジャーナルにも流す
      # （sudo なしで journalctl -u minecraft-<name> / mcon log で読めるように）
      startScript = pkgs.writeShellScript "minecraft-${name}-start" ''
        rm -f ${run}/exit-code
        # -n 0 -F: 起動時に作り直される新しい latest.log を先頭から追う
        ${pkgs.coreutils}/bin/tail -n 0 -F ${dir}/logs/latest.log 2>/dev/null &
        logpid=$!
        ${tmux} -f ${tmuxConf} new-session -d -s ${name} ${paneScript}
        while ${tmux} has-session -t ${name} 2>/dev/null; do sleep 1; done
        sleep 1
        kill "$logpid" 2>/dev/null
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
        StateDirectory = "servers/minecraft/${name}";
        StateDirectoryMode = "0770";
        RuntimeDirectory = "minecraft-${name}";
        UMask = "0007";
        WorkingDirectory = dir;
        Environment = [ "HOME=${dir}" ];
        ExecStartPre = [
          "+${fixPerms}"
          prepare
        ];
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

  # サーバー管理・コンソール操作: mcon ls / run / stop / restart / a / log
  console = pkgs.writeShellScriptBin "mcon" ''
    servers=(${lib.escapeShellArgs names})
    declare -A ports=(${lib.concatStringsSep " " (lib.mapAttrsToList (n: s: "[${n}]=${lib.escapeShellArg (toString s.port + lib.optionalString (s.bedrockPort != null) ", bedrock ${toString s.bedrockPort}")}") servers)})

    usage() {
      cat >&2 <<USAGE
    usage: mcon ls                         サーバー一覧と状態を表示
           mcon run [-t <name>]            サーバーを起動（start でも可）
           mcon stop [-t <name>]           サーバーを停止
           mcon restart [-t <name>]        サーバーを再起動
           mcon a [-t <name>]              コンソールに入る（C-a d で抜ける）
           mcon log [-t <name>] [-f] [-n N]
                                           ゲームログを表示（-f: 追従, -n: 行数, 既定 50）
    サーバーが 1 台だけなら -t は省略可
    servers: ''${servers[*]}
    USAGE
    }

    status() { ${config.systemd.package}/bin/systemctl is-active "minecraft-$1" 2>/dev/null; }

    # -t の値を検証して name に入れる（省略時は 1 台だけならそれ）
    resolve() {
      name="$1"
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
    }

    parse_target() {
      local opt target=""
      OPTIND=1
      while getopts "t:" opt; do
        case "$opt" in
          t) target="$OPTARG" ;;
          *) usage; exit 1 ;;
        esac
      done
      shift $((OPTIND - 1))
      if [ $# -gt 0 ]; then
        echo "mcon: unexpected argument: $1" >&2; usage; exit 1
      fi
      resolve "$target"
    }

    cmd="''${1:-}"
    [ $# -gt 0 ] && shift

    case "$cmd" in
      ls|list|list-sessions)
        for n in "''${servers[@]}"; do
          echo "$n: port ''${ports[$n]} ($(status "$n"))"
        done
        ;;
      run|start)
        parse_target "$@"
        sudo ${config.systemd.package}/bin/systemctl start "minecraft-$name" || exit $?
        st="$(status "$name")"
        if [ "$st" != active ]; then
          echo "mcon: $name を起動できませんでした ($st)。jar の配置や mcon log -t $name を確認してください" >&2
          exit 1
        fi
        echo "$name: $st"
        ;;
      stop)
        parse_target "$@"
        sudo ${config.systemd.package}/bin/systemctl stop "minecraft-$name" || exit $?
        echo "$name: $(status "$name")"
        ;;
      restart)
        parse_target "$@"
        sudo ${config.systemd.package}/bin/systemctl restart "minecraft-$name" || exit $?
        st="$(status "$name")"
        if [ "$st" != active ]; then
          echo "mcon: $name を再起動できませんでした ($st)。jar の配置や mcon log -t $name を確認してください" >&2
          exit 1
        fi
        echo "$name: $st"
        ;;
      a|at|attach|attach-session)
        parse_target "$@"
        st="$(status "$name")"
        if [ "$st" != active ]; then
          echo "mcon: $name is not running ($st)。理由は mcon log -t $name で確認" >&2; exit 1
        fi
        exec sudo -u minecraft ${pkgs.tmux}/bin/tmux -S "/run/minecraft-$name/tmux.sock" attach -t "$name"
        ;;
      log|logs)
        target=""; follow=(); lines=50
        while getopts "t:fn:" opt; do
          case "$opt" in
            t) target="$OPTARG" ;;
            f) follow=(-f) ;;
            n) lines="$OPTARG" ;;
            *) usage; exit 1 ;;
          esac
        done
        resolve "$target"
        # ゲームログはジャーナルに転送しているので sudo 不要
        exec ${config.systemd.package}/bin/journalctl -u "minecraft-$name" -o cat -n "$lines" "''${follow[@]}"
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
    # 初回配置前から minecraft グループで書き込めるようトップディレクトリへ既定 ACL を付与する
    # （配下の補正・SGID 除去は起動前の fixPerms が自動で行う）
    systemd.tmpfiles.rules = [
      "d /var/lib/servers 0755 root root -"
      "d /var/lib/servers/minecraft 0755 root root -"
    ] ++ lib.concatMap (name: [
      "d ${dataDir name} 0770 minecraft minecraft -"
      "a+ ${dataDir name} - - - - d:g:minecraft:rwX,g:minecraft:rwX"
    ]) names;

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
