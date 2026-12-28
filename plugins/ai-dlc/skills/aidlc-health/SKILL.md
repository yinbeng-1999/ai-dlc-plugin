---
name: aidlc-health
description: "檢查 AI-DLC 專案設定、工作狀態與續作條件時使用。"
---

# aidlc-health

先遵循專案指示與使用者授權。預設只讀。

1. 讀取 .aidlc/project.json、[設定規則](../aidlc-setup/references/config-guide.md) 及 [狀態規則](../aidlc-flow/references/state-guide.md)。
2. 檢查設定欄位、庫路徑、指令工作目錄、工作 ID、階段順序、證據與核准是否一致。缺少尚未使用的選配設定列為提醒。
3. 有 PowerShell 7 或 Windows PowerShell 時可執行 `pwsh -File <技能目錄>/scripts/check.ps1 -Root <專案根目錄>`。可加 `-Work <state.json 路徑>` 檢查單一工作。腳本只讀取設定及狀態，不執行專案指令。
4. 沒有 PowerShell 時依上述項目人工檢查。以阻斷與提醒分類回報問題、位置及修正方式。阻斷項影響的工作維持 blocked。
5. 修復前先呈現差異，依授權保留既有紀錄。修復後重新檢查。
