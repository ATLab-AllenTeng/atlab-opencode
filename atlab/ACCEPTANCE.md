# Windows 驗收清單

每次發新版安裝包、或同步 upstream 之後，在測試機上照本清單跑一次。全部打勾才發佈。KG 與 CPT 各跑一次，用各自的測試機、網址與 key。

清單以 KG 為例。**CPT 電腦請替換**：

| KG | CPT |
|---|---|
| `kg-gateway`、KG Gateway | `cpt-gateway`、CPT Gateway |
| `KG_GATEWAY_URL`、`KG_GATEWAY_KEY` | `CPT_GATEWAY_URL`、`CPT_GATEWAY_KEY` |
| `opencode.managed.example.jsonc` | `opencode.managed.cpt.example.jsonc` |
| 預設模型 `model-router`（Model Router） | `gpt-5.1`（GPT-5.1） |

**準備**

- Windows 10/11 x64 測試機，最好是乾淨的；裝過官方版 OpenCode（npm、scoop、choco）或其 VS Code 擴充的話，先移除
- 一位有系統管理員權限的人（扮演 IT）與一個一般使用者帳號（扮演工程師），可以是同一人
- 安裝包 zip、Gateway 網址、一把測試用 key
- 一個可以亂改的測試 repo（例如複製一個小型韌體專案）

以下指令都在 PowerShell 執行。

## 1. 安裝

**IT（以系統管理員開 PowerShell）**，在解壓後的資料夾：

```powershell
# KG 電腦
powershell -ExecutionPolicy Bypass -File .\install-env.ps1 -Company KG -ManagedConfig .\opencode.managed.example.jsonc
# CPT 電腦
powershell -ExecutionPolicy Bypass -File .\install-env.ps1 -Company CPT -ManagedConfig .\opencode.managed.cpt.example.jsonc
```

KG 另外用舊做法跑一次（複製範本成 `opencode.json`，執行時不加 `-Company`），結果應相同。

**工程師（一般帳號，若和 IT 不同人）**，在同一個資料夾：

```powershell
powershell -ExecutionPolicy Bypass -File .\install-env.ps1
```

輸入 key 時：先把 key 複製到剪貼簿，提示出現時**直接按 Enter**（不要在隱藏輸入欄按 Ctrl+V，Windows PowerShell 會輸入看不見的控制字元）。

- [ ] 兩次執行都沒有紅字錯誤；腳本顯示 `已設定 KG_GATEWAY_KEY（長度 N，結尾 ...xxxx）`，長度與結尾和你的 key 相符
- [ ] 腳本最後列出的 `opencode` 只有 `%LOCALAPPDATA%\Programs\atlab-opencode\opencode.exe` 一個

**關掉並重開終端機**，再檢查：

```powershell
where.exe opencode                      # 第一行須是 ...\Programs\atlab-opencode\opencode.exe
where.exe rg                            # 須找得到（同一個資料夾）
Test-Path "$env:LOCALAPPDATA\Programs\atlab-opencode\parsers\parsers.json"   # True（程式碼上色用）
opencode --version                      # 須和安裝包檔名的版號相同，例如 1.19.6-atlab.3
Test-Path C:\ProgramData\opencode\opencode.json                     # True
Get-Content "$HOME\.config\opencode\opencode.json"                  # model 為 kg-gateway/model-router
[Environment]::GetEnvironmentVariable("KG_GATEWAY_KEY","User") -match '^[A-Za-z0-9._~+/=-]{16,}$'  # True（不印出 key）
opencode models                         # 只列出 kg-gateway/ 開頭的模型
```

- [ ] 以上結果都符合註解
- [ ] `C:\ProgramData\opencode\opencode.json` 的 `baseURL` 是自己公司的 Gateway 網址，不是 `{env:...}`
- [ ] 沒有另一家公司的環境變數：`[Environment]::GetEnvironmentVariables("User").Keys -like "*_GATEWAY_*"` 只列出自己公司的兩個
- [ ] 用一般帳號執行 `install-env.ps1 -Company <另一家>`：顯示設定不符並停止，`opencode models` 結果不變
- [ ] CPT：`opencode models` 剛好是 `cpt-gateway/gpt-5.1` 和 `cpt-gateway/gpt-5.6-terra`，兩個都能完成一次讀檔任務

