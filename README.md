# Ubuntu Ops Toolkit

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Bash](https://img.shields.io/badge/bash-5.0%2B-4EAA25?logo=gnu-bash&logoColor=white)
![Ubuntu](https://img.shields.io/badge/ubuntu-20.04%2B-E95420?logo=ubuntu&logoColor=white)

Lightweight, safe, and modular Bash utilities for Ubuntu/Debian operations.

Built with **KISS principles**: small scripts, clear outputs, and predictable behavior.

## Table of Contents

1. [Features](#features)
2. [Project Structure](#project-structure)
3. [Quick Start & Activation](#quick-start--activation)
4. [Usage](#usage)
5. [Safety Model](#safety-model)

## Features

- **Safety first**: destructive scripts default to dry-run and require explicit `--run`.
- **Operator friendly**: consistent `--help` output across all scripts.
- **Modular layout**: scripts grouped by domain (`docker`, `system`, `network`, `maintenance`).
- **No personal hardcoding**: paths rely on standard Linux locations and environment variables.
- **Production-ready Bash**: strict mode enabled everywhere (`set -euo pipefail`).

## Project Structure

```text
ubuntu-ops-toolkit/
├── docker/
│   ├── docker-clean-safe
│   └── docker-net-audit.sh
├── system/
│   ├── check-logs.sh
│   ├── disk-clean-safe
│   └── health-check
├── network/
│   └── net-debug
├── maintenance/
│   ├── lint-scripts
│   ├── maintenance-all
│   └── update-all
├── LICENSE
└── README.md
```

## Quick Start & Activation

1. Clone the repository:

```bash
git clone https://github.com/Yoseph-GL/ubuntu-ops-toolkit.git ~/ubuntu-ops-toolkit
cd ~/ubuntu-ops-toolkit
```

2. Make scripts executable:

```bash
chmod +x docker/* system/* network/* maintenance/*
```

3. Export toolkit folders to your `PATH` (global command access):

> If you cloned to a different location, change `UBUNTU_OPS_TOOLKIT` to that path.

For **Bash** (`~/.bashrc`):

```bash
export UBUNTU_OPS_TOOLKIT="$HOME/ubuntu-ops-toolkit"
export PATH="$UBUNTU_OPS_TOOLKIT/docker:$UBUNTU_OPS_TOOLKIT/system:$UBUNTU_OPS_TOOLKIT/network:$UBUNTU_OPS_TOOLKIT/maintenance:$PATH"
```

For **Zsh** (`~/.zshrc`):

```bash
export UBUNTU_OPS_TOOLKIT="$HOME/ubuntu-ops-toolkit"
export PATH="$UBUNTU_OPS_TOOLKIT/docker:$UBUNTU_OPS_TOOLKIT/system:$UBUNTU_OPS_TOOLKIT/network:$UBUNTU_OPS_TOOLKIT/maintenance:$PATH"
```

4. Reload your shell:

```bash
source ~/.bashrc
# or
source ~/.zshrc
```

5. Verify activation:

```bash
health-check --help
docker-clean-safe --help
maintenance-all --help
```

## Usage

### Docker

```bash
docker-clean-safe
docker-clean-safe --run
docker-clean-safe --run --with-volumes
docker-net-audit.sh --run
```

### System

```bash
health-check --run
check-logs.sh --run
disk-clean-safe
disk-clean-safe --run --days 30
disk-clean-safe --run --deep-system-clean
```

### Network

```bash
net-debug --run
net-debug --run --host github.com
```

### Maintenance

```bash
update-all
update-all --run
maintenance-all --run --days 21
lint-scripts --run
```

## Safety Model

- Every script supports `-h` / `--help`.
- Read-only scripts default to preview mode.
- Destructive scripts require `--run` and interactive confirmation (or `--yes`).
- Standard locations only (`$HOME`, `$XDG_*`, `/tmp`, `/var/log`, `/etc`).

 > **Personal Note:** These scripts were created with the help of AI agents, but they are fully tailored to my own operational needs. After troubleshooting laptop issues and spending time fixing them, I automated the end‑to‑end diagnostics so I can recover quickly if it happens again.
