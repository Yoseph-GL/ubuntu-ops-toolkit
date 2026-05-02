#!/usr/bin/env bash
set -euo pipefail

MODE="dry-run"

usage() {
  cat <<'EOF'
Usage: docker-net-audit.sh [--run]

Audit Docker networking in a read-only way:
  1) Running containers and their attached networks/IPs
  2) Custom Docker networks without connected containers

By default this script runs in dry-run mode.

Options:
  --run       Execute the audit.
  -h, --help  Show this help message.
EOF
}

log_error() { printf '[ERROR] %s\n' "$*" >&2; }
die() { log_error "$*"; exit 1; }

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "Missing required command: $1"
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --run) MODE="run"; shift ;;
      -h|--help) usage; exit 0 ;;
      *) die "Unknown argument: $1" ;;
    esac
  done
}

print_plan() {
  echo "== Docker Network Audit =="
  echo "Mode: $MODE"
  echo
  echo "Planned sections:"
  echo "  - Container to network mapping"
  echo "  - Unused custom Docker networks"
}

print_container_networks() {
  echo
  echo "[CONTAINER NETWORK MAPPING]"

  local container_ids_found=0
  while IFS= read -r container_id; do
    [[ -n "$container_id" ]] || continue
    container_ids_found=1

    local container_name
    container_name="$(docker inspect -f '{{.Name}}' "$container_id" | tr -d '/')"
    echo "- $container_name"
    docker inspect -f '{{range $network,$cfg := .NetworkSettings.Networks}}    * {{$network}} -> {{$cfg.IPAddress}}{{"\n"}}{{end}}' "$container_id"
  done < <(docker ps -q)

  if [[ "$container_ids_found" -eq 0 ]]; then
    echo "No running containers found."
  fi
}

print_unused_networks() {
  echo
  echo "[UNUSED CUSTOM NETWORKS]"

  local found_unused=0
  while read -r network_id network_name; do
    [[ -n "${network_id:-}" ]] || continue
    case "$network_name" in
      bridge|host|none) continue ;;
    esac

    local attached_count
    attached_count="$(docker network inspect -f '{{len .Containers}}' "$network_id")"
    if [[ "$attached_count" == "0" ]]; then
      found_unused=1
      echo "- $network_name ($network_id)"
    fi
  done < <(docker network ls --format '{{.ID}} {{.Name}}')

  if [[ "$found_unused" -eq 0 ]]; then
    echo "No unused custom Docker networks found."
  fi
}

main() {
  parse_args "$@"
  require_cmd docker
  require_cmd tr
  print_plan

  if [[ "$MODE" == "dry-run" ]]; then
    echo
    echo "Dry-run only. Re-run with --run to execute."
    exit 0
  fi

  print_container_networks
  print_unused_networks
}

main "$@"