**遷移（CPT，從舊的 KG 設定改過來）**：照 README 的「從 KG 設定改成 CPT」執行。

- [ ] 個人設定檔的模型變成 `cpt-gateway/gpt-5.1`，旁邊有 `.bak` 備份，`KG_GATEWAY_*` 已移除
- [ ] 舊對話還在；重選模型後可以繼續對話

## 2. 功能

在測試 repo 資料夾執行 `opencode` 開啟 TUI：

- [ ] 請它讀一個檔案並說明內容
- [ ] 請它把一個 `.c` 與一個 `.py` 檔的內容用程式碼區塊貼出來：程式碼**有語法上色**（parser 從本機載入）
- [ ] 請它改一個小 bug，確認檔案真的被修改
- [ ] 請它執行一個指令（例如 `git status`）：直接執行並顯示結果（upstream 預設執行指令、改檔不詢問，公司版維持此行為）
- [ ] 請它讀 `.env`：先詢問，按拒絕
- [ ] 請它讀 repo 以外的檔案（例如 `C:\Windows\win.ini`）：先詢問，按拒絕
- [ ] 請它讀一個 C 檔與一個 Python 檔後，`Get-ChildItem "$HOME\.cache\opencode\bin" -ErrorAction SilentlyContinue` 沒有出現 clangd、pyright 等語言伺服器（沒有自動下載 LSP）
- [ ] `/models` 只看得到 Gateway 的模型，可以切換並對話
- [ ] 輸入 `/` 看指令清單：沒有 `share`（upstream 已移除分享功能）
- [ ] 請它「抓取 https://example.com 的內容」：webfetch 先詢問你，按拒絕
- [ ] 另開終端機執行 `opencode upgrade`：顯示 `This is the ATLab company build...`，不下載任何東西
- [ ] 在 VS Code 內建終端機也能執行 `opencode`

## 3. 網路：只連 Gateway（最重要）

**正式做法**：請 IT 讓測試機的對外連線只放行 Gateway，其餘一律記錄並阻擋（公司防火牆或 proxy 的 log）。

**沒有 IT 協助時的替代做法**：在另一個 PowerShell 視窗記錄 opencode 程序的所有連線（每 2 秒取樣，極短的連線可能漏掉，所以只能當輔助）：

```powershell
while ($true) {
  Get-Process opencode -ErrorAction SilentlyContinue |
    ForEach-Object { Get-NetTCPConnection -OwningProcess $_.Id -ErrorAction SilentlyContinue } |
    Where-Object { $_.RemoteAddress -notin @("127.0.0.1", "::1", "0.0.0.0", "::") } |
    ForEach-Object { "$(Get-Date -Format HH:mm:ss) $($_.RemoteAddress):$($_.RemotePort) $($_.State)" } |
    Add-Content "$HOME\opencode-conn.log"
  Start-Sleep -Seconds 2
}
```

測試前先清掉舊版留下的痕跡：`Remove-Item -Recurse -Force "$HOME\.config\opencode\node_modules","$HOME\.config\opencode\package*.json" -ErrorAction SilentlyContinue`。

開著它，把第 2 節的功能測試整個做一遍（一定要讓它讀、改 `.c` 和 `.py` 檔，畫面出現這些語言的程式碼），並讓 TUI 開著放 30 分鐘（涵蓋背景排程）。結束後：

```powershell
Resolve-DnsName <Gateway 主機名稱> | Select-Object IPAddress   # Gateway 的 IP
Get-Content "$HOME\opencode-conn.log" | ForEach-Object { ($_ -split " ")[1] } | Sort-Object -Unique
```

- [ ] 出現的遠端位址全部是 Gateway 的 IP（port 443）
- [ ] `$HOME\.config\opencode` 裡沒有 `node_modules`（沒有背景 npm 安裝）
- [ ] 若出現其他 IP，用 `Resolve-DnsName -Type PTR <IP>` 查是誰，記錄下來回報

## 4. 反向測試：使用者改設定也繞不過

