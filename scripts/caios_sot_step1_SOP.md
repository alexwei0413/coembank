# CAIOS-SOT-MIGRATION-001 步驟1 執行 SOP（唯讀盤點）

R3 更新：運行版不在單一主機。先在 Windows 確認位置，總監核定範圍後才掃描。
原則：來源目錄一律唯讀；只寫輸出目錄；機密只記路徑、行號、類型。

## A. 確認 Windows 運行位置（PowerShell，只列名稱與時間）
```powershell
Get-ScheduledTask | ForEach-Object { $t=$_; $a=($t.Actions | ForEach-Object { "$($_.Execute) $($_.Arguments)" }) -join ' '
  if ($a -match 'AI_Workspace|bridge|caios|dsb') { $i=$t | Get-ScheduledTaskInfo
    [pscustomobject]@{ Name=$t.TaskName; State=$t.State; LastRun=$i.LastRunTime; Result=$i.LastTaskResult
      Files=([regex]::Matches($a,'[A-Za-z]:\\[^"]+?\.(vbs|ps1|py|bat|cmd|sh|exe)') | ForEach-Object Value) -join '; ' } } } | Format-List
foreach ($d in 'D:\AI_Workspace\automation\claude_codex_bridge','D:\AI_Workspace\automation\dsb') { "== $d : $(Test-Path $d)"
  if (Test-Path $d) { Get-ChildItem $d -File | Sort-Object LastWriteTime -Desc | Select-Object -First 40 LastWriteTime,Length,Name | Format-Table -Auto } }
```

## B. 掃描（範圍經總監核定後，WSL／NAS／Git Bash 執行）
橋接的兩個目錄與快照的子目錄名稱不同，要分兩次跑：
```bash
bash caios_sot_scan.sh /mnt/d/AI_Workspace/automation/claude_codex_bridge <快照>/live_snapshot/claude ~/caios-scan/claude
bash caios_sot_scan.sh /mnt/d/AI_Workspace/automation/dsb                 <快照>/live_snapshot/dsb    ~/caios-scan/dsb
```
- 快照的路徑、主機都換成假值，含這些值的檔案必然是 DIFFERENT，不代表邏輯不同。
- `unscanned_files.txt` 列出的檔案（二進位、UTF-16）需人工確認。

## 停止條件
- 排程指向的目錄與預期不同，或同一元件有多份。
- 任何步驟需要寫入來源目錄。
