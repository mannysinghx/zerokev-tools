# ZeroKEV Tools, Pulse CLI & Live Security Badges

[![ClawBench v0.1](https://zerokev.com/api/arena/badge/clawbench-v0.1.svg)](https://zerokev.com/benchmark/arena)
[![Critical CVEs](https://img.shields.io/badge/ZeroKEV-Live_Critical_CVEs-ef4444)](https://zerokev.com/cve/critical)
[![Zero-Upload Scanner](https://img.shields.io/badge/Scanner-Zero--Upload_Browser-0ea5e9)](https://zerokev.com/vuln-scanner)
[![SBOM Builder](https://img.shields.io/badge/SBOM-CycloneDX_%26_SPDX-14b8a6)](https://zerokev.com/sbom-builder)
[![License](https://img.shields.io/badge/License-Apache_2.0-10b981)](./LICENSE)

Official public companion repository for **[ZeroKEV](https://zerokev.com)** — predictive exploitation and threat intelligence that helps security teams **know what attackers will exploit before CISA KEV confirmation**.

> This repository hosts **free CLI installers, CI/CD templates, STIX 2.1 / TAXII 2.1 quickstarts, and live embeddable SVG security badges**. The core ZeroKEV web platform remains proprietary and closed-source.

---

## Free Tools (No Sign-In Required)

| Tool | What it does | Link |
|---|---|---|
| **Critical & Exploited CVEs** | Real-time feed of critical and confirmed-exploited CVEs (with RSS & JSON feeds) | [zerokev.com/cve/critical](https://zerokev.com/cve/critical) |
| **Stack Exposure Check** | Paste products, vendors, or CVEs to check immediately against active exploitation | [zerokev.com/exposure-check](https://zerokev.com/exposure-check) |
| **Browser Vulnerability Scanner** | Drop lockfiles, SBOMs, or container archives — ranked by CISA KEV, EPSS, and severity. Source files never leave your browser. | [zerokev.com/vuln-scanner](https://zerokev.com/vuln-scanner) |
| **Zero-Upload SBOM Builder** | Generate signed, encrypted CycloneDX & SPDX SBOMs locally in your browser | [zerokev.com/sbom-builder](https://zerokev.com/sbom-builder) |
| **ZeroKEV Pulse CLI** | Single-line installer for macOS, Linux, Windows, and CI/CD pipelines | [zerokev.com/free-tools/pulse](https://zerokev.com/free-tools/pulse) |

---

## ZeroShield v2.0.0 — Quick Install (Pre-Compiled Static Binaries)

Open-source (Apache-2.0) active-incident network shield and autonomous AI-agent containment engine with zero third-party runtime dependencies:

```sh
curl -fsSL https://zerokev.com/zeroshield/install.sh | sh
```

Pre-compiled static archives for `linux-amd64` (musl), `linux-arm64` (musl), `darwin-arm64`, and `darwin-amd64` are published under [GitHub Releases](https://github.com/mannysinghx/zerokev-tools/releases/tag/zeroshield-v2.0.0) and mirrored first-party at [zerokev.com/platform/zeroshield](https://zerokev.com/platform/zeroshield). Readable installer and checksums live in [`./zeroshield/`](./zeroshield/).

---

## ZeroKEV Pulse CLI — Quick Install

Install via the hosted installer on [zerokev.com](https://zerokev.com/free-tools/pulse) (SHA-256 verified before install):

**macOS & Linux**
```sh
curl -fsSL https://zerokev.com/pulse/install.sh | sh
```

**Windows (PowerShell)**
```powershell
irm https://zerokev.com/pulse/install.ps1 | iex
```

Readable copies of the installers live in [`./pulse/`](./pulse/) alongside a ready-to-use [GitHub Actions workflow](./pulse/github-action-example.yml).

---

## Live ClawBench / Arena SVG Badges

Embed live, auto-updating AI-security and offensive-framework exposure badges directly in your README or security docs:

```markdown
[![ClawBench v0.1](https://zerokev.com/api/arena/badge/clawbench-v0.1.svg)](https://zerokev.com/benchmark/arena)
```

See [`./badges/README.md`](./badges/README.md) for Markdown and HTML snippets covering all tracked frameworks.

---

## Feeds, Integrations & Verifiable Proof

- **Critical CVE RSS Feed:** `https://zerokev.com/cve/critical/rss.xml`
- **Critical CVE JSON Feed:** `https://zerokev.com/cve/critical/feed.json`
- **STIX 2.1 / TAXII 2.1 & SIEM Quickstart:** [`./integrations/taxii-quickstart.md`](./integrations/taxii-quickstart.md) · [zerokev.com/taxii](https://zerokev.com/taxii) · [zerokev.com/integrations](https://zerokev.com/integrations)
- **Public Pre-KEV Forecast Accuracy:** [zerokev.com/track-record](https://zerokev.com/track-record) · [zerokev.com/ledger](https://zerokev.com/ledger)
- **ZeroShield Active-Incident Network Shield:** [zerokev.com/platform/zeroshield](https://zerokev.com/platform/zeroshield)
- **REST API & MCP Documentation:** [zerokev.com/api-docs](https://zerokev.com/api-docs) · [zerokev.com/developer](https://zerokev.com/developer)

---

## Security & Support

- **Platform:** [https://zerokev.com](https://zerokev.com) (operated by Connect·IT Consultants)
- **Security disclosures:** `security@zerokev.com` · [Responsible Disclosure Policy](https://zerokev.com/legal/responsible-disclosure)
- **Contact:** `info@zerokev.com` · [zerokev.com/contact](https://zerokev.com/contact)

## License

Licensed under the [Apache License 2.0](./LICENSE).
