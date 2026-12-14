# opendeck-personal-build

Automated upstream-tracking build & release pipeline for a personal OpenDeck suite on Windows x64:

- **OpenDeck** (`nekename/OpenDeck` + `penguinwokrs/OpenDeck@feat/ideal-compositor`)
- **OpenActionAPI/rust** (`OpenActionAPI/rust` + `penguinwokrs/rust@feat/binary-batch-and-transparency`)
- **opendeck-akp05** (`ambiso/opendeck-akp05` + `penguinwokrs/opendeck-akp05@feat/binary-batch-transport`)
- **opendeck-youtube-background** (`penguinwokrs/opendeck-youtube-background@main`)

## How it works

1. **Daily check (06:00 JST) + manual trigger (`workflow_dispatch`)**
   - Checks all upstream `main` and custom fork branch SHAs listed in [`sources.json`](sources.json).
   - Skips immediately (~10s) if nothing has changed since the latest GitHub Release.
2. **Safe ephemeral rebase check (PR branches are never modified)**
   - Tests rebasing each custom fork branch onto latest upstream `main` in CI without force-pushing any fork/PR branch.
   - If a conflict occurs, opens/updates an `upstream-conflict` issue with the exact conflicting files.
3. **Windows `--release` build & GitHub Release**
   - Builds `opendeck.exe` (`--release --features custom-protocol`, no console window), `opendeck-akp05-win.exe` (wired to the freshly rebased `openaction` crate), and `opendeck-youtube-background-win.exe`.
   - Publishes `opendeck-personal-windows-x64.zip` with `install.ps1` and `BUILD_INFO.json`.

## Installing a Release on Windows

Download and extract `opendeck-personal-windows-x64.zip` from [Releases](../../releases), then run:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

## Local One-Shot Commands (WSL + Windows)

```bash
# 1. Sync & rebase all 3 local forks onto latest upstream/main (with git --update-refs + rerere)
./scripts/sync-upstream.sh          # dry-run local rebase
./scripts/sync-upstream.sh --push   # rebase + push to origin

# 2. Local --release build + install + relaunch OpenDeck
./scripts/build-local.sh
```

## Updating Tracked Branches

Edit [`sources.json`](sources.json). Whenever an upstream PR is merged and a fork branch is no longer needed, simply point `fork_repo` / `fork_branch` to the upstream `main`.
