{ pkgs, ... }:

{
  imports = [ ../../../modules/minecraft.nix ];

  # 追加するときは名前・jar・port を変えて並べる。
  # データは /var/lib/minecraft-<name>/ に配置、コンソールは mc-console <name>
  services.mcServers = {
    forge = {
      jar = "mohist-1.20.1-46ca7304-server.jar";
      java = pkgs.jdk17;
      memory = "4G";
      memoryMax = "6G";
      port = 25565;
    };
  };
}
