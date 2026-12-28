# ATLab 公司版修改清單

本檔列出 `atlab-main` 相對於 upstream（[anomalyco/opencode](https://github.com/anomalyco/opencode)）的所有公司修改。同步 upstream 發生衝突時，照本表逐項檢查；每個修改的 commit 訊息都帶 `[atlab]` 前綴，程式內的修改點都有 `[atlab]` 註解。

```sh
git log --oneline --grep='\[atlab\]' dev..atlab-main   # 列出全部公司 commit
git grep -n '\[atlab\]'                                 # 列出全部程式修改點
```

- **目前基準**：upstream `v1.19.6`（2026-12 同步）
- **範圍**：終端機版（CLI/TUI）與 Windows 桌面版（GUI）；不做 VS Code 擴充、Web
- **Gateway**：OpenAI 相容格式；認證採每位使用者一把 key

## 程式修改

| # | 檔案 | 修改 | 原因（對應盤點表） |
|---|---|---|---|
| 1 | `packages/opencode/src/provider/provider.ts`（`custom()` 的 `opencode` loader） | 沒有明確 key 時回傳 `autoload: false`，不再用共用的 `"public"` key 自動載入 OpenCode Zen 免費模型 | opencode 免費模型：無 key 也會把完整對話送到 opencode.ai |
| 2 | `packages/core/src/plugin/provider/opencode.ts`（`OpencodePlugin` catalog transform） | v2 provider 路徑同上：沒有 key 時不設 `"public"` key，所有 OpenCode 模型（含免費）一律 `enabled = false` | 同上（v2 路徑） |
| 3 | `packages/opencode/src/installation/index.ts`（`Service.of(...)` 前） | `latest`／`info` 直接回報目前版本、不連任何 registry；`upgrade`／`upgradeMajor` 一律失敗並提示改由內部發佈點更新。背景檢查、`/update`、`opencode upgrade`、HTTP API 都經過這個 service | 自動更新：版本查詢連 GitHub、npm、Homebrew、Chocolatey，且可下載官方版覆蓋 |
| 4 | `packages/core/src/flag/flag.ts` | `OPENCODE_DISABLE_AUTOUPDATE` 固定為 `true`，不看環境變數 | 同上；讓 TUI 不跑背景版本檢查、不出現升級提示 |
| 5 | `packages/opencode/script/build.ts`（`targets`） | 新增 `--target=windows-x64[,...]`，只建指定平台 | 建置：upstream 只能建全部 12 個平台或本機平台 |
| 6 | `packages/core/src/npm.ts`（`reify`、`install`）＋ `flag.ts` 的 `OPENCODE_DISABLE_NPM_INSTALL: true` | 所有 npm 下載一律失敗、`install` 直接略過；已在快取裡的套件仍可使用 | Windows 驗收實測：每次啟動都在 `~/.config/opencode` 背景安裝 `@opencode-ai/plugin`，直連 registry.npmjs.org。同一個出口也涵蓋外掛、formatter（prettier 等）、LSP、動態 provider |
| 7 | `packages/tui/src/routes/session/index.tsx`＋新增 `packages/tui/src/atlab-parsers.ts` | `parsers-config.ts` 的 34 種 tree-sitter parser 改從 `opencode.exe` 旁的 `parsers\` 資料夾載入（`parsers.json` 清單）；只接受該資料夾內的相對路徑，網址、絕對路徑、缺檔的項目一律丟棄。沒有該資料夾時只用 opentui 內建 parser | Windows 驗收實測：畫面出現 Python、C 等程式碼時，從 github.com、raw.githubusercontent.com 下載語法 parser |
| 8 | `flag.ts` 的 `OPENCODE_DISABLE_MODELS_FETCH`、`runtime-flags.ts` 的 `disableLspDownload` | 固定為 `true`，不看環境變數 | 原本只靠安裝腳本設環境變數；漏設就會連 models.opencode.ai 或下載 LSP |
| 9 | `packages/opencode/src/server/shared/ui.ts`、`server/routes/instance/httpapi/server.ts` | 沒有內嵌網頁 UI 時回 404，不再代理 `app.opencode.ai` | `.5` 以前執行 `opencode web`／`serve` 後用瀏覽器開頁面，會從外部網站載入網頁，並讓該網頁操作本機伺服器 |
| 10 | `packages/core/src/ripgrep/binary.ts`＋`flag.ts` 的 `OPENCODE_DISABLE_RIPGREP_DOWNLOAD: true` | 先找執行檔旁的 `rg.exe`；找不到就報錯，不從 GitHub 下載 | 安裝包已附 ripgrep；桌面版不一定有 PATH |
| 11 | `packages/desktop/src/main/constants.ts` | `UPDATER_ENABLED` 固定為 `false` | 桌面版會查 GitHub 與 opencode.ai 的更新，並可下載安裝官方版或 OpenCode 2 |
| 12 | `packages/desktop/src/main/windows.ts`＋新增 `atlab-network.ts` | 視窗只能連本機位址，其他請求一律取消並寫入 log；關閉拼字檢查 | 模型輸出的圖片、連結預覽或日後 upstream 新增的外連都到不了外部 |
| 13 | `packages/desktop/src/main/index.ts` | Chromium 層只解析本機位址、關閉元件更新；改用自己的名稱與資料夾（`com.atlab.opencode.desktop`）；不註冊 `opencode://`；不啟動 WSL 伺服器 | 實測 Chromium 會連 `redirector.gvt1.com`；避免與官方版混用；WSL 設定會從 opencode.ai 安裝官方版 |
| 14 | `packages/desktop/src/renderer/index.tsx` | 通知圖示改用本機檔案、不提供 WSL、版號顯示公司版號 | 通知圖示原本從 opencode.ai 載入 |
| 15 | `packages/app/src/atlab.ts`（新增 `COMPANY_BUILD`）＋`settings-v2/providers.tsx`、`settings-v2/general.tsx`、`home-projects-view.tsx`、`sidebar-shell.tsx`、`error.tsx`、`desktop-menu.ts`、`i18n/en.ts`、`i18n/zht.ts` | 隱藏連接其他供應商、中斷 Gateway 連線、更新設定、公開意見回饋與論壇連結；名稱改為 ATLab OpenCode | 公司版用不到，且會把使用者導向外部網站 |
| 16 | `packages/app/src/context/highlights.tsx`、`pages/layout/helpers.ts` | 不抓 opencode.ai 的更新公告與專案圖示 | 外連 |
| 17 | `packages/desktop/electron.vite.config.ts` | `ATLAB_DESKTOP_TARGET=win32-x64` 可在 Linux 建置 Windows 版 | 建置 |
| 18 | 新增 `packages/app/src/components/dialog-company-provider.tsx`；`dialog-connect-provider.tsx`、`dialog-custom-provider.tsx`、`dialog-select-model-unpaid.tsx`、`dialog-select-model-unpaid-v2.tsx`、`dialog-manage-models.tsx`、`pages/layout.tsx`、`pages/new-session/new-session-view.tsx` | 所有連接供應商的視窗改為顯示「模型由公司統一設定」；隱藏指令面板、管理模型、新對話頁的連接入口 | Windows 驗收發現：拿掉 managed 設定時，「選擇模型」可以開啟自訂提供者表單。第 15 項只藏了設定頁的按鈕 |
| 19 | `packages/opencode/src/session/prompt.ts`（`isCutStream`、`runLoop`） | 串流連續 3 次在沒有 `finish_reason` 的情況下中斷，就顯示錯誤並停止；斷 1～2 次仍會自動接續，成功執行工具後重新計算 | upstream 會立刻重送且沒有上限，`steps` 也擋不住。模擬 Gateway 每次都斷線時，40 秒送出 446 次 |

對應測試調整（反映新行為，非略過）：

- `packages/opencode/test/provider/provider.test.ts`：無 key 時改為斷言 opencode provider 不存在
- `packages/core/test/plugin/provider-opencode.test.ts`：無 key 時改為斷言不設 `public` key、免費模型也停用
- `packages/opencode/test/installation/installation.test.ts`：upstream 的 `latest`／`upgrade`／`upgradeMajor` 測試換成「atlab lockdown」測試，斷言不發 HTTP、不起子程序、升級一律失敗
- `packages/core/test/npm.test.ts`：upstream 的 `Npm.add`／`Npm.install` 安裝測試換成「atlab npm lockdown」測試，斷言 add 失敗、install 不建 `node_modules`、which 不下載，已快取的套件仍可解析
- `packages/tui/test/atlab-parsers.test.ts`（新增）：本機 parser 清單的路徑解析，以及網址、跳出資料夾、缺檔的項目會被丟棄
- `packages/opencode/test/server/httpapi-ui.test.ts`：upstream 的 3 個「代理 app.opencode.ai」測試換成「沒有內嵌 UI 時不發任何外部請求」；驗證測試在通過認證後改為預期 404
- `packages/desktop/src/main/atlab-network.test.ts`（新增）：本機位址放行，外部與偽裝成本機的網址擋下
- `packages/opencode/test/effect/runtime-flags.test.ts`：`disableLspDownload` 預期值改為一律 `true`

文件調整：

- `README.md`：整份改為公司版說明，原文會引導安裝官方版。同步 upstream 發生衝突時保留公司版。其他語言的 `README.*.md` 維持 upstream 原文，以減少衝突

## Upstream 已處理、不需修改

| 項目 | 說明 |
|---|---|
| `/share` 對話分享 | upstream v1.19.x 已下架分享功能：`SessionShare.share` 直接回錯誤 `Session sharing has been discontinued`，原 `share-next.ts` 與 opncd.ai 網址已從原始碼移除（`git grep opncd` 無結果）。計劃中「share 預設停用並移除 opncd.ai 網址」因此不需改程式；managed 設定仍保留 `"share": "disabled"` 防 upstream 日後恢復 |
| `OPENCODE_DISABLE_SHARE` | 隨 share 下架已不存在，安裝環境變數不再設定 |
| 自動安裝 | upstream 已改為「只檢查、不自動安裝」，但檢查本身仍會連外，所以第 3、4 項仍需要 |

## 新增檔案

| 檔案 | 用途 |
|---|---|
| `ATLAB_CHANGES.md` | 本修改清單 |
| `atlab/README.md` | 分支規則、同步流程、部署與安裝說明 |
| `atlab/opencode.managed.example.jsonc` | managed 設定範本：鎖定 provider 與可用模型清單，網址與 key 用 `{env:...}` 佔位；`gpt-6.1-terra` 改走 `/v1/messages`（Gateway 的 chat 路徑不支援）；刻意不設 `model`，讓使用者的 `.json` 可以覆蓋 |
| `atlab/opencode.managed.cpt.example.jsonc` | CPT 電腦用的 managed 設定範本：只允許 `cpt-gateway`，模型為 `gpt-5.1` 與 `gpt-5.6-terra` |
| `atlab/ACCEPTANCE.md` | Windows 驗收清單：安裝、功能、只連 Gateway、反向測試、拿掉 managed 設定 |
| `atlab/opencode.user.json`、`atlab/opencode.user.cpt.json` | KG（`model-router`）與 CPT（`gpt-5.1`）的使用者預設模型，安裝腳本只在沒有個人設定檔時建立 |
| `atlab/install-env.ps1` | Windows 安裝腳本：依 `-Company KG\|CPT` 或 managed 設定檔決定公司、安裝執行檔並放到 PATH 最前面、設定環境變數、建立預設個人設定、（系統管理員）部署 managed 設定並固定 Gateway 網址、移除另一家的環境變數、偵測官方版 |
| `atlab/package-windows.sh` | 建置 Windows x64 安裝包：版號 `<upstream>-atlab.<N>`、channel `latest`、不內嵌 models.dev 與網頁 UI、附 ripgrep（驗 SHA256）與 `parsers\` |
| `atlab/package-desktop-windows.sh` | 在 Linux 建置 Windows x64 桌面版安裝檔（NSIS），附 ripgrep（驗 SHA256） |
| `packages/desktop/electron-builder.atlab.config.ts` | 桌面版安裝檔設定：公司版名稱與 App ID、沒有更新來源、只含 Windows x64 模組、中英文語系 |
| `atlab/fetch-parsers.ts` | 建置時下載 TUI 的 tree-sitter parser 到安裝包的 `parsers\`，寫出 `parsers.json`（相對路徑、來源網址、SHA256） |

## 已知限制與後續（第二階段）

- **parser 隨安裝包更新**：`parsers\` 在建置時由 `atlab/fetch-parsers.ts` 下載，nvim-treesitter 的 query 釘在建置當下的 commit，每個檔案的來源網址與 SHA256 記在 `parsers.json`。同步 upstream 後若 `parsers-config.ts` 有變，重新建置即可
- **npm 外掛無法使用**：第 6 項讓 npm 外掛、需要 npm 的 formatter 都無法安裝（本來就不在第一階段範圍）。需要時第二階段改走公司內部 npm 鏡像
- **外掛可改寫設定**：外掛的 `config` hook 在 managed 設定之後執行，能改 `enabled_providers`。第二階段評估禁用外掛或 npm 內部鏡像；第一階段靠「不安裝外掛」的使用規範
- **設定檔解析錯誤會印出 key**：upstream 把 `{env:...}` 原樣代入後再解析，managed 設定檔任何一處語法錯誤時，錯誤訊息會印出代入後的全文（含 Gateway 網址與 key）。安裝腳本已驗證 key 格式避免最常見的成因（Ctrl+V 控制字元）；managed 設定檔改動後先在測試機跑 `opencode models` 確認
- **`opencode upgrade` 文字**：無參數執行時仍會印出 upstream 的「OpenCode 2 is available」提示（不連外、無法安裝），第二階段一併清理
- **Console 帳號登入、GitHub agent 指令、網頁 UI 內嵌**：依計劃放第二階段
- **桌面版未簽章**：安裝時 Windows SmartScreen 可能警告，且公司若有應用程式控管可能擋下；正式發放前需要程式碼簽章憑證
- **桌面版舊版面**：upstream 舊版設定頁（`settings-providers.tsx`、`settings-general.tsx`）沒有套用第 15 項；全新安裝一律使用新版面，不會看到
- **桌面版「伺服器」設定**：可以輸入遠端伺服器，但第 12、13 項會擋掉連線
- **Repo 內禁止放**：公司 endpoint、IP、API key。範本與腳本只能用佔位符
