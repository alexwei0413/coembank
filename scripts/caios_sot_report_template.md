# CAIOS-SOT-MIGRATION-001 步驟1 盤點報告（唯讀）

- 產出者：Claude　驗證者：Codex　核定：總監
- 執行時間／主機：
- 運行版路徑：
- 快照路徑／commit：

## 1. 運行版路徑與檔案清單
（附 live_manifest.txt；說明如何確認為實際運行版：docker mount／排程／systemd）

## 2. 寫死機密（不含內容）
| 檔案路徑 | 行號 | 類型 |
|---|---|---|

## 3. 運行版 vs caios-scripts 差異
| 狀態 | 檔案 |
|---|---|
（ONLY_LIVE／ONLY_SNAPSHOT／DIFFERENT；版本衝突則停止並回報）

## 4. 建議 .env 變數
（依第2節結果逐一對應，如 `TELEGRAM_BOT_TOKEN`、`RAGIC_API_KEY`、`NAS_HOST`…）

## 5. .gitignore 草案
```
.env
.env.*
!.env.example
*.pem
*.key
*cookie*
logs/
__pycache__/
node_modules/
```

## 6. SHA-256
（貼 SHA256SUMS.txt；另附 unscanned_files.txt 的人工確認結果）

## 7. 結論與阻塞項
