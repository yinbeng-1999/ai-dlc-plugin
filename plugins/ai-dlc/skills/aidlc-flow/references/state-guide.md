# 工作狀態與續作

預設每件工作放在 `docs/aidlc/<id>/`，位置由專案設定。以 `state.json` 為狀態正本，`plan.md` 保留需求、任務與驗收對應，其他文件以相對路徑或追蹤系統連結引用。用 [狀態範本](work-state-template.json) 建立工作，填入唯一 ID、標題、來源、分級及下一步。若已有追蹤系統，設定工作紀錄位置並保留單一狀態正本的對應。

## 欄位

- `tier` 使用 `lite`、`standard`、`large`、`hotfix`。`phase` 使用階段表的七個名稱，完成後為 `done`。
- `status` 使用 `active`、`blocked`、`done`。各階段 `status` 使用 `pending`、`in_progress`、`pass`、`skipped`、`blocked`。完成時填 `evidence`，跳過時填 `reason`。僅 discover 與 design 可依適用條件跳過。
- `repositories` 列專案設定中的儲存庫 ID。單庫可留空並使用專案根目錄。
- `plan_revision` 識別目前計畫版本，`revision` 識別受驗工作區。可使用提交 ID 加上未提交變更指紋，或其他可重現的版本識別。計畫核准對應前者，審查與交付核准對應後者。
- verify、review、close 完成時，各階段的 `revision` 填入實際檢查的版本。工作區有實質變更時更新識別，將受影響階段重設為 pending 並保留舊證據。
- `required_gates` 列出本工作依政策或使用者要求需取得人員決定的 plan、review、close。required 政策永遠生效，when_needed 的選擇及理由記入計畫。
- `approvals` 每筆包含 `gate`、`decision`、`actor`、`date`、`scope`、`revision`。決定使用 `approved`、`changes_requested`、`waived`，豁免須由有權者決定並附理由。
- `blockers` 每筆包含 `id`、`reason`、`owner`、`next_action`。處理後移至工作紀錄的歷史區，避免遺失決策。

## 更新方式

開始時讀取狀態、計畫及相關證據。核對工作區實際狀態後，從第一個未滿足的必要條件續作。每次階段或任務狀態變更時更新狀態、證據位置和下一步。中斷時留下可接續的具體動作。

重新規劃保留已完成任務與歷史證據，標明受影響項目需重做的原因。工作總覽可由各目錄的 `state.json` 彙整，避免另存一份狀態。跨庫工作記錄每個庫的版本及未提交變更識別。
