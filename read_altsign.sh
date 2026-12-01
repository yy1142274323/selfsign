#!/bin/sh
A=/opt/altsign-src

echo "===== ALTAppleAPI.swift 前 50 行 ====="
sed -n '1,50p' "$A/Sources/ALTAppleAPI.swift"

echo
echo "===== Authentication 里的 public API ====="
grep -n "public func\|func authenticate\|anisetteDataProvider" "$A/Sources/ALTAppleAPI+Authentication.swift" | head -20

echo
echo "===== Operations 里的 public API ====="
grep -n "public func\|func fetchCertificate\|func registerDevice\|func fetchProvisioningProfile\|func signApp" "$A/Sources/ALTAppleAPI+Operations.swift" | head -25

echo
echo "===== Model 目录 ====="
ls "$A/Sources/Model/"

echo
echo "===== GSAContext.swift 前 40 行 ====="
sed -n '1,40p' "$A/Sources/GSAContext.swift"

echo
echo "===== 搜 anisette 用法 ====="
grep -rn "anisette" "$A/Sources/" | head -20
