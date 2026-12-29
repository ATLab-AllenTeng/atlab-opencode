#!/usr/bin/env bash
# ATLab 公司版 OpenCode：建置 Windows x64 安裝包。
#
# 用法（在 repo 根目錄，已執行過 bun install）：
#   ATLAB_BUILD=1 atlab/package-windows.sh
#
# 產出 packages/opencode/dist/atlab-opencode-<版本>-windows-x64.zip，內含：
#   opencode.exe、rg.exe、parsers\（程式碼上色用的 tree-sitter parser）、install-env.ps1、opencode.managed*.example.jsonc、opencode.user*.json（KG 與 CPT 各一份）、README.md、LICENSE 檔
#
# 版本 = upstream 版號 + -atlab.<ATLAB_BUILD>，例如 1.19.6-atlab.1。
# 產出的 zip 放公司內部檔案伺服器，不要上傳到 GitHub（repo 是 public）。
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
upstream="$(bun -e "console.log(require('$root/packages/opencode/package.json').version)")"
version="${upstream}-atlab.${ATLAB_BUILD:?set ATLAB_BUILD, e.g. ATLAB_BUILD=1}"

# 與 packages/core/src/ripgrep/binary.ts 使用的版本一致
rg_version="15.1.0"
rg_name="ripgrep-${rg_version}-x86_64-pc-windows-msvc"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# 公司版只連 Gateway，不內嵌 models.dev 公開 provider 目錄
echo '{}' > "$work/models.json"

cd "$root/packages/opencode"
OPENCODE_VERSION="$version" \
  OPENCODE_CHANNEL=latest \
  MODELS_DEV_API_JSON="$work/models.json" \
  bun run script/build.ts --target=windows-x64 --skip-embed-web-ui "$@"

curl -fsSL -o "$work/$rg_name.zip" "https://github.com/BurntSushi/ripgrep/releases/download/${rg_version}/${rg_name}.zip"
curl -fsSL -o "$work/$rg_name.zip.sha256" "https://github.com/BurntSushi/ripgrep/releases/download/${rg_version}/${rg_name}.zip.sha256"
# Windows 版的 .sha256 是 certutil 格式（標題列 + hex），只取 64 位 hex 比對
expected="$(tr -d '\r' < "$work/$rg_name.zip.sha256" | grep -oE '^[0-9a-fA-F]{64}$' | tr 'A-F' 'a-f')"
actual="$(sha256sum "$work/$rg_name.zip" | cut -d' ' -f1)"
[ -n "$expected" ] && [ "$expected" = "$actual" ] || { echo "ripgrep checksum mismatch" >&2; exit 1; }
unzip -q "$work/$rg_name.zip" -d "$work"

pkg="$work/atlab-opencode-${version}-windows-x64"
mkdir -p "$pkg"
cp dist/opencode-windows-x64/bin/opencode.exe "$pkg/"
cp "$work/$rg_name/rg.exe" "$pkg/"
cp "$work/$rg_name/LICENSE-MIT" "$pkg/LICENSE-ripgrep.txt"
cp "$root/LICENSE" "$pkg/LICENSE-opencode.txt"
cp "$root/atlab/install-env.ps1" "$root"/atlab/opencode.managed*.example.jsonc "$root"/atlab/opencode.user*.json "$root/atlab/README.md" "$pkg/"
# 程式碼上色用的 parser：建置時下載，執行時從 opencode.exe 旁的 parsers\ 讀取，不再連 GitHub
bun "$root/atlab/fetch-parsers.ts" "$pkg/parsers"

out="$root/packages/opencode/dist/atlab-opencode-${version}-windows-x64.zip"
rm -f "$out"
(cd "$work" && zip -qr "$out" "$(basename "$pkg")")
sha256sum "$out"
