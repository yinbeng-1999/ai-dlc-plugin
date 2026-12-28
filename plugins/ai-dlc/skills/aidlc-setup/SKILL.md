---
name: aidlc-setup
description: "初始化或對齊專案的 AI-DLC 設定時使用。"
---

# aidlc-setup

先遵循目前專案指示與使用者授權。

1. 閱讀現有專案指示、目錄、設定與文件，辨識新專案或既有專案。
2. 依 [設定規則](references/config-guide.md) 填寫 [專案範本](references/project-template.json)。從現有設定辨識指令、工作目錄、庫與人工檢查。未知項留空並列為待確認。
3. 將設定放在 .aidlc/project.json。先檢查同名檔案及舊版 project.md，保留既有內容並呈現合併差異。沿用現有追蹤系統或 records_dir。
4. 依專案需要在既有 AGENTS.md 或 CLAUDE.md 加入簡短索引，保留原有指示。
5. 執行 aidlc-health，回報新增與保留的檔案、待確認事項及下一步。初始化版本庫或外部操作依使用者授權處理。
