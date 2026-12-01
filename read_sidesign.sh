#!/bin/sh
echo "===== SideSign Package.swift ====="
cat /opt/ssign-src/Package.swift 2>/dev/null | head -60

echo
echo "===== SideSign Sources ====="
ls /opt/ssign-src/Sources/ 2>/dev/null
find /opt/ssign-src/Sources -name "*.swift" | head -30

echo
echo "===== SideSign 里有没有 anisette ====="
grep -rln "anisette\|Anisette" /opt/ssign-src/Sources/ 2>/dev/null | head -10

echo
echo "===== SideStore 的 Package.resolved 里 AnisetteKit 来源 ====="
find /opt/ss-src -name "Package.resolved" | head -3
for f in $(find /opt/ss-src -name "Package.resolved" | head -2); do
  echo "--- $f"
  grep -A3 -i "anisette" "$f" 2>/dev/null | head -20
done

echo
echo "===== SideStore 项目里的 package 引用 ====="
grep -rn "AnisetteKit" /opt/ss-src --include=*.pbxproj --include=*.resolved --include=*.xcconfig 2>/dev/null | head -10
