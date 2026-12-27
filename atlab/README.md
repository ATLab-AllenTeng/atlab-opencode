# ATLab 公司版 OpenCode

KG FW/SW 團隊使用的 OpenCode 公司版（終端機版與 Windows 桌面版）。目標是對話與程式碼只送到 KG LLM Gateway，不送到 opencode.ai、GitHub 或其他第三方。所有修改列在根目錄的 [`ATLAB_CHANGES.md`](../ATLAB_CHANGES.md)。

> 本 repo 是 **public**：不放任何公司 endpoint、IP、API key。範本一律用 `{env:...}` 或 `<...>` 佔位。

## 分支規則

| 分支 | 內容 | 規則 |
|---|---|---|
| `dev` | upstream 鏡像 | 只 fast-forward 到 upstream 正式版 tag，**不放任何公司 commit** |
| `atlab-main` | 公司版 | 所有公司修改都在這裡；只透過 PR 合入 |
| 其他工作分支 | 單一修改 | 從 `atlab-main` 開，PR 回 `atlab-main` |

- 公司修改的 commit 訊息加 `[atlab]` 前綴，程式修改點加 `// [atlab]` 註解
- 能用 managed 設定解決的就不改程式；非改不可時集中在少數檔案、改動越小越好
- 每次新增／調整修改都同步更新 `ATLAB_CHANGES.md`

## 同步 upstream 流程

只跟 upstream **正式版 tag**，不跟 upstream `dev` 最新。

```sh
git remote add upstream https://github.com/anomalyco/opencode   # 第一次
git fetch upstream --tags
git ls-remote --tags upstream 'v1.*' | sort -t/ -k3 -V | tail    # 找最新正式版

# 1. dev 快轉到新 tag
git checkout dev && git merge --ff-only vX.Y.Z && git push origin dev

# 2. 在工作分支把 tag merge 進公司版，PR 回 atlab-main
git checkout -b sync-vX.Y.Z origin/atlab-main
git merge vX.Y.Z
git grep -n '\[atlab\]'          # 確認每個修改點都還在，對照 ATLAB_CHANGES.md
```

根目錄 `README.md` 已改為公司版內容。merge 時若有衝突，執行 `git checkout --ours README.md && git add README.md` 保留公司版。

同步後必做：

1. `packages/opencode`、`packages/core`、`packages/tui` 各跑 `bun typecheck`；`packages/opencode` 跑 `bun test test/installation test/provider`，`packages/core` 跑 `bun test test/plugin/provider-opencode.test.ts`
2. 搜尋 upstream 新增的外部網址，和上一版比對：`git diff vOLD vNEW -- packages/opencode/src packages/core/src | grep -oE 'https?://[a-zA-Z0-9.-]+' | sort -u`
3. 重跑開發計劃中的驗收（網路隔離測試）
4. 更新 `ATLAB_CHANGES.md` 的「目前基準」

## GitHub Actions

fork 從 upstream 帶來的 workflow（發佈、部署、issue 機器人等）都不適用公司版，repo 設定須關閉：**Settings → Actions → General → Actions permissions → Disable actions**。用 repo 設定而不是刪檔，同步 upstream 時才不會產生衝突。

## 建置 Windows 安裝包

由指定工程師在乾淨的建置機（Linux 或 macOS，需 `bun`、`curl`、`zip`、`unzip`）上執行：

```sh
bun install
ATLAB_BUILD=1 atlab/package-windows.sh      # 同一個 upstream 版本第 N 次公司修改就用 N
```

