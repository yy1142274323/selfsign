#!/bin/sh
echo "===== AnisetteData 模型完整字段 ====="
cat /opt/ssign-src/Sources/Models/AnisetteData.swift

echo
echo "===== RemoteAnisetteDataProvider 完整 ====="
cat /opt/ssign-src/Sources/Anisette/RemoteAnisetteDataProvider.swift

echo
echo "===== VerificationHandler 类型 ====="
grep -rn "typealias VerificationHandler\|VerificationHandler =" -A6 /opt/ssign-src/Sources/DeveloperPortal/*.swift | head -20

echo
echo "===== AuthSession 字段 ====="
grep -rn "struct AuthSession" -A20 /opt/ssign-src/Sources/DeveloperPortal/AuthModels.swift | head -30
