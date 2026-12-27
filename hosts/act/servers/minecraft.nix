{ pkgs, ... }:

{
  imports = [ ../../../modules/minecraft.nix ];

  # 追加するときは名前・jar・port を変えて並べる。
  # データは /var/lib/servers/minecraft/<name>/ に配置、コンソールは mcon a -t <name>
  services.mcServers = {
    forge = {
      jar = "mohist-1.20.1-46ca7304-server.jar";
      java = pkgs.jdk17;
      memory = "2G";
      memoryMax = "4G";
      port = 25565;
      whitelist = true;
    };

    roujinkaix = {
      jar = "paper-26.3-273.jar";
      java = pkgs.jdk25; # Paper 26.3 は Java 25 以上
      memory = "4G";
      memoryMax = "6G";
      port = 25566;
      bedrockPort = 19132;
      jvmArgs = [
        "-XX:+UseCompactObjectHeaders"
        "-XX:+AlwaysPreTouch"
        "-XX:+DisableExplicitGC"
        "-XX:+PerfDisableSharedMem"
        "-XX:+UnlockExperimentalVMOptions"
        "-XX:+UseG1GC"
        "-XX:G1HeapRegionSize=8M"
        "-XX:G1MaxNewSizePercent=40"
        "-XX:G1MixedGCCountTarget=4"
        "-XX:G1MixedGCLiveThresholdPercent=90"
        "-XX:G1NewSizePercent=30"
        "-XX:G1RSetUpdatingPauseTimePercent=5"
        "-XX:G1ReservePercent=20"
        "-XX:InitiatingHeapOccupancyPercent=15"
        "-XX:MaxTenuringThreshold=1"
        "-XX:SurvivorRatio=32"
      ];
    };
  };
}