在測試 repo 根目錄建立 `opencode.json`：

```json
{ "enabled_providers": ["openai", "opencode"], "share": "auto", "autoupdate": true, "model": "kg-gateway/gpt-5.1" }
```

```powershell
opencode models          # 仍只有 kg-gateway/ 的模型
opencode debug config | Select-String '"enabled_providers"|"share"|"autoupdate"|"model"' -Context 0,2
```

- [ ] `enabled_providers` 仍是 `kg-gateway`、`share` 為 `disabled`、`autoupdate` 為 `false`
- [ ] `model` 變成 `kg-gateway/gpt-5.1`（專案可以選模型，這是預期行為）
- [ ] 在同一個終端機執行 `$env:KG_GATEWAY_URL = "https://example.com/v1"` 後再問一題：仍正常回答（網址固定在 managed 設定檔）；測完關掉這個終端機

測完刪掉這個 `opencode.json`。

## 5. 拿掉 managed 設定：程式本身也不外流

IT 暫時把 `C:\ProgramData\opencode\opencode.json` 改名成 `opencode.json.bak`，工程師重開終端機：

```powershell
opencode models          # 應該沒有任何模型（不會出現 opencode 免費模型）
opencode run "hello"     # 應該失敗（目前顯示 Unexpected server error），而不是成功回答
```

- [ ] 兩者都符合；第 3 節的連線記錄在這段期間沒有出現新的對外位址

測完把檔名改回來。

## 6. 桌面版（GUI）

先完成第 1 節（桌面版沿用 CLI 安裝包的設定與 key），再執行 `atlab-opencode-desktop-<版號>-windows-x64.exe`。

- [ ] 安裝完成並開啟，不需要系統管理員權限（SmartScreen 警告屬預期，目前未簽章）
- [ ] 首頁按「新增專案」，用 Windows 資料夾視窗選測試 repo（路徑含中文或空白的也試一個）
- [ ] 開新對話，請它讀檔、改一個小 bug、執行 `git status`：都成功，檔案真的被修改
- [ ] 模型選單只有 Gateway 的模型，預設是 Model Router
- [ ] 設定 → 提供者：只有 KG Gateway，沒有連接其他供應商或中斷連線的按鈕
- [ ] 依第 5 節暫時拿掉 managed 設定（需系統管理員），重開桌面版：按「選擇模型」只顯示「模型由公司統一設定」，沒有自訂提供者表單，送出訊息不會得到回答；測完改回來
- [ ] 設定頁沒有「更新」區塊，版號和安裝檔相同
- [ ] 關掉再開：專案與對話都還在；`opencode` CLI 在同一個資料夾也看得到這些對話
- [ ] 開終端機面板可以輸入指令

網路檢查同第 3 節，但程序名稱改成 `ATLab OpenCode`，開著做完上面的測試並再放 30 分鐘：

```powershell
while ($true) {
  Get-Process "ATLab OpenCode","opencode" -ErrorAction SilentlyContinue |
    ForEach-Object { Get-NetTCPConnection -OwningProcess $_.Id -ErrorAction SilentlyContinue } |
    Where-Object { $_.RemoteAddress -notin @("127.0.0.1", "::1", "0.0.0.0", "::") } |
    ForEach-Object { "$(Get-Date -Format HH:mm:ss) $($_.RemoteAddress):$($_.RemotePort) $($_.State)" } |
    Add-Content "$HOME\opencode-gui-conn.log"
  Start-Sleep -Seconds 2
}
```

- [ ] `opencode-gui-conn.log` 的遠端位址全部是 Gateway 的 IP（port 443）
- [ ] 執行 `opencode web`，瀏覽器頁面顯示 `The web UI is not included in this build`，沒有載入任何網頁

## 結果紀錄

| 項目 | 內容 |
|---|---|
| 安裝包版號 / SHA256 | |
| 測試機 Windows 版本 | |
| 測試人 / 日期 | |
| 第 1～6 節結果 | |
| 連線記錄中出現的位址 | |
| 問題與備註 | |

驗收通過的連線記錄可以直接當作向 IT 說明「公司版只連公司 Gateway」的佐證。
