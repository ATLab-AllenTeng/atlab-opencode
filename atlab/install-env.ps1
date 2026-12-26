<#
.SYNOPSIS
  ATLab 公司版 OpenCode：設定安裝所需的使用者環境變數（Windows）。

.DESCRIPTION
  - 與 opencode.exe 放在同一資料夾執行時，安裝 opencode.exe、rg.exe、parsers 到 %LOCALAPPDATA%\Programs\atlab-opencode 並放到使用者 PATH 最前面
  - 設定關閉對外連線的 OPENCODE_* 開關
  - 使用者還沒有個人設定檔時，建立 ~/.config/opencode/opencode.json，預設模型為 model-router
  - 設定每位使用者自己的 Gateway 網址與 key（key 從剪貼簿讀取或不回顯輸入，驗證格式後才寫入，不寫進任何檔案）
  - 以系統管理員身分執行且帶 -ManagedConfig 時，把填好的 managed 設定檔部署到 C:\ProgramData\opencode
  - 偵測官方版 OpenCode 並提示移除，避免 PATH 先找到官方版

  本腳本不含任何公司 endpoint、IP 或 key；這些值由執行的人輸入或由 IT 透過參數帶入。

.EXAMPLE
  # 一般使用者：只設定自己的環境變數（會互動詢問網址與 key）
  powershell -ExecutionPolicy Bypass -File .\install-env.ps1

.EXAMPLE
  # IT（系統管理員）：另外部署 managed 設定檔
  powershell -ExecutionPolicy Bypass -File .\install-env.ps1 -ManagedConfig .\opencode.json
#>
[CmdletBinding()]
param(
  [string]$GatewayUrl,
  [string]$ManagedConfig
)

$ErrorActionPreference = "Stop"

