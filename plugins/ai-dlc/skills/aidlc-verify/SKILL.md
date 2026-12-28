---
name: aidlc-verify
description: "執行交付前驗證並記錄實際結果時使用。"
---

# aidlc-verify

先遵循目前專案指示與使用者授權。

1. 確認受驗版本或工作區狀態，記錄版本識別與驗證範圍。
2. 依專案設定執行適用的建置、測試、格式或型別檢查。未設定的項目標記為未執行並說明。
3. 使用 [驗證範本](references/verification-template.md) 記錄指令、結果、證據及失敗原因。
4. 區分通過、失敗、未執行、經授權豁免。未執行的必要檢查維持 blocked，除非有有效豁免。
5. 記錄各庫版本及未提交變更指紋或其他可重現識別。將識別寫入 state.json 的 revision 與 phases.verify.revision。修正後重新驗證受影響項目；必要檢查通過後才轉 review。
