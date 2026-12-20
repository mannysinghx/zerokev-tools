# ZeroKEV ZeroShield v2.0.0 — Pre-Compiled Binaries & Quick Install

Open-source (Apache-2.0), zero-third-party-dependency active-incident network shield and autonomous AI-agent containment engine.

## One-Line SHA-256-Verified Install (Linux & macOS, ~2s)

```sh
curl -fsSL https://zerokev.com/zeroshield/install.sh | sh
```

Automatically downloads the static pre-compiled release archive for your OS/CPU (`linux-amd64`, `linux-arm64`, `darwin-arm64`, `darwin-amd64`), verifies its SHA-256 digest against `https://zerokev.com/zeroshield/SHA256SUMS.txt` **before** extracting, and installs `zeroshield` and `zeroshield-sensor`.

To compile from source instead:
```sh
ZEROSHIELD_FROM_SOURCE=1 curl -fsSL https://zerokev.com/zeroshield/install.sh | sh
```

## Quick Start

```sh
zeroshield --verify-self-test
zeroshield --benchmark-ai-defense
zeroshield --addr 127.0.0.1:8787 --auto-contain reflex --demo autonomous-pentest-swarm
```

Documentation & 1-click connection tokens (`tctk_…`): [https://zerokev.com/platform/zeroshield](https://zerokev.com/platform/zeroshield)
