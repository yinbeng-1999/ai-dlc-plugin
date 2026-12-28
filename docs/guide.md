# 導入與日常使用

## 專案設定

執行 aidlc-setup 後，以 `.aidlc/project.json` 為設定正本。舊版 `.aidlc/project.md` 可作為遷移來源，保留原檔並確認差異。已有需求、設計或追蹤系統時，優先記錄連結與版本。

設定包含庫 ID、路徑與角色、工作紀錄位置、檢查方式及核准政策。以下是檢查項目的格式示例，請依專案實際環境填寫。

可透過 profiles 選用 web、backend、cli、library、data、mobile、docs 或專案自訂指引路徑。roles 可記錄角色分工，未設定時由主工作階段依序執行。

```json
{
  "name": "unit tests",
  "repo": "main",
  "cwd": ".",
  "argv": ["python", "-m", "unittest"],
  "required": true
}
```

`argv` 逐一列出命令與參數。人工檢查使用空的 argv 及 `manual` 步驟說明。檢查可以是建置、測試、文件檢閱、資料結果比對或其他適用方式。設定檔本身不會執行命令。

核准政策按 plan、review、close 分別設定 required、when_needed 或 none。必要時記錄指定決定者。每件工作依影響與授權將需要的人員關卡列入 required_gates。例外記錄範圍、理由、決定者與期限。

## 工作流程

1. aidlc-flow 根據範圍、影響與不確定性選擇 lite、standard、large 或 hotfix。
2. 在 `records_dir/<id>/` 建立 state.json 與 plan.md。預設位置是 `docs/aidlc/`。既有文件可由計畫連結。
3. aidlc-discover 釐清需求。範圍明確時可將需求寫入計畫並記錄跳過理由。
4. aidlc-plan 拆任務並連結驗收。需要設計時使用 aidlc-design，完成後確認計畫版本及所需核准。
5. aidlc-build 依任務實作及驗證。行為變更優先建立可重現的失敗測試，無法自動測試時記錄替代方式。
6. aidlc-verify 對目前工作區版本執行適用檢查。必要檢查未通過或未執行時維持受阻，除非已有有效豁免。
7. aidlc-review 對照驗收與證據，記錄問題處置。修正實作後重新驗證。
8. aidlc-close 確認人工驗收、必要核准及文件同步，更新完成狀態。

各階段的進出條件、回流與豁免規則見技能內的 `aidlc-flow/references/phase-gates.md`。大型工作拆成可獨立驗收的批次，緊急修復保留最小計畫、重現及事後追蹤。

## 續作與版本

state.json 是狀態正本。計畫記錄任務與驗收對應，狀態記錄階段、證據、核准、阻礙與下一步。每次轉移更新狀態。重新開啟工作階段時先讀狀態及證據，核對工作區，再繼續未完成項目。

plan_revision 識別計畫版本，revision 識別受驗工作區。使用提交 ID 加未提交變更指紋，或其他可重現識別。實作或行為設定變更後更新版本並重做受影響的驗證與審查。核准紀錄須對應正確版本。

## 健康檢查

說「檢查 AI-DLC 設定」可執行 aidlc-health。有 PowerShell 時也可直接執行下列命令，將路徑換成已安裝技能的實際位置。

```powershell
pwsh -File "<技能目錄>/aidlc-health/scripts/check.ps1" -Root "<專案根目錄>"
```

Windows PowerShell 可使用 `powershell -File`。可加 `-Work "docs/aidlc/work-001/state.json"` 檢查單一工作。腳本回傳 0 表示結構檢查通過，1 表示有阻斷問題。提醒項仍需依工作情況處理。腳本不執行專案命令，也無法判斷證據內容是否真實，需由工作流程核對。

## 多儲存庫與例外

設定每個庫的 ID、路徑與角色，任務列出目標庫。執行前讀取該庫適用的指示，使用該庫的工作目錄。跨庫驗證記錄各庫版本與整合結果。無法取得必要庫時記錄阻礙。

工作可沿用現有核准與追蹤方式。需要例外時記錄決定者、範圍、理由與期限。提交、推送、合併及部署依使用者授權和專案規則處理。
