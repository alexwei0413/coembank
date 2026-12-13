#!/usr/bin/env bash
# CAIOS-SOT-MIGRATION-001 步驟1：唯讀盤點（在 NAS 上執行）
# 用法: caios_sot_scan.sh <CAIOS運行目錄> <caios-scripts快照目錄> <輸出目錄>
# 只寫入 <輸出目錄>；對運行目錄與快照目錄完全唯讀。
# 機密掃描僅輸出「路徑:行號:類型」，絕不輸出命中內容。
set -euo pipefail
LIVE=${1:?live dir}; SNAP=${2:?snapshot dir}; OUT=${3:?out dir}
[ -d "$LIVE" ] && [ -d "$SNAP" ] || { echo "目錄不存在，停止" >&2; exit 2; }
mkdir -p "$OUT"
EXC='(^|/)(\.git|node_modules|__pycache__|\.venv|venv)(/|$)'

# 1) 檔案清單（相對路徑 + SHA-256）
manifest() { (cd "$1" && find . -type f | { grep -Ev "$EXC" || true; } | LC_ALL=C sort | while read -r f; do
  printf '%s  %s\n' "$(sha256sum "$f" | cut -d' ' -f1)" "$f"; done); }
manifest "$LIVE" > "$OUT/live_manifest.txt"
manifest "$SNAP" > "$OUT/snapshot_manifest.txt"

# 2) 機密掃描：以 grep -n 取行號，再用 sed 只留 路徑:行號，類型由規則名稱帶入
declare -A RULES=(
  [TOKEN_OR_API_KEY]='(api[_-]?key|token|secret|bearer|authorization)["'\'' ]*[:=]["'\'' ]*[A-Za-z0-9_\-\.]{12,}'
  [PASSWORD]='(passwd|password|pwd)["'\'' ]*[:=]["'\'' ]*[^ "'\'']{4,}'
  [COOKIE]='(cookie|session[_-]?id)["'\'' ]*[:=]["'\'' ]*[^ ]{8,}'
  [PRIVATE_KEY]='-----BEGIN [A-Z ]*PRIVATE KEY-----'
  [CLOUD_KEY]='(AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_\-]{35}|xox[abprs]-[0-9A-Za-z-]+|ghp_[0-9A-Za-z]{30,}|sk-[A-Za-z0-9]{20,})'
  [INTERNAL_IP]='(^|[^0-9])(10\.[0-9]{1,3}|192\.168|172\.(1[6-9]|2[0-9]|3[01])|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7]))\.[0-9]{1,3}\.[0-9]{1,3}'
  [ACCOUNT_USER]='(user(name)?|account|login)["'\'' ]*[:=]["'\'' ]*[A-Za-z0-9_.@-]{3,}'
)
: > "$OUT/secret_findings.txt"
for t in "${!RULES[@]}"; do
  grep -rInEi --exclude-dir=.git --exclude-dir=node_modules -e "${RULES[$t]}" "$LIVE" 2>/dev/null \
    | sed -E 's/^([^:]+):([0-9]+):.*/\1\t\2/' | awk -v t="$t" -F'\t' '{print $1 "\t" $2 "\t" t}' \
    >> "$OUT/secret_findings.txt" || true
done
# 敏感檔名（僅列路徑）
find "$LIVE" -type f \( -name '.env*' -o -name '*.pem' -o -name '*.key' -o -name 'id_rsa*' \
  -o -name '*cookie*' -o -name '*.p12' \) 2>/dev/null | { grep -Ev "$EXC" || true; } \
  | awk '{print $0 "\t-\tSENSITIVE_FILENAME"}' >> "$OUT/secret_findings.txt"
LC_ALL=C sort -u -o "$OUT/secret_findings.txt" "$OUT/secret_findings.txt"

# 3) 差異：僅A(運行版)、僅B(快照)、內容不同
cut -d' ' -f3- "$OUT/live_manifest.txt"     | LC_ALL=C sort > "$OUT/.l"
cut -d' ' -f3- "$OUT/snapshot_manifest.txt" | LC_ALL=C sort > "$OUT/.s"
comm -23 "$OUT/.l" "$OUT/.s" | sed 's/^/ONLY_LIVE\t/'     >  "$OUT/diff_files.txt"
comm -13 "$OUT/.l" "$OUT/.s" | sed 's/^/ONLY_SNAPSHOT\t/' >> "$OUT/diff_files.txt"
comm -12 "$OUT/.l" "$OUT/.s" | while read -r f; do
  a=$(grep -F "  $f" "$OUT/live_manifest.txt" | head -1 | cut -d' ' -f1)
  b=$(grep -F "  $f" "$OUT/snapshot_manifest.txt" | head -1 | cut -d' ' -f1)
  [ "$a" = "$b" ] || printf 'DIFFERENT\t%s\n' "$f" >> "$OUT/diff_files.txt"
done
rm -f "$OUT/.l" "$OUT/.s"

# 4) 輸出 SHA-256 清單供 Codex 驗證
(cd "$OUT" && sha256sum live_manifest.txt snapshot_manifest.txt secret_findings.txt diff_files.txt > SHA256SUMS.txt)
echo "完成：$OUT（secret_findings 共 $(wc -l < "$OUT/secret_findings.txt") 筆，僅含路徑/行號/類型）"
