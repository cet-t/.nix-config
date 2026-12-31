module nixman {
  # Manage NixOS and Home Manager operations.
  export def nix-man [] {
    help nix-man
  }

  # Build a flake reference in "<path>#<host>" format.
  def cvt_flake [
    path: path # Path to the flake directory
    host: string # Target host name
  ] {
    $"($path)#($host)"
  }

  # Restart the Home Manager systemd service for a user.
  export def "nix-man homemgr" [
    host: string # Target host name
  ] {
    (sudo systemctl restart $"home-manager-($host).service")
  }

  # Rebuild and switch to the specified NixOS flake configuration.
  export def "nix-man switch" [
    host: string # Target host name
    --path(-p): path = "." # Path to the flake directory
  ] {
    (nixos-rebuild switch --flake (cvt_flake $path $host) --sudo)
  }

  # Rebuild the specified NixOS flake configuration for the next boot.
  export def "nix-man boot" [
    host: string # Target host name
    --path(-p): path = "." # Path to the flake directory
  ] {
    (nixos-rebuild boot --flake (cvt_flake $path $host) --sudo)
  }
}

use nixman *

alias grep = rg
alias nano = nvim
