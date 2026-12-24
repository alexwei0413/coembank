# CAIOS-SOT-MIGRATION-001 步驟1 回報 R3（取代 R1、R2）

- 產出：Claude Code（雲端）　驗證：Codex　核定：總監
- 狀態：**BLOCKED，需總監核定範圍**。運行版清單、運行版機密掃描、差異比對均未完成。
- 證據來源：總監貼回的 NAS 指令輸出、GitHub `caios-scripts`（main `3ea8ae3`，唯讀 clone）。NAS 與 Windows 皆非本 session 直接存取。

## 1. 主要發現：任務前提需修正
任務假設「CAIOS 運行版在 NAS」。現有證據指向 CAIOS 分散在多台主機，橋接程式的運行端是 Windows＋WSL，NAS 提供任務檔案交換區。

| 元件 | 位置 | 證據 | 確定程度 |
|---|---|---|---|
| Claude／Codex 橋接 | Windows `D:\AI_Workspace\automation\claude_codex_bridge` | PATH_MAP 登載；快照由 VBS 啟動 PowerShell，再呼叫 WSL Ubuntu-22.04 | 高，尚未在 Windows 實地確認 |
| Codex／DSH 橋接 | Windows `…\AI_Workspace\automation\dsb` | 快照的 VBS 與 py 路徑；磁碟代號已被去敏 | 中高，待確認 |
| agent-dispatch（含 `notify/`） | NAS bare repo `/volume2/git/caios-agent-dispatch.git`，最新分支 `feat/…-step1-r5`（12/01） | git 參照 | 是原始碼；部署位置未知 |
| persistence-v2 | NAS `/usr/local/libexec/caios-persistence-v2` | 排程 17 開機執行 | 有安裝且排程啟用；目前作用未知 |
| 常駐服務 | NAS `pro923`（Hermes、LiteLLM 等） | PATH_MAP | 未盤點 |
| fastlane | NAS `/volume2/docker/caios-fastlane` | 12/17 停用通知 | 已停用 |

PATH_MAP 更新日為 2026-08-17，可能過期。

## 2. `caios-scripts` 快照的性質（影響「封存唯讀」決定）
1. README 自述為**去敏、部分**的審查快照，不可部署，且不含設定檔、DSH intake wrapper、舊 dispatcher。**不能作為新 repo 的完整來源。**
2. 有兩個未併入 main 的分支：`fix/caios-dispatch-bridge-review`（15 檔，+3266 行，提交訊息記載含總監核定的 Q1–Q4）與 `codex/reply-evidence-revalidation`（2 檔）。封存前需決定是否納入，並確認運行版是否已套用。
3. 快照（main，`live_snapshot` 14 檔）掃描結果 1 筆：`dsb/codex_reply_validator.py` 第 53 行 TOKEN_OR_API_KEY，人工確認為誤報（變數名 `tokens`）。只代表快照，不代表運行版。

## 3. 更正 R1／R2
1. 「NAS 上沒有任何相關進程」**不正確**。輸出中有 PID 23359（使用者 pro0413，`docker run --rm …`）符合關鍵字，用途未查。`ps` 也只反映當下，抓不到定時短程序。
2. 「repo 版本可能落後於運行版」只由日期推測，沒有證據，撤回。
3. **舊版掃描腳本有嚴重漏報**：7 筆假機密只抓到 2 筆（漏掉含連字號的金鑰、`sk-` 新格式、Bearer、webhook 等）。已改寫，同組樣本 7／7，並新增未掃描檔清單與輸出目錄防呆。舊版（PR #7 `9d8ac4c`～`86c495f`）若曾執行，結果不可採用。

## 4. `.env` 變數草案（依快照推得，運行版掃描後定稿）
```
# 程式已使用
CODEX_CMD=
CODEX_BRIDGE_INBOX=
# 建議新增，取代寫死的路徑與主機
CAIOS_WORKSPACE_ROOT=
CAIOS_NAS_TASKS_ROOT=
CAIOS_PYTHON_BIN=
CAIOS_NODE_BIN=
CAIOS_CLAUDE_BIN=
CAIOS_WSL_DISTRO=
```
`notify/`（Slack 等）、fastlane、persistence-v2 的機密變數名稱待運行版掃描後補，不預先猜測。

## 5. `.gitignore` 草案（沿用快照並補強）
```
.env*
!.env.example
*.pem
*.key
*.pfx
*.p12
*cookie*
codex_bridge_config.json
*.log
*.sqlite*
*.db
__pycache__/
.pytest_cache/
node_modules/
@eaDir/
logs/
state/
inbox/
outbox/
outputs/
receipts/
private/
```

## 6. 請總監核定
1. 新 repo 範圍：建議先納入 Windows 兩個橋接目錄＋NAS `caios-agent-dispatch.git`；persistence-v2 確認用途後再定；fastlane 不納入。
2. 「NAS 只做部署與備份」是否改為：Windows 為橋接執行端，NAS 為任務交換與備份。
3. `caios-scripts` 兩個未併分支的去留，決定後才封存。

## 7. 下一步
依 `scripts/caios_sot_step1_SOP.md` A 段在 Windows 確認排程與目錄；範圍核定後執行 B 段。
