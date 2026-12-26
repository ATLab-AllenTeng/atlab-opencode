#!/usr/bin/env bash
# ATLab 公司版 OpenCode：建置 Windows x64 桌面版（GUI）安裝檔，可在 Linux 上執行。
#
# 用法（在 repo 根目錄，已執行過 bun install）：
#   ATLAB_BUILD=6 atlab/package-desktop-windows.sh
#
# 產出 packages/desktop/dist/atlab-opencode-desktop-<版本>-windows-x64.exe。
# 桌面版沿用 CLI 安裝包（atlab/package-windows.sh）部署的 managed 設定與使用者環境變數，請先裝 CLI 版。
# 產出的安裝檔放公司內部檔案伺服器，不要上傳到 GitHub（repo 是 public）。
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
upstream="$(bun -e "console.log(require('$root/packages/opencode/package.json').version)")"
export OPENCODE_VERSION="${upstream}-atlab.${ATLAB_BUILD:?set ATLAB_BUILD, e.g. ATLAB_BUILD=6}"

# NSIS 用 wine 執行 32-bit 小程式來產生移除程式；沒裝的話會在壓縮完之後才失敗，先檢查
command -v wine >/dev/null || { echo "wine not found, see atlab/README.md" >&2; exit 1; }

rg_version="15.1.0"
rg_name="ripgrep-${rg_version}-x86_64-pc-windows-msvc"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

curl -fsSL -o "$work/$rg_name.zip" "https://github.com/BurntSushi/ripgrep/releases/download/${rg_version}/${rg_name}.zip"
curl -fsSL -o "$work/$rg_name.zip.sha256" "https://github.com/BurntSushi/ripgrep/releases/download/${rg_version}/${rg_name}.zip.sha256"
# Windows 版的 .sha256 是 certutil 格式（標題列 + hex），只取 64 位 hex 比對
expected="$(tr -d '\r' < "$work/$rg_name.zip.sha256" | grep -oE '^[0-9a-fA-F]{64}$' | tr 'A-F' 'a-f')"
actual="$(sha256sum "$work/$rg_name.zip" | cut -d' ' -f1)"
[ -n "$expected" ] && [ "$expected" = "$actual" ] || { echo "ripgrep checksum mismatch" >&2; exit 1; }
unzip -q "$work/$rg_name.zip" -d "$work"

mkdir "$work/files"
cp "$work/$rg_name/rg.exe" "$work/files/"
cp "$work/$rg_name/LICENSE-MIT" "$work/files/LICENSE-ripgrep.txt"
cp "$root/LICENSE" "$work/files/LICENSE-opencode.txt"

# 公司版只連 Gateway，不內嵌 models.dev 公開 provider 目錄
echo '{}' > "$work/models.json"
export MODELS_DEV_API_JSON="$work/models.json"

# 伺服器程式用 latest channel，才會與 CLI 版共用同一個對話資料庫
(cd "$root/packages/opencode" && OPENCODE_CHANNEL=latest bun script/build-node.ts)

cd "$root/packages/desktop"
export OPENCODE_CHANNEL=prod
export VITE_ATLAB_VERSION="$OPENCODE_VERSION"
# 預設的最高壓縮等級在 4 核心機器上要好幾分鐘
export ELECTRON_BUILDER_COMPRESSION_LEVEL="${ELECTRON_BUILDER_COMPRESSION_LEVEL:-5}"
bun ./scripts/copy-icons.ts prod
rm -rf out dist
ATLAB_DESKTOP_TARGET=win32-x64 bun run --bun electron-vite build
OPENCODE_UNSIGNED=true ATLAB_DESKTOP_FILES="$work/files" \
  bunx electron-builder --win nsis --x64 --config electron-builder.atlab.config.ts

sha256sum "dist/atlab-opencode-desktop-${OPENCODE_VERSION}-windows-x64.exe"
