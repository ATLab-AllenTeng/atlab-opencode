# ATLab OpenCode

[OpenCode](https://github.com/anomalyco/opencode) 的 ATLab 公司內部版本，供 KG FW/SW 團隊使用，包含終端機版（CLI/TUI）與 Windows 桌面版。對話與程式碼只送到公司的 KG LLM Gateway，不送到 opencode.ai 或其他 AI 服務。

> [!IMPORTANT]
> 請勿依照 OpenCode 官網、npm、Scoop、Chocolatey 或 Homebrew 的方式安裝，那些都是官方版，不受公司設定控管。公司版安裝檔只放在公司內部檔案伺服器，本 repo 不提供下載。

> [!NOTE]
> 本專案不是由 OpenCode 團隊開發，與 OpenCode 官方沒有任何關係。
>
> This is an internal build maintained by ATLab. It is not built by the OpenCode team and is not affiliated with them in any way.

## 和官方版的差異

- 只能使用 KG LLM Gateway 提供的模型，不能連接其他供應商
- 不提供分享對話（`/share`）、自動更新與網頁介面（`opencode web`）
- 執行時不自動下載外掛、LSP、語法 parser 等元件；需要的檔案隨安裝包提供
- 模型要抓取外部網址（`webfetch`）時，會先詢問使用者

完整清單與原因見 [`ATLAB_CHANGES.md`](ATLAB_CHANGES.md)。

## 安裝（Windows）

1. 向 IT 取得安裝檔、Gateway 網址與個人 key
2. 先裝終端機版，再裝桌面版；桌面版使用終端機版部署的設定
3. 開啟新的終端機，執行 `opencode models`，清單應只有 `kg-gateway/` 開頭的模型

詳細步驟見[部署與安裝](atlab/README.md#部署與安裝windows)。key 每人一把，不共用，也不要貼到郵件、對話、截圖或 repo。

## 基本使用

```powershell
cd <專案資料夾>
opencode                      # 開啟終端機介面
opencode run "說明這個專案"     # 執行一次就結束
```

- `Tab`：切換 **build**（可改檔、執行指令）與 **plan**（只分析、不改檔）
- `/models`：切換模型
- 執行指令與改檔預設**不會先詢問**，請在有 git 版本控制的專案中使用，並檢查變更內容

一般操作可參考[官方文件](https://opencode.ai/docs)，但安裝、更新、分享與供應商設定的章節不適用公司版。

## 文件

| 文件 | 內容 |
|---|---|
| [`atlab/README.md`](atlab/README.md) | 部署與安裝、選擇模型、建置安裝包、同步官方版 |
| [`atlab/ACCEPTANCE.md`](atlab/ACCEPTANCE.md) | 發佈前的驗收步驟 |
| [`ATLAB_CHANGES.md`](ATLAB_CHANGES.md) | 所有公司修改與原因、目前的官方版基準 |

## 開發

- `atlab-main` 是公司版，`dev` 只對應官方正式版、不放公司修改
- 從 `atlab-main` 開分支，PR 的 base 選**本 repo** 的 `atlab-main`；GitHub 對 fork 可能預設送到官方 repo，送出前請確認
- commit 訊息加 `[atlab]` 前綴，並同步更新 `ATLAB_CHANGES.md`
- 本 repo 是 public，不放任何公司網址、IP 或 key

## 授權

MIT，著作權屬於 OpenCode 原作者，見 [`LICENSE`](LICENSE)。其他語言的 `README.*.md` 是官方原文，不適用公司版。
