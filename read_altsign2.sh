#!/bin/sh
A=/opt/altsign-src

echo "===== Authentication 1-90 行 ====="
sed -n '1,90p' "$A/Sources/ALTAppleAPI+Authentication.swift"

echo
echo "===== ALTAnisetteData 模型 ====="
cat "$A/Sources/Model/ALTAnisetteData.swift"

echo
echo "===== 搜 AnisetteDataProvider 协议 ====="
grep -rn "AnisetteDataProvider\|protocol.*Anisette" "$A/Sources/" "$A/SwiftBridge/" 2>/dev/null | head -10

echo
echo "===== ALTSigner 的 public 方法 ====="
grep -n "public func\|func sign" "$A/Sources/ALTSigner.swift" | head -15
