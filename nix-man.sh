#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Manage NixOS and Home Manager operations.

Usage:
  ./nix-man.sh <subcommand> [args...]

Subcommands:
  boot      Rebuild the specified NixOS flake configuration for the next boot.
  homemgr   Restart the Home Manager systemd service for a user.
  switch    Rebuild and switch to the specified NixOS flake configuration.

Flags:
  -h, --help  Display the help message for this command
EOF
}

usage_homemgr() {
  cat <<'EOF'
Restart the Home Manager systemd service for a user.

Usage:
  ./nix-man.sh homemgr <host>

Parameters:
  host        Target host name

Flags:
  -h, --help  Display the help message for this command
EOF
}

usage_rebuild() {
  local action="$1"
  local desc
  case "$action" in
    switch)
      desc="Rebuild and switch to the specified NixOS flake configuration."
      ;;
    boot)
      desc="Rebuild the specified NixOS flake configuration for the next boot."
      ;;
  esac

  cat <<EOF
${desc}

Usage:
  ./nix-man.sh ${action} [flags] <host>

Parameters:
  host                 Target host name

Flags:
  -p, --path <path>    Path to the flake directory (default: ".")
  -h, --help           Display the help message for this command
EOF
}

cvt_flake() {
  local path="$1"
  local host="$2"
  printf '%s#%s\n' "$path" "$host"
}

cmd_homemgr() {
  local host=""
  local positional_only=false

  while [ $# -gt 0 ]; do
    if [ "$positional_only" = false ]; then
      case "$1" in
        -h|--help)
          usage_homemgr
          return 0
          ;;
        --)
          positional_only=true
          shift
          continue
          ;;
        -*)
          echo "Error: Unknown flag '$1'" >&2
          usage_homemgr >&2
          return 1
          ;;
      esac
    fi

    if [ -n "$host" ]; then
      echo "Error: Unexpected argument '$1'" >&2
      usage_homemgr >&2
      return 1
    fi
    host="$1"
    shift
  done

  if [ -z "$host" ]; then
    echo "Error: Missing required parameter 'host'" >&2
    usage_homemgr >&2
    return 1
  fi

  sudo systemctl restart "home-manager-${host}.service"
}

cmd_rebuild() {
  local action="$1"
  shift

  local path="."
  local host=""
  local positional_only=false

  while [ $# -gt 0 ]; do
    if [ "$positional_only" = false ]; then
      case "$1" in
        -h|--help)
          usage_rebuild "$action"
          return 0
          ;;
        -p|--path)
          if [ $# -lt 2 ]; then
            echo "Error: Option '$1' requires a path argument" >&2
            usage_rebuild "$action" >&2
            return 1
          fi
          path="$2"
          shift 2
          continue
          ;;
        --path=*)
          path="${1#*=}"
          shift
          continue
          ;;
        -p*)
          path="${1#-p}"
          shift
          continue
          ;;
        --)
          positional_only=true
          shift
          continue
          ;;
        -*)
          echo "Error: Unknown flag '$1'" >&2
          usage_rebuild "$action" >&2
          return 1
          ;;
      esac
    fi

    if [ -n "$host" ]; then
      echo "Error: Unexpected argument '$1'" >&2
      usage_rebuild "$action" >&2
      return 1
    fi
    host="$1"
    shift
  done

  if [ -z "$host" ]; then
    echo "Error: Missing required parameter 'host'" >&2
    usage_rebuild "$action" >&2
    return 1
  fi

  local flake_ref
  flake_ref="$(cvt_flake "$path" "$host")"
  nixos-rebuild "$action" --flake "$flake_ref" --sudo
}

main() {
  if [ $# -lt 1 ]; then
    usage
    exit 1
  fi

  local mode="$1"
  shift

  case "$mode" in
    -h|--help)
      usage
      ;;
    homemgr)
      cmd_homemgr "$@"
      ;;
    switch|boot)
      cmd_rebuild "$mode" "$@"
      ;;
    *)
      echo "Error: Unknown subcommand '$mode'" >&2
      usage >&2
      exit 1
      ;;
  esac
}

main "$@"
