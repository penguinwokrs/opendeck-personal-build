#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="${OPENDECK_WORKSPACE_ROOT:-/home/owner/projects/github.com/penguinwokrs}"
WIN_STAGE="/mnt/c/Users/owner/AppData/Local/Temp/opendeck-personal-stage"
WIN_STAGE_DOS='C:\Users\owner\AppData\Local\Temp\opendeck-personal-stage'
WIN_TARGET_DOS='C:\Users\owner\AppData\Local\Temp\opendeck-personal-target'

echo "=== [1/5] Building OpenDeck frontend ==="
(cd "$ROOT/OpenDeck" && npm run build)

echo "=== [2/5] Staging sources to Windows temp for fast native cargo ==="
mkdir -p "$WIN_STAGE/OpenDeck" "$WIN_STAGE/rust" "$WIN_STAGE/opendeck-akp05" "$WIN_STAGE/opendeck-youtube-background"
rsync -a --delete "$ROOT/OpenDeck/build/" "$WIN_STAGE/OpenDeck/build/"
rsync -a --delete "$ROOT/OpenDeck/static/" "$WIN_STAGE/OpenDeck/static/"
rsync -a --delete --exclude target "$ROOT/OpenDeck/plugins/" "$WIN_STAGE/OpenDeck/plugins/"
cp "$ROOT/OpenDeck/product_name.txt" "$WIN_STAGE/OpenDeck/product_name.txt"
rsync -a --delete --exclude target "$ROOT/OpenDeck/src-tauri/" "$WIN_STAGE/OpenDeck/src-tauri/"
rsync -a --delete --exclude target "$ROOT/rust/" "$WIN_STAGE/rust/"
rsync -a --delete --exclude target "$ROOT/opendeck-akp05/" "$WIN_STAGE/opendeck-akp05/"
# Point staged opendeck-akp05 directly at staged local rust fork (without touching source git repo)
python3 - "$WIN_STAGE/opendeck-akp05/Cargo.toml" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
text = p.read_text(encoding="utf-8")
if re.search(r'^openaction\s*=\s*\{.*\}$', text, flags=re.M):
    text = re.sub(r'^openaction\s*=\s*\{.*\}$', 'openaction = { path = "../rust" }', text, flags=re.M)
else:
    text += '\n[patch.crates-io]\nopenaction = { path = "../rust" }\n'
p.write_text(text, encoding="utf-8")
PY
rsync -a --delete --exclude target "$ROOT/opendeck-youtube-background/" "$WIN_STAGE/opendeck-youtube-background/"

echo "=== [3/5] Running Windows release builds (OpenDeck + akp05 + openaction + youtube-background) ==="
powershell.exe -NoProfile -Command "
\$ErrorActionPreference = 'Stop';
\$env:CARGO_TARGET_DIR = '$WIN_TARGET_DOS';

Set-Location '$WIN_STAGE_DOS\rust';
cargo test --lib;
if (\$LASTEXITCODE -ne 0) { exit \$LASTEXITCODE };

Set-Location '$WIN_STAGE_DOS\OpenDeck\src-tauri';
cargo test --locked;
if (\$LASTEXITCODE -ne 0) { exit \$LASTEXITCODE };
cargo build --release --locked --features custom-protocol;
if (\$LASTEXITCODE -ne 0) { exit \$LASTEXITCODE };

Set-Location '$WIN_STAGE_DOS\opendeck-akp05';
cargo test;
if (\$LASTEXITCODE -ne 0) { exit \$LASTEXITCODE };
cargo build --release;
if (\$LASTEXITCODE -ne 0) { exit \$LASTEXITCODE };

Set-Location '$WIN_STAGE_DOS\opendeck-youtube-background';
cargo test;
if (\$LASTEXITCODE -ne 0) { exit \$LASTEXITCODE };
cargo build --release;
if (\$LASTEXITCODE -ne 0) { exit \$LASTEXITCODE };
" < /dev/null | tr -d '\r'

echo "=== [4/5] Assembling bundle ==="
BUNDLE="$WIN_STAGE/bundle"
rm -rf "$BUNDLE"
mkdir -p \
  "$BUNDLE/plugins/com.github.ambiso.opendeck-akp05.sdPlugin" \
  "$BUNDLE/plugins/com.penguinwokrs.youtubebackground.sdPlugin"

cp "/mnt/c/Users/owner/AppData/Local/Temp/opendeck-personal-target/release/opendeck.exe" "$BUNDLE/opendeck.exe"

cp "/mnt/c/Users/owner/AppData/Local/Temp/opendeck-personal-target/release/opendeck-akp05.exe" \
   "$BUNDLE/plugins/com.github.ambiso.opendeck-akp05.sdPlugin/opendeck-akp05-win.exe"
cp "$ROOT/opendeck-akp05/manifest.json" "$BUNDLE/plugins/com.github.ambiso.opendeck-akp05.sdPlugin/"
cp -r "$ROOT/opendeck-akp05/assets" "$BUNDLE/plugins/com.github.ambiso.opendeck-akp05.sdPlugin/"

cp "/mnt/c/Users/owner/AppData/Local/Temp/opendeck-personal-target/release/opendeck-youtube-background.exe" \
   "$BUNDLE/plugins/com.penguinwokrs.youtubebackground.sdPlugin/opendeck-youtube-background-win.exe"
cp "$ROOT/opendeck-youtube-background/manifest.json" "$BUNDLE/plugins/com.penguinwokrs.youtubebackground.sdPlugin/"
cp -r "$ROOT/opendeck-youtube-background/assets" "$BUNDLE/plugins/com.penguinwokrs.youtubebackground.sdPlugin/"

cp "$SCRIPT_DIR/install.ps1" "$BUNDLE/install.ps1"

echo "=== [5/5] Installing & relaunching OpenDeck ==="
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$WIN_STAGE_DOS\bundle\install.ps1" < /dev/null | tr -d '\r'