產出 `packages/opencode/dist/atlab-opencode-<upstream版號>-atlab.<N>-windows-x64.zip`，最後一行印出 SHA256。內容：`opencode.exe`、`rg.exe`、`parsers\`（程式碼上色用的 tree-sitter parser，建置時從 GitHub 下載、執行時只讀本機）、`install-env.ps1`、`opencode.managed.example.jsonc`、`opencode.user.json`、本說明與 LICENSE 檔。

- 版號例：`1.19.6-atlab.1`；channel 設 `latest`，資料庫檔名與官方版相同（`opencode.db`）
- 不內嵌 models.dev 模型目錄（公司版只用 Gateway）、不內嵌網頁 UI（`opencode web` 會顯示不提供，請用桌面版）、不設 Sentry
- 安裝包放公司內部檔案伺服器並公告 SHA256，**不要上傳到 GitHub Releases**（repo 是 public）
- 若 `bun install` 因 Web/Desktop 套件的依賴下載失敗，可在原生模組已安裝時加 `--skip-install`

## 建置 Windows 桌面版（GUI）

```sh
ATLAB_BUILD=6 atlab/package-desktop-windows.sh   # 與 CLI 安裝包用同一個 N
```

產出 `packages/desktop/dist/atlab-opencode-desktop-<版號>-windows-x64.exe`，最後一行印出 SHA256。可在 Linux 上執行，另外需要 wine（含 32-bit；NSIS 產生移除程式時要用；若 wine 當掉，用 `env -i HOME="$HOME" PATH="$PATH" ATLAB_BUILD=N ...` 以乾淨的環境變數執行）：Ubuntu 執行 `sudo dpkg --add-architecture i386 && sudo apt-get update && sudo apt-get install wine wine32:i386`。安裝檔同樣只放公司內部檔案伺服器。

若 `bun install` 沒裝到 `ghostty-web`（來自 GitHub，不在 npm），建置會停在 `failed to resolve import "ghostty-web"`，重新執行 `bun install` 即可。

桌面版讀的是 CLI 安裝包部署的同一份 managed 設定、使用者設定與環境變數，也共用同一個對話資料庫。所以每台電腦**先裝 CLI 安裝包，再裝桌面版**。

## 部署與安裝（Windows）

發佈前先照 [`ACCEPTANCE.md`](ACCEPTANCE.md) 在測試機驗收。

設定分三層：

| 層 | 內容 | 誰負責 |
|---|---|---|
| repo | `atlab/opencode.managed.example.jsonc`（無真值的範本） | 開發 |
| managed 目錄 | `C:\ProgramData\opencode\opencode.json`：鎖定 provider 與可用模型清單，一般使用者無寫入權限 | IT |
| 使用者全域設定 | `%USERPROFILE%\.config\opencode\opencode.json`：預設模型 `model-router`，使用者可改 | 安裝腳本建立（已存在則不動） |
| 使用者環境變數 | `KG_GATEWAY_URL`、`KG_GATEWAY_KEY`（每人一把） | 使用者（安裝腳本） |

managed 目錄最後載入、優先權最高，使用者在專案 `opencode.json` 或全域設定中加的 provider、share、autoupdate 都會被蓋掉。macOS 為 `/Library/Application Support/opencode/`，Linux 為 `/etc/opencode/`。

### IT：準備 managed 設定

1. 複製 `atlab/opencode.managed.example.jsonc` 存成 `opencode.json`；模型清單須與 Gateway 的 `GET /v1/models` 一致，有增減時同步修改
2. 以系統管理員執行：`powershell -ExecutionPolicy Bypass -File .\install-env.ps1 -ManagedConfig .\opencode.json`

Gateway 新增模型時只需更新這個檔案並重新部署，不必重發安裝檔；使用者重開 OpenCode 後生效。若某個模型在 Gateway 只能走 `/v1/messages`（Anthropic 格式），在該模型加上 `"provider": { "npm": "@ai-sdk/anthropic" }` 即可，仍屬於 `kg-gateway`，不必另開供應商或放寬 `enabled_providers`（範例見範本的 `gpt-6.1-terra`）。

### 使用者：設定個人環境變數

解壓安裝包後，在該資料夾執行：

```powershell
powershell -ExecutionPolicy Bypass -File .\install-env.ps1
```

腳本會把 `opencode.exe`、`rg.exe`、`parsers\` 安裝到 `%LOCALAPPDATA%\Programs\atlab-opencode` 並放到使用者 PATH 最前面。注意 Windows 會先找系統 PATH 再找使用者 PATH：若官方版是用 Chocolatey 等方式裝在系統 PATH，必須先移除，腳本最後會列出偵測到的 `opencode`。

接著設定以下使用者環境變數，並以不回顯方式詢問個人 key：

| 變數 | 值 | 用途 |
|---|---|---|
| `OPENCODE_DISABLE_AUTOUPDATE` | `1` | 不檢查／下載官方版（程式本身也已封鎖，雙重保險） |
| `OPENCODE_DISABLE_MODELS_FETCH` | `1` | 不從 models.opencode.ai 抓模型清單 |
| `OPENCODE_DISABLE_LSP_DOWNLOAD` | `1` | 不自動下載 LSP，需要的由 IT 預裝 |
| `KG_GATEWAY_URL` | 向 IT 取得 | Gateway 網址（OpenAI 相容端點，以 `/v1` 結尾） |
| `KG_GATEWAY_KEY` | 個人 key | 每人一把，Gateway 端可追到人、可個別停用 |

輸入 key 的方式：先把 key 複製到剪貼簿，提示出現時直接按 Enter。不要在隱藏輸入欄按 Ctrl+V（Windows PowerShell 會輸入看不見的控制字元，導致 managed 設定檔解析失敗）；腳本會驗證格式，不合格不寫入。

**不要用 `opencode auth login` 存 key**：它會把 key 以明文存在使用者資料夾的 `auth.json`。

設定後重開終端機。VS Code 使用者在 VS Code 內建終端機直接執行 `opencode` 即可（不提供擴充）。

### 使用者：安裝桌面版

CLI 安裝包裝好、環境變數設定完成後，執行 `atlab-opencode-desktop-<版號>-windows-x64.exe`。不需要系統管理員權限，裝在使用者自己的資料夾。更新時關閉程式，執行新版安裝檔即可。

更換 key 或 Gateway 網址後，要完全關閉再重開桌面版；若仍讀到舊值，登出 Windows 再登入。

### 選擇模型

managed 設定只決定「能用哪些模型」，**不指定**用哪個。預設模型來自安裝腳本建立的個人設定檔（`model-router`，由 Gateway 依請求自動分配模型）。生效順序由高到低：

1. 啟動參數 `opencode --model kg-gateway/gpt-5.1`
2. 專案 `opencode.json` 的 `"model"`（只影響該專案）
3. 個人 `%USERPROFILE%\.config\opencode\opencode.json` 的 `"model"`（預設 `kg-gateway/model-router`）
4. 以上都沒設時：上次用過的模型；再沒有就依 OpenCode 內建規則從清單挑一個（不一定是 `model-router`）

在 TUI 裡用 `/models` 切換只對這次執行有效，重開後會回到設定檔的 `"model"`；要長期換預設模型，改個人或專案的 `opencode.json`。

`"small_model"`（產生標題、摘要等小任務）規則相同，預設也是 `model-router`。不論哪一層，都只能用 `kg-gateway` 的模型，請求只會送到 Gateway；其他 provider 會被 `enabled_providers` 擋掉。

### 對話紀錄與離職清除

對話存在本機 SQLite（使用者資料夾下的 `opencode` 資料目錄），不離開電腦。離職或換機時刪除該目錄，並移除 `KG_GATEWAY_KEY` 環境變數、在 Gateway 端停用該使用者的 key。

## 授權

MIT。發佈時需附上根目錄原 `LICENSE` 與著作權聲明。
