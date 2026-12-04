{
    description = "NixOS config";

    inputs = {
        nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
        home-manager = {
            url = "github:nix-community/home-manager/release-26.05";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        antigravity-cli-nix = {
            url = "github:xsen/antigravity-cli-nix";
            inputs.nixpkgs.follows = "nixpkgs";
        };
        taskman = {
            url = "github:cet-t/taskman-nix";
            inputs.nixpkgs.follows = "nixpkgs";
        };
    };

    outputs = { nixpkgs, home-manager, antigravity-cli-nix, taskman, ... }: {
        nixosConfigurations.act = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            specialArgs = {
                antigravity-cli = antigravity-cli-nix.packages.x86_64-linux.default;
                taskman = taskman.packages.x86_64-linux.default;
            };
            modules = [
                ./hosts/act/configuration.nix
                home-manager.nixosModules.home-manager
                {
                    home-manager.useGlobalPkgs = true;
                    home-manager.useUserPackages = true;
                    home-manager.backupFileExtension = "backup";
                    home-manager.users.cet = import ./hosts/act/home.nix;
                }
            ];
        };
    };
}
