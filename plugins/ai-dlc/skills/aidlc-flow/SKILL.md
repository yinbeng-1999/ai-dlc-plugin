---
name: aidlc-flow
description: "查詢 AI-DLC 工作狀態、選擇流程或決定下一步時使用。"
---

# aidlc-flow

先遵循目前專案指示與使用者授權。

1. 讀取 .aidlc/project.json 和相關工作紀錄；尚未初始化時建議 aidlc-setup。舊版設定依 setup 規則對齊。
2. 依 [流程選擇](references/flow-guide.md) 判斷工作分級，列出理由及下一步。影響擴大時重新評估。
3. 依 [狀態規則](references/state-guide.md) 讀取或建立 state.json。核對 [階段條件](references/phase-gates.md)、實際證據與核准，列出阻礙。
4. 使用者要求繼續時，從第一個未滿足的必要條件開始。每次轉移更新狀態及下一步。
5. 跨庫工作依 [交接規則](references/handoff.md) 解析目標庫及指示。
