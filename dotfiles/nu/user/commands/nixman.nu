export def nix-man [] {
  help nix-man
}

def cvt_flake [p: path, h: string] {
  $"($p)#($h)"
}

export def "nix-man homemgr" [user: string] {
  (sudo systemctl restart $"home-manager-($user).service")
}

export def "nix-man switch" [host: string, --path(-p): path = "."] {
  (nixos-rebuild switch --flake (cvt_flake $path $host) --sudo)
}

export def "nix-man boot" [host: string, --path(-p): path = "."] {
  (nixos-rebuild boot --flake (cvt_flake $path $host) --sudo)
}
