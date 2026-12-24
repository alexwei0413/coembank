#!/usr/bin/env bash
# CAIOS-SOT-MIGRATION-001 步驟1：唯讀盤點（Linux／NAS／WSL／Git Bash 皆可）
# 用法: caios_sot_scan.sh <運行目錄> <快照目錄> <輸出目錄>
# 只寫入 <輸出目錄>；機密掃描僅輸出「路徑<TAB>行號<TAB>類型」，絕不輸出命中內容。
# 結果是輔助清單，不保證無漏報；unscanned_files.txt 列出的檔案需人工確認。
set -euo pipefail
export LC_ALL=C
abs() { (cd "$1" && pwd -P); }
[ $# -eq 3 ] || { echo "用法: $0 <運行目錄> <快照目錄> <輸出目錄>" >&2; exit 2; }
if [ ! -d "$1" ] || [ ! -d "$2" ]; then echo "運行目錄或快照目錄不存在，停止" >&2; exit 2; fi
LIVE=$(abs "$1"); SNAP=$(abs "$2")
# 建立輸出目錄「之前」先確認它不在來源目錄內
P=$3; while [ ! -d "$P" ]; do P=$(dirname "$P"); done; P=$(abs "$P")
for d in "$LIVE" "$SNAP"; do
  case "$P/" in "$d"/*) echo "輸出目錄不可位於運行或快照目錄內，停止" >&2; exit 2;; esac
done
mkdir -p "$3"; OUT=$(abs "$3")
TMP=$(mktemp -d "$OUT/.tmp.XXXXXX"); trap 'rm -rf "$TMP"' EXIT

list() { (cd "$1" && find . \( -name .git -o -name node_modules -o -name __pycache__ \
  -o -name .venv -o -name venv -o -name @eaDir \) -prune -o -type f -print0); }

# 1) 檔案清單 + SHA-256
manifest() { (cd "$1" && list . | sort -z | xargs -0 -r sha256sum --); }
manifest "$LIVE" > "$OUT/live_manifest.txt"
manifest "$SNAP" > "$OUT/snapshot_manifest.txt"

# 2) 機密掃描（在運行目錄內以相對路徑執行；grep -Z 以 NUL 分隔檔名，避免檔名含冒號）
list "$LIVE" > "$TMP/files"
: > "$TMP/f"
Q="[\"' ]*"
scan() { # 類型 grep選項 樣式
  (cd "$LIVE"; xargs -0 -r grep -HnZI "$2" -e "$3" -- < "$TMP/files" || true) \
    | sed -E 's/\x00([0-9]+):.*$/\t\1/' | awk -F'\t' -v t="$1" 'NF==2 && $2 ~ /^[0-9]+$/ {print $1"\t"$2"\t"t}' >> "$TMP/f"
}
scan TOKEN_OR_API_KEY -Ei "(api[_-]?key|token|secret|credential)[a-z0-9_]*${Q}[:=]+${Q}[a-z0-9_./+=-]{12,}"
scan TOKEN_OR_API_KEY -Ei "(bearer|basic)[ ]+[a-z0-9_./+=-]{12,}"
scan TOKEN_OR_API_KEY -Ei "[-]{1,2}(api-?key|token|secret)[ =]+[\"']?[a-z0-9_./+=-]{12,}"
scan PASSWORD         -Ei "(passwd|password|pwd|passphrase)[a-z0-9_]*${Q}[:=]+${Q}[^ \"']{4,}"
scan PASSWORD         -Ei "://[^/ :@]+:[^/ @]+@"
scan COOKIE           -Ei "(cookie|session[_-]?id)${Q}[:=]+${Q}[^ \"']{8,}"
scan PRIVATE_KEY      -E  "-----BEGIN [A-Z ]*PRIVATE KEY"
scan KNOWN_KEY_FORMAT -E  "(AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35}|xox[abeprs]-[0-9A-Za-z-]{10,}|xapp-[0-9A-Za-z-]{10,}|gh[opsu]_[0-9A-Za-z]{30,}|github_pat_[0-9A-Za-z_]{20,}|sk-[0-9A-Za-z_-]{20,}|hf_[0-9A-Za-z]{20,}|[0-9]{8,10}:[0-9A-Za-z_-]{35})"
scan WEBHOOK_URL      -Ei "(hooks\.slack\.com/(services|workflows)/|discord(app)?\.com/api/webhooks/|webhook\.office\.com/)"
scan INTERNAL_IP      -E  "(^|[^0-9.])(10\.[0-9]{1,3}|192\.168|172\.(1[6-9]|2[0-9]|3[01])|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7]))\.[0-9]{1,3}\.[0-9]{1,3}"
scan ACCOUNT          -Ei "(user(name)?|account|login)${Q}[:=]+${Q}[a-z0-9_.@-]{3,}"
scan ACCOUNT          -Ei "([a-z]:[\\\\/]+users[\\\\/]+[a-z0-9_.-]+|[a-z0-9_.-]+@[a-z0-9-]+(\.[a-z0-9-]+)+)"
tr '\0' '\n' < "$TMP/files" | grep -Ei '(/\.env[^/]*|\.pem|\.key|\.p12|\.pfx|/id_(rsa|ed25519|ecdsa)[^/]*|cookie[^/]*|credentials?[^/]*|secrets?[^/]*)$' \
  | awk '{print $0"\t-\tSENSITIVE_FILENAME"}' >> "$TMP/f" || true
sort -u "$TMP/f" > "$OUT/secret_findings.txt"

# grep 視為二進位而略過的非空檔（含 UTF-16 的 PowerShell 檔）
(cd "$LIVE"; xargs -0 -r grep -LI -e '' -- < "$TMP/files" || true) \
  | while IFS= read -r f; do [ ! -s "$LIVE/$f" ] || printf '%s\n' "$f"; done | sort > "$OUT/unscanned_files.txt"

# 3) 差異（相同相對路徑比雜湊）
awk '{h=$1; p=substr($0,67)} NR==FNR{a[p]=h; next} {b[p]=1; if(!(p in a)) print "ONLY_SNAPSHOT\t"p; else if(a[p]!=h) print "DIFFERENT\t"p; else print "SAME\t"p}
     END{for(p in a) if(!(p in b)) print "ONLY_LIVE\t"p}' "$OUT/live_manifest.txt" "$OUT/snapshot_manifest.txt" | sort > "$OUT/diff_files.txt"

# 4) 產出檔 SHA-256
(cd "$OUT" && sha256sum live_manifest.txt snapshot_manifest.txt secret_findings.txt unscanned_files.txt diff_files.txt > SHA256SUMS.txt)
echo "完成：$OUT"
echo "運行版 $(wc -l < "$OUT/live_manifest.txt") 檔；疑似機密 $(wc -l < "$OUT/secret_findings.txt") 筆；未掃描 $(wc -l < "$OUT/unscanned_files.txt") 檔"
