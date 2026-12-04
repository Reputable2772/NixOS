# Multi-Host NixOS Infrastructure & GitOps Flake

A modular [`flake-parts`](https://github.com/hercules-ci/flake-parts) NixOS and Home Manager configuration managing workstations, a headless server, rootless Podman Quadlet services, cross-host WireGuard networking, secrets management, and a multi-architecture GitOps pipeline.

> For internal hacks, gotchas, and upstream workarounds, see [NOTES.md](NOTES.md).

---

## Architecture Overview

### 1. Hosts, Custom Modules & Rootless Container Mesh

```mermaid
flowchart TB
    Flake["flake.nix (flake-parts + inputs)"] --> SysMods["Modules/System (hm-config, hyprland, secretspec, nvfetcher)"]
    Flake --> HmMods["Modules/Home-Manager (programs.quadlets, autostart, mimeapps, shells)"]

    SysMods & HmMods --> Hosts
    subgraph Hosts["nixosConfigurations"]
        Lenovo["lenovo-laptop (x86_64-linux) - Daily Driver"]
        HP["hp-laptop (x86_64-linux) - Lanzaboote + Cachix Agent"]
        Astra["astra-1 (x86_64-linux) - Headless Server + Cachix Agent"]
        Rescue["rescue (x86_64-linux) - Live ISO Image"]
    end

    Astra --> Quadlets["programs.quadlets (Rootless Podman systemd Units)"]
    Quadlets --> Services["Caddy • CrowdSec • WireGuard • n8n • FreeLLMAPI • DuckAI • Shared-Context MCP"]
    Quadlets -->|"nsenter + podman unshare netns"| WG["Cross-Host WireGuard Mesh & CoreDNS Resolution"]
```

### 2. Multi-Arch CI/CD, CVE Auditing & GitOps Rollout

```mermaid
flowchart LR
    Trigger["Push / PR / Weekly Cron"] --> Lix["Lix + Magic Nix Cache + Cachix (spearman4157)"]
    Lix -->|"pr.yml (x86_64 + arm64)"| PRCheck["nix store diff-closures + Vulnix CVE PR Report"]
    Lix -->|"build.yml (x86_64 + arm64)"| BuildOut["nix-build-all + .#deploy + .#container-builds"]
    BuildOut -->|".build Quadlet units"| GHCR["ghcr.io OCI Registry"]
    BuildOut -->|"cachix deploy activate --async"| Agents["Cachix Agents (astra-1 & hp-laptop)"]
    Lix -->|"update.yml (Weekly)"| AutoPR["flake.lock + nvfetcher Automated PR"]
```

---

## Hosts & System Targets

| Configuration | Role | Key Features |
| :--- | :--- | :--- |
| `lenovo-laptop` | Daily workstation (`x86_64-linux`) | Desktop environment, Home Manager, dev tooling, `lanzaboote` / system services |
| `hp-laptop` | Secondary host (`x86_64-linux`) | `lanzaboote` Secure Boot, `gocryptfs`, GNOME, `cachix-agent` |
| `astra-1` | Headless server (`x86_64-linux`) | Rootless Podman Quadlets (`caddy`, `crowdsec`, `n8n`, `wireguard`, `freellmapi`, `duckai`, `shared-context-mcp`), `cachix-agent` |
| `rescue` | Recovery media (`x86_64-linux`) | Bootable NixOS recovery ISO configuration |

---

## Key Engineering Highlights

* **Custom `programs.quadlets` Module** ([`Modules/Home-Manager/quadlets.nix`](Modules/Home-Manager/quadlets.nix)): Compiles declarative Nix attrsets into rootless Podman `.container`, `.network`, `.volume`, `.build`, `.pod`, `.image`, and `.kube` `systemd` user units. Automates directory creation (`mkdir`), environment appending, secret dependencies, volume path mapping, `.build` image pushing (`ghcr.io`), and composable `preprocessors`.
* **Cross-Host WireGuard Container Routing** ([`Users/Maintenance/wireguard.nix`](Users/Maintenance/wireguard.nix)): A `programs.quadlets` preprocessor (`order = 600`) that injects host-side `nsenter` routes into containers on `wireguard.network` (working even with distroless/scratch images) alongside `podman unshare --rootless-netns` routes so Aardvark-DNS resolves peer subnets across the tunnel.
* **Secrets & Config Aggregation**: Integrates `agenix` encrypted secrets (`Config/Secrets/*.age`) and `secretspec` (`secretspec.toml`), plus [`Modules/System/hm-config.nix`](Modules/System/hm-config.nix) and [`Modules/Home-Manager/mimeapps.nix`](Modules/Home-Manager/mimeapps.nix) (backed by [`mimetypes_parser.py`](Modules/Home-Manager/mimetypes_parser.py)).
* **CI Performance & Security**: Native `ubuntu-24.04` and `ubuntu-24.04-arm` matrix workflows using **Lix**, `DeterminateSystems/magic-nix-cache-action`, and **Cachix** cut build loops from `~45m` to `<10m` (`77.8%` speedup), while PR builds automatically post `nix store diff-closures` and `vulnix` CVE scans.

---

## Repository Layout

```text
.
├── .github/workflows/    # build.yml (deploy + ghcr.io), pr.yml (closure diff + vulnix), update.yml (nvfetcher + lock)
├── Config/               # Shared config.nix + agenix encrypted secrets (Config/Secrets/*.age)
├── Modules/              # Reusable System & Home-Manager modules (quadlets, hm-config, mimeapps, secretspec, nvfetcher)
├── Overlays/ & Packages/ # Custom overlays and out-of-tree derivations
├── Scripts/              # Audit, filesystem diff, rclone, and model test helpers
├── Shells/               # Flake devShell definitions (default, ci)
├── System/               # Per-host system configs (Astra-1, HP-Laptop, Lenovo-Laptop, Rescue, Common)
├── Users/                # Per-user Home Manager configs & Astra-1 container definitions
├── _sources/             # nvfetcher pinned package sources (x86_64-linux & aarch64-linux)
├── lib/                  # Pure Nix helper functions (deepMerge, iniToNix, toSystemdUnit, etc.)
└── nix.sh                # Bootstrap, CI metadata extraction, dconf export, and blocker-scan script
```

---

## Common Commands

```bash
# Enter CI / tooling devShell
nix develop .#ci

# Format all Nix files
nix fmt

# Build deploy manifest or container .build units for the current architecture
nix build .#deploy
nix build .#container-builds

# First-time host bootstrap (uses trusted substituters & experimental features from System/Common/Misc/nix.nix)
./nix.sh first-time-setup <hostname>

# Scan repository for tracked upstream issue blockers
./nix.sh blockers
```

---

## Daily Resources

Websites and tools I use regularly:

- [NixOS Status](https://status.nixos.org/) - Official channel release status and update progression
- [Nixpkgs PR Tracker](https://nixpk.gs/pr-tracker.html) - Track when a specific PR reaches channels
- [Hydra](https://hydra.nixos.org/) - Nix CI jobsets and build evaluation status
- [Searchix](https://searchix.ovh/) - Combined search across NixOS, Home Manager, and nix-darwin options
- [NixOS Search](https://search.nixos.org/packages) - Official package and options search
- [NüschtOS Search](https://search.nüschtos.de/) - Fast, lightweight static search for NixOS packages and options
- [Noogle](https://noogle.dev/) - Nix standard library and builtin function reference
