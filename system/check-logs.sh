#!/usr/bin/env bash
set -euo pipefail

MODE="dry-run"
LINES=20

WARNING_EXCLUDES='bluetooth|avahi|ModemManager|colord|wireplumber'
ERROR_EXCLUDES='bluetooth|avahi|ModemManager|colord'

usage() {
  cat <<'EOF'
Usage: check-logs.sh [--run] [--lines N]

Run a focused host diagnostics report:
  - boot performance and failed units
  - filtered warning/error journal events
  - slow services, crash reports, and memory state
  - OOM, Docker, and authentication-related events

By default this script runs in dry-run mode.

Options:
  --run       Execute diagnostics.
  --lines N   Number of lines per journal section (default: 20).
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
      --lines)
        LINES="${2:?Missing value for --lines}"
        [[ "$LINES" =~ ^[0-9]+$ ]] || die "--lines must be a non-negative integer."
        shift 2
        ;;
      -h|--help) usage; exit 0 ;;
      *) die "Unknown argument: $1" ;;
    esac
  done
}

check_dependencies() {
  require_cmd systemd-analyze
  require_cmd systemctl
  require_cmd journalctl
  require_cmd grep
  require_cmd tail
  require_cmd head
  require_cmd find
  require_cmd free
  require_cmd awk
  require_cmd date
  require_cmd wc
}

print_section() {
  echo
  echo "[$1]"
}

print_plan() {
  echo "== Check Logs =="
  echo "Mode: $MODE"
  echo "Lines per section: $LINES"
  echo
  echo "Planned sections:"
  echo "  - Boot performance"
  echo "  - Failed units"
  echo "  - Filtered warnings and errors"
  echo "  - Slow services and crash reports"
  echo "  - Memory, OOM, Docker, and security events"
  echo "  - Summary counts"
}

run_report() {
  local filtered_warnings=""
  local filtered_errors=""
  local oom_events=""
  local docker_events=""
  local auth_events=""
  local warning_count="0"
  local error_count="0"
  local failed_units_count="0"

  echo "Diagnostics time: $(date '+%Y-%m-%d %H:%M:%S %Z')"

  print_section "BOOT PERFORMANCE"
  systemd-analyze

  print_section "FAILED UNITS"
  systemctl --failed --no-pager

  print_section "FILTERED WARNINGS"
  if filtered_warnings="$(journalctl -b -p warning --no-pager | grep -v -E "$WARNING_EXCLUDES" | tail -n "$LINES")"; then
    if [[ -n "$filtered_warnings" ]]; then
      printf '%s\n' "$filtered_warnings"
    else
      echo "No filtered warnings found."
    fi
  else
    echo "No filtered warnings found."
  fi

  print_section "FILTERED ERRORS"
  if filtered_errors="$(journalctl -b -p err --no-pager | grep -v -E "$ERROR_EXCLUDES" | tail -n "$LINES")"; then
    if [[ -n "$filtered_errors" ]]; then
      printf '%s\n' "$filtered_errors"
    else
      echo "No filtered errors found."
    fi
  else
    echo "No filtered errors found."
  fi

  print_section "SLOWEST SERVICES"
  systemd-analyze blame --no-pager | head -n 15

  print_section "CRASH REPORTS"
  local crash_count=0
  if [[ -d /var/crash ]]; then
    crash_count="$(find /var/crash -maxdepth 1 -type f -name '*.crash' | wc -l)"
  fi
  if [[ "$crash_count" == "0" ]]; then
    echo "No crash reports found."
  else
    find /var/crash -maxdepth 1 -type f -name '*.crash'
  fi

  print_section "MEMORY"
  free -h

  print_section "OOM EVENTS"
  if oom_events="$(journalctl -b --no-pager | grep -iE 'killed process|out of memory' | tail -n "$LINES")"; then
    if [[ -n "$oom_events" ]]; then
      printf '%s\n' "$oom_events"
    else
      echo "No OOM events found."
    fi
  else
    echo "No OOM events found."
  fi

  print_section "DOCKER EVENTS"
  if command -v docker >/dev/null 2>&1; then
    if docker_events="$(journalctl -b -u docker --no-pager | grep -iE 'error|fail|panic' | tail -n "$LINES")"; then
      if [[ -n "$docker_events" ]]; then
        printf '%s\n' "$docker_events"
      else
        echo "No Docker errors found."
      fi
    else
      echo "No Docker errors found."
    fi
  else
    echo "Docker not installed."
  fi

  print_section "AUTHENTICATION EVENTS"
  if auth_events="$(journalctl -b --no-pager | grep -iE 'authentication failure|failed password|invalid user' | tail -n "$LINES")"; then
    if [[ -n "$auth_events" ]]; then
      printf '%s\n' "$auth_events"
    else
      echo "No authentication failures found."
    fi
  else
    echo "No authentication failures found."
  fi

  warning_count="$(journalctl -b -p warning --no-pager \
    | awk -v pattern="$WARNING_EXCLUDES" '$0 !~ pattern {count++} END {print count+0}')"
  error_count="$(journalctl -b -p err --no-pager \
    | awk -v pattern="$ERROR_EXCLUDES" '$0 !~ pattern {count++} END {print count+0}')"
  if failed_units_count="$(systemctl --failed --no-pager | grep -c 'failed')"; then
    :
  else
    failed_units_count="0"
  fi

  print_section "SUMMARY"
  printf '%-28s %s\n' "Warnings (filtered):" "$warning_count"
  printf '%-28s %s\n' "Errors (filtered):" "$error_count"
  printf '%-28s %s\n' "Failed units:" "$failed_units_count"
  printf '%-28s %s\n' "Crash reports:" "$crash_count"
}

main() {
  parse_args "$@"
  check_dependencies
  print_plan

  if [[ "$MODE" == "dry-run" ]]; then
    echo
    echo "Dry-run only. Re-run with --run to execute."
    exit 0
  fi

  run_report
}

main "$@"
