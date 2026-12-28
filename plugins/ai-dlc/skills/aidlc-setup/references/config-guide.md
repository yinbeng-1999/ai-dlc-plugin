# 專案設定

複製同目錄的 project-template.json 到專案根目錄的 .aidlc/project.json。這是設定正本。以現有文件、建置設定及使用者提供的資訊填寫。尚未確認的指令留空並報告，不猜測。

- `records_dir` 為相對專案根目錄的工作紀錄位置。可沿用既有文件目錄。
- `repositories` 列出唯一 ID、路徑與角色。路徑相對專案根目錄，也可使用明確提供的絕對路徑。單庫使用 `main` 與 `.`。
- `profiles` 選填 [能力指引](profiles.md) 的名稱，或專案根目錄相對的自訂指引路徑。多個指引可並用，專案設定與既有指示決定實際做法。
- `roles` 可將工作角色對應至人員或執行方式。未設定時由主工作階段執行；分工方式見 [角色與交接](../../aidlc-flow/references/roles.md)。
- `checks` 每筆包含 `name`、`repo`、`cwd`、`argv`、`required`。cwd 相對該庫，argv 是逐一列出的命令與參數，例如 `["python", "-m", "unittest"]`。依平台調整指令。人工檢查使用 `argv: []` 並加上 `manual` 說明步驟。
- `approval_policy` 的 plan、review、close 可用 required、when_needed、none。需要人員決定時，在 `approvers` 記錄角色或聯絡方式。未設定時依使用者授權及工作影響判斷。
- `exceptions` 記錄適用範圍、理由、決定者及到期日。例外需有授權來源，過期後重新確認。

舊版 .aidlc/project.md 可先作為來源。建立 JSON 前保留原檔，將指令、核准與紀錄位置映射過來並列出差異。確認後以 JSON 為正本，舊檔加上指向正本的索引，避免兩份設定分歧。
