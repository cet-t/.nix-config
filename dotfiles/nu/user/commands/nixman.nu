export def nix-man [] {
  help nix-man
}

export def "nix-man homemgr" [user: string] {
  (sudo systemctl restart $"home-manager-($user).service")
}

export def "nix-man rebuild" [host: string, --path(-p): path = "."] {
  (nixos-rebuild switch --flake $"($path)#($host)" --sudo)
}

