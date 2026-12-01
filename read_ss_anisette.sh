#!/bin/sh
D=/opt/ss-src/SideStore/Core/Anisette

echo "===== Anisette 目录 ====="
ls -l "$D"

echo
echo "===== 各文件行数 ====="
wc -l "$D"/*.swift 2>/dev/null

echo
echo "===== 主实现（找 provisioning_session / get_headers）====="
grep -rn "provisioning_session\|get_headers\|GiveIdentifier\|adi_pb\|spim" "$D" 2>/dev/null | head -20

echo
echo "===== 前 60 行 ====="
for f in "$D"/*.swift; do
  echo "--- $f"
  head -25 "$f"
  echo "..."
done
