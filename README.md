# AI-DLC Core

可依專案調整的 AI 工作流程外掛，適用於程式、資料、工具與文件等工作。核心提供需求、計畫、按需設計、實作、驗證、審查與交付的共同規則。技術棧、指令、核准者及文件位置由各專案設定。

## 安裝

在 PowerShell 執行下列指令，將路徑換成此目錄的絕對路徑。

```powershell
codex plugin marketplace add "C:\path\to\ai-dlc-plugin"
codex plugin add ai-dlc@ai-dlc-plugin
codex plugin list
```

Claude Code 的互動介面可使用下列指令。

```text
/plugin marketplace add <此目錄的絕對路徑>
/plugin install ai-dlc@ai-dlc-plugin
```

安裝後開啟目標專案的新工作階段，說「初始化 AI-DLC」。若看不到技能，先確認外掛已啟用、安裝來源正確，再重新開啟工作階段或重新啟動桌面應用程式。宿主版本的安裝方式可能不同。

也可將 `plugins/ai-dlc/skills/` 下的所有技能資料夾完整複製到目標專案的 `.agents/skills/`。保留 references 與 scripts，因為技能會互相引用。使用 Claude Code 時可依宿主文件放到 `.claude/skills/`。

## 開始使用

1. 說「初始化 AI-DLC」，檢查產生的 `.aidlc/project.json`，補齊實際檢查指令與核准政策。
2. 說「檢查 AI-DLC 設定」，處理健康檢查的阻斷項。
3. 說明工作需求，請 AI 選擇流程。中斷後說「繼續工作 <ID>」即可從狀態紀錄接續。

詳見 [導入與日常使用](docs/guide.md) 及 [匯出報表示例](docs/example.md)。

## 技能

| 技能 | 用途 |
|---|---|
| aidlc-setup | 初始化或對齊專案設定 |
| aidlc-health | 唯讀檢查設定與工作狀態 |
| aidlc-flow | 分級、查狀態與決定下一步 |
| aidlc-discover | 釐清需求與驗收條件 |
| aidlc-plan | 影響分析、任務與核准 |
| aidlc-design | 按需記錄設計與決策 |
| aidlc-build | 實作、測試與任務紀錄 |
| aidlc-verify | 執行檢查與記錄版本證據 |
| aidlc-review | 驗收對照與問題處置 |
| aidlc-close | 確認交付與更新狀態 |

## 維護與驗證

```powershell
./scripts/validate.ps1
./scripts/test-health.ps1
```

前者檢查外掛清單、技能與引用，後者測試健康檢查的有效及無效狀態。宿主安裝與載入需在實際宿主驗證。流程可在沒有 PowerShell 的環境依技能規則人工執行。
