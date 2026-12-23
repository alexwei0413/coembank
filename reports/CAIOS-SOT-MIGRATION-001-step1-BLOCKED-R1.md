# CAIOS-SOT-MIGRATION-001 步驟1 回報：SoT 未確定，已停止（唯讀，未修改任何檔案）

- 產出者：Claude Code（雲端 session，經總監在 NAS 貼回唯讀指令輸出）　驗證者：Codex　核定：總監
- 狀態：**BLOCKED：找不到可確認的 CAIOS 運行版（SoT）**。依任務規則停止，未做機密掃描與差異比對。
- 2026-12-23 的 NAS 唯讀盤點只用到 `ls`、`ps`、`docker ps -a`、`docker compose ls`、排程檔 grep；未讀取任何 .env 或機密內容。

## 1. 已排除的候選
| 位置 | 結論 | 證據 |
|---|---|---|
| `/volume2/docker/caios-fastlane` | 已停用，不可當 SoT | 容器 Exited(0)；`NOTICE-20261217-CAIOS-FASTLANE-STOPPED` 記載總監 12/17 核准停止；非 git repo；有 `.env`（內含金鑰，僅記路徑） |
| `AI_Tasks/02_review/TASK-20261126-CAIOS-AGENT-DISPATCH-001` | 訊息／證據資料區，不是程式碼 | 內容為 ACK／`.sha256` 回執，今天仍在更新（資料，應備份、不進程式 repo） |
| `AI_Tasks/02_review/TASK-20261218-CAIOS-HA-DR-PLAN-001` | 規劃文件 | 內容為 PLAN-B、GOOGLE-CLOUD、DSH 子目錄與回執 |

## 2. 仍未確認的候選
| 位置 | 狀態 | 疑點 |
|---|---|---|
| `/usr/local/libexec/caios-persistence-v2` | 排程 17「CAIOS V2 Boot Resume」啟用；**現無對應進程** | root 專用、19 檔、系統分割區；最後修改 9/8～10/15；是否為現行運行版未證實 |
| `AI_Tasks/02_review/CAIOS_R4_PATCH`、`CAIOS_R4_FULL_CANDIDATE` | 8/23 修補與候選版 | 排程 11 一次性修補 11/21 執行過（結果檔存在），可能已改動 persistence-v2 |
| `AI_Tasks/02_review/CAIOS_WORKFLOW_CANARY/gate-f` | 排程 15 啟用，唯讀預檢 | 預檢腳本，非運行本體 |
| Windows 端（`Z:\Cowork\caios-fastlane` 等） | 尚未查 | 回執檔名含 WINDOWS-S4、DESKTOP-COMMANDER-LOCAL-AUDIT、AUTOWAKE，疑似部分程式在 Windows |
| NAS 共用資料夾 `ai_workspace`、`AI_Backup`、`Resilio Sync` | 尚未查內容 | 可能存放程式或備份 |

## 3. 關鍵矛盾
- 12/20～12/23 仍持續產生帶 `-AUTO` 的 ACK 回執（如 BRIDGE-FAIL-ALERT、STOP-RETRY），表示**有程式正在自動運作**。
- NAS 上沒有任何 caios／bridge／dispatch／autowake 進程（僅 DSM 套件的 watchdog 類進程），Docker 也沒有 CAIOS 容器在跑。
- 因此活躍的 CAIOS 程式不在 NAS 的 Docker／進程層，很可能在 Windows 或其他主機。

## 4. 與本次遷移直接相關的風險（僅記路徑與類型，無內容）
1. `/volume2/docker/caios-fastlane/.env`：含 DeepSeek 金鑰（類型：API key）。通知建議不再使用就撤銷。
2. DSM 防火牆 TCP 8787 允許規則仍在（容器已停，無服務暴露）；待總監於 DSM 手動刪除。
3. `/usr/local/libexec/caios-persistence-v2` 位於系統分割區、僅 root 可讀，DSM 大版本更新可能重置，且不一定在備份範圍。

## 5. 需要總監回答
1. 「CAIOS 實際運行版」目前由哪台主機、哪個目錄執行？是否是 Windows 端？
2. 自動產生 `-AUTO` ACK 的是哪個程式？
3. 是否以 `caios-persistence-v2`（含 R4 修補）為 SoT，或另有主體？
4. CAIOS 是否要拆成多個 repo／模組（persistence、dispatch bridge、Windows agent）？

## 6. 解除阻塞後的下一步
- 已備妥並於 PR #7 提供：`scripts/caios_sot_scan.sh`（唯讀掃描：清單＋SHA-256、機密位置僅路徑／行號／類型、與快照差異）、`scripts/caios_sot_report_template.md`、`scripts/caios_sot_step1_SOP.md`。
- 快照來源：私有 repo `alexwei0413/caios-scripts`。
- 待補：確認運行目錄後，在該主機以 root 唯讀執行掃描，再產出完整報告交 Codex 驗證。