# 0. 安裝執行檔（安裝包內的 opencode.exe、rg.exe 與 parsers），並放到使用者 PATH 最前面
$installDir = Join-Path $env:LOCALAPPDATA "Programs\atlab-opencode"
if (Test-Path (Join-Path $PSScriptRoot "opencode.exe")) {
  New-Item -ItemType Directory -Force -Path $installDir | Out-Null
  foreach ($file in @("opencode.exe", "rg.exe")) {
    $source = Join-Path $PSScriptRoot $file
    if (Test-Path $source) {
      Copy-Item -Force -Path $source -Destination $installDir
      Write-Host "已安裝 $file 到 $installDir"
    }
  }
  # 程式碼上色用的 parser（opencode.exe 從同一資料夾的 parsers\ 讀取，不連 GitHub）
  $parsers = Join-Path $PSScriptRoot "parsers"
  if (Test-Path $parsers) {
    Remove-Item -Recurse -Force -Path (Join-Path $installDir "parsers") -ErrorAction SilentlyContinue
    Copy-Item -Recurse -Force -Path $parsers -Destination $installDir
    Write-Host "已安裝 parsers 到 $installDir"
  }
  $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
  $entries = @($userPath -split ";" | Where-Object { $_ -and ($_.TrimEnd("\") -ne $installDir.TrimEnd("\")) })
  [Environment]::SetEnvironmentVariable("Path", (@($installDir) + $entries) -join ";", "User")
  Write-Host "已把 $installDir 放到使用者 PATH 最前面"
}

# 1. 關閉對外連線的開關（使用者層級環境變數）
$flags = [ordered]@{
  # 版本檢查與更新（公司版程式已封鎖，這裡再設一次作為雙重保險）
  "OPENCODE_DISABLE_AUTOUPDATE"   = "1"
  # 不從 models.opencode.ai 抓模型清單（建置時已內嵌快照）
  "OPENCODE_DISABLE_MODELS_FETCH" = "1"
  # 不自動下載 LSP 語言伺服器，需要的 LSP 由 IT 預裝
  "OPENCODE_DISABLE_LSP_DOWNLOAD" = "1"
}
foreach ($name in $flags.Keys) {
  [Environment]::SetEnvironmentVariable($name, $flags[$name], "User")
  Write-Host "已設定 $name=$($flags[$name])"
}

# 2. 每位使用者的 Gateway 網址與 key
if (-not $GatewayUrl) {
  $GatewayUrl = Read-Host "請輸入 KG Gateway 網址（向 IT 取得，須以 /v1 結尾）"
}
$GatewayUrl = "$GatewayUrl".Trim().TrimEnd("/")
if ($GatewayUrl -notmatch '^https://[^\s"\\]+/v1$') {
  throw "Gateway 網址格式不對：須為 https:// 開頭、/v1 結尾，且不含空白或引號"
}
[Environment]::SetEnvironmentVariable("KG_GATEWAY_URL", $GatewayUrl, "User")
Write-Host "已設定 KG_GATEWAY_URL"

# Windows PowerShell 的隱藏輸入不支援 Ctrl+V 貼上（會輸入看不見的 ^V 控制字元），
# 所以提供「先複製 key，直接按 Enter 從剪貼簿讀取」的方式。
Write-Host "設定個人 KG Gateway key：請先把 key 複製到剪貼簿，再直接按 Enter；或逐字手動輸入（不會顯示）。"
$secure = Read-Host "key" -AsSecureString
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
try {
  $key = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
} finally {
  [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
}
if (-not $key) { $key = "$(Get-Clipboard -Raw)" }
$key = $key.Trim()
# key 會原樣代入 managed 設定檔的 JSON 字串，只接受可見的 token 字元，避免控制字元、空白或引號讓設定檔解析失敗
if ($key -notmatch '^[A-Za-z0-9._~+/=-]{16,}$') {
  $length = $key.Length
  Remove-Variable key
  throw "key 格式不對（長度 $length，含不可見字元、空白、引號或少於 16 字元），未寫入。請重新複製 key 後再執行一次。"
}
[Environment]::SetEnvironmentVariable("KG_GATEWAY_KEY", $key, "User")
Write-Host "已設定 KG_GATEWAY_KEY（長度 $($key.Length)，結尾 ...$($key.Substring($key.Length - 4))）"
Remove-Variable key

# 2.5 使用者預設模型（model-router）：只在使用者還沒有全域設定檔時建立，不覆蓋既有檔案。
#     managed 設定不寫 model，所以使用者的全域或專案 opencode.json 寫了 model 就以它為主。
$configHome = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME ".config" }
$userConfigDir = Join-Path $configHome "opencode"
$userDefaults = Join-Path $PSScriptRoot "opencode.user.json"
$existing = @(@("opencode.json", "opencode.jsonc", "config.json") | Where-Object { Test-Path (Join-Path $userConfigDir $_) })
if ($existing.Count -gt 0) {
  Write-Host "已有個人設定檔 $(Join-Path $userConfigDir $existing[0])，保留不動；若要用預設模型，請在其中加上 `"model`": `"kg-gateway/model-router`""
} elseif (Test-Path $userDefaults) {
  New-Item -ItemType Directory -Force -Path $userConfigDir | Out-Null
  Copy-Item -Path $userDefaults -Destination (Join-Path $userConfigDir "opencode.json")
  Write-Host "已建立個人設定檔 $(Join-Path $userConfigDir "opencode.json")（預設模型 model-router）"
}

# 3. managed 設定檔（僅系統管理員）
if ($ManagedConfig) {
  $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
  if (-not $isAdmin) { throw "部署 managed 設定檔需要以系統管理員身分執行" }
  $dir = Join-Path $env:ProgramData "opencode"
  New-Item -ItemType Directory -Force -Path $dir | Out-Null
  Copy-Item -Force -Path $ManagedConfig -Destination (Join-Path $dir "opencode.json")
  Write-Host "已部署 managed 設定檔到 $dir\opencode.json"
}

# 4. 偵測官方版 OpenCode
$found = @(Get-Command opencode -All -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source)
if ($found.Count -gt 0) {
  Write-Host ""
  Write-Host "偵測到以下 opencode 執行檔，請確認 PATH 第一個是公司版；官方版（npm / scoop / choco 安裝）請先移除："
  $found | ForEach-Object { Write-Host "  $_" }
}

Write-Host ""
Write-Host "完成。請關閉並重新開啟終端機（含 VS Code 內建終端機）讓環境變數生效。"
