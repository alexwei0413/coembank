# CAIOS-SOT-MIGRATION-001 步驟1 執行 SOP（NAS 上，唯讀盤點）

目的：搬遷前先釐清「運行版在哪、哪裡寫死機密、與 caios-scripts 快照差在哪」，結果交 Codex 驗證後送總監核定。
原則：除報告輸出目錄外一律唯讀；機密內容絕不輸出，只記路徑、行號、類型。

## 停止條件（遇到即停，回報總監，不自行判斷）
- 找不到運行版，或有多個容器／多份副本無法確認哪份是實際運行版（版本衝突）
- 任何步驟需要寫入運行目錄或快照目錄

## 步驟
1. 取得工具（只拿腳本，不動 CAIOS）
   ```bash
   mkdir -p /volume1/_scratch/caios-scan && cd /volume1/_scratch/caios-scan
   git clone -b claude/caios-sot-migration-step1-xri50n https://github.com/alexwei0413/coembank.git
   ```
2. 確認運行版路徑（以容器掛載來源為準）
   ```bash
   docker ps --format '{{.Names}}'
   docker inspect <容器名> --format '{{range .Mounts}}{{.Source}} -> {{.Destination}}{{"\n"}}{{end}}'
   ```
3. 取得 `caios-scripts` 快照到唯讀位置（clone 後 `chmod -R a-w`）
4. 執行掃描
   ```bash
   bash coembank/scripts/caios_sot_scan.sh <運行目錄> <快照目錄> /volume1/_scratch/caios-scan/out
   ```
   產出：live_manifest.txt、snapshot_manifest.txt、secret_findings.txt（路徑／行號／類型）、diff_files.txt、SHA256SUMS.txt
5. 在 `caios-scan` 目錄開 Claude Code，指示：
   > 讀 out/ 的結果，依 coembank/scripts/caios_sot_report_template.md 寫報告，寫入 AI_Tasks/02_review/AI_BRIDGE/from_claude，附 SHA-256。除此之外一律唯讀，不得輸出機密內容。
6. 通知 Codex 獨立驗證 → 送總監核定。

## 注意
- `ACCOUNT_USER`、`INTERNAL_IP` 規則較寬，結果含誤報，人工複核路徑與行號即可。
- 容器內路徑與 NAS 實際路徑可能不同，以 `docker inspect` 的 Source 為準。
- 第 4 項（.env 變數、.gitignore 草案）依掃描結果推導，不憑空列。
